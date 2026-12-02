"""Build a separate exact-contact river candidate; delete disposable snapshots."""
import argparse,os,tempfile,signal
from pathlib import Path
from private_godot_project import private_project
import rebuild_river_woman as runner

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--private-carry-workaround',action='store_true')
    args=parser.parse_args()
    def interrupted(*_):raise KeyboardInterrupt
    signal.signal(signal.SIGTERM,interrupted)
    runner.PREFIXES+=('RIVER_CONTACT','OCCUPATION_LAYER_TRACK')
    with tempfile.TemporaryDirectory(prefix='tlm_river_exact_contacts_') as folder,private_project(runner.ROOT,Path(folder),normalize_carry=args.private_carry_workaround) as project:
        env=dict(os.environ,TLM_RIVER_TEST_OUTPUT=folder,TLM_RIVER_EXACT='1',TLM_RIVER_ACTIVITY_CLOTH='1',TLM_RIVER_ACTIVITY_MOTION='1',TLM_RIVER_SECONDARY='1',TLM_RIVER_RELAXED='1',TLM_RIVER_CONTACT='0')
        commands=[
            [runner.GODOT,'--headless','--path',str(project),'--log-file',folder+'/native.log','--script','res://tools/characters/export_river_test_surfaces.gd'],
            [runner.BLENDER,'--background','--python-exit-code','1','--python',str(runner.ROOT/'tools/characters/fit_river_native_contacts.py'),'--',folder],
            [runner.GODOT,'--headless','--editor','--path',str(project),'--log-file',folder+'/import.log','--import'],
        ]
        for i,command in enumerate(commands):
            if not runner.run_step(command,env,Path(folder)/('step_'+str(i)+'.log')):return 1
    return 0
if __name__=='__main__':raise SystemExit(main())
