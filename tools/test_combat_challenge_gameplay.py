"""Observe all four no-fire bonus formations and static immediate results at three difficulties."""
import argparse
import json
import os
from pathlib import Path
import subprocess
from concurrent.futures import ThreadPoolExecutor, as_completed
from project import ROOT, config, current_build, sha, write


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--jobs',type=int,choices=(1,2,3),default=2);args=parser.parse_args()
    output,v=current_build('gyruss-nova',True)
    archive=Path(v['archive'])
    target=output/'combat-challenge-gameplay.json';target.unlink(missing_ok=True)
    runs=[]
    def scenario(mode):
        runtime=output/('combat-challenge-gameplay-'+mode);runtime.mkdir(exist_ok=True)
        for name in ('result.json','challenge-observer.json'):(runtime/name).unlink(missing_ok=True)
        env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY=mode.split('-')[1],GYRUSS_CHALLENGE_MODE=mode,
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
           'gameplay_script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'scenario':base,'challenge':observed,'planet_travel':json.loads((runtime/'planet-travel-observer.json').read_text()),'result_sound_queue':json.loads((runtime/'result-sound-queue.json').read_text())}
        if sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Archive changed during test')
        print(mode,r,flush=True);return r
    with ThreadPoolExecutor(max_workers=args.jobs)as pool:
        for f in as_completed([pool.submit(scenario,m)for m in ('difficulty-1','difficulty-5','difficulty-8')]):
            runs.append(f.result());write(target,{'passed':False,'runs':runs})
    passed=all(r['passed']for r in runs)
    write(target,{'passed':passed,'runs':runs,'limits':'Observer-only real inputs at difficulties1/5/8. No bonus enemy shots, all four formations/40 targets, native travel, static results, immediate unchanged awards and full music; multi-wave/death/integrity/NMI assertions. Emulator evidence does not establish physical hardware safety.'})
    if not passed:raise ValueError('Challenge integration assertions failed')


if __name__=='__main__':main()
