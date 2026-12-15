"""Real native NMI/queue integration after declared three/four-orb hit fixtures."""
import json
from concurrent.futures import ThreadPoolExecutor
from project import ROOT,current_build,write,sha
from test_wave_music import run_mame

def scenario(seed):
 out,v=current_build('gyruss-nova',True);r=out/('spread-orb-live-'+str(seed));r.mkdir(exist_ok=True)
 for name in ('result.json','spread-orb-observer.json'):(r/name).unlink(missing_ok=True)
 script=ROOT/'tests/spread-orb-gameplay.lua'
 report=run_mame('gyruss-nova',r,script,dict(GYRUSS_ORB_AWARD_SEED=str(seed),GYRUSS_FIRE_NOVA='1',GYRUSS_DIFFICULTY='1',GYRUSS_GAMEPLAY_SCRIPT=str(ROOT/'tests/firepower-gameplay.lua')))
 game=json.loads((r/'result.json').read_text());observed=json.loads((r/'spread-orb-observer.json').read_text())
 report.update(passed=game['passed']and observed['passed'],gameplay=game,observations=observed,gameplay_script_sha256=sha((ROOT/'tests/firepower-gameplay.lua').read_bytes()),fixture='Seed900F once before eligible allocation after cohort entry; F0 hits on all departed group actors together after9601 clears; suppress ship F0 writes from active play until those awards. No score/ordinal/ROM/PC or clock injection.')
 write(r/'evidence.json',report);print(report,flush=True);assert report['passed'];return report

def main():
 with ThreadPoolExecutor(2)as pool:runs=list(pool.map(scenario,(2,3)))
 out,_=current_build('gyruss-nova',True);write(out/'spread-orb-gameplay.json',dict(passed=True,runs=runs,limits='Declared simultaneous native hit integration; independently verified native BCD scoring fixtures. Observed NMI timings are not exhaustive physical-board proof.'))

if __name__=='__main__':main()
