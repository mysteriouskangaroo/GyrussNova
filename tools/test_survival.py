"""Exact-package survival controller, vector and actual score fixtures."""
import json,os
from project import ROOT,current_build,write,sha
from survival import vector,BASES
from test_three_warp_formations import lua
from test_wave_music import run_mame

def main():
 out,v=current_build('gyruss-nova',True);run=out/'survival-fixtures';run.mkdir(exist_ok=True)
 # Independently expected values come from canonical source-built tables.
 original=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
 words=[int.from_bytes(original[b+j:b+j+2],'little')for b in BASES for j in range(0,64,2)]
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(words=words,native_positions=[list(original[0x3760+2*i:0x3762+2*i])for i in range(36)],parked_art=[list(original[0x3d31+3*i:0x3d34+3*i])for i in range(8)],parked_colors=list(original[0x3201:0x3211])))+'\n')
 (run/'result.json').unlink(missing_ok=True)
 script=ROOT/'tests/survival.lua';tested_script=sha(script.read_bytes());binding=run_mame('gyruss-nova',run,script,{'GYRUSS_SURVIVAL_CONFIG':str(fixture)})
 assert sha(script.read_bytes())==tested_script,'Fixture changed during execution'
 observed=json.loads((run/'result.json').read_text());assert observed['passed'],observed
 write(out/'survival-fixtures.json',dict(binding,observations=observed,fixture_sha256=sha(fixture.read_bytes()),limits='Declared isolated RAM/PC fixtures. Actual packaged Z80 controller, boot expansion and BCD score commits; live/raster timing is separate.'))
 print(observed,flush=True)
if __name__=='__main__':main()
