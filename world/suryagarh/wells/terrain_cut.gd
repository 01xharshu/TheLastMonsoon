extends RefCounted
## Exact local convex opening; untouched triangles retain their saved vertices.
const Site=preload("res://world/suryagarh/wells/well_site.gd")
static func cut_tile(tile: MeshInstance3D) -> bool:
 if tile.get_meta("well_opening",false): return false
 var local_center:=Site.POSITION-Vector2(tile.position.x,tile.position.z)
 var aabb:=tile.mesh.get_aabb()
 if local_center.x+Site.INNER_RADIUS<aabb.position.x or local_center.x-Site.INNER_RADIUS>aabb.end.x or local_center.y+Site.INNER_RADIUS<aabb.position.z or local_center.y-Site.INNER_RADIUS>aabb.end.z: return false
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var source: Mesh=tile.mesh
 for surface in source.get_surface_count():
  var arrays:=source.surface_get_arrays(surface)
  var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  var uvs: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  if indices.is_empty():
   for i in vertices.size(): indices.append(i)
  for i in range(0,indices.size(),3):
   var polygon: Array=[]
   for k in 3:
    var index: int=indices[i+k]
    polygon.append({"p":vertices[index],"n":normals[index],"uv":uvs[index]})
   var bounds:=Rect2(Vector2(polygon[0].p.x,polygon[0].p.z),Vector2.ZERO)
   for vertex in polygon: bounds=bounds.expand(Vector2(vertex.p.x,vertex.p.z))
   if not bounds.intersects(Rect2(local_center-Vector2.ONE*Site.INNER_RADIUS,Vector2.ONE*Site.INNER_RADIUS*2),true):
    emit(st,polygon); continue
   for edge in 32:
    if polygon.size()<3: break
    var direction:=Vector2(cos(edge*TAU/32),sin(edge*TAU/32))
    var inside: Array=[]; var outside: Array=[]
    for k in polygon.size():
     var a: Dictionary=polygon[k]; var b: Dictionary=polygon[(k+1)%polygon.size()]
     var da: float=(Vector2(a.p.x,a.p.z)-local_center).dot(direction)-Site.INNER_RADIUS
     var db: float=(Vector2(b.p.x,b.p.z)-local_center).dot(direction)-Site.INNER_RADIUS
     if da<=0: inside.append(a)
     if da>=0: outside.append(a)
     if (da<0 and db>0) or (da>0 and db<0):
      var t: float=da/(da-db)
      var v: Dictionary={"p":a.p.lerp(b.p,t),"n":a.n.lerp(b.n,t).normalized(),"uv":a.uv.lerp(b.uv,t)}
      inside.append(v); outside.append(v)
    emit(st,outside); polygon=inside
 st.set_material(source.surface_get_material(0)); st.generate_tangents()
 var result:=st.commit(); result.resource_name="VillageWellOpening"
 tile.mesh=result; tile.set_meta("well_opening",true)
 var collision: CollisionShape3D=tile.get_node("GroundCollision").get_child(0)
 collision.shape=result.create_trimesh_shape(); collision.transform=Transform3D.IDENTITY
 return true
static func emit(st: SurfaceTool,polygon: Array) -> void:
 for i in range(1,polygon.size()-1):
  for v in [polygon[0],polygon[i],polygon[i+1]]:
   st.set_normal(v.n); st.set_uv(v.uv); st.add_vertex(v.p)
