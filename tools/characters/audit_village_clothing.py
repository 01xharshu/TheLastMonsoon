"""Sample actual corrected source cloth against complete posed body surfaces."""
import bpy,sys,json,math
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
import argparse,hashlib
sys.path.insert(0,str(ROOT/"tools/characters"))
from village_cloth_fit import sample_faces
from whole_body_contract import retain_complete_body
parser=argparse.ArgumentParser()
parser.add_argument('role',nargs='?',default='all',choices=['all','village_farmer','village_woman','village_fruit_seller','village_weaver_assistant'])
parser.add_argument('--source',type=Path)
parser.add_argument('--output',type=Path,help='Optional temporary JSON; normally print concise results only')
parser.add_argument('--clip',choices=['idle','walk'],default='walk')
parser.add_argument('--substeps',type=int,default=1)
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
if args.substeps<1:parser.error('Substeps must be positive')
if args.source and args.role=='all':parser.error('Source override requires a single role')
roles=['village_farmer','village_woman','village_fruit_seller','village_weaver_assistant'] if args.role=='all' else [args.role]
clip=args.clip;substeps=args.substeps;sources={}
report={}
for role in roles:
 source=args.source or ROOT/f'WorkingAssets/NPCs/{role}/{role}_clothing_fitted.blend'
 sources[role]={'path':str(source),'sha256':hashlib.sha256(source.read_bytes()).hexdigest()}
 bpy.ops.wm.open_mainfile(filepath=str(source))
 rig=bpy.data.objects[role+'_rig'];body=bpy.data.objects[role+'_MakeHuman_body'];rig.animation_data.action=bpy.data.actions[clip];rig.data.pose_position='POSE'
 # Check every covered skin surface even when an older authoring master has masks enabled.
 retain_complete_body(body)
 names=['Fitted cotton upper base','Knee length wrapped dhoti','Dhoti woven border','Wide madder waist sash','Narrow indigo waist binding','Porter fitted short work trousers','Clerk full length trousers','Clerk buttoned sleeveless waistcoat','Kurta loose lower panel','Wrapped sari lower drape','Sari lower border','Woven sari pallu over blouse']
 cloth=[bpy.data.objects[n] for n in names if n in bpy.data.objects]
 corrected=[o for o in cloth if o.data.shape_keys]
 for track in rig.animation_data.nla_tracks:track.mute=True
 for obj in corrected:
  if obj.data.shape_keys.animation_data:
   obj.data.shape_keys.animation_data.action=None
   for track in obj.data.shape_keys.animation_data.nla_tracks:track.mute=True
 for obj in cloth:
  if obj.data.shape_keys:
   for key in obj.data.shape_keys.key_blocks:
    if key.name!='Basis':key.value=0
 result={o.name:{'max_penetration_m':0,'penetrating_samples':0,'worst_point':None,'vertex_samples':0,'face_center_samples':0,'nearest_body_regions':{}} for o in cloth}
 scale=bpy.context.scene.render.fps/30
 duration=int((60 if clip=='idle' else 36)*scale)
 for sample_index in range(duration*substeps+1):
  frame=1+sample_index/substeps
  for obj in corrected:
   first=int(frame);fraction=frame-first
   for key in obj.data.shape_keys.key_blocks:
    if key.name=='Basis':continue
    index=int(key.name.rsplit(' ',1)[1]) if key.name.startswith(clip+' fit ') else -100
    key.value=(1-fraction if index==first else fraction if index==first+1 else 0)
  bpy.context.scene.frame_set(int(frame),subframe=frame%1);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);mesh=ev.to_mesh()
  tree=BVHTree.FromPolygons([ev.matrix_world@v.co for v in mesh.vertices],[list(p.vertices) for p in mesh.polygons])
  body_mesh=mesh;body_ev=ev;body_regions={}
  group_names={g.index:g.name for g in body.vertex_groups}
  def body_region(polygon_index):
   if polygon_index not in body_regions:
    weights={}
    for index in body_mesh.polygons[polygon_index].vertices:
     for group in body_mesh.vertices[index].groups:
      name=group_names.get(group.group,'unknown')
      if name in rig.data.bones:weights[name]=weights.get(name,0)+group.weight
    body_regions[polygon_index]=max(weights,key=weights.get) if weights else 'unknown'
   return body_regions[polygon_index]
  for obj in cloth:
   ev=obj.evaluated_get(dg);mesh=ev.to_mesh();points=[ev.matrix_world@v.co for v in mesh.vertices]
   mesh.calc_loop_triangles()
   points += [ev.matrix_world@(sum((mesh.vertices[i].co for i in p),Vector())/len(p)) for p in sample_faces(mesh)]
   for sample_index,point in enumerate(points):
    nearest,normal,polygon,distance=tree.find_nearest(point)
    depth=-(point-nearest).dot(normal)
    if depth>.002:
     result[obj.name]['penetrating_samples']+=1
     kind='vertex_samples' if sample_index<len(mesh.vertices) else 'face_center_samples'
     result[obj.name][kind]+=1
     region=body_region(polygon)
     regions=result[obj.name]['nearest_body_regions'];regions[region]=regions.get(region,0)+1
     if depth>result[obj.name]['max_penetration_m']:
      result[obj.name]['max_penetration_m']=depth;result[obj.name]['worst_point']={'frame':frame,'point':list(point),'sample_kind':kind,'nearest_body_region':region,'nearest_body_point':list(nearest)}
   ev.to_mesh_clear()
  body_ev.to_mesh_clear()
 report[role]=result
 print('CLOTH_CONTACT',role,clip,'max_mm=',{name:round(value['max_penetration_m']*1000,3) for name,value in result.items()},'penetrating_samples=',sum(value['penetrating_samples'] for value in result.values()),flush=True)
output=args.output
passed=all(v['penetrating_samples']==0 for actor in report.values() for v in actor.values())
if output:
 output.write_text(json.dumps({'sources':sources,'passed':passed,'substeps_per_frame':substeps,'clip':clip,'scope':'source '+clip+' vertex and polygon-center surface sampling; not full continuous mesh or renderer approval','actors':report},indent=2)+'\n')

raise SystemExit(0 if passed else 1)
