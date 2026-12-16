"""Two-player high-valued scores under native deaths, turns and real inputs."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 out,v=current_build('gyruss-nova',True);r=out/'score-width-gameplay';r.mkdir(exist_ok=True)
 target=r/'score-width-gameplay.json';target.unlink(missing_ok=True);script=ROOT/'tests/score-width-gameplay.lua'
 p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','150','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(r/'cfg'),'-nvram_directory',str(r/'nvram'),'-snapshot_directory',str(r/'snap')],cwd=r,env=os.environ,capture_output=True,text=True,timeout=240)
 write(r/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and target.exists(),str(r/'mame.log')
 observed=json.loads(target.read_text());assert observed['passed'],observed
 assert sha(Path(v['archive']).read_bytes())==v['archive_sha256']
 write(out/'score-width-gameplay.json',dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),observations=observed,runtime=str(r),limits='Real two-player inputs and native score packets/deaths/turns, with one declared score-RAM seed and0400 redraw packet. No shipping injection or physical-hardware timing proof.'))
 print(observed,flush=True)

if __name__=='__main__':main()
