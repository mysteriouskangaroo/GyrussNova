"""Source-built canonical real-input multi-wave control for the survival work."""
import json
from project import ROOT,current_build,write
from test_wave_music import run_mame

def main():
 out,_=current_build('originals',True);run=out/'survival-canonical-control';script=ROOT/'tests/firepower-gameplay.lua'
 (run/'result.json').unlink(missing_ok=True)
 binding=run_mame('originals',run,script,{'GYRUSS_FIRE_NOVA':'0','GYRUSS_DIFFICULTY':'5'})
 r=json.loads((run/'result.json').read_text());assert r['passed']and r['wave_clears']>=4 and r['round_check_returns']>=3,r
 write(ROOT/'src/gyruss-nova/build/survival-canonical-control.json',dict(binding,passed=True,observations=r,limits='Canonical assembly-built package; native difficulty5/255-life DIP and real inputs only. Boot, deaths, actual wave clears, chance and delayed integrity returns; no gameplay injection.'))
 print(r,flush=True)
if __name__=='__main__':main()
