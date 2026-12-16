"""Natural prior-wave transition, complete startup art and prompt first attack."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True)
 if a.baseline:
  held=out/'survival-validation/dfc5ba2bf548';v=json.loads((held/'verification.json').read_text());archive=held/'gyruss.7z'
 else:archive=Path(v['archive'])
 main=(out/'cpu-main.bin').read_bytes();canonical=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
 for lo,hi in ((0x172e,0x1791),(0x3831,0x3865),(0x3938,0x396d)):
  assert main[lo:hi]==canonical[lo:hi],'native ship-reset or transition-star producer changed'
 assert 0x26 not in {main[0x3d31+3*i]for i in range(8)},'star/enemy identity overlaps'
 run=out/('survival-start-baseline'if a.baseline else 'survival-start');run.mkdir(exist_ok=True)
 script=ROOT/'tests/survival-start.lua';digest=sha(script.read_bytes());archive_digest=sha(archive.read_bytes())
 (run/'result.json').unlink(missing_ok=True)
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(script),'-snapshot_directory',str(run/'snap'),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua')),capture_output=True,text=True,timeout=240)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 r=json.loads((run/'result.json').read_text())
 assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==archive_digest
 write(out/('survival-start-baseline.json'if a.baseline else 'survival-start.json'),dict(passed=r['passed'],source_sha256=v['source_sha256'],archive_sha256=archive_digest,script_sha256=digest,observations=r,limits='Developer selects preceding board6; native joystick/fire input clears it naturally. Read-only observer requires no center targets or artwork throughout native ship travel20/21;1BE0 must return A=0 and172E reset the ship before0DA2 seeds, then sets state4 for new-level drawing. Complete12 art before combat and first attack within four combat frames. Native3938 code26 stars in inactive views are allowed only with its exact canonical producer and colors4..7; enemy views remain forbidden. No forced target kills or random values.'))
 print(r,flush=True)
 if a.baseline:assert not r['passed']and 'survival seeded before ship-center transition finished'in r['errors']
 else:assert r['passed'],r
if __name__=='__main__':main()
