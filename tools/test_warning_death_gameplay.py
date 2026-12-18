"""Follow native death/READY after a visible-warning fixture, including late recolor."""
import os,json,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 b,v=current_build('gyruss-nova',True);archive=Path(v['archive']);runs=[];script=ROOT/'tests/warning-death-gameplay.lua'
 for recolor in (False,True):
  r=b/('warning-death-recolor'if recolor else'warning-death-visible');r.mkdir(exist_ok=True)
  target=r/'warning-death.json';target.unlink(missing_ok=True)
  p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','90','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(r/'cfg'),'-nvram_directory',str(r/'nvram'),'-snapshot_directory',str(r/'snap')],cwd=r,env=dict(os.environ,GYRUSS_WARNING_RECOLOR=str(int(recolor))),capture_output=True,text=True,timeout=120)
  write(r/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and target.exists(),str(r/'mame.log')
  observed=json.loads(target.read_text())
  runs.append(dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],observations=observed,runtime=str(r)))
 assert sha(archive.read_bytes())==v['archive_sha256']
 report=dict(passed=all(r['observations']['passed']for r in runs),runs=runs,script_sha256=sha(script.read_bytes()),limits='Real coin/start/joystick/fire inputs with one declared9000=F0 seed per scenario, only while a cue is visible. Recolor scenario additionally writes one owned color to6. Native death animation, READY and respawn then run normally; first-NMI erasure, absence of unowned residue, screenshots and measured NMI deadline are checked. Ordinary gameplay deaths are covered by the separate unseeded suites.')
 write(b/'warning-death-gameplay.json',report);print(report,flush=True);assert report['passed'],report
if __name__=='__main__':main()
