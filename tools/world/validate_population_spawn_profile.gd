extends SceneTree
## Real populated-world materialization, Medium/native1280x720; stdout only.
const Startup=preload("res://systems/world_startup.gd")
func _initialize()->void:run.call_deferred()
func percentile(values:Array[float],fraction:float)->float:
 var sorted:=values.duplicate();sorted.sort()
 return sorted[clampi(int((sorted.size()-1)*fraction),0,sorted.size()-1)]
func combined_density(world:Node)->Dictionary:
 var social:Node=world.get_node_or_null("PopulationSocial")
 if social==null:return {"actors":0,"maximum_neighbours":0,"crowded_actors":0}
 var positions:Array[Vector3]=[];var cells:Dictionary={}
 for journey:Node in social.members:
  if not is_instance_valid(journey) or not is_instance_valid(journey.actor):continue
  var position:Vector3=journey.actor.global_position
  var key:=Vector2i(floori(position.x/6),floori(position.z/6))
  if not cells.has(key):cells[key]=[]
  cells[key].append(positions.size());positions.append(position)
 var maximum:=0;var crowded:=0
 for i in positions.size():
  var position:Vector3=positions[i];var key:=Vector2i(floori(position.x/6),floori(position.z/6));var neighbours:=0
  for x in range(-1,2):
   for z in range(-1,2):
    for j:int in cells.get(key+Vector2i(x,z),[]):
     if i==j or absf(position.y-positions[j].y)>2:continue
     if Vector2(position.x,position.z).distance_squared_to(Vector2(positions[j].x,positions[j].z))<=36:neighbours+=1
  maximum=maxi(maximum,neighbours);crowded+=int(neighbours>=5)
 return {"actors":positions.size(),"maximum_neighbours":maximum,"crowded_actors":crowded,"radius_m":6,"vertical_limit_m":2}
func run()->void:
 if DisplayServer.get_name()=="headless":push_error("Native renderer required");quit(2);return
 seed(18561859)
 var saves:Node=root.get_node("SaveManager")
 saves.options.graphics_quality=1;saves.options.fullscreen=false;saves.options.vsync=false;saves.apply_options()
 var loading:RefCounted=Startup.start(self)
 paused=true;saves.start_new_game();await scene_changed
 var world:Node3D=current_scene
 var deadline:=Time.get_ticks_msec()+300000
 while not loading.tasks.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
 if not loading.tasks.is_empty():push_error("Population profile startup timed out");saves.quit_game(1);return
 while saves.pending_slot>=0:await process_frame
 world.show();Startup.close(loading)
 var city:Node=world.get_node("CityRoutePopulation")
 var expansion:Node=world.get_node("PopulationExpansion")
 city.trace_population=true;expansion.trace_population=true
 var player:Node3D=world.get_node("Player");player.set_physics_process(false)
 var point:=Vector2(-350,270)
 player.global_position=Vector3(point.x,world.layout.height(point.x,point.y)+.1,point.y)
 var opening:Node=world.get_node_or_null("OpeningSequence")
 if opening!=null:opening.morning();opening._release()
 player.set_physics_process(false)
 var clock:Node=world.get_node("GameTimeSystem")
 clock.current_hour=10;clock.total_game_minutes=600;clock.clock_paused=true;clock._update_readable_time(true)
 var camera:=Camera3D.new();world.add_child(camera)
 camera.global_position=player.global_position+Vector3(8,3,10);camera.look_at(player.global_position+Vector3.UP);camera.make_current()
 DisplayServer.window_set_size(Vector2i(1280,720));root.size=Vector2i(1280,720);root.scaling_3d_scale=1.0
 paused=false
 var frames:Array[float]=[];var spawn_times:Array[float]=[];var peak_calls:=0;var paired_calls:=0
 var city_calls:=0;var expansion_calls:=0;var trace_frames:=0
 var drawn_start:=Engine.get_frames_drawn()
 var initial_city:int=city.pedestrians.size()+city.patrols.size()+city.carts.size()
 var initial_expansion:int=expansion.materialized_count
 for index in 180:
  var started:=Time.get_ticks_usec();var frame:=Engine.get_process_frames()
  await process_frame
  frames.append((Time.get_ticks_usec()-started)/1000.)
  var city_current:bool=city.population_sample_frame==frame
  var expansion_current:bool=expansion.population_sample_frame==frame
  if city_current or expansion_current:trace_frames+=1
  var city_us:int=city.population_spawn_us if city_current else 0
  var expansion_us:int=expansion.population_spawn_us if expansion_current else 0
  var calls:int=int(city_us>0)+int(expansion_us>0)
  city_calls+=int(city_us>0);expansion_calls+=int(expansion_us>0)
  peak_calls=maxi(peak_calls,calls);paired_calls+=int(calls>1)
  spawn_times.append((city_us+expansion_us)/1000.)
  if index%60==59:print("POPULATION SPAWN progress frames=",index+1," city_calls=",city_calls," expansion_calls=",expansion_calls)
 var draws:int=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var submitted:=Engine.get_frames_drawn()-drawn_start
 var city_count:int=city.export_route_state().size()
 var expected_city:=0
 for count in city.ROUTE_COUNTS.values():expected_city+=int(count)*city.POPULATION_MULTIPLIER
 var identities_preserved:bool=city_count==expected_city and expansion.export_route_state().size()>=expansion.discovered_count
 var native_valid:bool=root.size==Vector2i(1280,720) and is_equal_approx(root.scaling_3d_scale,1.) and submitted>=170 and draws>0 and trace_frames>150
 var admission_valid:bool=not city.stagger_population or peak_calls<=1
 var passed:bool=native_valid and identities_preserved and admission_valid and city_calls>0 and expansion_calls>0
 var report:Dictionary={"passed":passed,"mode":"fair_shared" if city.stagger_population else "uncapped_reference","renderer":RenderingServer.get_current_rendering_method(),"viewport":root.size,"scale3d":root.scaling_3d_scale,"frames":frames.size(),"submitted_frames":submitted,"draws":draws,"trace_frames":trace_frames,"median_ms":percentile(frames,.5),"p95_ms":percentile(frames,.95),"p99_ms":percentile(frames,.99),"maximum_ms":frames.max(),"spawn_p95_ms":percentile(spawn_times,.95),"spawn_maximum_ms":spawn_times.max(),"peak_spawn_calls_per_frame":peak_calls,"paired_spawn_frames":paired_calls,"city_spawn_calls":city_calls,"expansion_spawn_calls":expansion_calls,"initial_loaded":[initial_city,initial_expansion],"final_loaded":[city.pedestrians.size()+city.patrols.size()+city.carts.size(),expansion.materialized_count],"city_identities":city_count,"counterpart_identities":expansion.export_route_state().size(),"scope":"village fixed camera, normal logical/physical population; spawn window, not sustained whole-game FPS"}
 report["combined_density"]=combined_density(world)
 print("POPULATION SPAWN PROFILE ",JSON.stringify(report))
 if not passed:push_error("Population spawn profile validity/admission failed")
 saves.quit_game(0 if passed else 1)
