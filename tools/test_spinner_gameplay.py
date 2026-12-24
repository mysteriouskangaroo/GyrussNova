"""Observe spinner life resets, plus a declared one-byte later-group fixture."""
import json,os,subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from project import ROOT,config,current_build,sha,write

def run(seed):
    output,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
    runtime=output/('spinner-gameplay-four'if seed==3 else'spinner-gameplay-seeded'if seed else'spinner-gameplay');runtime.mkdir(exist_ok=True)
    for name in ('result.json','spinner-observer.json'):(runtime/name).unlink(missing_ok=True)
    env=os.environ.copy();env.update(GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='1',GYRUSS_SPINNER_SEED=str(seed),GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua'))
    env.update(GYRUSS_SPINNER_GAMEPLAY_SCRIPT=str(ROOT/'tests/warp-caption-gameplay.lua'),GYRUSS_MUSIC_GAMEPLAY_SCRIPT=str(ROOT/'tests/wave-music-gameplay.lua'),GYRUSS_CHALLENGE_SCRIPT=str(ROOT/'tests/combat-challenge-gameplay.lua'),GYRUSS_CHALLENGE_MODE='difficulty-1')
    script=ROOT/'tests/spinner-gameplay.lua'
    p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(script),'-snapshot_directory',str(runtime/'snap'),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')],cwd=runtime,env=env,capture_output=True,text=True,timeout=300)
    write(runtime/'mame.log',p.stdout+p.stderr)
    if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Spinner gameplay failed; see '+str(runtime/'mame.log'))
    game=json.loads((runtime/'result.json').read_text());observed=json.loads((runtime/'spinner-observer.json').read_text())
    passed=game['passed']and observed['valid']and observed['groups']>0 and observed['death_reset_checks']>0
    passed=passed and observed['regular_waves_checked']>=3 and observed['waves_missing_orbs']==0 and observed['stage_marker_checks']>0
    if seed:passed=passed and observed['seed_applied']and observed['random_groups']>0 and observed['circle_samples']>=20
    else:passed=passed and observed['opening_groups']>0
    if seed==3:passed=passed and observed['four_orb_groups']>0 and observed['four_orb_samples']>=30 and observed['forced_death_applied']and observed['opening_groups_after_death']>0 and observed['post_death_groups']>0
    caption=json.loads((runtime/'warp-caption-observer.json').read_text())
    music=json.loads((runtime/'wave-music-observer.json').read_text())
    bonus=json.loads((runtime/'challenge-observer.json').read_text())
    passed=passed and caption['passed'] and music['passed'] and bonus['passed']
    observers={name:sha((ROOT/'tests'/name).read_bytes())for name in ('warp-caption-gameplay.lua','wave-music-gameplay.lua','combat-challenge-gameplay.lua')}
    report={'passed':passed,'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'script_sha256':sha(script.read_bytes()),'gameplay_script_sha256':sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),'gameplay':game,'spinner_observations':observed,'caption':caption,'music':music,'bonus':bonus,'observer_scripts_sha256':observers,'fixture':f'One write900F={seed} immediately before first real spinner group'if seed else'Real inputs and native DIP only; observer never writes game memory'}
    if seed==3:report['fixture']+='; one write9000=F0 after30 observed live four-orb samples, then native death/reset and same-stage power-up recovery.'
    write(runtime/'evidence.json',report);print('seeded'if seed else'ordinary',report,flush=True)
    if sha(archive.read_bytes())!=v['archive_sha256']or not passed:raise ValueError('Spinner gameplay assertions failed')
    return report

def main():
    target=ROOT/'src/gyruss-nova/build/spinner-gameplay.json';target.unlink(missing_ok=True)
    with ThreadPoolExecutor(3)as pool:results=list(pool.map(run,(0,2,3)))
    assert any(r['spinner_observations']['suppressed_wave_clears'] for r in results), 'No wave completed after two deaths'
    write(target,{'passed':True,'runs':results,'limits':'Ordinary real-input life-reset evidence plus an explicitly seeded later-group integration/timing scenario. Emulator observations are not exhaustive physical-board validation.'})

if __name__=='__main__':main()
