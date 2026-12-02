"""Population admission checks with private saves and automatic output cleanup."""
import argparse,os,sys,tempfile,signal,subprocess,time,hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/characters'))
from private_godot_project import private_project
import rebuild_river_woman as runner
from run_npc_pose_check import other_engine_jobs
from run_performance_checks import other_native_jobs

def runtime_signature():
    names=subprocess.check_output(['rg','--files','-g','*.gd','-g','*.gdshader','-g','*.tscn','-g','*.scn','-g','*.res','-g','*.tres','-g','*.glb','-g','*.png','-g','project.godot'],cwd=ROOT,text=True).splitlines()
    rows=[]
    for name in sorted(names):
        if name.startswith(('WorkingAssets/','docs/','addons/')):continue
        if name.startswith('tools/') and name!='tools/world/validate_population_spawn_profile.gd':continue
        path=ROOT/name;stat=path.stat()
        value=hashlib.sha256(path.read_bytes()).hexdigest() if path.suffix in ('.gd','.gdshader') else [stat.st_size,stat.st_mtime_ns]
        rows.append((name,value))
    return hashlib.sha256(json.dumps(rows).encode()).hexdigest()

def native_step(command,env,log):
    deadline=time.monotonic()+300
    announced=False
    while other_engine_jobs():
        if not announced:print('Waiting for existing engine checks before native timing; no other job stopped',flush=True);announced=True
        if time.monotonic()>deadline:raise RuntimeError('Engine checks stayed busy; no other job stopped')
        time.sleep(.5)
    with log.open('w') as sink,log.open() as reader:
        process=subprocess.Popen(command,cwd=ROOT,env=env,stdout=sink,stderr=subprocess.STDOUT,text=True)
        lines=[];pending='';deadline=time.monotonic()+900;headless_overlap=False
        try:
            while True:
                pending+=reader.read()
                while '\n' in pending:
                    line,pending=pending.split('\n',1);lines.append(line)
                    if line.startswith('POPULATION SPAWN'):print(line,flush=True)
                if process.poll() is not None:
                    tail=reader.read()
                    if tail:pending+=tail;continue
                    break
                if other_native_jobs(process.pid):raise RuntimeError('Another native renderer started; stopping only our timing run')
                if other_engine_jobs(process.pid):headless_overlap=True
                if time.monotonic()>deadline:raise RuntimeError('Native population profile timed out')
                time.sleep(.25)
        finally:
            if process.poll() is None:process.kill()
            process.wait()
        output='\n'.join(lines+[pending])
        failed=process.returncode!=0 or 'SCRIPT ERROR:' in output or '\nERROR:' in output
        print('POPULATION SPAWN CPU isolation=',not headless_overlap,flush=True)
        if failed:print('\n'.join(output.splitlines()[-18:]),flush=True)
        return not failed

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--private-carry-workaround',action='store_true')
    parser.add_argument('--import-assets',action='store_true')
    parser.add_argument('--world',action='store_true',help='Also check actual populated world census, identities and saves')
    parser.add_argument('--native-spawn',action='store_true',help='Compare real native uncapped/fair spawn windows without other native jobs')
    args=parser.parse_args()
    def interrupted(*_):raise KeyboardInterrupt
    signal.signal(signal.SIGTERM,interrupted)
    runner.PREFIXES+=('POPULATION MATERIALIZATION','POPULATION BUDGET','POPULATION EXPANSION')
    with tempfile.TemporaryDirectory(prefix='tlm_population_optimization_') as folder,private_project(ROOT,Path(folder),normalize_carry=args.private_carry_workaround) as project:
        commands=[]
        if args.import_assets:commands.append([runner.GODOT,'--headless','--editor','--path',str(project),'--log-file',folder+'/import.log','--import'])
        scripts=['validate_population_materialization.gd','validate_population_budget.gd']
        if args.world:scripts.append('validate_population_expansion.gd')
        for script in scripts:
            commands.append([runner.GODOT,'--headless','--path',str(project),'--log-file',folder+'/'+script+'.log','--script','res://tools/world/population_check_bootstrap.gd','--','res://tools/world/'+script])
        for i,command in enumerate(commands):
            if not runner.run_step(command,dict(os.environ),Path(folder)/('step_'+str(i)+'.log')):return 1
        if args.native_spawn:
            signature=runtime_signature()
            print('POPULATION SPAWN runtime_signature='+signature,flush=True)
            for reference in [True,False]:
                command=[runner.GODOT,'--rendering-driver','metal','--resolution','1280x720','--disable-vsync','--path',str(project),'--log-file',folder+'/native_'+str(reference)+'.log','--script','res://tools/world/validate_population_spawn_profile.gd','--','--trace-live-population']
                if reference:command.append('--unstaggered-live-population')
                if not native_step(command,dict(os.environ),Path(folder)/('native_step_'+str(reference)+'.log')):return 1
                if runtime_signature()!=signature:raise RuntimeError('Runtime inputs changed during comparison; no timing accepted')
    return 0
if __name__=='__main__':raise SystemExit(main())
