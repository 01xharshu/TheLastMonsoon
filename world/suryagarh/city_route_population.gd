extends Node3D
## Additive street traffic spread along existing surveyed roads.
const PortHiring = preload("res://world/suryagarh/port_hiring.gd")
var port_hiring := PortHiring.new()
const Livelihood = preload("res://world/suryagarh/street_livelihood.gd")
const Layout = preload("res://world/suryagarh/landscape_layout.gd")
const Actor = preload("res://characters/npcs/indian/indian_street_actor.gd")
const SpawnBudget = preload("res://systems/population_spawn_budget.gd")
const POPULATION_MULTIPLIER := 2
const ROUTE_COUNTS := {"village_spine":8,"village_market_lane":10,"village_west_lane":6,"civil_lines_avenue":10,"administrative_approach":8,"cantonment_bazaar_lane":10,"government_house_road":6,"town_hall":6,"port_approach":8,"city_market_street":8,"city_front_street":8,"city_courtyard_lane":6}
const POLICE_ROUTES := ["village_spine","village_market_lane","civil_lines_avenue","civil_lines_avenue","administrative_approach","cantonment_bazaar_lane","cantonment_approach","government_house_road","town_hall","port_approach"]
const CART_ROUTES := ["village_west_lane","village_north_lane","government_house_road","civil_lines_avenue","cantonment_bazaar_lane","administrative_approach","port_approach","police_to_compound"]
var layout := Layout.new()
var pending: Array[Dictionary] = []
var pedestrians: Array[Node3D] = []
var carts: Array[Node3D] = []
var patrols: Array[Node3D] = []
var spawn_wait := 0.0
# Keep remote civilian identities/routes as records until approaching their region.
# Instantiated actors remain persistent because combat/quests may acquire them.
var eager_population := false:
 set(value):
  eager_population=value
  if value:ready_population=false
var logical_age := 0.0
var logical_cursor := 0
var population_clock: Node
var restored_states: Dictionary = {}
const PREPARE_RADIUS_SQUARED := 160000.0
signal cart_spawned(cart: Node3D)
signal population_ready
var _saved_cart_path := ""
var _saved_cart_record: Dictionary = {}
var _saved_cart_original_index := -1
var ready_population := false:
 set(value):
  var became_ready := value and not ready_population
  ready_population=value
  if became_ready:population_ready.emit()
var prepared := false
var encounters: Node
var player: Node3D
var remote_shape:CapsuleShape3D
var remote_terrain:Dictionary={}
var remote_blocked:=0
var recovery_age:=0.0

func _physics_process(delta:float) -> void:
 recovery_age+=delta
 if recovery_age<.5:return
 recovery_age=0.0
 if is_instance_valid(encounters) and (encounters.wanted or not encounters.escort.is_empty()):return
 for officer in patrols:
  if not is_instance_valid(officer) or officer.travel_speed>.001:continue
  if officer.get_meta("dead",false) or officer.get_meta("knocked_out",false) or officer.get_meta("combat_action","")!="":continue
  preload("res://world/suryagarh/city_contact_recovery.gd").recover(officer,officer.body_collider)

func _ready() -> void:
 name = "CityRoutePopulation"
 add_to_group("city_route_population")
 prepare.call_deferred()

func prepare() -> void:
 await get_tree().process_frame
 encounters = get_parent().get_node_or_null("CombatEncounters")
 player = get_parent().get_node_or_null("Player")
 # The estate's thin, raised lawn is a real walking surface alongside this road.
 var estate_ground:Node=get_parent().get_node_or_null("Settlement/GovernmentHouse/EstateGround")
 if estate_ground!=null:
  for body:CollisionObject3D in estate_ground.find_children("*","CollisionObject3D",true,false):
   preload("res://world/suryagarh/tree_trunk_collision.gd").register_terrain_support(self,body)
 for route_name: String in ROUTE_COUNTS:
  for index in int(ROUTE_COUNTS[route_name])*POPULATION_MULTIPLIER:
   pending.append({"kind":"person","route":route_name,"index":index,"count":int(ROUTE_COUNTS[route_name])*POPULATION_MULTIPLIER})
 for index in POLICE_ROUTES.size()*POPULATION_MULTIPLIER:
  pending.append({"kind":"police","route":POLICE_ROUTES[index%POLICE_ROUTES.size()],"index":index,"count":6})
 for index in CART_ROUTES.size()*POPULATION_MULTIPLIER:
  pending.append({"kind":"cart","route":CART_ROUTES[index%CART_ROUTES.size()],"index":index,"count":4})
 # Populate the current neighbourhood first while amortising expensive actor setup.
 if is_instance_valid(player):
  pending.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
   # Establish large vehicle and police bounds before placing the civilian crowd.
   # A later cart must never materialise around an already standing pedestrian.
   var priority:Dictionary={"cart":0,"police":1,"person":2}
   if priority[a.kind]!=priority[b.kind]:return priority[a.kind]<priority[b.kind]
   var pa:Vector2=Layout.ROUTES[a.route][0];var pb:Vector2=Layout.ROUTES[b.route][0]
   var here:=Vector2(player.global_position.x,player.global_position.z)
   return pa.distance_squared_to(here)<pb.distance_squared_to(here))

 population_clock=get_parent().get_node_or_null("GameTimeSystem")
 for record in pending:
  if record.kind!="person":continue
  record["livelihood_role"]=Livelihood.role_for(record.route,int(record.index))
  var points:=route_points(record.route,record.index,3.3)
  var phase:=phase_on_route(points,(float(record.index%record.count)+.25)/float(record.count))
  record["points"]=points;record["phase"]=phase
  record["direction"]=1;record["wait"]=0.0
  apply_record_state(record)
 prepared=true
 _apply_saved_cart_priority()
 set_process(true)

# Shared by this manager and PopulationExpansion. The opt-out is diagnostic only.
var stagger_population := not ("--unstaggered-live-population" in OS.get_cmdline_user_args())
var trace_population := "--trace-live-population" in OS.get_cmdline_user_args()
var population_sample_frame := -1
var population_process_us := 0
var population_spawn_us := 0

func _process(delta: float) -> void:
 if not trace_population:
  _tick_population(delta)
  return
 var started := Time.get_ticks_usec()
 population_sample_frame = Engine.get_process_frames()
 population_spawn_us = 0
 _tick_population(delta)
 population_process_us = Time.get_ticks_usec() - started

func _tick_population(delta: float) -> void:
 if not prepared:return
 logical_age+=delta
 # Round-robin the logical crowd instead of issuing hundreds of sweeps in one frame.
 for attempt in mini(8,pending.size()):
  logical_cursor=posmod(logical_cursor,pending.size())
  var logical_record:Dictionary=pending[logical_cursor];logical_cursor+=1
  if logical_record.kind!="person":continue
  var elapsed:float=logical_age-float(logical_record.get("last_tick",0.0))
  if elapsed<.5:continue
  advance_record(logical_record,elapsed);logical_record["last_tick"]=logical_age
 if pending.is_empty():
  SpawnBudget.cancel(get_parent(),self)
  ready_population = true
  set_process(false)
  return
 spawn_wait -= delta
 if spawn_wait > 0: return
 spawn_wait = .06
 var candidate := -1
 var closest := INF
 for i in pending.size():
  var record:Dictionary=pending[i]
  if record.kind!="person" or eager_population or not is_instance_valid(player):
   candidate=i;break
  var at:Vector2=record.phase.point
  var here:=Vector2(player.global_position.x,player.global_position.z)
  var squared:=at.distance_squared_to(here)
  if squared<PREPARE_RADIUS_SQUARED and squared<closest:
   closest=squared;candidate=i
 if candidate<0:
  SpawnBudget.cancel(get_parent(),self)
  return
 if stagger_population:
  if not SpawnBudget.claim(get_parent(),self):
   spawn_wait = 0.0
   return
 var record:Dictionary=pending[candidate]
 pending.remove_at(candidate)
 if record==_saved_cart_record:
  _saved_cart_record={}
  _saved_cart_original_index=-1
  _saved_cart_path=""
 if trace_population:
  var spawn_started := Time.get_ticks_usec()
  spawn_record(record)
  population_spawn_us = Time.get_ticks_usec() - spawn_started
 else:
  spawn_record(record)
 # Delivery booking waits for carts/patrols, not invisible logical civilians.
 ready_population=pending.is_empty() if eager_population else pending.all(func(item:Dictionary)->bool:return item.kind=="person")

func route_points(label: String, index: int, lane: float) -> Array[Vector2]:
 if is_equal_approx(lane,3.3) and label=="village_spine":lane=2.0
 if is_equal_approx(lane,3.3) and label=="government_house_road":lane=4.2
 if is_equal_approx(lane,2.2) and label in ["civil_lines_avenue","administrative_approach","port_approach"]:lane=3.8
 var result: Array[Vector2] = []
 var source: Array = Layout.ROUTES[label]
 # Gentle personal lane changes follow the road rather than rigid straight files.
 for i in source.size():
  var direction:Vector2=(source[mini(i+1,source.size()-1)]-source[maxi(0,i-1)]).normalized()
  var personal_lane:float=lane+sin(float(index)*2.399+float(i)*.73)*.23
  result.append(source[i]+Vector2(-direction.y,direction.x)*personal_lane*(-1.0 if index%2==1 else 1.0))
 if index%2==1: result.reverse()
 return result

func phase_on_route(points: Array[Vector2], fraction: float) -> Dictionary:
 var total := 0.0
 for i in points.size()-1: total += points[i].distance_to(points[i+1])
 var distance := total*clampf(fraction,0,.95)
 for i in points.size()-1:
  var length := points[i].distance_to(points[i+1])
  if distance <= length:
   return {"point":points[i].lerp(points[i+1],distance/maxf(length,.001)),"goal":i+1}
  distance -= length
 return {"point":points[0],"goal":1}

func spawn_record(record: Dictionary) -> void:
 var index: int=record.index
 var points: Array[Vector2] = record.get("points",route_points(record.route,index,3.3 if record.kind=="person" else (2.2 if record.kind=="police" else 0.0)))
 var phase: Dictionary = record.get("phase",phase_on_route(points,(float(index%record.count)+.25)/float(record.count)))
 var at:Vector2=phase.point
 if record.kind=="person":
  var supported:=clear_spawn(at)
  if not supported.is_finite():
   pending.append(record);spawn_wait=.15;return
  at=Vector2(supported.x,supported.z)
  var actor:=Actor.new()
  actor.name="Street_%s_%02d"%[record.route,index]
  actor.movement_enabled=false;actor.patrol_distance=0;actor.cycle_offset=float(index)*.37
  var route_index: int=ROUTE_COUNTS.keys().find(record.route)
  var identity: int=(index+route_index*3)%8
  var female: bool=identity%2==0
  var work_route:bool=record.route in ["village_spine","village_market_lane","village_west_lane","cantonment_bazaar_lane","port_approach"]
  var source:="res://characters/npcs/street_residents/%s_%02d.glb"%["female" if female else ("workman" if work_route else "male"),identity/2+1]
  actor.movement_profile=&"female" if female else &"male"
  actor.set_meta("adult_character",true)
  actor.ground_height=layout.height
  var stature: float=[.97,1.02,1.03,.98,1.0,1.05,1.04,1.0][identity]
  actor.scale=Vector3.ONE*stature
  actor.add_child(preload("res://characters/human_scene.gd").instantiate(source))
  actor.position=supported
  add_child(actor);actor.add_to_group("city_route_pedestrians")
  actor.set_meta("population_route",record.route);actor.set_meta("population_index",index);actor.set_meta("human_source",source)
  actor.set_meta("street_identity",identity);actor.set_meta("stature",stature)
  var vocation:=Livelihood.role_for(record.route,index)
  actor.set_meta("social_role",vocation)
  actor.set_meta("livelihood",Livelihood.PROFILES[vocation][0])
  actor.set_meta("street_destination",points[-1])
  actor.set_meta("assigned_workplace",points[-1])
  var journey:=preload("res://world/suryagarh/city_street_journey.gd").new()
  journey.name="CityStreetJourney";journey.configure(actor,points,0);journey.goal=phase.goal;journey.direction=record.get("direction",1);journey.wait=record.get("wait",0.0)
  journey.speed=.88+float(index%5)*.075;journey.viewer=player
  journey.crowd=get_parent().get_node_or_null("PopulationSocial")
  journey.livelihood_role=vocation
  if record.route=="port_approach":
   journey.port_hiring_owner=self
   journey.port_worker_key=record_key(record)
  actor.add_child(journey)
  if record.has("saved"):
   var saved:Dictionary=record.saved
   journey.distance_walked=float(saved.get("distance",0));journey.visits=int(saved.get("visits",0))
   if is_instance_valid(journey.crowd):journey.social_cooldown=journey.crowd.age+float(saved.get("social_cooldown",5))
   actor.set_meta("dead",saved.get("dead",false));actor.set_meta("knocked_out",saved.get("knocked_out",false))
   var vitality:Node=actor.get_node_or_null("Vitality")
   if vitality!=null and saved.has("health"):vitality.health=float(saved.health)
   restore_health.call_deferred(actor,saved)
  pedestrians.append(actor)
  for mesh:GeometryInstance3D in actor.find_children("*","GeometryInstance3D",true,false):
   mesh.visibility_range_end=190;mesh.visibility_range_end_margin=15
 elif record.kind=="police":
  if encounters==null or not encounters.has_method("spawn"):return
  var officer:Node3D=encounters.spawn("CityPatrol_%s_%02d"%[record.route,index],"res://characters/npcs/thana/%s_motion.glb"%("daroga" if index%4==0 else "burkundaz"),Vector3(at.x,layout.height(at.x,at.y),at.y),"police")
  officer.add_to_group("city_route_patrols");officer.set_meta("population_route",record.route)
  var grounded:=PackedVector3Array()
  for point in points:grounded.append(encounters.ground(Vector3(point.x,0,point.y),true))
  var marker:=Label3D.new();marker.name="AlertMarker";marker.text="!";marker.position.y=2.05;marker.font_size=48;marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.visible=false;officer.add_child(marker)
  encounters.patrols.append({"actor":officer,"points":grounded,"index":phase.goal,"step":1,"state":"patrol","sense":float(index%4)*.06,"attack_age":0.0,"hit":false,"marker":marker,"seen":false})
  patrols.append(officer)
  for mesh:GeometryInstance3D in officer.find_children("*","GeometryInstance3D",true,false):
   mesh.visibility_range_end=220;mesh.visibility_range_end_margin=15
 else:
  # Use the longest straight road section; avoid carriage U-turns inside alleys.
  var best:=0
  for i in points.size()-1:
   if points[i].distance_to(points[i+1])>points[best].distance_to(points[best+1]):best=i
  var a:=points[best];var b:=points[best+1]
  var unit:Vector2=(b-a).normalized();a+=unit*9;b-=unit*9
  if record.route=="police_to_compound":
   # Keep ambient turning and waiting outside the station passenger-coach approach.
   var station_end: Vector2=Layout.ROUTES["police_to_compound"][0]
   if a.distance_squared_to(station_end)<b.distance_squared_to(station_end):a+=unit*20.0
   else:b-=unit*20.0
  at=a.lerp(b,.20+float(index/ CART_ROUTES.size())*.42)
  var cart:Node3D=preload("res://vehicles/bullock_cart.gd").new() if index%2==0 else preload("res://vehicles/family_carriage_candidate.gd").new()
  cart.name=("CityCart_%s"%record.route) if index<CART_ROUTES.size() else ("CityCart_%s_%02d"%[record.route,index]);cart.position=Vector3(at.x,layout.height(at.x,at.y),at.y);cart.rotation.y=atan2(-unit.x,-unit.y)
  add_child(cart);cart.add_to_group("live_travel_carts");cart.add_to_group("city_route_carts");cart.set_meta("booking_status","public");cart.set_meta("population_route",record.route)
  var journey:=preload("res://world/suryagarh/city_cart_journey.gd").new();journey.name="CityRoadJourney";journey.configure(cart);journey.viewer=player;journey.route=[a,b]
  journey.preferred_lane=-1.8 if index<CART_ROUTES.size() else 1.8
  if record.route=="government_house_road":journey.preferred_lane=-2.5 if index<CART_ROUTES.size() else 2.5
  if record.route in ["village_west_lane","village_north_lane"]:journey.preferred_lane=0.0
  if record.route=="police_to_compound":journey.preferred_lane=3.5
  cart.add_child(journey)
  carts.append(cart)
  if index%CART_ROUTES.size() in [0,1,3,6]:_passenger.call_deferred(cart,index)
  for mesh:GeometryInstance3D in cart.find_children("*","GeometryInstance3D",true,false):
   mesh.visibility_range_end=300;mesh.visibility_range_end_margin=20
  cart_spawned.emit(cart)

func _passenger(cart:Node3D,index:int)->void:
 var socket:Node3D
 if cart.has_method("show_coachman_blockout"):
  socket=cart.seat_sockets.RearPassengerLeft
  cart.set_meta("npc_occupied_seats",["RearPassengerLeft"])
 else:
  socket=Node3D.new();socket.name="VillagePassengerSeat";socket.position=Vector3(0,1.50,2.95);cart.visual_root.add_child(socket)
  var bench:=MeshInstance3D.new();bench.name="VillagePassengerBench";var box:=BoxMesh.new();box.size=Vector3(1.2,.13,.45);bench.mesh=box
  bench.position=Vector3(0,1.425,2.95);var wood:=StandardMaterial3D.new();wood.albedo_color=Color(.25,.16,.09);bench.material_override=wood;cart.visual_root.add_child(bench)
  for node in cart.visual_root.get_children():
   if str(node.get_meta("part_label",node.name)).begins_with("ProduceBundle"):node.hide()
 var actor:=Actor.new();actor.name="VillageCartPassenger";actor.movement_enabled=false;actor.household_job="Traveller"
 actor.add_child(preload("res://characters/human_scene.gd").instantiate("res://characters/npcs/street_residents/male_%02d.glb"%(index%4+1),false))
 cart.visual_root.add_child(actor)
 var journey:=preload("res://world/suryagarh/city_cart_passenger.gd").new();journey.name="VillagePassengerJourney";journey.cart=cart;journey.actor=actor;journey.socket=socket;journey.viewer=player;actor.add_child(journey)

func advance_remote(delta: float) -> void:
 # Logical walkers preserve identity, route, endpoint pauses and night return.
 # No physics/rig is allocated until 400 m, beyond the 190 m visual range.
 for record in pending:advance_record(record,delta)

func advance_record(record:Dictionary,delta:float) -> void:
 if record.kind!="person":return
 if record.has("saved") and (record.saved.get("dead",false) or record.saved.get("knocked_out",false)):return
 var points:Array[Vector2]=record.points
 var phase:Dictionary=record.phase
 var night:bool=is_instance_valid(population_clock) and (population_clock.current_hour<6 or population_clock.current_hour>=18)
 if night and int(record.direction)>0:
  record.direction=-1;phase.goal=maxi(0,int(phase.goal)-1);record.wait=0.0
 if night and int(phase.goal)==0 and phase.point.distance_squared_to(points[0])<.001:return
 if float(record.wait)>0:
  if record.route=="port_approach" and port_shift_active(record_key(record)):return
  record.wait=maxf(0,float(record.wait)-delta);return
 var target:Vector2=points[int(phase.goal)]
 var offset:Vector2=target-phase.point
 var pace:float=.88+float(int(record.index)%5)*.075
 var destination:Vector2=phase.point+offset.normalized()*minf(offset.length(),pace*delta)
 if not logical_clear(phase.point,destination,record):
  remote_blocked+=1;record.wait=.5;return
 phase.point=destination
 if phase.point.distance_squared_to(target)<.001:
  if int(phase.goal)==points.size()-1 or int(phase.goal)==0:
   if night and int(phase.goal)==0:return
   record.direction=-int(record.direction)
   record.wait=Livelihood.dwell(record.get("livelihood_role",Livelihood.role_for(record.route,int(record.index))),int(phase.goal)>0)
   if int(phase.goal)>0 and record.route=="port_approach":offer_port_shift(record_key(record))
  phase.goal=int(phase.goal)+int(record.direction)

func record_key(record: Dictionary) -> String:
 return "%s:%d"%[record.route,int(record.index)]

func export_route_state() -> Dictionary:
 var result:Dictionary={}
 for record in pending:
  if record.kind!="person" or not record.has("phase"):continue
  var at:Vector2=record.phase.point
  var state:Dictionary=record.get("saved",{}).duplicate()
  state.merge({"point":[at.x,at.y],"goal":record.phase.goal,"direction":record.direction,"wait":record.wait},true)
  result[record_key(record)]=state
 for actor in pedestrians:
  if not is_instance_valid(actor):continue
  var journey:Node=actor.get_node("CityStreetJourney")
  var at:=actor.global_position
  var state:Dictionary={"point":[at.x,at.z],"goal":journey.goal,"direction":journey.direction,"wait":journey.wait,"distance":journey.distance_walked,"visits":journey.visits,"social_cooldown":maxf(0,journey.social_cooldown-journey.crowd.age) if is_instance_valid(journey.crowd) else 0.0,"dead":actor.get_meta("dead",false),"knocked_out":actor.get_meta("knocked_out",false)}
  var vitality:Node=actor.get_node_or_null("Vitality")
  if vitality!=null:state["health"]=vitality.health
  result["%s:%d"%[actor.get_meta("population_route"),actor.get_meta("population_index")]]=state
 return result

func apply_record_state(record: Dictionary) -> void:
 var saved:Dictionary=restored_states.get(record_key(record),{})
 if saved.is_empty() or not saved.get("point") is Array or saved.point.size()!=2:return
 record.phase.point=Vector2(float(saved.point[0]),float(saved.point[1]))
 record.phase.goal=clampi(int(saved.get("goal",1)),0,record.points.size()-1)
 record.direction=1 if int(saved.get("direction",1))>0 else -1
 record.wait=maxf(0,float(saved.get("wait",0)))
 record["saved"]=saved

func restore_route_state(states: Dictionary) -> void:
 restored_states=states.duplicate(true)
 for record in pending:
  if record.kind=="person" and record.has("phase"):apply_record_state(record)
 for actor in pedestrians:
  var key:="%s:%d"%[actor.get_meta("population_route"),actor.get_meta("population_index")]
  var saved:Dictionary=states.get(key,{})
  if saved.is_empty() or not saved.get("point") is Array or saved.point.size()!=2:continue
  var at:=Vector2(float(saved.point[0]),float(saved.point[1]))
  # Restore all saved identities to their own coordinates. A conservative spawn
  # capsule must not shift valid neighbouring saved actors during this pass.
  var journey:Node=actor.get_node("CityStreetJourney")
  var support:Dictionary=journey.ground_at(at)
  var height:float=support.position.y if not support.is_empty() else actor.global_position.y
  actor.global_position=Vector3(at.x,height,at.y)
  actor.foot_plant.clear()
  journey.goal=clampi(int(saved.get("goal",1)),0,journey.route.size()-1)
  journey.direction=1 if int(saved.get("direction",1))>0 else -1
  journey.wait=maxf(0,float(saved.get("wait",0)))
  journey.distance_walked=float(saved.get("distance",0));journey.visits=int(saved.get("visits",0))
  if is_instance_valid(journey.crowd):
   journey.crowd.end_conversation(journey)
   journey.social_cooldown=journey.crowd.age+float(saved.get("social_cooldown",5))
  actor.set_meta("dead",saved.get("dead",false));actor.set_meta("knocked_out",saved.get("knocked_out",false))
  var vitality:Node=actor.get_node_or_null("Vitality")
  if vitality!=null and saved.has("health"):vitality.health=float(saved.health)
  restore_health.call_deferred(actor,saved)
  actor.get_node("BodyCollider").force_update_transform()

func restore_health(actor: Node3D, saved: Dictionary) -> void:
 if not is_instance_valid(actor):return
 var vitality:Node=actor.get_node_or_null("Vitality")
 if vitality!=null and saved.has("health"):vitality.health=float(saved.health)
 if vitality!=null:vitality.dead=bool(saved.get("dead",false))
 if saved.get("dead",false) or saved.get("knocked_out",false):
  actor.get_node("BodyCollider/BodyShape").set_deferred("disabled",true)
  actor.combat_react("down")

func logical_clear(origin:Vector2,destination:Vector2,record:Dictionary={}) -> bool:
 # Even an unmaterialised identity cannot advance through solid walls/traffic.
 # Small pure-data fixtures intentionally have no physics space.
 if not is_inside_tree():return true
 var ground:=preload("res://world/suryagarh/tree_trunk_collision.gd")
 if remote_shape==null:
  remote_shape=CapsuleShape3D.new();remote_shape.radius=.33;remote_shape.height=1.6
  remote_terrain=ground.terrain_cache(self)
 var height:float=float(record.support_height) if record.has("support_height") else layout.height(origin.x,origin.y)
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(origin.x,height+8,origin.y),Vector3(origin.x,height-8,origin.y),ground.TERRAIN_SUPPORT_LAYER)
 var space:=get_world_3d().direct_space_state
 var start:Dictionary={}
 if record.get("support_point",Vector2.INF)==origin:
  start={"position":Vector3(origin.x,height,origin.y)}
 else:start=space.intersect_ray(ray)
 ray.from=Vector3(destination.x,height+8,destination.y);ray.to=Vector3(destination.x,height-8,destination.y)
 var end:=space.intersect_ray(ray)
 if start.is_empty() or end.is_empty() or end.normal.y<.6 or absf(start.position.y-end.position.y)>.35:return false
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=remote_shape;query.collision_mask=1;query.exclude=remote_terrain.rids;query.margin=.008
 query.transform=Transform3D(Basis.IDENTITY,start.position+Vector3.UP*.825);query.motion=end.position-start.position
 if space.cast_motion(query)[0]<.99:return false
 query.transform.origin=end.position+Vector3.UP*.825;query.motion=Vector3.ZERO
 if not space.intersect_shape(query,1).is_empty():return false
 record["support_point"]=destination;record["support_height"]=end.position.y
 return true

func clear_spawn(at:Vector2,extra_excluded:Array[RID]=[]) -> Vector3:
 var ground:=preload("res://world/suryagarh/tree_trunk_collision.gd")
 if remote_shape==null:
  remote_shape=CapsuleShape3D.new();remote_shape.radius=.34;remote_shape.height=1.7
  remote_terrain=ground.terrain_cache(self)
 var space:=get_world_3d().direct_space_state
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=remote_shape;query.collision_mask=1;query.exclude=remote_terrain.rids+extra_excluded;query.margin=.008
 # All candidates remain in the local road region; real capsule clearance wins.
 for offset in [Vector2.ZERO,Vector2(1.5,0),Vector2(-1.5,0),Vector2(0,1.5),Vector2(0,-1.5),Vector2(3,0),Vector2(-3,0),Vector2(0,3),Vector2(0,-3),Vector2(0,5),Vector2(0,-5),Vector2(5,0),Vector2(-5,0),Vector2(0,8),Vector2(0,-8),Vector2(8,0),Vector2(-8,0),Vector2(0,12),Vector2(0,-12)]:
  var sample:Vector2=at+offset
  if layout.road_distance(sample.x,sample.y)>4.5:continue
  var height:float=layout.height(sample.x,sample.y)
  var ray:=PhysicsRayQueryParameters3D.create(Vector3(sample.x,height+8,sample.y),Vector3(sample.x,height-8,sample.y),ground.TERRAIN_SUPPORT_LAYER)
  var hit:=space.intersect_ray(ray)
  if hit.is_empty() or hit.normal.y<.6:continue
  query.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.875)
  if space.intersect_shape(query,1).is_empty():return hit.position
 return Vector3.INF

func set_saved_cart_priority(path: String) -> bool:
 if not _saved_cart_record.is_empty():
  var current:=pending.find(_saved_cart_record)
  if current>=0:
   pending.remove_at(current)
   pending.insert(mini(_saved_cart_original_index,pending.size()),_saved_cart_record)
 _saved_cart_record={}
 _saved_cart_original_index=-1
 _saved_cart_path=""
 if path.is_empty():return true
 for index in CART_ROUTES.size()*POPULATION_MULTIPLIER:
  var route:String=CART_ROUTES[index%CART_ROUTES.size()]
  if path==_cart_path(route,index):
   _saved_cart_path=path
   if prepared:_apply_saved_cart_priority()
   return true
 return false

func _cart_path(route:String,index:int)->String:
 return "CityRoutePopulation/"+(("CityCart_%s"%route) if index<CART_ROUTES.size() else ("CityCart_%s_%02d"%[route,index]))

func _apply_saved_cart_priority()->void:
 if _saved_cart_path.is_empty():return
 for index in pending.size():
  var record:Dictionary=pending[index]
  if record.kind=="cart" and _cart_path(str(record.route),int(record.index))==_saved_cart_path:
   _saved_cart_record=record
   _saved_cart_original_index=index
   pending.remove_at(index)
   pending.push_front(record)
   return


func refresh_port_shift() -> void:
 var identity := port_hiring.worker
 if identity.is_empty():return
 var index := identity.get_slice(":",1).to_int()
 var worker := get_node_or_null("Street_port_approach_%02d"%index)
 var saved: Dictionary = restored_states.get(identity,{})
 var unavailable: bool
 if is_instance_valid(worker):
  unavailable = worker.get_meta("dead",false) or worker.get_meta("knocked_out",false)
 else:
  unavailable = saved.get("dead",false) or saved.get("knocked_out",false)
 if unavailable:
  port_hiring.cancel()
 elif is_instance_valid(population_clock):
  port_hiring.settle(population_clock.total_game_minutes)

func offer_port_shift(identity: String) -> void:
 if is_instance_valid(population_clock):
  refresh_port_shift()
  port_hiring.offer(identity,population_clock.total_game_minutes)

func port_shift_active(identity: String) -> bool:
 if port_hiring.worker != identity:return false
 refresh_port_shift()
 return port_hiring.worker == identity

func export_port_hiring() -> Dictionary:
 refresh_port_shift()
 return port_hiring.export_state()
