"""Run save-sensitive cannon checks in disposable userdata, preserving normal saves."""
from pathlib import Path
import argparse
import os
import shutil
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--mode', choices=['routes', 'capture', 'gunner'], default='routes')
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[2]
    runner = Path(tempfile.mkdtemp(prefix='tlm_cannon_check_'))
    userdata = Path.home() / 'Library/Application Support' / runner.name
    log_path = Path('/tmp') / f'tlm_cannon_{args.mode}_integrated.log'
    env = os.environ.copy()
    env['TLM_EXPECT_USER_DATA'] = str(userdata)
    try:
        for entry in repo.iterdir():
            if entry.name not in ('.git', 'project.godot'):
                (runner / entry.name).symlink_to(entry, target_is_directory=entry.is_dir())
        source = (repo / 'project.godot').read_text()
        source = source.replace('[application]', '[application]\nconfig/use_custom_user_dir=true\n'
                                f'config/custom_user_dir_name="{runner.name}"', 1)
        (runner / 'project.godot').write_text(source)
        command = ['/Applications/Godot.app/Contents/MacOS/Godot', '--path', str(runner)]
        if args.mode == 'routes':
            env['TLM_FACTORY_REPORT'] = '/tmp/tlm_cannon_routes_integrated.json'
            command += ['--headless', '--fixed-fps', '60', '--script',
                        'tools/world/validate_factory_ramparts_cannon.gd']
        elif args.mode == 'capture':
            env['TLM_CANNON_WORLD_REVIEW'] = '1'
            env['TLM_CANNON_CAPTURE'] = 'res://docs/world/captures/cannon_firing_world'
            command += ['--rendering-method', 'gl_compatibility', '--script',
                        'tools/world/capture_cannon_firing.gd']
        else:
            command += ['--rendering-method', 'gl_compatibility', '--script',
                        'tools/world/capture_fixed_gunner_world.gd']
        print('Running', args.mode, 'log:', log_path, flush=True)
        with log_path.open('w') as log:
            result = subprocess.run(command, env=env, stdout=log, stderr=subprocess.STDOUT,
                                    timeout=600)
        diagnostics = log_path.read_text()
        script_errors = 'SCRIPT ERROR:' in diagnostics or '\nERROR:' in diagnostics
        code = result.returncode or (1 if script_errors else 0)
        print('Exit:', code, '(includes script/error diagnostic gate)', flush=True)
        return code
    finally:
        shutil.rmtree(runner)
        if userdata.exists():
            shutil.rmtree(userdata)
        print('Removed owned disposable project/userdata; normal saves untouched.', flush=True)


if __name__ == '__main__':
    raise SystemExit(main())
