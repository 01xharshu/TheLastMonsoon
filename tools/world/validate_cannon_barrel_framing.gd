extends SceneTree
const View=preload("res://world/suryagarh/cannon/cannon_view.gd")
var failures:Array[String]=[]
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var world:=Node3D.new();root.add_child(world);current_scene=world
	var gun:Node3D=load("res://world/suryagarh/cannon/rampart_cannon.gd").new();world.add_child(gun)
	var camera:=Camera3D.new();world.add_child(camera);camera.current=true
	var environment:=WorldEnvironment.new();var settings:=Environment.new();settings.background_mode=Environment.BG_COLOR;settings.background_color=Color(.22,.28,.32);settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;settings.ambient_light_color=Color(.7,.7,.7);environment.environment=settings;world.add_child(environment)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-20,0);world.add_child(sun)
	var folder:=OS.get_environment("TLM_BARREL_CAPTURE")
	if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
	var checks:=0
	for size in [Vector2i(1440,900),Vector2i(1280,720),Vector2i(1024,768)]:
		root.size=size;root.content_scale_size=size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		for i in 2:await process_frame
		for pitch in [-8,0,5,15,25]:
			gun.set_aim(0,pitch)
			for kick in [0.0,1.0]:
				camera.fov=View.DEFAULT_FOV
				camera.global_position=gun.to_global(View.MOUNT)+gun.global_basis.z*kick*.07
				camera.look_at(camera.global_position-gun.barrel.global_basis.z*10+Vector3.UP*sin(kick*PI*.5)*.025*10)
				var visible:=0;var sampled:=0
				for mesh in gun.model.find_children("GUNCARR_Wheel_*","MeshInstance3D",true,false):
					for surface in mesh.mesh.get_surface_count():
						var vertices:PackedVector3Array=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
						for vertex in vertices:
							sampled+=1
							if camera.is_position_in_frustum(mesh.to_global(vertex)):visible+=1
				checks+=1
				if visible>0:failures.append("%s pitch%d kick%.0f: %d/%d wheel vertices in frame"%[size,pitch,kick,visible,sampled])
				if not folder.is_empty() and size==Vector2i(1440,900) and kick==0 and pitch in [-8,5,25]:
					for i in 2:await process_frame
					RenderingServer.force_draw();root.get_texture().get_image().save_png(folder.path_join("pitch_%d.png"%pitch))
	world.queue_free();await process_frame
	print("BARREL FRAMING RESULT ",JSON.stringify({"checks":checks,"failures":failures,"pass":failures.is_empty(),"scope":"actual wheel vertex frustum checks at three aspects/five pitches/two recoil states; native pixels require inspection"}))
	quit(0 if failures.is_empty() else 1)
