extends Node3D
## Fictional refuge rehearsal, independent of the main-world story/save state.
const FLOOR_Y := 8.0
@export var render_only := false
var mentor: Node3D
var player: CharacterBody3D
var target: StaticBody3D
var director: Node
var stone: Material
var vine: StandardMaterial3D
func material(color: Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=.95;return m
func block(label: String, position_value: Vector3, size: Vector3, color: Material, solid := true) -> Node3D:
	var obj: Node3D=StaticBody3D.new() if solid else Node3D.new()
	obj.name=label;add_child(obj);obj.position=position_value
	var mesh:=MeshInstance3D.new();var cube:=BoxMesh.new();cube.size=size;mesh.mesh=cube;mesh.material_override=color;obj.add_child(mesh)
	if solid:
		var collider:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;collider.shape=shape;obj.add_child(collider)
	return obj
func _ready() -> void:
	var masonry:=ShaderMaterial.new();masonry.shader=load("res://world/ruined_fort/fort_masonry.gdshader");masonry.set_shader_parameter("stone_color",Color("a89272"));stone=masonry
	vine=material(Color("33432a"))
	var earth:=material(Color("71634e"))
	var hill:=StaticBody3D.new();hill.name="MountainFoundation";add_child(hill)
	var hill_mesh:=MeshInstance3D.new();var sphere:=SphereMesh.new();sphere.radius=22;sphere.height=16;sphere.radial_segments=48;sphere.rings=24;hill_mesh.mesh=sphere;hill_mesh.material_override=earth;hill.add_child(hill_mesh);hill_mesh.scale.z=1.2
	hill_mesh.create_trimesh_collision()
	block("Courtyard",Vector3(0,FLOOR_Y-.25,0),Vector3(22,.5,28),stone)
	# A shaded surviving cell, an open courtyard and interrupted parapets.
	block("CellRear",Vector3(-7,FLOOR_Y+1.65,-5),Vector3(7,3.3,.65),stone)
	block("CellWest",Vector3(-10.5,FLOOR_Y+1.65,-1.5),Vector3(.65,3.3,7),stone)
	block("CellRoof",Vector3(-7,FLOOR_Y+3.45,-1.5),Vector3(7.5,.5,7.6),stone)
	block("CellPillarA",Vector3(-10,FLOOR_Y+1.55,2),Vector3(.7,3.1,.7),stone)
	block("CellPillarB",Vector3(-4,FLOOR_Y+1.55,2),Vector3(.7,3.1,.7),stone)
	block("Chhajja",Vector3(-7,FLOOR_Y+3.15,2.45),Vector3(7.4,.22,1.15),stone)
	for x in [-9.0,-6.0,6.0,9.0]:
		block("BrokenParapet",Vector3(x,FLOOR_Y+.55,-12),Vector3(2.2,1.1,.65),stone)
	for side in [-1,1]:
		block("GatewayPier",Vector3(side*2.2,FLOOR_Y+1.3,10),Vector3(1.3,2.6,1.2),stone)
	for i in 11:
		var angle:=PI*float(i)/10.0
		var voussoir:=block("GatewayArch",Vector3(cos(angle)*1.6,FLOOR_Y+2.5+sin(angle)*1.4,10),Vector3(.52,.65,1.2),stone)
		voussoir.rotation.z=angle-PI/2
	var rng:=RandomNumberGenerator.new();rng.seed=1857
	for i in 22:
		var rubble:=block("CollapseRubble",Vector3(rng.randf_range(5,10),FLOOR_Y+.13,rng.randf_range(5,10)),Vector3(.45,.26,.4),stone)
		rubble.rotation.y=rng.randf_range(-PI,PI)
	for strand in 8:
		for leaf in 12:
			var x:float=-10.85+sin(float(leaf)*.7+strand)*.10
			var z:float=-4+float(strand)*.75
			var foliage:=block("CreeperLeaf",Vector3(x,FLOOR_Y+.25+float(leaf)*.26,z),Vector3(.08,.24,.24),vine,false)
			foliage.rotation.x=float(leaf)*.38
	for strand in 9:
		for leaf in 9:
			var foliage:=block("EntranceCreeper",Vector3(-10+strand*.7+sin(leaf*.8)*.12,FLOOR_Y+3.25-leaf*.19,2.6),Vector3(.16,.20,.08),vine,false)
			foliage.rotation.z=leaf*.5
	block("RockBackstop",Vector3(0,FLOOR_Y+1.5,-11),Vector3(7,3,1.2),stone)
	var cover:=block("TrainingCover",Vector3(3,FLOOR_Y+.65,3),Vector3(3.5,1.3,.65),stone)
	cover.set_meta("cover_type","low")
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-30,0);sun.light_energy=1.1;sun.shadow_enabled=true;add_child(sun)
	var environment:=WorldEnvironment.new();environment.environment=Environment.new();environment.environment.background_mode=Environment.BG_COLOR;environment.environment.background_color=Color("9aabb1");environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.environment.ambient_light_color=Color("bfc5ca");environment.environment.ambient_light_energy=.45;add_child(environment)
	mentor=load("res://characters/npcs/mangal/mangal_actor.tscn").instantiate();mentor.name="Mangal";add_child(mentor);mentor.position=Vector3(-4,FLOOR_Y,0);mentor.rotation.y=atan2(4.0,-9.0)
	if render_only:return
	var game_time:=Node.new();game_time.name="GameTimeSystem";game_time.set_script(load("res://world/suryagarh/systems/game_time_system.gd"));add_child(game_time)
	player=load("res://player/player.tscn").instantiate();player.name="Player";add_child(player);player.position=Vector3(0,FLOOR_Y+1.1,5)
	target=StaticBody3D.new();target.set_script(load("res://world/mangal_hideout/practice_target.gd"));target.name="PracticeTarget";add_child(target);target.position=Vector3(0,FLOOR_Y+1.5,-9)
	director=Node.new();director.set_script(load("res://world/mangal_hideout/training_director.gd"));add_child(director);director.setup(self)
