"""Disposable project identity for checks that must never use normal user saves."""
from contextlib import contextmanager
from pathlib import Path
import shutil

@contextmanager
def private_project(root, directory, normalize_carry=False):
    root=Path(root);directory=Path(directory);project=directory/'project';project.mkdir()
    userdata=Path.home()/'Library/Application Support'/directory.name
    try:
        for item in root.iterdir():
            if item.name not in ('.git','project.godot'):
                if normalize_carry and item.name=='.godot':
                    cache=project/'.godot';cache.mkdir()
                    for child in item.iterdir():
                        if child.name=='editor':continue # Never reopen main-project editor tabs.
                        if child.is_file():shutil.copy2(child,cache/child.name)
                        else:(cache/child.name).symlink_to(child,target_is_directory=child.is_dir())
                    continue
                if normalize_carry and item.name=='player':
                    player=project/'player';player.mkdir()
                    for child in item.iterdir():
                        if child.name=='arjun_carry_motion.gd':
                            raw=child.read_text()
                            (player/child.name).write_text('\n'.join(line[:len(line)-len(line.lstrip())].expandtabs(4)+line.lstrip() for line in raw.split('\n')))
                        else:(player/child.name).symlink_to(child,target_is_directory=child.is_dir())
                    print('RIVER_PRIVATE_PROJECT carry indentation normalized in disposable copy only; main-source verification remains separate',flush=True)
                    continue
                (project/item.name).symlink_to(item,target_is_directory=item.is_dir())
        config=(root/'project.godot').read_text().replace('[application]','[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="'+directory.name+'"',1)
        (project/'project.godot').write_text(config)
        yield project
    finally:
        shutil.rmtree(userdata,ignore_errors=True)
