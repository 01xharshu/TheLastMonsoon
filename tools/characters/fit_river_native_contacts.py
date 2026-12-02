"""Fit a separate activity derivative against actual native skin triangles.

Only lower-wrap correction endpoints change. The full MPFB body, foundations,
other clothes, donor source and accepted study inputs remain untouched.
"""
import bpy,json,sys,hashlib
from pathlib import Path
from array import array
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tools/characters'))
from river_cloth_correctives import apply_river_pose
from river_layer_fit import separate_layers
from river_triangle_contact import crosses
folder=Path(sys.argv[sys.argv.index('--')+1])
base=ROOT/'WorkingAssets/NPCs/river_activity/river_activity_secondary_relaxed.blend'
output=base.with_name('river_activity_contact.blend')
runtime=ROOT/'characters/npcs/activity_people/river_activity_contact.glb'
if output.exists() or runtime.exists():raise RuntimeError('Contact candidate already exists; reconcile it before replacing')
bpy.ops.wm.open_mainfile(filepath=str(base));bpy.context.preferences.filepaths.save_version=0
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
body=next(o for o in bpy.data.objects if o.type=='MESH' and 'MakeHuman_body' in o.name)
def body_digest():
    result=hashlib.sha256()
    for key in body.data.shape_keys.key_blocks:
        coordinates=array('f',[0.])*(len(key.data)*3);key.data.foreach_get('co',coordinates)
        result.update(coordinates.tobytes());result.update(str((key.name,key.value)).encode())
    result.update(str([[(g.group,g.weight) for g in vertex.groups] for vertex in body.data.vertices]).encode())
    return result.hexdigest()
original_body=body_digest()
poses=json.loads((base.parent/'poses.json').read_text())
c=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
corrections={name:(c@Matrix(rest)@c.inverted()).inverted()@rig.data.bones[name].matrix_local for name,rest in poses['rest'].items() if name in rig.data.bones}
if rig.animation_data:
    rig.animation_data.action=None
    for track in rig.animation_data.nla_tracks:track.mute=True
rig.data.pose_position='POSE'
records=[json.loads(path.read_text()) for path in sorted(folder.glob('river_*.json'))]
if not records:raise RuntimeError('Native pose snapshots required')
objects=[bpy.data.objects[name] for name in ['Wrapped sari lower drape','Sari lower border'] if not bpy.data.objects[name].get('activity_source_only',False)]
maximum=0.;changed=0
for record in records:
    apply_river_pose(rig,record['bones'],c,corrections)
    transform=rig.matrix_world@c@Matrix(record['skeleton_transform']).inverted()
    points=[];faces=[]
    for entry in record['body']:
        offset=len(points);points.extend(transform@Vector(point) for point in entry['vertices'])
        ids=entry['indices'];reverse=entry.get('winding_sign',1)<0
        faces.extend(tuple(offset+i for i in (reversed(ids[j:j+3]) if reverse else ids[j:j+3])) for j in range(0,len(ids),3))
    skin=BVHTree.FromPolygons(points,faces,all_triangles=True)
    for obj in objects:
        entry=next(item for item in record['garments'] if item['name']==obj.name)
        keys=obj.data.shape_keys.key_blocks
        for key in keys:key.value=0
        for name,weight in entry['active_keys']:
            if name not in keys:raise RuntimeError('Native/source morph mismatch '+name)
            keys[name].value=weight
        timeline=[(keys[name],weight) for name,weight in entry['active_keys'] if name.startswith(('River cloth ','River fine walk ','River walk ','River bath '))]
        if abs(sum(weight for _,weight in timeline)-1.)>.0001:raise RuntimeError('Unexpected correction endpoint weight sum')
        bpy.context.view_layer.update()
        temporary=obj.shape_key_add(name='Temporary exact native contact surface',from_mix=True)
        original=[vertex.co.copy() for vertex in temporary.data]
        for key in keys:key.value=0
        temporary.value=1
        try:
            bpy.context.view_layer.update();evaluated=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=evaluated.to_mesh()
            before=[evaluated.matrix_world@vertex.co for vertex in mesh.vertices];evaluated.to_mesh_clear()
            native=[transform@Vector(point) for point in entry['vertices']]
            kd=KDTree(len(native))
            for i,point in enumerate(native):kd.insert(point,i)
            kd.balance();alignment=max(kd.find(point)[2] for point in before)
            print('RIVER_CONTACT_ALIGNMENT',record['label'],obj.name,alignment,flush=True)
            if alignment>.001:raise RuntimeError('Native/source garment alignment exceeds1mm')
            obj.data.calc_loop_triangles();cloth_faces=[tuple(face.vertices) for face in obj.data.loop_triangles]
            def count(current):
                tree=BVHTree.FromPolygons(current,cloth_faces,all_triangles=True)
                return sum(crosses([current[i] for i in cloth_faces[a]],[points[i] for i in faces[b]]) for a,b in tree.overlap(skin))
            hits=count(before)
            if hits:
                tree=BVHTree.FromPolygons(before,cloth_faces,all_triangles=True);regions={}
                segments=[]
                for side in ['l','r']:
                    for label,a,b in [('arm','upperarm_','lowerarm_'),('forearm','lowerarm_','hand_'),('thigh','thigh_','calf_'),('calf','calf_','foot_')]:
                        segments.append((label,rig.matrix_world@rig.pose.bones[a+side].matrix.translation,rig.matrix_world@rig.pose.bones[b+side].matrix.translation))
                for a,b in tree.overlap(skin):
                    if not crosses([before[i] for i in cloth_faces[a]],[points[i] for i in faces[b]]):continue
                    point=sum((points[i] for i in faces[b]),Vector())/3
                    def distance(segment):
                        _,start,end=segment;direction=end-start
                        t=max(0.,min(1.,(point-start).dot(direction)/max(direction.length_squared,1e-12)))
                        return (point-start-direction*t).length
                    region=min(segments,key=distance)[0];regions[region]=regions.get(region,0)+1
                print('RIVER_CONTACT_REGIONS',record['label'],regions,flush=True)
                def bounded(index,old,target):
                    displacement=target-before[index]
                    return before[index]+displacement*(min(1.,.16/max(displacement.length,1e-12)))
                vertex_faces=[set() for _ in before]
                for i,face in enumerate(cloth_faces):
                    for vertex in face:vertex_faces[vertex].add(i)
                def clear(candidate,changed):
                    samples=[candidate[i] for i in changed]
                    affected={face for vertex in changed for face in vertex_faces[vertex]}
                    samples.extend(sum((candidate[i] for i in cloth_faces[face]),Vector())/3 for face in affected)
                    for point in samples:
                        near,normal,_,distance=skin.find_nearest(point)
                        if distance>.002 and (point-near).dot(normal)<-.0001:return False
                    return True
                print('RIVER_CONTACT_START',record['label'],obj.name,'crossings',hits,flush=True)
                separate_layers(rig,obj,temporary,points,faces,skin,gap=.006,reserve_margin=False,limit_point=bounded,slide_contacts=True,candidate_clear=clear)
                bpy.context.view_layer.update();evaluated=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=evaluated.to_mesh()
                after=[evaluated.matrix_world@vertex.co for vertex in mesh.vertices];evaluated.to_mesh_clear()
                remaining=count(after)
                if remaining:raise RuntimeError('Unresolved actual skin/cloth triangle crossings')
                shift=max((a-b).length for a,b in zip(after,before));maximum=max(maximum,shift);changed+=1
                for i,(vertex,point) in enumerate(zip(temporary.data,original)):
                    delta=vertex.co-point
                    for key,_ in timeline:key.data[i].co+=delta
                print('RIVER_CONTACT_REPAIRED',record['label'],obj.name,'crossings',hits,'remaining',remaining,'max_shift_m',shift,flush=True)
        finally:
            temporary.value=0;obj.shape_key_remove(temporary)
            for key in keys:key.value=0
if body_digest()!=original_body:raise RuntimeError('Authoritative body changed during cloth-only fitting')
for bone in rig.pose.bones:bone.matrix_basis=Matrix.Identity(4)
rig.data.pose_position='REST'
if rig.animation_data:
    for track in rig.animation_data.nla_tracks:track.mute=False
bpy.ops.wm.save_as_mainfile(filepath=str(output))
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
for obj in bpy.data.objects:
    if obj.type=='MESH' and not obj.get('activity_source_only',False):obj.select_set(True)
rig.data.pose_position='POSE';bpy.context.view_layer.objects.active=rig
rig.animation_data_create();rig.animation_data.action=bpy.data.actions.get('idle');bpy.context.scene.frame_set(1)
bpy.ops.export_scene.gltf(filepath=str(runtime),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_frame_range=False,export_cameras=False,export_lights=False,export_yup=True,export_skins=True,export_all_influences=True,export_apply=False,export_morph_normal=False,export_morph_tangent=False,export_vertex_color='ACTIVE')
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
report={'source':str(output.relative_to(ROOT)),'source_sha256':digest(output),'runtime':str(runtime.relative_to(ROOT)),'runtime_sha256':digest(runtime),'parent_source':str(base.relative_to(ROOT)),'parent_sha256':digest(base),'body_rest_shapes_and_weights_unchanged':True,'complete_body_vertices':len(body.data.vertices),'requires_refined_work_motion':True,'visual_approved':False,'motion_approved':False,'in_world':False}
(base.parent/'contact_manifest.json').write_text(json.dumps(report,indent=2)+'\n')
print('RIVER_CONTACT_COMPLETE changed_surfaces',changed,'maximum_shift_m',maximum,flush=True)
