"""Natural prior-wave transition, complete startup art and prompt first attack."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True)
 if a.baseline:
  held=out/'survival-validation/c58083821fc6';v=json.loads((held/'verification.json').read_text());archive=held/'gyruss.7z'
 else:archive=Path(v['archive'])
 run=out/('survival-start-baseline'if a.baseline else 'survival-start');run.mkdir(exist_ok=True)
 script=ROOT/'tests/survival-start.lua';digest=sha(script.read_bytes());archive_digest=sha(archive.read_bytes())
 (run/'result.json').unlink(missing_ok=True)
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(script),'-snapshot_directory',str(run/'snap'),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua')),capture_output=True,text=True,timeout=240)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 r=json.loads((run/'result.json').read_text())
 assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==archive_digest
 write(out/('survival-start-baseline.json'if a.baseline else 'survival-start.json'),dict(passed=r['passed'],source_sha256=v['source_sha256'],archive_sha256=archive_digest,script_sha256=digest,observations=r,limits='Developer selects preceding board6; native joystick/fire input clears it naturally. Read-only observer requires seeding in the new active08B3 handler, complete initial12 art and first center attack within four frames. No forced target kills or random values.'))
 print(r,flush=True)
 if a.baseline:assert not r['passed']and 'survival seeded before its active handler'in r['errors']
 else:assert r['passed'],r
if __name__=='__main__':main()
