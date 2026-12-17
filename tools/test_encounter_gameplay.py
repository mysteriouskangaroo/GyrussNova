"""Live original-clock encounter controls under an explicit table-DATA fixture."""
import copy,json
from project import ROOT,current_build,write,sha
from progression import CONFIG,encode_density
from encounter_tuning import interval
from test_three_warp_formations import lua
from test_wave_music import run_mame

def main():
    out,v=current_build('gyruss-nova',True);runtime=out/'encounter-gameplay';runtime.mkdir(exist_ok=True)
    d=copy.deepcopy(json.loads(CONFIG.read_text()))
    for row in d['loops']:
        row.update(enemy_shot_speed_max_percent=150,enemy_shot_spread_max_percent=200,
                   asteroid_interval_min_seconds=.5,asteroid_interval_max_seconds=1.5,
                   beam_interval_min_seconds=1,beam_interval_max_seconds=3,beam_width_max_percent=200)
    fixture=runtime/'config.lua';fixture.write_text('return '+lua(dict(table=list(encode_density(d)),ast=list(interval(d['loops'][0],'asteroid')),beam=list(interval(d['loops'][0],'beam'))))+'\n')
    report=run_mame('gyruss-nova',runtime,ROOT/'tests/encounter-gameplay.lua',dict(
        GYRUSS_ENCOUNTER_LIVE_CONFIG=str(fixture),GYRUSS_ENCOUNTER_LIVE_BASE=str(ROOT/'tests/object-pools-observer.lua'),
        GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='8',GYRUSS_INVENTORY_STAGE='7',
        GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua')))
    report['fixture_sha256']=sha(fixture.read_bytes());report['settings']=d
    report['encounters']=json.loads((runtime/'encounter-live.json').read_text())
    report['scenario']=json.loads((runtime/'result.json').read_text());report['pools']=json.loads((runtime/'object-pools.json').read_text())
    write(out/'encounter-gameplay.json',report)
    print(report['encounters'],flush=True);print(report['scenario'],flush=True)
    assert report['encounters']['passed'] and report['scenario']['unexpected_resets']==report['scenario']['invalid_speeds']==report['scenario']['invalid_aim_targets']==report['pools']['star_code_writes_after_boot']==0

if __name__=='__main__':main()
