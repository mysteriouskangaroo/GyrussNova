"""Observe combat challenges and exercise declared hit/no-hit integration fixtures."""
import json
import os
from pathlib import Path
import subprocess
from concurrent.futures import ThreadPoolExecutor, as_completed
from project import ROOT, config, current_build, sha, write


def main():
    output,v=current_build('gyruss-nova',True)
    archive=Path(v['archive'])
    target=output/'combat-challenge-gameplay.json';target.unlink(missing_ok=True)
    runs=[]
    def scenario(mode):
        runtime=output/('combat-challenge-gameplay-'+mode);runtime.mkdir(exist_ok=True)
        for name in ('result.json','challenge-observer.json'):(runtime/name).unlink(missing_ok=True)
        env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='1',GYRUSS_CHALLENGE_MODE=mode,
             GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'))
        cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
             '-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0',
             '-wavwrite','chance-audio.wav','-autoboot_script',str(ROOT/'tests/combat-challenge-gameplay.lua'),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')]
        p=subprocess.run(cmd,cwd=runtime,env=env,capture_output=True,text=True,timeout=240)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Challenge integration failed: '+str(runtime))
        base=json.loads((runtime/'result.json').read_text());observed=json.loads((runtime/'challenge-observer.json').read_text())
        r={'passed':base['passed']and observed['passed'],'mode':mode,'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
           'script_sha256':sha((ROOT/'tests/combat-challenge-gameplay.lua').read_bytes()),
           'gameplay_script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'scenario':base,'challenge':observed,'planet_travel':json.loads((runtime/'planet-travel-observer.json').read_text())}
        if sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Archive changed during test')
        print(mode,r,flush=True);return r
    with ThreadPoolExecutor(max_workers=3)as pool:
        for f in as_completed([pool.submit(scenario,m)for m in ('observe','hit','complete')]):
            runs.append(f.result());write(target,{'passed':False,'runs':runs})
    passed=all(r['passed']for r in runs)
    write(target,{'passed':passed,'runs':runs,'limits':'Observe mode uses only real inputs. Hit mode moves one naturally launched enemy shot onto the native collision orbit. Complete mode removes enemy shots at collision entry; it verifies all four formation releases and native result payout without a hit. Fixtures alter mapped RAM only; shipping ROM has no Lua dependency. All runs also require the multi-wave/death/integrity/NMI assertions.'})
    if not passed:raise ValueError('Challenge integration assertions failed')


if __name__=='__main__':main()
