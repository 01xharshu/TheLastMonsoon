extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var populated := OS.get_cmdline_user_args().has("--world")
 var stage: Node3D
 var station: Node3D
 var actor: CharacterBody3D
 if populated:
  stage = load(root.get_node("SaveManager").WORLD).instantiate()
  root.add_child(stage)
  current_scene = stage
  for frame in 600:
   if stage.get_node_or_null("AbandonedCarts") != null: break
   await process_frame
  await process_frame
  await verify_facade_route(stage)
  return
 else:
  stage=Node3D.new()
  root.add_child(stage)
  current_scene=stage
  var clock=load("res://world/suryagarh/systems/game_time_system.gd").new()
  clock.name="GameTimeSystem"
  stage.add_child(clock)
  var floor=StaticBody3D.new()
  var collider=CollisionShape3D.new()
  var box=BoxShape3D.new()
  box.size=Vector3(30,.2,30)
  collider.shape=box
  floor.position.y=-.1
  floor.add_child(collider)
  stage.add_child(floor)
  station=load("res://world/suryagarh/timber_swing_station.gd").new()
  stage.add_child(station)
  actor=load("res://player/player.tscn").instantiate()
  stage.add_child(actor)
 var output := OS.get_environment("TLM_STORY_TEST_DIR")
 var camera: Camera3D
 if DisplayServer.get_name() != "headless" and DirAccess.dir_exists_absolute(output):
  camera = Camera3D.new()
  stage.add_child(camera)
  camera.position = station.to_global(Vector3(4, 2.4, -2.5))
  camera.look_at_from_position(camera.position, station.to_global(Vector3(0,1.65,0)))
  camera.make_current()
  var sun := DirectionalLight3D.new()
  sun.rotation_degrees = Vector3(-50, -35, 0)
  stage.add_child(sun)
 actor.global_position = station.to_global(Vector3(0,.94,-.75))
 actor.velocity = Vector3.ZERO
 print("SWING STATION mode=fixture at=", station.global_position)
 for i in 50:await physics_frame
 if camera != null:
  camera.look_at_from_position(station.to_global(Vector3(7, 3.3, -5)), station.to_global(Vector3(0, 1.3, 3.2)))
  await capture(camera, output, "approach")
  camera.look_at_from_position(station.to_global(Vector3(3.3, 2.6, -1.2)), station.to_global(Vector3(0, 1.9, 0)))
 actor.visual_root.global_rotation.y=0
 var climb=actor.get_node("ClimbComponent")
 var top_y: float = actor.global_position.y
 await press_jump()
 for i in 40:
  await physics_frame
  top_y = maxf(top_y, actor.global_position.y)
  if is_instance_valid(climb.swing.bar):break
 if not is_instance_valid(climb.swing.bar):
  print("SWING FAIL no grab ",actor.position," ",actor.velocity," jump_apex=",top_y)
  root.get_node("SaveManager").quit_game(1)
  return
 var start:Vector3=actor.position
 var palm_gap := 0.0
 for i in 18:
  await process_frame
  if i >= 8:
   var visual = actor.get_node("VisualRoot/CharacterVisual")
   var span: Vector3 = visual.visual_bar_right(climb.swing.bar)
   for side in ["l", "r"]:
    var hand: Transform3D = visual.skeleton.get_bone_global_pose(visual.skeleton.find_bone("hand_" + side))
    var palm: Vector3 = visual.skeleton.to_global(hand * visual.equipment.palm_offsets[side])
    var target: Vector3 = climb.swing.bar.global_position + span * (.25 if side == "r" else -.25)
    palm_gap = maxf(palm_gap, palm.distance_to(target))
 if camera != null:
  await capture(camera, output, "bar-swing")
 var moved:bool=actor.position.distance_to(start)>.25
 await press_jump()
 var released:bool=not is_instance_valid(climb.swing.bar) and not actor.get_meta("climbing",false) and climb.catch_seconds>0
 var first = climb.swing.last_bar
 for i in 40:
  await physics_frame
  if is_instance_valid(climb.swing.bar):break
 var chained:bool=is_instance_valid(climb.swing.bar) and climb.swing.bar != first
 for i in 25:await physics_frame
 await press_jump()
 for i in 60:
  await physics_frame
  if climb.active and not is_instance_valid(climb.swing.bar):break
 var ledge:bool=climb.active and not is_instance_valid(climb.swing.bar) and climb.window.active
 for i in 150:
  await physics_frame
  if not climb.active and actor.is_on_floor():break
 var landed: bool = actor.is_on_floor() and station.to_local(actor.global_position).y > 3.0
 if landed and camera != null:
  camera.look_at_from_position(station.to_global(Vector3(5, 3.6, 2.5)), station.to_global(Vector3(0, 2.0, 5.8)))
  await capture(camera, output, "platform")
 var service_exit := false
 if landed:
  actor.get_node("CameraPivot").global_rotation.y = PI
  Input.action_press("move_forward")
  for tick in 120:
   await physics_frame
   var local := station.to_local(actor.global_position)
   if local.z > 11.45:
    service_exit = actor.is_on_floor() and local.y < 1.2
    break
  Input.action_release("move_forward")
 print("SWING RESULT moved=",moved," released=",released," second_bar=",chained," ledge=",ledge," landed=",landed," service_exit=",service_exit," palm_gap=",palm_gap)
 root.get_node("SaveManager").quit_game(0 if moved and released and chained and ledge and landed and service_exit and palm_gap < .12 else 1)


func press_jump() -> void:
 await process_frame
 var event := InputEventAction.new()
 event.action = "jump"
 event.pressed = true
 event.strength = 1.0
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 for tick in 3: await physics_frame
 var release := InputEventAction.new()
 release.action = "jump"
 Input.parse_input_event(release)
 Input.flush_buffered_events()

func capture(camera: Camera3D, output: String, label: String) -> void:
 camera.make_current()
 await RenderingServer.frame_post_draw
 var result := root.get_texture().get_image().save_png(output.path_join(label + ".png"))
 if result != OK:
  push_error("Unable to capture swing frame " + label)


func verify_facade_route(stage: Node3D) -> void:
 var anchors := get_nodes_in_group("traversal_swing_bars")
 var actor: CharacterBody3D = stage.get_node("Player")
 if stage.get_node_or_null("BhairavpurTimberSwingStation") != null or anchors.size() != 1:
  push_error("FLAG SWING FAIL expected one facade pole and no practice station")
  root.get_node("SaveManager").quit_game(1)
  return
 var bar := anchors[0] as Node3D
 var portal := bar.get_meta("swing_window") as Node3D
 var source := bar.get_parent().get_node("UpperFlagDeparture") as Node3D
 var outward := source.global_basis.x.normalized()
 actor.global_position = source.global_position - outward * .93 - Vector3.UP * .36
 actor.velocity = Vector3.ZERO
 for tick in 50: await physics_frame
 actor.visual_root.global_rotation.y = atan2(outward.x, outward.z)
 var climb = actor.get_node("ClimbComponent")
 await press_jump()
 for tick in 110:
  await physics_frame
  if climb.window.hanging: break
 var departed: bool = climb.window.hanging and climb.window.upper_portal == source
 print("UPPER FLAG departure=", departed, " position=", actor.global_position)
 if departed: await press_jump()
 for tick in 50:
  await physics_frame
  if climb.swing.bar == bar: break
 var grabbed: bool = climb.swing.bar == bar
 print("UPPER FLAG grip=", grabbed, " position=", actor.global_position)
 if grabbed:
  for tick in 15: await physics_frame
  await press_jump()
 for tick in 95:
  await physics_frame
  if climb.window.hanging: break
 var below: bool = climb.window.hanging and climb.window.upper_portal == portal and actor.global_position.y < portal.global_position.y
 await press_forward()
 var closed_hold: bool = below and climb.window.hanging and not portal.opened
 var visual: Node = actor.get_node("VisualRoot/CharacterVisual")
 var head: int = visual.skeleton.find_bone("head")
 var head_height: float = visual.skeleton.to_global(visual.skeleton.get_bone_global_pose(head).origin).y
 var head_below := head_height + .12 < portal.global_position.y
 var output := OS.get_environment("TLM_STORY_TEST_DIR")
 var camera: Camera3D
 if below and DisplayServer.get_name() != "headless" and DirAccess.dir_exists_absolute(output):
  camera = Camera3D.new()
  stage.add_child(camera)
  camera.look_at_from_position(portal.global_position + Vector3(6, 1.5, -3.6),
    portal.global_position + Vector3(0, .15, 1.15))
  await capture(camera, output, "upper-closed-hang")
 for tick in 30: await physics_frame
 var early_closed: bool = not portal.opened
 var inquiry := stage.get_node("DevInquiry")
 var watcher := Node3D.new()
 stage.add_child(watcher)
 watcher.add_to_group("combat_actors")
 watcher.global_position = portal.global_position - outward * 2.0 - Vector3.UP * 1.3
 inquiry.restore_state({"stage":"released"})
 for tick in 30: await physics_frame
 var occupied_closed: bool = not portal.opened
 watcher.queue_free()
 for tick in 40:
  await physics_frame
  if portal.opened: break
 for tick in 5: await physics_frame
 var open_hold: bool = climb.window.hanging and portal.opened
 print("UPPER FLAG shutter early_closed=",early_closed," occupied_closed=",occupied_closed," clear_open=",portal.opened)
 if open_hold and camera != null: await capture(camera, output, "upper-open-hang")
 if open_hold: await press_forward()
 for tick in 240:
  await physics_frame
  if not climb.active: break
 for tick in 12: await physics_frame
 var landed: bool = actor.is_on_floor() and not climb.active and (actor.global_position - portal.global_position).dot(outward) < -.4 and actor.global_position.y > portal.global_position.y - .75
 print("UPPER FLAG pole=",bar.global_position," departed=",departed," grabbed=",grabbed," below=",below," closed_hold=",closed_hold," head_below=",head_below," open_hold=",open_hold," landed=",landed," actor=",actor.global_position)
 root.get_node("SaveManager").quit_game(0 if departed and grabbed and below and closed_hold and head_below and early_closed and occupied_closed and open_hold and landed else 1)

func press_forward() -> void:
 await process_frame
 var event := InputEventAction.new()
 event.action = "move_forward"
 event.pressed = true
 event.strength = 1.0
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 for tick in 3: await physics_frame
 event = InputEventAction.new()
 event.action = "move_forward"
 Input.parse_input_event(event)
 Input.flush_buffered_events()
