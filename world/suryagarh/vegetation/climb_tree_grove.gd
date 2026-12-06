extends Node3D
const ClimbTree=preload("res://world/suryagarh/vegetation/climbable_tree.gd")
const Policy=preload("res://world/suryagarh/vegetation/placement_policy.gd")
const Layout=preload("res://world/suryagarh/landscape_layout.gd")
func _ready() -> void:
 var layout:=Layout.new()
 for i in Policy.CLIMB_TREE_SITES.size():
  var p: Vector2=Policy.CLIMB_TREE_SITES[i]
  var tree:=ClimbTree.new(); tree.species="banyan" if i!=1 else "peepal"; tree.name="ClimbableForkTree%d"%i; tree.position=Vector3(p.x,layout.height(p.x,p.y),p.y); add_child(tree)
 await get_tree().physics_frame
 for tree in get_children():
  var ray:=PhysicsRayQueryParameters3D.create(tree.global_position+Vector3.UP*10,tree.global_position-Vector3.UP*15)
  ray.exclude=[tree.get_rid()]
  var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
  if not hit.is_empty() and str(hit.collider.name)=="GroundCollision": tree.global_position.y=hit.position.y

  for mesh in tree.get_children():
   if not mesh.has_meta("root_foot"): continue
   var foot: Vector3=tree.to_global(mesh.get_meta("root_foot"))
   var query:=PhysicsRayQueryParameters3D.create(foot+Vector3.UP*10,foot-Vector3.UP*15)
   query.exclude=[tree.get_rid()]
   var ground:=get_world_3d().direct_space_state.intersect_ray(query)
   if ground.is_empty() or str(ground.collider.name)!="GroundCollision": continue
   foot.y=ground.position.y-.03
   var a: Vector3=mesh.get_meta("root_start"); var b: Vector3=tree.to_local(foot)
   tree.settle_root(mesh,a,b)
