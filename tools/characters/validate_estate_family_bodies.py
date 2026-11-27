"""Compare retained runtime bodies with their MPFB donors; verify opaque foundations."""
import json, struct, hashlib, os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CANDIDATE_ROOT = Path(os.environ.get('TLM_ESTATE_VALIDATION_ROOT', str(ROOT))).resolve()

def meshes(path):
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from('<I', raw, 12)[0]])
    binary = 20 + struct.unpack_from('<I', raw, 12)[0] + 8
    result = []
    for node in doc['nodes']:
        if 'mesh' not in node: continue
        name = node.get('name', '')
        if 'MakeHuman_body' not in name and 'Estate fitted' not in name and '_export_skin_' not in name and '_export_full_body' not in name and 'foundation' not in name.lower(): continue
        primitives = doc['meshes'][node['mesh']]['primitives']
        positions = []
        for primitive in primitives:
            accessor = doc['accessors'][primitive['attributes']['POSITION']]
            view = doc['bufferViews'][accessor['bufferView']]
            offset = binary + view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
            stride = view.get('byteStride', 12)
            for index in range(accessor['count']):
                positions.append(tuple(round(v, 6) for v in struct.unpack_from('<fff', raw, offset + stride * index)))
        result.append({'name': name, 'vertices': sum(doc['accessors'][p['attributes']['POSITION']]['count'] for p in primitives),
                       'triangles': sum(doc['accessors'][p['indices']]['count'] // 3 for p in primitives), 'skinned': 'skin' in node,
                       'position_sha256': hashlib.sha256(repr(sorted(positions)).encode()).hexdigest()})
    return result, hashlib.sha256(raw).hexdigest()

report = {'assets': [], 'errors': [], 'scope': 'Donor topology counts and named skinned foundations; physique, opacity and rendered fit remain separate'}
for role, donor in [('estate_woman', 'staff_woman'), ('estate_man', 'staff_farmer')]:
    path = CANDIDATE_ROOT / f'characters/npcs/estate_family/{role}.glb'
    if not path.exists(): path = ROOT / f'characters/npcs/estate_family/{role}.glb'
    items, digest = meshes(path)
    # Household source exports retain non-human MPFB helper surfaces. Compare
    # the same physique's canonical complete, helper-free motion export.
    slug = 'village_woman' if role == 'estate_woman' else 'village_farmer'
    originals, _ = meshes(ROOT / f'characters/npcs/motion/{slug}/{slug}_rigged_candidate.glb')
    body = next(m for m in items if m['name'].endswith('MakeHuman_body'))
    original = next(m for m in originals if '_export_skin_' in m['name'] or '_export_full_body' in m['name'])
    if CANDIDATE_ROOT != ROOT and path.is_relative_to(CANDIDATE_ROOT):
        preserved, _ = meshes(ROOT / f'characters/npcs/estate_family/{role}.glb')
        previous_body = next(m for m in preserved if m['name'].endswith('MakeHuman_body'))
        if body['position_sha256'] != previous_body['position_sha256']:
            report['errors'].append(role + ': candidate body differs from preserved estate physique')
    if body['vertices'] != original['vertices'] or body['triangles'] != original['triangles'] or not body['skinned']:
        report['errors'].append(role + ': complete donor topology mismatch')
    if not any('foundation' in m['name'].lower() and m['skinned'] for m in items):
        report['errors'].append(role + ': foundation missing')
    if role == 'estate_woman':
        names = [m['name'].lower() for m in items if m['skinned']]
        if not any('foundation' in n and ('bra' in n or 'bikini' in n) for n in names):
            report['errors'].append(role + ': separate bra-style foundation missing')
        if not any('foundation' in n and 'thong' in n for n in names):
            report['errors'].append(role + ': separate thong-style foundation missing')
    if not any('Estate fitted' in m['name'] and m['skinned'] for m in items):
        report['errors'].append(role + ': fitted cotton top missing')
    report['assets'].append({'path': str(path), 'sha256': digest, 'meshes': items, 'donor_body': original})
report['passed'] = not report['errors']
print('ESTATE_FAMILY_BODY', json.dumps(report))
raise SystemExit(0 if report['passed'] else 1)
