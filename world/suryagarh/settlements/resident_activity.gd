extends Node
## A resident has a real destination, swept body, personal work tree and prop contact.
var actor: Node3D
var seat_partner: Node
var seat_second := false

var job := "social"
var home := Vector2.ZERO
var workplace := Vector2.ZERO
var layout := preload("res://world/suryagarh/landscape_layout.gd").new()
var clock: Node
var viewer: Node3D
var elapsed := 0.0
var attention_age := 0.0
var attention_gesture := 0.0
var age := 0.0
var age_step:=0.0
var prop: Node3D
var hand_error := 0.0
var trips := 0
var visits: Dictionary={}
var ankle_offsets: Dictionary={}
var seated := false
var returning := false
var basket_errand := false
var basket_load: Node3D
var errand_stop := 0.0
const ERRAND_STOP_SECONDS := 2.5
var seeds_sown := 0
var previous_seed_cycle := -1
var seed_bowl: Node3D
var seed_scatter:MultiMeshInstance3D
var commute: Array[Vector2]=[]
var route_goal := 0
var route_direction := 1
var social_role := "labourer"
const Roles=preload("res://world/suryagarh/settlements/resident_roles.gd")
var animal:Node3D
var well_drawing:Node
const WalkRoute=preload("res://world/suryagarh/settlements/resident_walk_route.gd")
const Budget=preload("res://systems/simulation_budget.gd")
var detour:Array[Vector3]=[]
var last_goal:=Vector2.INF
var route_retry:=0.0
var navigation_pending:=false
var navigation_goal:=Vector3.INF

func receive_navigation(path: Array[Vector3], goal: Vector3) -> void:
	navigation_pending=false
	if goal!=navigation_goal or not is_instance_valid(actor):return
	if Vector2(goal.x,goal.z)!=last_goal:return
	detour=path

func _ready() -> void:
	clock=get_tree().get_first_node_in_group("game_time_system")
	if clock==null:clock=get_tree().root.find_child("GameTimeSystem",true,false)
	actor.set_process(false)
	for side in ["l","r"]:ankle_offsets[side]=actor.foot_plant.ankle_height[side]-actor.global_position.y
	_work_tree.call_deferred()
	if job in ["carry","hoe","well","groom"]:_prop()
	elif job=="sow":
		seed_bowl=load("res://assets/props/polyhaven/wicker_basket_01/wicker_basket_01_1k.gltf").instantiate()
		seed_bowl.name="SeedBasket";seed_bowl.scale=Vector3.ONE*.18;seed_bowl.position=Vector3(.18,.90,.23);actor.add_child(seed_bowl)
		seed_scatter=MultiMeshInstance3D.new();seed_scatter.name="ScatteredSeed"
		var seed:=SphereMesh.new();seed.radius=.008;seed.height=.016
		var grain:=StandardMaterial3D.new();grain.albedo_color=Color(.56,.39,.16);seed.material=grain
		var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D;batch.mesh=seed;batch.instance_count=8
		seed_scatter.multimesh=batch;seed_scatter.hide();actor.add_child(seed_scatter)

func _work_tree() -> void:
	var clip:=Animation.new();clip.length=4.5;clip.loop_mode=Animation.LOOP_LINEAR
	for bone in ["spine_02","head","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r"]:
		var path:=NodePath(str(actor.get_path_to(actor._skeleton))+":"+bone)
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D);clip.track_set_path(track,path)
		for i in 33:
			var t:=float(i)/32;var angle:=0.0
			if bone=="spine_02":angle=.10+.12*(.5-.5*cos(t*TAU)) if job in ["hoe","sow"] else .025*sin(t*TAU)
			elif bone=="head":angle=.04*sin(t*TAU)
			elif bone.begins_with("upperarm"):angle=-.24-.12*sin(t*TAU) if job in ["hoe","sow","well"] else -.08-.08*sin(t*TAU)
			elif bone.begins_with("lowerarm"):angle=-.4-.10*sin(t*TAU)
			clip.rotation_track_insert_key(track,t*clip.length,actor._base_rotations[bone]*Quaternion(actor._pitch_axes[bone],angle))
	actor.animation_player.get_animation_library("").add_animation("daily_activity",clip)
	var graph:AnimationNodeBlendTree=actor.animation_tree.tree_root
	var work:=AnimationNodeAnimation.new();work.animation=&"daily_activity";graph.add_node("daily_activity",work)
	var blend:=AnimationNodeBlend2.new();blend.filter_enabled=true
	for track in clip.get_track_count():blend.set_filter_path(clip.track_get_path(track),true)
	graph.add_node("daily_work",blend)
	# Preserve the existing combat branch and its reaction ownership.
	var parent_node: String="combat" if graph.has_node("combat") else "output"
	var previous: String="turning"
	graph.disconnect_node(parent_node,0);graph.connect_node("daily_work",0,previous)
	graph.connect_node("daily_work",1,"daily_activity");graph.connect_node(parent_node,0,"daily_work")
	actor.animation_tree.set("parameters/daily_work/blend_amount",0.0)

func _prop() -> void:
	if basket_errand:
		prop=preload("res://assets/props/polyhaven/wicker_basket_01/wicker_basket_01_1k.gltf").instantiate()
		basket_load=Node3D.new()
		basket_load.name="FoldedLaundry"
		prop.add_child(basket_load)
		var props=preload("res://world/suryagarh/settlements/activity_props.gd")
		props.box(basket_load,"UndyedLinen",Vector3(-.045,.10,0),Vector3(.19,.11,.15),props.material(Color(.75,.66,.51)))
		props.box(basket_load,"IndigoCloth",Vector3(.073,.11,.035),Vector3(.11,.13,.13),props.material(Color(.20,.27,.33)))
		basket_load.hide()
	elif job=="carry":
		prop=load("res://assets/props/polyhaven/wooden_crate_02/wooden_crate_02_1k.gltf").instantiate()
		prop.scale=Vector3.ONE*.38
	elif job=="well":
		prop=load("res://assets/props/polyhaven/wooden_bucket_02/wooden_bucket_02_1k.gltf").instantiate();prop.scale=Vector3.ONE*.45
	elif job=="groom":
		prop=MeshInstance3D.new();var brush:=BoxMesh.new();brush.size=Vector3(.10,.055,.16);prop.mesh=brush
		var wood:=StandardMaterial3D.new();wood.albedo_color=Color(.32,.22,.12);prop.material_override=wood
	else:
		prop=Node3D.new()
		var shaft:=MeshInstance3D.new();var cylinder:=CylinderMesh.new();cylinder.top_radius=.016;cylinder.bottom_radius=.016;cylinder.height=1.70;shaft.mesh=cylinder
		var wood:=StandardMaterial3D.new();wood.albedo_color=Color(.25,.16,.08);shaft.material_override=wood;prop.add_child(shaft)
		var blade:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(.16,.025,.22);blade.mesh=box;blade.position=Vector3(0,-.84,.06)
		var iron:=StandardMaterial3D.new();iron.albedo_color=Color(.13,.12,.10);blade.material_override=iron;prop.add_child(blade)
	prop.name="ActivityProp";actor.add_child(prop)

func _physics_process(delta:float) -> void:
	if actor.get_meta("civilian_reacting",false):return
	if actor.get_meta("player_conversation",false) and is_instance_valid(viewer):
		actor.remove_meta("bench_conversation_role")
		actor.travel_speed=0.0
		actor.animation_tree.set("parameters/daily_work/blend_amount",0.0)
		var offset:Vector3=viewer.global_position-actor.global_position
		if Vector2(offset.x,offset.z).length_squared()>.01:
			actor.global_rotation.y=rotate_toward(actor.global_rotation.y,atan2(offset.x,offset.z),delta*2.5)
		actor._set_animation(&"idle",delta)
		attention_age+=delta
		if actor._skeleton!=null:
			var talking:bool=actor.get_meta("speaking",false)
			attention_gesture=move_toward(attention_gesture,1.0 if talking else 0.0,delta*3.0)
			var gesture:float=sin(attention_age*2.1)*.035
			if prop!=null and prop.visible:
				# Keep the occupied hands on their work tool while the head moves.
				for side in ["l","r"]:
					if job=="groom" and side=="l":continue
					var grip:=_carry_grip(side)
					if job=="hoe":grip=Vector3(0,.34 if side=="l" else .18,0)
					if job=="well":grip=Vector3(.12 if side=="l" else -.12,.25,0)
					actor.solve_hand_contact(side,prop.to_global(grip));actor.set_grip(side,.78 if job=="hoe" else .5)
			else:
				actor.solve_hand_contact("r",actor.to_global(Vector3(-.30,.81,.07).lerp(Vector3(-.20,1.02+gesture,.29),attention_gesture)))
				actor.set_grip("r",.12*attention_gesture)
			var head:int=actor._bones.get("head",-1)
			if head>=0:actor._skeleton.set_bone_pose_rotation(head,actor._base_rotations["head"]*Quaternion(actor._pitch_axes["head"],.02*sin(attention_age*2.5)))
		return
	attention_age=0.0
	attention_gesture=0.0
	age+=delta;elapsed+=delta
	var distance: float=actor.global_position.distance_squared_to(viewer.global_position) if is_instance_valid(viewer) else 0.0
	var cadence:=Budget.interval(actor,viewer)
	if age<cadence:return
	for slice_index in 5:
		if age<=0:break
		var step:=minf(age,.1);age-=step;tick(step,distance<40000)

func tick(delta:float, animate:=true) -> void:
	age_step=delta;route_retry=maxf(0,route_retry-delta)
	if actor.get_meta("dead",false) or actor.get_meta("knocked_out",false) or actor.get_meta("grappled",false):return
	var working:bool=(clock==null or (clock.current_hour>=6 and clock.current_hour<18)) and Roles.permits(social_role,job)
	if job=="groom":working=working and is_instance_valid(animal) and animal.rider==null and Vector2(animal.global_position.x,animal.global_position.z).distance_to(workplace)<3.0
	var goal:=workplace if working else home
	if job=="carry" and working:
		goal=home if returning else workplace
	var outward:bool=working and (job!="carry" or not returning)
	if commute.size()>1:
		var expected:=1 if outward else -1
		if route_direction!=expected:
			route_goal=clampi(route_goal+expected,0,commute.size()-1);route_direction=expected
		goal=commute[route_goal]
	if goal!=last_goal:detour.clear();last_goal=goal;route_retry=0
	var destination:=Vector3(goal.x,layout.height(goal.x,goal.y),goal.y)
	while not detour.is_empty() and Vector2(detour[0].x-actor.global_position.x,detour[0].z-actor.global_position.z).length()<.08:detour.pop_front()
	var offset:Vector3=(detour[0] if not detour.is_empty() else destination)-actor.global_position;offset.y=0
	if not seated:
		var ground:=WalkRoute.support(actor,actor.global_position)
		if is_finite(ground) and absf(ground-actor.global_position.y)<.3:actor.global_position.y=ground
	var moving:=offset.length()>.08
	if basket_errand and (moving or not working):errand_stop=0.0
	if seated and (moving or not working):actor.remove_meta("bench_conversation_role")
	actor.set_meta("daily_activity",job if working and not moving else ("going_to_"+job if working else "going_home"))
	visits[str(actor.get_meta("daily_activity"))]=true
	actor.animation_tree.set("parameters/daily_work/blend_amount",0.0 if moving or not working else 1.0)
	if moving:
		if seated:
			actor.global_position.y=layout.height(actor.global_position.x,actor.global_position.z)
			var body_shape:CollisionShape3D=actor.body_collider.get_node("BodyShape")
			body_shape.shape.height=1.6;body_shape.position.y=.8;actor.body_collider.force_update_transform()
		var motion:=offset.normalized()*minf(offset.length(),delta*.95)
		var shape:CollisionShape3D=actor.body_collider.get_node("BodyShape")
		var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape.shape;query.transform=shape.global_transform
		query.transform.origin.y+=.15;query.motion=motion;query.collision_mask=1;query.exclude=[actor.body_collider.get_rid()]
		var safe:=actor.get_world_3d().direct_space_state.cast_motion(query)
		if safe[0]>.99:
			actor.global_position+=motion
			var support:=WalkRoute.support(actor,actor.global_position)
			actor.global_position.y=support if is_finite(support) else layout.height(actor.global_position.x,actor.global_position.z)
			actor.global_rotation.y=rotate_toward(actor.global_rotation.y,atan2(offset.x,offset.z),delta*2.5);actor.travel_speed=.95
		else:
			actor.travel_speed=0.0;actor.set_meta("daily_activity","waiting_for_clear_path")
			if route_retry<=0 and not navigation_pending:
				route_retry=4.0;navigation_pending=true;navigation_goal=destination
				navigation_pending=preload("res://systems/navigation_work_queue.gd").request(self,actor,destination)
	else:
		actor.travel_speed=0.0
		var endpoint:bool=commute.is_empty() or (route_goal==commute.size()-1 if outward else route_goal==0)
		if not endpoint:route_goal+=route_direction;moving=true
		elif basket_errand and working:
			errand_stop+=delta
			actor.set_meta("daily_activity","dropping_off_laundry" if returning else "collecting_laundry")
			if errand_stop>=ERRAND_STOP_SECONDS:
				if returning:trips+=1
				returning=not returning
				errand_stop=0.0
		elif job=="carry" and working and fposmod(elapsed,12.0)<delta:returning=not returning;trips+=1
	for side in ["l","r"]:actor.foot_plant.ankle_height[side]=(layout.height(actor.global_position.x,actor.global_position.z) if seated and not moving else actor.global_position.y)+ankle_offsets[side]
	if seed_scatter!=null:seed_scatter.visible=working and not moving and animate
	if basket_errand:
		prop.visible=working
		basket_load.visible=returning
	if animate:
		actor._set_animation(&"walk" if actor.travel_speed>0 else &"idle",delta)
		if not moving and working and seated:_sit()
		if working:_hands(moving)
		if actor.drape!=null and seated and not moving:actor.drape.update()
	actor.body_collider.force_update_transform()

func _sit() -> void:
	var rig:Skeleton3D=actor._skeleton
	actor.global_rotation.y=0.0
	actor.global_position.y=layout.height(actor.global_position.x,actor.global_position.z)-.28
	for side in ["l","r"]:
		for pair in [["thigh_",-1.25],["calf_",1.5],["foot_",-.25]]:
			var label:String=pair[0]+side;rig.set_bone_pose_rotation(rig.find_bone(label),actor._base_rotations[label]*Quaternion(actor._pitch_axes[label],pair[1]))
		var ankle:Vector3=actor.to_global(Vector3(.17 if side=="l" else -.17,.07,.65));ankle.y=layout.height(ankle.x,ankle.z)+ankle_offsets[side]
		actor.foot_plant._solve(actor.foot_plant.legs[side],rig.to_local(ankle))
	var collision:CollisionShape3D=actor.body_collider.get_node("BodyShape");collision.shape.height=1.10;collision.position.y=.83

func _carry_grip(side:String) -> Vector3:
	var sign_x := 1.0 if side=="l" else -1.0
	return Vector3(.18*sign_x,.10,.0) if basket_errand else Vector3(.20*sign_x,.12,0)

func _hands(moving:bool) -> void:
	hand_error=0.0
	if job=="well" and not moving:
		if not is_instance_valid(well_drawing):well_drawing=get_tree().root.find_child("WellDrawingMechanism",true,false)
		if well_drawing!=null and well_drawing.draw(self,age_step):return
	if prop!=null:
		prop.position=Vector3(0,.88,.36)
		if basket_errand:
			var dip := sin(PI * errand_stop / ERRAND_STOP_SECONDS)
			prop.position.y -= .085 * dip
			prop.rotation.x = .16 * dip
		if job=="hoe" and not moving:
			prop.position=Vector3(0,.87+.10*(.5-.5*cos(elapsed*TAU/4.5)),.27);prop.rotation.x=.27*sin(elapsed*TAU/4.5)
		elif job=="well" and not moving:prop.position.y=.83+.10*sin(elapsed*TAU/4.5)
		elif job=="groom" and not moving:prop.position=Vector3(0,1.15+.05*sin(elapsed*TAU/3),.47)
		for side in ["l","r"]:
			var grip:=_carry_grip(side)
			if job=="hoe":grip=Vector3(0,.34 if side=="l" else .18,0)
			if job=="well":grip=Vector3(.12 if side=="l" else -.12,.25,0)
			if job=="groom" and side=="l":continue
			var target:Vector3=prop.to_global(grip);actor.solve_hand_contact(side,target);actor.set_grip(side,.5)
			hand_error=maxf(hand_error,actor.palm_world(side).distance_to(target))
	elif job=="sow" and not moving:
		actor.solve_hand_contact("l",actor.to_global(Vector3(.18,.92,.22)))
		actor.solve_hand_contact("r",actor.to_global(Vector3(-.12-.10*sin(elapsed*TAU/4.5),.76,.36+.10*cos(elapsed*TAU/4.5))))
		var fraction:=fposmod(elapsed,4.5)/4.5
		var fall:=clampf((fraction-.40)/.28,0,1)
		seed_scatter.visible=fraction>=.40 and fraction<.96
		for i in 8:
			var landing:=Vector3(-.18+.34*sin(i*2.4),.025,.65+.25*cos(i*1.7))
			var point:=Vector3(-.12,.76,.36).lerp(landing,fall);point.y+=.14*sin(fall*PI)
			seed_scatter.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
		var cycle:=int(elapsed/4.5)
		if cycle!=previous_seed_cycle:
			previous_seed_cycle=cycle;seeds_sown+=1;actor.set_meta("seeds_sown",seeds_sown)
	elif job=="social" and seated and not moving and is_instance_valid(seat_partner):
		_pose_seat_conversation()
	elif job in ["social","inspect"] and not moving:
		actor.solve_hand_contact("r",actor.to_global(Vector3(-.23,.70+.12*sin(elapsed*TAU/5),.25)))

func _pose_seat_conversation() -> void:
	var partner: Node3D = seat_partner.actor
	if not is_instance_valid(partner) or partner.get_meta("daily_activity","")!="social" or partner.get_meta("dead",false) or partner.get_meta("knocked_out",false):
		actor.remove_meta("bench_conversation_role")
		return
	var conversation_age: float = seat_partner.elapsed if seat_second else elapsed
	var cycle := fposmod(conversation_age, 8.0)
	var speaking := (cycle >= 4.0) == seat_second
	var beat := fposmod(cycle, 4.0)
	var emphasis := smoothstep(.18,.65,beat)*(1.0-smoothstep(2.65,3.4,beat)) if speaking else 0.0
	actor.set_meta("bench_conversation_role","speaker" if speaking else "listener")
	var side := "l" if seat_second else "r"
	var sign_side := 1.0 if seat_second else -1.0
	var target := Vector3(sign_side*.22,.63+.18*emphasis,.24+.14*emphasis)
	actor.solve_hand_contact(side,actor.to_global(target))
	var head: int = actor._bones.get("head",-1)
	if head>=0:
		var pitch := .025*sin(beat*2.1) if speaking else .065*sin(beat*PI)*smoothstep(0.0,.4,beat)*(1.0-smoothstep(1.1,1.6,beat))
		var facing := clampf(atan2(partner.global_position.x-actor.global_position.x, .7),-.42,.42)
		actor._skeleton.set_bone_pose_rotation(head,actor._base_rotations["head"]*Quaternion(actor._yaw_axes["head"],facing)*Quaternion(actor._pitch_axes["head"],pitch))

func export_state()->Dictionary:
	var p:Vector3=actor.global_position
	var state := {"elapsed":elapsed,"position":[p.x,p.y,p.z],"returning":returning,"trips":trips,"seeds_sown":seeds_sown,"route_goal":route_goal,"route_direction":route_direction}
	if basket_errand:state["errand_stop"]=errand_stop
	return state

func restore_state(state:Dictionary)->void:
	if state.is_empty():return
	elapsed=maxf(0,float(state.get("elapsed",elapsed)));returning=bool(state.get("returning",false));trips=maxi(0,int(state.get("trips",0)))
	if basket_errand:
		errand_stop=clampf(float(state.get("errand_stop",0.0)),0.0,ERRAND_STOP_SECONDS)
		basket_load.visible=returning
	seeds_sown=maxi(0,int(state.get("seeds_sown",0)))
	route_goal=clampi(int(state.get("route_goal",route_goal)),0,maxi(0,commute.size()-1));route_direction=1 if int(state.get("route_direction",1))>=0 else -1
	var p:Variant=state.get("position")
	if p is Array and p.size()==3:
		var at:=Vector3(float(p[0]),float(p[1]),float(p[2]))
		if at.is_finite():actor.global_position=at
