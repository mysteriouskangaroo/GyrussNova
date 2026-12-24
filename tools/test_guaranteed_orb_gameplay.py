"""Native game/NMI integration for the reported0/1/2-enemies-left regression."""
import argparse,json,os,subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from project import ROOT,config,current_build,sha,write

def run(remaining, after_death=False):
    output,v=current_build('gyruss-nova',True);archive=Path(v['archive']);runtime=output/(f'guaranteed-orb-gameplay-{remaining}'+('-respawn' if after_death else ''));runtime.mkdir(exist_ok=True)
    for name in ('result.json','guaranteed-observer.json','evidence.json'):(runtime/name).unlink(missing_ok=True)
    env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='1',GYRUSS_REMAINING_ENEMIES=str(remaining),GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'))
    env['GYRUSS_ORB_RESPAWN']=str(int(after_death))
    script=ROOT/'tests/guaranteed-orb-gameplay.lua'
    p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')],cwd=runtime,env=env,capture_output=True,text=True,timeout=300)
    write(runtime/'mame.log',p.stdout+p.stderr)
    if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Rapid-clear gameplay failed: '+str(runtime/'mame.log'))
    game=json.loads((runtime/'result.json').read_text());observed=json.loads((runtime/'guaranteed-observer.json').read_text())
    passed=game['passed']and observed['valid']and observed['completed_seeded_waves']==1 and len(observed['fixtures'])==1
    passed=passed and observed['fixtures'][0]['remaining_enemies']==remaining and all(f['completed']and f['orb_groups']>0 for f in observed['fixtures'])
    if after_death:
        passed=passed and observed['fixtures'][0]['after_death'] and observed['fixtures'][0]['orb_groups']==1
    report={'passed':passed,'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'script_sha256':sha(script.read_bytes()),'gameplay_script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'scenario':game,'rapid_clear_observations':observed,'limits':'Declared mapped-RAM actor-removal fixtures for0/1/2 remaining enemies in actual native gameplay; separate ordinary-input scenarios verify natural play. No ROM writes or shipping Lua dependency.'}
    write(runtime/'evidence.json',report);print(report,flush=True)
    if sha(archive.read_bytes())!=v['archive_sha256']or not passed:raise ValueError('Rapid-clear orb assertions failed')
    return report

def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--jobs',type=int,choices=(1,2,3),default=2);args=parser.parse_args()
    target=ROOT/'src/gyruss-nova/build/guaranteed-orb-gameplay.json';target.unlink(missing_ok=True)
    with ThreadPoolExecutor(args.jobs)as pool:results=list(pool.map(run,(1,0,1,2),(True,False,False,False)))
    write(target,{'passed':True,'runs':results,'limits':'Four declared actor-removal fixtures including one remaining enemy after a real first death, plus ordinary-input gameplay in other reports. Challenge stages retain native behavior.'})

if __name__=='__main__':main()
