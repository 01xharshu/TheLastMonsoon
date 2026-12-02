"""Tailor foundation armholes without altering the MPFB body or losing poses."""
import bpy
from mathutils import Vector


def cut_armholes(obj, arm_limit=.5):
    old=obj.data
    if obj.name!='Opaque fitted bra and thong foundation' or not old.shape_keys:
        raise RuntimeError('Expected the complete animated opaque foundation')
    reference_name='Retained pre-armhole river foundation'
    if bpy.data.objects.get(reference_name):raise RuntimeError('Armhole construction already applied')
    keys=list(old.shape_keys.key_blocks)
    arm={g.index for g in obj.vertex_groups if g.name.startswith(('upperarm_','lowerarm_','hand_'))}
    weights=[{g.group:g.weight for g in vertex.groups} for vertex in old.vertices]
    signed=[arm_limit-sum(w for g,w in groups.items() if g in arm) for groups in weights]
    old.calc_loop_triangles()
    vertices=[];faces=[];materials=[];uv_faces=[];lookup={};cut=0
    uv=old.uv_layers.active
    def vertex_id(stencil):
        stamp=tuple((i,round(w,9)) for i,w in sorted(stencil.items()) if w>1e-9)
        if stamp not in lookup:lookup[stamp]=len(vertices);vertices.append(dict(stamp))
        return lookup[stamp]
    for face in old.loop_triangles:
        polygon=[(signed[i],{i:1.},uv.data[loop].uv.copy() if uv else Vector((0,0))) for i,loop in zip(face.vertices,face.loops)]
        clipped=[]
        for current,following in zip(polygon,polygon[1:]+polygon[:1]):
            a,sa,ua=current;b,sb,ub=following
            if a>=0:clipped.append(current)
            if (a>=0)!=(b>=0):
                t=a/(a-b)
                stencil={i:sa.get(i,0)*(1-t)+sb.get(i,0)*t for i in sa.keys()|sb.keys()}
                clipped.append((0.,stencil,ua.lerp(ub,t)))
        if any(value[0]<0 for value in polygon):cut+=1
        for j in range(1,len(clipped)-1):
            triangle=[clipped[0],clipped[j],clipped[j+1]]
            ids=tuple(vertex_id(value[1]) for value in triangle)
            if len(set(ids))==3:
                faces.append(ids);materials.append(face.material_index);uv_faces.append([value[2] for value in triangle])
    if not cut or len(faces)<len(old.polygons)*.7:raise RuntimeError('Unexpected foundation coverage change')
    basis=keys[0]
    coordinates=[[sum((key.data[i].co*w for i,w in stencil.items()),Vector()) for stencil in vertices] for key in keys]
    names=[key.name for key in keys]
    settings=[(key.slider_min,key.slider_max,key.interpolation,key.relative_key.name) for key in keys]
    groups=[group.name for group in obj.vertex_groups]
    old_materials=list(old.materials)
    reference=obj.copy();reference.data=old.copy();reference.name=reference_name
    reference['river_source_only']=True;reference.hide_render=True
    bpy.context.collection.objects.link(reference);reference.hide_set(True)
    mesh=bpy.data.meshes.new('Tailored river foundation with lowered armholes')
    mesh.from_pydata(coordinates[0],[],faces);mesh.update()
    for material in old_materials:mesh.materials.append(material)
    obj.data=mesh;obj.vertex_groups.clear()
    for name in groups:obj.vertex_groups.new(name=name)
    for index,stencil in enumerate(vertices):
        mixed={g:sum(weights[i].get(g,0)*w for i,w in stencil.items()) for g in {g for i in stencil for g in weights[i]}}
        for group,weight in mixed.items():
            if weight>1e-8:obj.vertex_groups[group].add([index],weight,'REPLACE')
    for name,points,(low,high,interpolation,_) in zip(names,coordinates,settings):
        key=obj.shape_key_add(name=name,from_mix=False)
        for vertex,point in zip(key.data,points):vertex.co=point
        key.slider_min=low;key.slider_max=high;key.interpolation=interpolation;key.value=0
    for key,(_,_,_,relative) in zip(mesh.shape_keys.key_blocks,settings):key.relative_key=mesh.shape_keys.key_blocks[relative]
    if uv:
        layer=mesh.uv_layers.new(name=uv.name)
        for polygon,values in zip(mesh.polygons,uv_faces):
            for loop,value in zip(polygon.loop_indices,values):layer.data[loop].uv=value
    for polygon,material in zip(mesh.polygons,materials):polygon.material_index=material;polygon.use_smooth=True
    if len(mesh.shape_keys.key_blocks)!=len(keys):raise RuntimeError('Foundation shape keys lost')
    # Lower garment and central bust vertices must survive unchanged in every pose.
    retained={next(iter(stencil)) for stencil in vertices if len(stencil)==1}
    protected={v.index for v in old.vertices if basis.data[v.index].co.z<.94 or abs(basis.data[v.index].co.x)<.10}
    if not protected<=retained:raise RuntimeError('Protected bust or lower coverage removed')
    if any(abs(sum(g.weight for g in vertex.groups)-1.)>.005 for vertex in mesh.vertices):raise RuntimeError('Interpolated foundation weights invalid')
    obj['river_armhole_construction']='Lowered side armholes by continuous arm-weight boundary; bust/lower geometry and all pose names retained'
    print('RIVER_FOUNDATION_CONSTRUCTION', 'cut_triangles',cut,'vertices',len(mesh.vertices),'triangles',len(mesh.polygons),'keys',len(keys),'protected_vertices',len(protected),flush=True)
