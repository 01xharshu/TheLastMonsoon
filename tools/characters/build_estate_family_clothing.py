"""Fit opaque cotton tops to retained MPFB donors; never create or trim a body."""
import bpy, sys, json, os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUTPUT_ROOT = Path(os.environ.get('TLM_ESTATE_OUTPUT_ROOT', str(ROOT))).resolve()
sys.path.insert(0, str(ROOT / 'tools/characters'))
from whole_body_contract import retain_complete_body

role = sys.argv[sys.argv.index('--') + 1]
donor = 'staff_woman' if role == 'estate_woman' else 'staff_farmer'
bpy.ops.wm.open_mainfile(filepath=str(ROOT / f'WorkingAssets/NPCs/households/{donor}/{donor}.blend'))
bpy.context.preferences.filepaths.save_version = 0
# The editable donors contain old external MPFB image paths. Rebind the
# already-retained project textures so glTF does not export white skin/eyes.
slug = 'village_woman' if role == 'estate_woman' else 'village_farmer'
for image in bpy.data.images:
    retained = ROOT / f'characters/npcs/{slug}_{image.name}'
    if retained.exists():
        image.filepath = str(retained)
        image.reload()
        image.pack()
body = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.endswith('MakeHuman_body'))
retain_complete_body(body)
rig = next(m.object for m in body.modifiers if m.type == 'ARMATURE')
rig.data.pose_position = 'REST'
for modifier in body.modifiers:
    if modifier.type == 'ARMATURE': modifier.show_viewport = False
bpy.context.view_layer.update()
deps = bpy.context.evaluated_depsgraph_get()
evaluated = bpy.data.meshes.new_from_object(body.evaluated_get(deps), preserve_all_data_layers=True, depsgraph=deps)
for modifier in body.modifiers:
    if modifier.type == 'ARMATURE': modifier.show_viewport = True
hip = rig.data.bones['pelvis'].head_local.z
neck = rig.data.bones['neck_01'].head_local.z
excluded = {g.index for g in body.vertex_groups if g.name.startswith(('lowerarm_', 'hand_', 'thumb_', 'index_', 'middle_', 'ring_', 'pinky_', 'head'))}
allowed = {v.index for v in evaluated.vertices if hip - .025 < v.co.z < neck + .008 and sum(g.weight for g in v.groups if g.group in excluded) < .05}
faces = [list(p.vertices) for p in evaluated.polygons if all(i in allowed for i in p.vertices)]
used = sorted({i for f in faces for i in f})
mapping = {i: j for j, i in enumerate(used)}
mesh = bpy.data.meshes.new('Estate fitted opaque cotton top')
mesh.from_pydata([tuple(evaluated.vertices[i].co + evaluated.vertices[i].normal * .028) for i in used], [], [[mapping[i] for i in f] for f in faces])
mesh.update()
top = bpy.data.objects.new('Estate fitted opaque cotton top', mesh)
bpy.context.collection.objects.link(top)
top.parent = body.parent
top.matrix_parent_inverse = body.matrix_parent_inverse.copy()
top.matrix_basis = body.matrix_basis.copy()
for group in body.vertex_groups: top.vertex_groups.new(name=group.name)
for original, index in mapping.items():
    for group in evaluated.vertices[original].groups: top.vertex_groups[group.group].add([index], group.weight, 'REPLACE')
top.modifiers.new('Original MPFB skin weights', 'ARMATURE').object = rig
material = bpy.data.materials.new('Estate opaque woven cotton')
material.diffuse_color = (.19, .24, .14, 1) if role == 'estate_woman' else (.62, .55, .40, 1)
material.use_nodes = True
shader = material.node_tree.nodes.get('Principled BSDF')
shader.inputs['Base Color'].default_value = material.diffuse_color
shader.inputs['Roughness'].default_value = .85
mesh.materials.append(material)
for face in mesh.polygons: face.use_smooth = True
# Derive distinct opaque female foundations from the intact donor body.
# Preserve the donor body and original skin weights; evaluate fitting separately.
if role == 'estate_woman':
    for old in list(bpy.data.objects):
        if old.type == 'MESH' and 'foundation' in old.name.lower():
            bpy.data.objects.remove(old, do_unlink=True)
    core = body.vertex_groups.get('body')
    group_names = {g.index: g.name for g in body.vertex_groups}
    core_ids = {v.index for v in evaluated.vertices if core is None or any(g.group == core.index and g.weight > .5 for g in v.groups)}
    under = bpy.data.materials.new('Opaque cotton foundation')
    under.diffuse_color = (.18, .14, .11, 1)
    under.use_nodes = True
    shader = under.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (.18, .14, .11, 1)
    shader.inputs['Roughness'].default_value = .9
    for label in ['Foundation opaque bra', 'Foundation opaque thong']:
        def covered(vertex):
            x, y, z = vertex.co
            if label.endswith('bra'):
                return 1.01 < z < 1.17 and abs(x) < .22
            return .65 < z < .84 and (z > .80 or abs(x) < (.035 + max(0, z - .65) * .35))
        keep = {v.index for v in evaluated.vertices if v.index in core_ids and covered(v)}
        foundation_faces = [tuple(p.vertices) for p in evaluated.polygons if all(i in keep for i in p.vertices)]
        indices = sorted({i for face in foundation_faces for i in face})
        if not indices or not foundation_faces:
            raise RuntimeError('Empty ' + label)
        remap = {old: new for new, old in enumerate(indices)}
        data = bpy.data.meshes.new(label)
        data.from_pydata([evaluated.vertices[i].co + evaluated.vertices[i].normal * .003 for i in indices], [], [[remap[i] for i in face] for face in foundation_faces])
        data.update()
        garment = bpy.data.objects.new(label, data)
        bpy.context.scene.collection.objects.link(garment)
        data.materials.append(under)
        for new, old in enumerate(indices):
            for weight in evaluated.vertices[old].groups:
                name = group_names[weight.group]
                if name in rig.data.bones:
                    (garment.vertex_groups.get(name) or garment.vertex_groups.new(name=name)).add([new], weight.weight, 'REPLACE')
        garment.parent = body.parent
        garment.matrix_parent_inverse = body.matrix_parent_inverse.copy()
        garment.matrix_basis = body.matrix_basis.copy()
        garment.modifiers.new('Original MPFB skin weights', 'ARMATURE').object = rig
        garment['presentation'] = 'Opaque fitted adult foundation; intact original MPFB body retained'
# These source garments are replaced only in the new editable copy.
for name in ['Fitted cotton upper base', 'Woven sari pallu over blouse', 'Kurta loose lower panel']:
    obj = bpy.data.objects.get(name)
    if obj is not None: bpy.data.objects.remove(obj, do_unlink=True)
# Export evaluated rest surfaces so MPFB helper masks are actually honoured
# by glTF. Covered human anatomy stays enabled through retain_complete_body.
bpy.context.view_layer.update()
deps = bpy.context.evaluated_depsgraph_get()
for obj in list(bpy.data.objects):
    if obj.type != 'MESH': continue
    armatures = [m for m in obj.modifiers if m.type == 'ARMATURE']
    for modifier in armatures: modifier.show_viewport = False
    bpy.context.view_layer.update()
    baked = bpy.data.meshes.new_from_object(obj.evaluated_get(deps), preserve_all_data_layers=True, depsgraph=deps)
    obj.data = baked
    for modifier in list(obj.modifiers):
        if modifier.type != 'ARMATURE': obj.modifiers.remove(modifier)
    for modifier in armatures: modifier.show_viewport = True
source = OUTPUT_ROOT / f'WorkingAssets/NPCs/estate_family/{role}/{role}.blend'
source.parent.mkdir(parents=True, exist_ok=True)
output = OUTPUT_ROOT / f'characters/npcs/estate_family/{role}.glb'
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(source))
bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', export_skins=True, export_animations=False, export_cameras=False, export_lights=False)
(source.parent / 'manifest.json').write_text(json.dumps({'donor': donor, 'source': str(source.relative_to(OUTPUT_ROOT)), 'runtime': str(output.relative_to(OUTPUT_ROOT)), 'body_vertices_before_uv_split': len(evaluated.vertices), 'top_vertices': len(used), 'top_faces': len(faces), 'body_rule': 'Existing complete MakeHuman/MPFB body retained; separate opaque foundation retained; only clothing replaced', 'approval': 'Rendered fit review required; costume is a candidate'}, indent=2) + '\n')
print('ESTATE_CLOTHING_EXPORT', role, len(evaluated.vertices), len(faces))
