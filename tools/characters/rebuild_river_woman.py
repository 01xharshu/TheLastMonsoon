"""Rebuild retained river assets while removing all disposable build logs."""
import os,subprocess,tempfile,argparse,time,signal,json,hashlib
from contextlib import ExitStack
from private_godot_project import private_project
from collections import deque
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
GODOT='/Applications/Godot.app/Contents/MacOS/Godot'
BLENDER='/Applications/Blender.app/Contents/MacOS/Blender'
PREFIXES=('RIVER_POSES','RIVER_SOURCE','RIVER_LOCAL_FIT_LIMIT','RIVER_NATIVE','RIVER_INTERPOLATION','RIVER_UPPER_FAIRING','RIVER_UPPER_SEAMS','RIVER_FIT_CHECKPOINT','RIVER_CHEST_CONSTRUCTION','RIVER_CANONICAL_PHYSIQUE','RIVER_FOUNDATION_CONSTRUCTION')
def run_step(command,env,log_path):
    tail=deque(maxlen=20);pending='';failed=False
    with log_path.open('w') as sink, log_path.open('r') as reader:
        process=subprocess.Popen(command,cwd=ROOT,env=env,text=True,stdout=sink,stderr=subprocess.STDOUT)
        deadline=time.monotonic()+1800
        try:
            while True:
                pending+=reader.read()
                while '\n' in pending:
                    line,pending=pending.split('\n',1);tail.append(line)
                    if line.startswith(PREFIXES):print(line,flush=True)
                    failed=failed or 'SCRIPT ERROR:' in line or line.startswith('ERROR:')
                if process.poll() is not None:
                    # Drain output written between the last read and exit.
                    remainder=reader.read()
                    if remainder:
                        pending+=remainder;continue
                    break
                if time.monotonic()>deadline:
                    raise subprocess.TimeoutExpired(command,1800)
                time.sleep(.2)
            if pending:tail.append(pending)
            if process.returncode or failed:
                print('\n'.join(tail),flush=True);return False
            return True
        finally:
            if process.poll() is None:process.kill()
            process.wait()

def main():
    def interrupted(_signal,_frame):raise KeyboardInterrupt
    signal.signal(signal.SIGTERM,interrupted)
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--fit-current',action='store_true',help='Fit the current runtime garment topology without replacing it')
    parser.add_argument('--fair-upper',action='store_true',help='Smooth inherited upper-cloth folds before current-topology fitting')
    parser.add_argument('--fair-posed-upper',action='store_true',help='Smooth rendered upper-cloth poses while preserving their skin compensation')
    parser.add_argument('--sew-upper',action='store_true',help='Regularize the existing waist and sleeve boundary loops in authored poses')
    parser.add_argument('--remesh-chest',action='store_true',help='Replace folded front-cloth detail with a connected fabric patch')
    parser.add_argument('--subdivide-upper',action='store_true',help='Subdivide existing cloth faces with all corrective shapes retained')
    parser.add_argument('--fit-foundation-envelope',action='store_true',help='Fit upper fabric over the actual opaque foundation as well as skin')
    parser.add_argument('--foundation-only',action='store_true',help='Repair only the complete retained foundation')
    parser.add_argument('--canonical-foundation',action='store_true',help='Reattach intermediate foundation poses to the unchanged canonical body')
    parser.add_argument('--subdivide-foundation',action='store_true',help='Refine foundation faces with every corrective shape and skin weight retained')
    parser.add_argument('--cut-foundation-armholes',action='store_true',help='Tailor foundation sides while preserving bust, lower garment and every correction')
    parser.add_argument('--fit-sweeps',type=int,choices=range(1,7),help='Limit fitting sweeps for a reviewable candidate before further fitting')
    parser.add_argument('--private-carry-workaround',action='store_true',help='Normalize unrelated carry indentation only in a disposable project')
    args=parser.parse_args()
    if (ROOT/'WorkingAssets/NPCs/river_woman/upper_rebind_checkpoint.json').exists():
        raise RuntimeError('Canonical upper rebind pending; resume python3 tools/characters/run_river_upper_rebind.py before other fitting')
    checkpoint=ROOT/'WorkingAssets/NPCs/river_woman/fit_checkpoint.json'
    if checkpoint.exists():
        if not args.fit_current:checkpoint.unlink() # Explicit full rebuild replaces pending authoring state.
        else:
            state=json.loads(checkpoint.read_text());digest=hashlib.sha256()
            with (ROOT/state['source']).open('rb') as source:
                for chunk in iter(lambda:source.read(1024*1024),b''):digest.update(chunk)
            if digest.hexdigest()!=state['source_sha256']:raise RuntimeError('Pending fit checkpoint differs from editable source; reconcile before rebuilding')
            args.fair_upper=False;args.fair_posed_upper=False;args.sew_upper=False;args.remesh_chest=False;args.subdivide_upper=False
            args.subdivide_foundation=False
            args.cut_foundation_armholes=False
            args.fit_foundation_envelope=args.fit_foundation_envelope or state.get('fit_foundation_envelope',False)
            args.foundation_only=args.foundation_only or state.get('fit_scope')=='foundation'
            args.canonical_foundation=args.canonical_foundation or state.get('canonical_foundation',False)
            print('RIVER_FIT_CHECKPOINT resuming saved source; construction already applied; completed_sweeps='+str(state['completed_sweeps']),flush=True)
    with tempfile.TemporaryDirectory(prefix='tlm_river_build_') as folder, ExitStack() as stack:
        project=stack.enter_context(private_project(ROOT,Path(folder),normalize_carry=True)) if args.private_carry_workaround else ROOT
        poses=str(Path(folder)/'poses.json')
        env=dict(os.environ,TLM_RIVER_POSE_OUTPUT=poses,TLM_RIVER_TEST_OUTPUT=folder)
        commands=[
            [BLENDER,'--background','--python-exit-code','1','--python',str(ROOT/'tools/characters/build_river_woman_candidate.py')],
            [GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'import.log'),'--import'],
            [GODOT,'--headless','--path',str(ROOT),'--log-file',str(Path(folder)/'poses.log'),'--script','res://tools/characters/export_river_poses.gd','--','--upper-fit'],
            [BLENDER,'--background','--python-exit-code','1','--python',str(ROOT/'tools/characters/fit_river_upper_clothing.py'),'--',poses],
            [GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'final_import.log'),'--import'],
            [GODOT,'--headless','--path',str(ROOT),'--log-file',str(Path(folder)/'surfaces.log'),'--script','res://tools/characters/export_river_test_surfaces.gd'],
            [BLENDER,'--background','--python-exit-code','1','--python',str(ROOT/'tools/characters/refine_river_interpolation.py'),'--',folder],
            [GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'refined_import.log'),'--import'],
            [GODOT,'--headless','--path',str(ROOT),'--log-file',str(Path(folder)/'foundation_surfaces.log'),'--script','res://tools/characters/export_river_test_surfaces.gd'],
            [BLENDER,'--background','--python-exit-code','1','--python',str(ROOT/'tools/characters/refine_river_interpolation.py'),'--',folder,'--finish-upper'],
            [GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'contact_import.log'),'--import'],
            [BLENDER,'--background','--python-exit-code','1','--python',str(ROOT/'tools/characters/rebuild_river_pallu.py')],
            [GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'layer_import.log'),'--import'],
        ]
        # The pallu builder changes the runtime topology. Its inherited keys
        # need fitting on that topology, after it has been imported by Godot.
        final_fit=[
            [GODOT,'--headless','--path',str(ROOT),'--log-file',str(Path(folder)/'retopology_surfaces.log'),'--script','res://tools/characters/export_river_test_surfaces.gd'],
            [BLENDER,'--background','--python-exit-code','1','--python',str(ROOT/'tools/characters/refine_river_interpolation.py'),'--',folder,'--finish-upper','--upper-only'],
            [GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'retopology_import.log'),'--import'],
        ]
        if args.fair_upper:final_fit[1].append('--fair-upper')
        if args.fair_posed_upper:final_fit[1].append('--fair-posed-upper')
        if args.sew_upper:final_fit[1].append('--sew-upper')
        if args.remesh_chest:final_fit[1].append('--remesh-chest')
        if args.subdivide_upper:final_fit[1].append('--subdivide-upper')
        if args.fit_foundation_envelope:final_fit[1].append('--fit-foundation-envelope')
        if args.foundation_only:
            final_fit[1].remove('--upper-only');final_fit[1].append('--foundation-only')
        if args.canonical_foundation:final_fit[1].append('--canonical-foundation')
        if args.fit_sweeps:final_fit[1].extend(['--fit-sweeps',str(args.fit_sweeps)])
        if args.cut_foundation_armholes:
            if not args.foundation_only or not args.canonical_foundation:raise RuntimeError('Foundation armholes require --foundation-only --canonical-foundation')
            final_fit[1].append('--cut-foundation-armholes')
        if args.subdivide_foundation:
            if not args.foundation_only or not args.canonical_foundation:raise RuntimeError('Foundation subdivision requires --foundation-only --canonical-foundation')
            final_fit[1].append('--subdivide-foundation')
        current_import=[GODOT,'--headless','--editor','--path',str(ROOT),'--log-file',str(Path(folder)/'current_import.log'),'--import']
        commands=[current_import]+final_fit if args.fit_current else commands+final_fit
        if project!=ROOT:
            for command in commands:
                if command[0]==GODOT:command[command.index('--path')+1]=str(project)
        for index,command in enumerate(commands):
            if not run_step(command,env,Path(folder)/('step_%02d.log'%index)):return 1
    print('River source and runtime rebuilt; contact and visual approval remain separate.')
    return 0
if __name__=='__main__':raise SystemExit(main())
