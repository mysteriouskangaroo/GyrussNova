"""Confirm that the fast end occurs in real gameplay, without memory injection."""
import json
import os
from pathlib import Path
import subprocess
from project import ROOT,config,current_build,sha,write


def main():
    output,v=current_build('gyruss-nova',require_package=True)
    archive=Path(v['archive']);runtime=output/'live-speed-observer';runtime.mkdir(exist_ok=True)
    for name in ('result.json','live-speed.json','evidence.json'):(runtime/name).unlink(missing_ok=True)
    env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='5',GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'))
    cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
         '-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(ROOT/'tests/live-bullet-speed.lua'),
         '-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')]
    p=subprocess.run(cmd,cwd=runtime,env=env,capture_output=True,text=True,timeout=240)
    write(runtime/'mame.log',p.stdout+p.stderr)
    if p.returncode or not(runtime/'live-speed.json').exists():raise ValueError('Live speed scenario failed: '+str(runtime))
    speed=json.loads((runtime/'live-speed.json').read_text());game=json.loads((runtime/'result.json').read_text())
    assert sha(archive.read_bytes())==v['archive_sha256']
    evidence={'passed':speed['passed']and game['passed'],'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
              'script_sha256':sha((ROOT/'tests/live-bullet-speed.lua').read_bytes()),
              'gameplay_script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'speed':speed,'gameplay':game,
              'limits':'Read-only launch observer layered on real-input difficulty5/255-lives gameplay. Distribution is one deterministic scenario, not a uniform-randomness or exhaustive hardware proof.'}
    write(runtime/'evidence.json',evidence);print(evidence,flush=True)
    if not evidence['passed']:raise ValueError('Live incoming-speed coverage failed')


if __name__=='__main__':main()
