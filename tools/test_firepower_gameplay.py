"""Observe source-built baseline and Nova with real inputs, without RAM writes."""
import argparse
import json
import os
from pathlib import Path
import subprocess
from concurrent.futures import ThreadPoolExecutor, as_completed
from project import ROOT, config, current_build, sha, write


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--resume-completed',action='store_true',help='Keep matching source/archive runs already proving four clears; retain their original script digests.')
    parser.add_argument('--reuse-challenge-observers',action='store_true',help='Reuse source/archive/script-matched observer-only challenge runs that already execute the complete base scenario.')
    parser.add_argument('--jobs',type=int,choices=(1,2,3),default=1,help='Independent emulator scenarios in parallel.')
    parser.add_argument('--tree',choices=('both','originals','gyruss-nova'),default='both',help='Select source-built scenarios; default compares both trees.')
    args=parser.parse_args()
    runs=[]
    target=ROOT/'src/gyruss-nova/build/firepower-gameplay.json'
    previous=json.loads(target.read_text())['runs']if args.resume_completed and target.exists()else[]
    target.unlink(missing_ok=True)
    tasks=[]
    trees=('originals','gyruss-nova')if args.tree=='both'else(args.tree,)
    for tree in trees:
        output,v=current_build(tree,require_package=True)
        archive=Path(v['archive'])
        for difficulty in (1,5,8):
            completed=next((r for r in previous if r['tree']==tree and r['scenario']['difficulty']==difficulty
                            and r['source_sha256']==v['source_sha256']and r['archive_sha256']==v['archive_sha256']
                            and r['scenario']['passed']and r['scenario']['wave_clears']>=4 and r['scenario']['round_check_returns']>=3
                            and r['script_sha256']==sha((ROOT/'tests/firepower-gameplay.lua').read_bytes())),None)
            if not completed and args.reuse_challenge_observers and tree=='gyruss-nova':
                observer_path=output/'combat-challenge-gameplay.json'
                if observer_path.is_file():
                    evidence=json.loads(observer_path.read_text())
                    candidate=next((r for r in evidence.get('runs',[])if r.get('mode')==f'difficulty-{difficulty}' and r.get('passed')
                        and r.get('source_sha256')==v['source_sha256']and r.get('archive_sha256')==v['archive_sha256']
                        and r.get('script_sha256')==sha((ROOT/'tests/combat-challenge-gameplay.lua').read_bytes())
                        and r.get('gameplay_script_sha256')==sha((ROOT/'tests/firepower-gameplay.lua').read_bytes())
                        and r['scenario']['passed']and r['scenario']['wave_clears']>=4 and r['scenario']['round_check_returns']>=3),None)
                    if evidence.get('passed')and candidate:
                        completed={'tree':tree,'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
                            'script_sha256':candidate['gameplay_script_sha256'],'scenario':candidate['scenario'],
                            'observer_evidence':{'path':str(observer_path),'sha256':sha(observer_path.read_bytes()),
                                'script_sha256':candidate['script_sha256'],'mode':candidate['mode'],
                                'description':'Same complete base scenario executed by the observer-only bonus harness; no RAM/ROM writes.'}}
            if completed:
                runs.append(completed);print('Retained four-clear run:',tree,difficulty,flush=True);continue
            tasks.append((tree,difficulty,output,v,archive))
    def scenario(task):
        tree,difficulty,output,v,archive=task
        runtime=output/f'firepower-gameplay-{difficulty}';runtime.mkdir(exist_ok=True)
        (runtime/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA=str(int(tree=='gyruss-nova')),GYRUSS_DIFFICULTY=str(difficulty))
        cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none',
             '-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0',
             '-autoboot_script',str(ROOT/'tests/firepower-gameplay.lua'),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')]
        p=subprocess.run(cmd,cwd=runtime,env=env,capture_output=True,text=True,timeout=240)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Gameplay test failed: '+str(runtime))
        result=json.loads((runtime/'result.json').read_text())
        print(tree,result,flush=True)
        if sha(archive.read_bytes())!=v['archive_sha256']:raise ValueError('Archive changed during test')
        return {'tree':tree,'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],
                'script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'scenario':result}
    with ThreadPoolExecutor(max_workers=args.jobs)as executor:
        for future in as_completed([executor.submit(scenario,t)for t in tasks]):
            runs.append(future.result())
            write(target,{'passed':False,'runs':runs})
    passed=all(r['scenario']['passed']for r in runs)
    write(target,{'passed':passed,'trees':list(trees),'runs':runs,'limits':'Scripted real joystick/fire inputs with a bounded stationary segment until a real death; native255 lives DIP. Observed NMI maxima are scenario measurements, not an exhaustive hardware timing proof. Gameplay states intentionally differ; scoring code and sound inputs unchanged. Interactive play and physical-board review remain required.'})
    if not passed:raise ValueError('Gameplay assertions failed; see '+str(target))


if __name__=='__main__':main()
