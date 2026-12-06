extends Interactable
## Low fork with a solid branch; climb/descend uses the existing contact-aware controller.
const SITES=[Vector2(-674,80),Vector2(-485,55),Vector2(-180,390)]
@export_enum("peepal", "banyan") var species: String = "peepal"
var occupant: CharacterBody3D
const BRANCH_TOP:=3.22
func _ready() -> void:
 interaction_text="Climb to the low branch"; interaction_max_distance=2.8; marker_height=1.1
 add_to_group("climbable_trees")
 var bark:=ShaderMaterial.new(); bark.shader=preload("res://world/suryagarh/vegetation/fig_bark.gdshader")
 bark.set_shader_parameter("bark_texture",preload("res://environment/vegetation/mango_tree/mango_tree_01_mango_bark_color.png"))
 bark.set_shader_parameter("bark_tint",Color(.57,.60,.54) if species=="peepal" else Color(.53,.55,.50))
 limb("Trunk",Vector3(0,0,0),Vector3(0.08,5.7,0),0.46,0.19,bark,true)
 limb("LowBranch",Vector3(0,2.90,0),Vector3(2.4,2.90,0),0.32,0.32,bark,true)
 limb("BranchContinuation",Vector3(2.3,2.90,0),Vector3(4.3,4.5,-.4),.32,.035,bark,false)
 # Root flares grow into soil, leaving the established front climb approach clear.
 for angle in [-PI*.5,-PI*.25,0.0,PI,PI*.75]:
  var axis:=Vector3(cos(angle),0,sin(angle))
  var start: Vector3=axis*.25+Vector3.UP*(.65 if species=="banyan" else .48)
  var foot: Vector3=axis*(1.2 if species=="banyan" else .9)
  limb("ButtressRoot",foot,start,.10,.22 if species=="banyan" else .17,bark,false)
  var root_mesh:=get_child(get_child_count()-1)
  root_mesh.set_meta("root_start",start); root_mesh.set_meta("root_foot",foot)
  root_mesh.set_meta("root_radius",.10); root_mesh.set_meta("root_tip",.22 if species=="banyan" else .17)
 var canopy=preload("res://world/suryagarh/vegetation/fig_canopy.gd").new()
 canopy.build(self,species,bark)
 set_meta("species",species)
 merge_bark_meshes(bark)

func limb(label: String,a: Vector3,b: Vector3,radius: float,tip: float,mat: Material,solid: bool) -> void:
 var mesh:=MeshInstance3D.new(); mesh.name=label
 var shape:=CylinderMesh.new(); shape.bottom_radius=radius; shape.top_radius=tip; shape.height=a.distance_to(b); shape.radial_segments=16
 mesh.mesh=organic_tube(shape.height,radius,tip,.012 if solid else .045); mesh.material_override=mat; mesh.position=(a+b)*.5
 mesh.quaternion=Quaternion(Vector3.UP,(b-a).normalized()); add_child(mesh)
 if solid:
  var collision:=CollisionShape3D.new(); collision.shape=shape.create_convex_shape(); collision.transform=mesh.transform; add_child(collision)
func perch_position() -> Vector3: return to_global(Vector3(1.3,BRANCH_TOP+0.94,0.0))
func ground_position() -> Vector3:
 var p:=to_global(Vector3(0,0.94,1.4))
 var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*10,p-Vector3.UP*15)
 ray.exclude=[get_rid()]
 var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty() and str(hit.collider.name)=="GroundCollision": p.y=hit.position.y+.94
 return p
func interaction_position(actor: CharacterBody3D) -> Vector3:
 if actor.global_position.y>global_position.y+2.4 and actor.global_position.distance_to(perch_position())<1.9:
  occupant=actor
  return perch_position()
 return global_position
func interaction_anchor() -> Vector3:
 if is_instance_valid(occupant) and occupant.global_position.y>global_position.y+2.4:
  interaction_text="Climb down"; return perch_position()-Vector3.UP*.30
 interaction_text="Climb to the low branch"
 return global_position+Vector3(0,1.1,.48)
func interact(actor: CharacterBody3D) -> void:
 var component:=actor.get_node("ClimbComponent")
 var down: bool=actor.global_position.distance_to(perch_position())<1.9 and actor.global_position.y>global_position.y+2.4
 if component.start_tree(self,down): occupant=actor

# Directional foliage screening; elevation alone never grants invisibility.
func foliage_screen(observer: Vector3,target: Vector3) -> float:
 var a:=to_local(observer); var b:=to_local(target)
 var ray: Vector3=b-a; var length: float=ray.length()
 if length<.01: return 0.0
 var direction: Vector3=ray/length; var depth:=0.0
 for sphere in get_meta("crown_clusters",[]):
  var center:=Vector3(sphere.x,sphere.y,sphere.z)
  var along: float=(center-a).dot(direction)
  var perpendicular: float=(center-a-direction*along).length_squared()
  if perpendicular>=sphere.w*sphere.w: continue
  var chord: float=sqrt(sphere.w*sphere.w-perpendicular)
  depth+=maxf(0,minf(length,along+chord)-maxf(0,along-chord))
 return 1.0-exp(-depth*.45)

func trunk_contact(height: float,side: String,foot: bool) -> Vector3:
 var y: float=clampf(height-global_position.y,.12,3.9)
 var radius: float=lerpf(.46,.19,y/5.7)
 var x: float=(.18 if foot else .29)*(-1.0 if side=="l" else 1.0)
 var wrap: float=.75 if foot else .62
 x=clampf(x,-radius*wrap,radius*wrap)
 var z: float=sqrt(maxf(.0,radius*radius-x*x))
 var t: float=y/5.7
 for i in 2:
  var angle: float=atan2(z,x)
  var r: float=radius*(1+.035*sin(t*PI*4+angle*3))
  z=sqrt(maxf(0,r*r-x*x))
 var center:=Vector3(.08*t+sin(t*PI)*5.7*.012,0,sin(t*TAU)*5.7*.012*.25)
 # Soles press against the trunk; palms wrap its sides. No discrete footholds.
 return to_global(center+Vector3(x,y,z+(.045 if foot else .025)))

func organic_tube(length: float,radius: float,tip: float,bend: float) -> ArrayMesh:
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings:=10; var sides:=16
 for row in rings:
  for side in sides:
   for pair in [Vector2i(row,side),Vector2i(row+1,side+1),Vector2i(row+1,side),Vector2i(row,side),Vector2i(row,side+1),Vector2i(row+1,side+1)]:
    var t: float=float(pair.x)/rings; var angle: float=float(pair.y)*TAU/sides
    var center:=Vector3(sin(t*PI)*length*bend,(t-.5)*length,sin(t*TAU)*length*bend*.25)
    var r: float=lerpf(radius,tip,t)*(1+.035*sin(t*PI*4+angle*3))
    var normal:=Vector3(cos(angle),-bend*PI*cos(t*PI)*cos(angle),sin(angle)).normalized()
    st.set_normal(normal); st.set_uv(Vector2(float(pair.y)/sides,t*length))
    st.add_vertex(center+Vector3(cos(angle)*r,0,sin(angle)*r))
 # Close both ends; exposed open tubes are not acceptable tree geometry.
 for top in [false,true]:
  var t: float=1.0 if top else 0.0
  var center:=Vector3(0,(t-.5)*length,0)
  var r: float=tip if top else radius
  for side in sides:
   var a: float=side*TAU/sides; var b: float=(side+1)*TAU/sides
   var vertices: Array=[center,center+Vector3(cos(a)*r,0,sin(a)*r),center+Vector3(cos(b)*r,0,sin(b)*r)] if top else [center,center+Vector3(cos(b)*r,0,sin(b)*r),center+Vector3(cos(a)*r,0,sin(a)*r)]
   for point in vertices:
    st.set_normal(Vector3.UP if top else Vector3.DOWN); st.set_uv(Vector2(point.x,point.z)); st.add_vertex(point)
 return st.commit()
func settle_root(mesh: MeshInstance3D,a: Vector3,b: Vector3) -> void:
 mesh.mesh=organic_tube(a.distance_to(b),float(mesh.get_meta("root_radius",.12)),float(mesh.get_meta("root_tip",.055)),.035)
 mesh.position=(a+b)*.5; mesh.quaternion=Quaternion(Vector3.UP,(a-b).normalized())
 var collision:=CollisionShape3D.new(); collision.name="LivingRootCollision"
 collision.shape=mesh.mesh.create_convex_shape(); collision.transform=mesh.transform; add_child(collision)
func merge_bark_meshes(bark: Material) -> void:
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var merged: Array[MeshInstance3D]=[]
 for node in get_children():
  if node is MeshInstance3D and not node.has_meta("root_foot"):
   st.append_from(node.mesh,0,node.transform); merged.append(node)
 st.set_material(bark)
 var result:=MeshInstance3D.new(); result.name="ConnectedOrganicBark"; result.mesh=st.commit(); add_child(result)
 for node in merged: remove_child(node); node.queue_free()
