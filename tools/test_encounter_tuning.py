"""Execute packaged shot/hazard tuning with explicit table/register fixtures."""
import copy,json
from pathlib import Path
from project import ROOT,current_build,write,sha
from progression import CONFIG,encode_density
from capacity import addresses
from encounter_tuning import spread_coefficient
from test_three_warp_formations import lua
from test_wave_music import run_mame

def main():
    out,v=current_build('gyruss-nova',True);runtime=out/'encounter-tuning';runtime.mkdir(exist_ok=True)
    d=copy.deepcopy(json.loads(CONFIG.read_text()));rows=[]
    # Retain the actual programmed shot settings before synthetic density tests.
    shots = [[r['enemy_fire_percent'], r['formation_fire_percent'],
              r['enemy_shot_speed_max_percent'], r['formation_shot_speed_max_percent']]
             for r in d['loops']]
    for i,r in enumerate(d['loops']):
        r.update(center_attack_max=i+2,center_attack_entry_max={'3_warps':i%4,'2_warps':(i+1)%5,'1_warp':(i+2)%6},enemy_bullet_max=i%11,
                 enemy_shot_speed_max_percent=100+i*5,enemy_shot_spread_max_percent=100+i*10,
                 asteroid_interval_min_seconds=.2+i*.05,asteroid_interval_max_seconds=.8+i*.05,
                 beam_interval_min_seconds=.4+i*.1,beam_interval_max_seconds=1.6+i*.1,beam_width_max_percent=100+i*15)
        rows.append(dict(total=r['center_attack_max'],entry=list(r['center_attack_entry_max'].values()),shots=r['enemy_bullet_max'],spacing=r['bonus_launch_spacing_percent'],random=r['random_formations'],mixed=r['include_enemy_formations']))
    formation=[spread_coefficient(r, 'formation_shot_spread_max_percent') for r in d['loops']]
    fixture=runtime/'config.lua'
    fixture.write_text('return '+lua(dict(addresses=addresses(),shots=shots,formation=formation,variant=list(encode_density(d)),rows=rows))+'\n')
    report=run_mame('gyruss-nova',runtime,ROOT/'tests/encounter-tuning.lua',{'GYRUSS_ENCOUNTER_CONFIG':str(fixture)})
    report['fixture_sha256']=sha(fixture.read_bytes());report['observations']=json.loads((runtime/'result.json').read_text())
    write(out/'encounter-tuning.json',report);print(report['observations'],flush=True)
    assert report['observations']['passed'],report

if __name__=='__main__':main()
