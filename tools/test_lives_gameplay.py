"""Normal five-life DIP play to game over, with live HUD checks and captures."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
    out,v=current_build('gyruss-nova',True);run=out/'lives-gameplay';run.mkdir(exist_ok=True)
    script=ROOT/'tests/lives-gameplay.lua';target=run/'lives-gameplay.json';target.unlink(missing_ok=True)
    p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),
         '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo',
         '-seconds_to_run','310','-autoboot_delay','0','-autoboot_script',str(script),
         '-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram'),'-snapshot_directory',str(run/'snap')],
         cwd=run,env=os.environ,capture_output=True,text=True,timeout=240)
    write(run/'mame.log',p.stdout+p.stderr)
    assert p.returncode==0 and target.exists(),str(run/'mame.log')
    observed=json.loads(target.read_text());assert observed['passed'],observed
    assert sha(Path(v['archive']).read_bytes())==v['archive_sha256']
    write(out/'lives-gameplay.json',dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
          script_sha256=sha(script.read_bytes()),observations=observed,
          limits='Real coin/start and native five-life DIP, with one declared12340 score-RAM seed to qualify initials. No forced deaths, firing, PC/ROM writes or altered clocks. Checks five natural deaths, aligned yellow spare counts including zero on the last ship, game-over and initials HUD erasure. Not a timing or physical-hardware test; package checks skipped.'))
    print(observed,flush=True)

if __name__=='__main__':main()
