extends RefCounted
## Original species silhouettes. Every crown cluster terminates a connected limb.
func build(tree: Node3D,species: String,bark: Material) -> void:
 var rng:=RandomNumberGenerator.new(); rng.seed=27183 if species=="peepal" else 81429
 var leaf_mesh:=leaf(species)
 var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; mm.mesh=leaf_mesh
 var count:=24*150; mm.instance_count=count
 var clusters: Array[Vector4]=[]
 for i in 24:
  var angle: float=i*TAU/24.0
  var spread: float=rng.randf_range(3.2,5.5) if species=="banyan" else rng.randf_range(2.5,4.0)
  var end:=Vector3(cos(angle)*spread,rng.randf_range(4.0,6.9),sin(angle)*spread)
  var start:=Vector3(.04,3.4+(i%4)*.45,0)
  var elbow: Vector3=start.lerp(end,.52)+Vector3.UP*.5
  tree.limb("LivingLimb",start,elbow,.18,.095,bark,false)
  tree.limb("CrownLimb",elbow,end,.095,.012,bark,false)
  clusters.append(Vector4(end.x,end.y,end.z,1.1))
  # Leaves grow along connected terminal twigs, rather than floating in a volume.
  for twig in 15:
   var tip: Vector3=end+Vector3(rng.randf_range(-1.1,1.1),rng.randf_range(-.75,.85),rng.randf_range(-1.1,1.1))
   tree.limb("TerminalTwig",end,tip,.012,.002,bark,false)
   for node in 5:
    for side in [-1.0,1.0]:
     var j: int=twig*10+node*2+(0 if side<0 else 1)
     var at: Vector3=end.lerp(tip,.12+node*.18+(0.08 if side>0 else 0.0))
     var basis:=Basis.from_euler(Vector3(rng.randf_range(-.6,.6),atan2(tip.x-end.x,tip.z-end.z)+side*1.15,rng.randf_range(-.5,.5)))
     basis=basis.scaled(Vector3.ONE*rng.randf_range(.7,1.3))
     # Leaf base attaches to the twig; the lamina extends away from it.
     at-=basis*Vector3(0,0,.08 if species=="peepal" else .15)
     mm.set_instance_transform(i*150+j,Transform3D(basis,at))
     mm.set_instance_color(i*150+j,Color(rng.randf_range(.15,.29),rng.randf_range(.28,.44),rng.randf_range(.075,.15)))
  if species=="banyan" and i%3==0:
   var foot:=Vector3(end.x*.78,0,end.z*.78)
   # Raycast each prop-root foot after terrain enters physics; no floating columns.
   tree.limb("AerialRoot",foot,end,.12,.055,bark,false)
   var root_mesh:=tree.get_child(tree.get_child_count()-1)
   root_mesh.set_meta("root_start",end); root_mesh.set_meta("root_foot",foot)
   tree.set_meta("aerial_root_candidate",true)
 var foliage:=MultiMeshInstance3D.new(); foliage.name="SpeciesFoliage"; foliage.multimesh=mm; foliage.visibility_range_end=500
 tree.add_child(foliage); tree.set_meta("crown_clusters",clusters)
func leaf(species: String) -> ArrayMesh:
 var points: Array[Vector3]
 if species=="peepal":
  points=[Vector3(0,0,.035),Vector3(-.075,.012,.08),Vector3(-.12,.018,-.015),Vector3(-.075,.012,-.13),Vector3(0,0,-.30),Vector3(.075,.012,-.13),Vector3(.12,.018,-.015),Vector3(.075,.012,.08)]
 else:
  points=[Vector3(0,0,.12),Vector3(-.09,.01,.07),Vector3(-.13,.018,-.03),Vector3(-.09,.012,-.15),Vector3(0,0,-.21),Vector3(.09,.012,-.15),Vector3(.13,.018,-.03),Vector3(.09,.01,.07)]
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in points.size():
  for p in [Vector3(0,.018,-.025),points[i],points[(i+1)%points.size()]]:
   st.set_color(Color.WHITE); st.set_uv(Vector2(p.x/.26+.5,(p.z+.30)/.42)); st.add_vertex(p)
 # A short petiole links each leaf base to its terminal twig.
 var base: float=.035 if species=="peepal" else .12
 var end: float=.08 if species=="peepal" else .15
 for p in [Vector3(-.003,0,base),Vector3(.003,0,base),Vector3(.003,0,end),Vector3(-.003,0,base),Vector3(.003,0,end),Vector3(-.003,0,end)]:
  st.set_color(Color(.7,.68,.5)); st.set_uv(Vector2(.5,1)); st.add_vertex(p)
 st.generate_normals()
 var mat:=ShaderMaterial.new(); mat.shader=preload("res://world/suryagarh/vegetation/fig_leaf.gdshader")
 st.set_material(mat); return st.commit()
