extends SceneTree
const Policy=preload("res://world/suryagarh/vegetation/placement_policy.gd")
const Plants=preload("res://environment/forest/vegetation/placeholder_plants.gd")
var policy:=Policy.new()
var world: Node3D
var occupied: Dictionary={}
var extra:=Node3D.new()
var grass_before:=0
var grass_after:=0
var added:=0
var habitats: Dictionary={}
func _initialize() -> void: run.call_deferred()
func reserve(p: Vector2) -> void:
 var cell:=Vector2i(floori(p.x/14),floori(p.y/14))
 if not occupied.has(cell): occupied[cell]=[]
 occupied[cell].append(p)
func clear_of_trees(p: Vector2) -> bool:
 var cell:=Vector2i(floori(p.x/14),floori(p.y/14))
 for x in range(-1,2):
  for z in range(-1,2):
   for other: Vector2 in occupied.get(cell+Vector2i(x,z),[]):
    if p.distance_to(other)<14: return false
 return true
func ground(p: Vector2) -> float:
 var query:=PhysicsRayQueryParameters3D.create(Vector3(p.x,180,p.y),Vector3(p.x,-10,p.y))
 var hit:=world.get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty() or str(hit.collider.name)!="GroundCollision": return INF
 return hit.position.y
func attach(node: Node,parent: Node) -> void:
 parent.add_child(node); node.owner=world
func set_batch(node: MultiMeshInstance3D,poses: Array,mesh: Mesh) -> void:
 var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=mesh; mm.instance_count=poses.size()
 for i in poses.size(): mm.set_instance_transform(i,poses[i])
 assert(mm.buffer.size()==poses.size()*12)
 node.multimesh=mm
func run() -> void:
 var arguments := OS.get_cmdline_user_args()
 var output := arguments[0].simplify_path() if arguments.size()==1 else ""
 var project_path := ProjectSettings.globalize_path("res://").trim_suffix("/")
 if not output.begins_with("/") or not output.ends_with(".scn") or output.begins_with(project_path+"/") or FileAccess.file_exists(output):
  push_error("Pass a new absolute .scn path outside the project after --")
  extra.free()
  quit(1)
  return
 if DisplayServer.get_name()=="headless": push_error("Native renderer required for vegetation buffers"); extra.free(); quit(1); return
 if policy.layout==null:
  push_error("Vegetation placement layout did not initialize")
  extra.free()
  quit(1)
  return
 world=load("res://world/suryagarh/generated/landscape.scn").instantiate(); root.add_child(world)
 var old:=world.get_node_or_null("ManagedVegetation")
 if old: old.free()
 for i in 3: await physics_frame
 var blade_mesh:=Plants.make_cluster(9,0.43,0.025,0.16,Color(0.27,0.36,0.13),0.035)
 var grass_nodes:=world.find_children("Grass_*","MultiMeshInstance3D",true,false)
 for node in grass_nodes:
  var keep: Array=[]
  grass_before+=node.multimesh.instance_count
  for i in node.multimesh.instance_count:
   var pose: Transform3D=node.multimesh.get_instance_transform(i)
   var p3: Vector3=node.to_global(pose.origin)
   if policy.grass_allowed(Vector2(p3.x,p3.z)): keep.append(pose)
  grass_after+=keep.size()
  set_batch(node,keep,blade_mesh)
 for node in world.find_children("BroadleafTrees","MultiMeshInstance3D",true,false):
  for i in node.multimesh.instance_count:
   var p3: Vector3=node.to_global(node.multimesh.get_instance_transform(i).origin)
   reserve(Vector2(p3.x,p3.z))
 if grass_before==0:
  push_error("Landscape has no baked Grass_* instances. Candidate was not saved.")
  extra.free()
  world.queue_free()
  await process_frame
  quit(1)
  return
 extra.name="ManagedVegetation"; attach(extra,world)
 var source: Node3D=load("res://assets/nature/models/island_tree_02.glb").instantiate()
 var tree_mesh: Mesh=source.find_children("*","MeshInstance3D",true,false)[0].mesh
 for p: Vector2 in Policy.CLIMB_TREE_SITES: reserve(p)
 var mango: Node3D=load("res://environment/vegetation/mango_tree/mango_tree_01.glb").instantiate()
 var mango_parts: Array=[]
 for part in mango.find_children("*","MeshInstance3D",true,false):
  mango_parts.append(part.mesh)
 var rng:=RandomNumberGenerator.new(); rng.seed=186006
 var groups: Dictionary={}
 for iz in range(-50,51):
  for ix in range(-50,51):
   var p:=Vector2(ix*16+rng.randf_range(-5,5),iz*16+rng.randf_range(-5,5))
   var habitat: String=policy.tree_habitat(p)
   if habitat.is_empty() or not clear_of_trees(p): continue
   var chance:=0.85 if habitat=="field margin" else (0.8 if habitat=="river grove" else 0.55)
   if rng.randf()>chance: continue
   var y:=ground(p)
   if is_inf(y): continue
   var broad_crown:=added%9==0
   var size:=rng.randf_range(.78,1.04) if broad_crown else rng.randf_range(1.7,3.1)
   var cell:=Vector3i(floori(p.x/144),floori(p.y/144),1 if broad_crown else 0)
   if not groups.has(cell): groups[cell]=[]
   groups[cell].append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(size,size,size)),Vector3(p.x-cell.x*144,y-0.12,p.y-cell.y*144)))
   var body:=StaticBody3D.new(); body.name="ManagedTreeTrunk"; body.position=Vector3(p.x,y+(2.0 if broad_crown else size*.8),p.y); body.set_meta("habitat",habitat)
   var collision:=CollisionShape3D.new(); var cylinder:=CylinderShape3D.new(); cylinder.radius=.48*size if broad_crown else size*.11; cylinder.height=4.0 if broad_crown else size*1.8; collision.shape=cylinder; body.add_child(collision)
   attach(body,extra); collision.owner=world
   reserve(p); added+=1; habitats[habitat]=int(habitats.get(habitat,0))+1
  if iz%10==0: print("VEGETATION ROW ",iz," trees ",added); await process_frame
 for cell in groups:
  var parts: Array=mango_parts if cell.z==1 else [tree_mesh]
  for part in parts.size():
   var node:=MultiMeshInstance3D.new(); node.name="ManagedTrees_%d_%d_%d_%d"%[cell.x,cell.y,cell.z,part]; node.position=Vector3(cell.x*144,0,cell.y*144)
   set_batch(node,groups[cell],parts[part]); node.visibility_range_end=1100; node.visibility_range_end_margin=50
   node.set_meta("tree_species","broad crown" if cell.z==1 else "irregular broadleaf")
   attach(node,extra)
 if added==0:
  push_error("No new trees found. Candidate was not saved.")
  source.free()
  mango.free()
  world.queue_free()
  await process_frame
  quit(1)
  return
 var packed:=PackedScene.new(); assert(packed.pack(world)==OK)
 var save_error := ResourceSaver.save(packed,output)
 if save_error!=OK: push_error("Vegetation scene save failed: "+error_string(save_error))
 source.free(); mango.free()
 if save_error==OK: print("MANAGED VEGETATION BAKE PASS ",added," new trees; grass ",grass_before," -> ",grass_after," habitats ",habitats)
 world.queue_free(); await process_frame; quit(0 if save_error==OK else 1)
