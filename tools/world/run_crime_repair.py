"""Crime integration checks with private saves and disposable diagnostics."""
import argparse,os,sys,tempfile,subprocess,signal,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/characters'))
from private_godot_project import private_project
from run_performance_checks import other_native_jobs

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--native',action='store_true')
    parser.add_argument('--checks',nargs='+',default=['validate_crime_perception','validate_police_search_navigation','validate_body_investigation'])
    parser.add_argument('--review-seconds',type=int,default=0)
    args=parser.parse_args()
    def interrupted(*_):raise KeyboardInterrupt
    signal.signal(signal.SIGTERM,interrupted)
    with tempfile.TemporaryDirectory(prefix='tlm_crime_repair_') as folder,private_project(ROOT,Path(folder)) as project:
        env=dict(os.environ,TLM_EXPECT_USER_DATA=str(Path.home()/'Library/Application Support'/Path(folder).name),TLM_ACTIVITY_REVIEW=folder,TLM_SAVE_TEST_DIR=folder)
        for script in args.checks:
            if args.native:
                deadline=time.monotonic()+240
                while other_native_jobs():
                    if time.monotonic()>deadline:raise RuntimeError('Native renderer busy; no other job stopped')
                    time.sleep(.5)
            path=ROOT/'tools/world'/(script+'.gd')
            if not path.is_file() or '/' in script:raise ValueError('Unknown crime check')
            command=['/Applications/Godot.app/Contents/MacOS/Godot','--path',str(project),'--log-file',folder+'/'+script+'.log']
            command+=['--rendering-driver','metal','--resolution','1280x720'] if args.native else ['--headless']
            command+=['--script','res://tools/world/'+script+'.gd']
            result=subprocess.run(command,env=env,cwd=ROOT,capture_output=True,text=True,timeout=600)
            output=result.stdout+result.stderr
            for line in output.splitlines():
                if line.startswith(('PASS ','FAIL ','CRIME ','BODY ','POLICE ','UNSEEN_CRIME ','LIVE CRIME ')):print(line,flush=True)
            failed=result.returncode!=0 or 'SCRIPT ERROR:' in output or '\nERROR:' in output
            if failed:print('\n'.join(output.splitlines()[-20:]),flush=True);return 1
            if script=='validate_live_crime_reports':
                loaded=subprocess.run(command+['--','--load'],env=env,cwd=ROOT,capture_output=True,text=True,timeout=600)
                output=loaded.stdout+loaded.stderr
                for line in output.splitlines():
                    if line.startswith('LIVE CRIME '):print(line,flush=True)
                if loaded.returncode or 'SCRIPT ERROR:' in output or '\nERROR:' in output:
                    print('\n'.join(output.splitlines()[-20:]),flush=True);return 1
        if args.review_seconds:
            print('CRIME REVIEW '+folder,flush=True)
            time.sleep(min(60,max(0,args.review_seconds)))
    return 0
if __name__=='__main__':raise SystemExit(main())
