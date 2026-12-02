"""Compare real reach and skin contacts for authoring controls; retain no output."""
import argparse,json,os,tempfile,signal
from pathlib import Path
from private_godot_project import private_project
import rebuild_river_woman as runner

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--private-carry-workaround',action='store_true')
    parser.add_argument('--cases',help='JSON array of authoring parameter overrides')
    args=parser.parse_args()
    def interrupted(*_):raise KeyboardInterrupt
    signal.signal(signal.SIGTERM,interrupted)
    cases=[{}, {'work_pot_forward':.32,'work_parked_forward':.36}, {'work_pot_forward':.36,'work_parked_forward':.40}, {'work_pot_forward':.40,'work_parked_forward':.44,'work_hip_forward':-.04}, {'work_pot_forward':.45,'work_parked_forward':.48,'work_drop':-.68}]
    if args.cases:
        cases=json.loads(args.cases)
        if not isinstance(cases,list) or not cases or not all(isinstance(case,dict) for case in cases):parser.error('--cases must be a nonempty array of parameter objects')
    runner.PREFIXES+=('RIVER_BODY_CONTACT','RIVER_SKIN_TRIANGLES')
    with tempfile.TemporaryDirectory(prefix='tlm_river_work_probe_') as folder,private_project(runner.ROOT,Path(folder),normalize_carry=args.private_carry_workaround) as project:
        for index,case in enumerate(cases):
            probe=dict(work_elbow_forward=-.6,work_elbow_height=.18,work_elbow_spread=.35,**case)
            directory=Path(folder)/str(index);directory.mkdir()
            env=dict(os.environ,TLM_RIVER_TEST_OUTPUT=str(directory),TLM_RIVER_EXACT='1',TLM_RIVER_ACTIVITY_CLOTH='1',TLM_RIVER_ACTIVITY_MOTION='1',TLM_RIVER_SECONDARY='1',TLM_RIVER_RELAXED='1',TLM_RIVER_CONTACT='0',TLM_RIVER_BODY_PROBE=json.dumps(probe))
            commands=[
                [runner.GODOT,'--headless','--path',str(project),'--log-file',str(directory/'native.log'),'--script','res://tools/characters/export_river_test_surfaces.gd'],
                [runner.BLENDER,'--background','--python-exit-code','1','--python',str(runner.ROOT/'tools/characters/audit_river_body_contact.py'),'--',str(directory),'--summary'],
                [runner.BLENDER,'--background','--python-exit-code','1','--python',str(runner.ROOT/'tools/characters/audit_river_skin_triangles.py'),'--',str(directory)],
            ]
            result={'probe':probe}
            for step,command in enumerate(commands):
                log=directory/('step_'+str(step)+'.log')
                passed=runner.run_step(command,env,log)
                result[['native_export','body','skin'][step]]=passed
                if step==0 and not passed:break
            rows=[json.loads(path.read_text()) for path in directory.glob('river_*.json')]
            result['hand_m']=max((value for row in rows for value in row.get('hand_errors',{}).values()),default=float('inf'))
            result['foot_m']=max((value for row in rows for value in row.get('foot_errors',{}).values()),default=float('inf'))
            result['reach']=result['hand_m']<.015 and result['foot_m']<.015
            print('RIVER_WORK_PROBE',json.dumps(result),flush=True)
    return 0
if __name__=='__main__':raise SystemExit(main())
