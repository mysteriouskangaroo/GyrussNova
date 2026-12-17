"""Capture native reset branches during prolonged attract and initials entry."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,write,sha
from test_three_warp_formations import lua

def main():
 p=argparse.ArgumentParser();p.add_argument('scenario',choices=('idle','initials'));p.add_argument('--frames',type=int,default=40000);a=p.parse_args()
 out,v=current_build('gyruss-nova',True);run=out/f'stability-{a.scenario}';run.mkdir(exist_ok=True)
 image=(out/'cpu-main.bin').read_bytes()
 branches=[i for i in range(len(image)-2)if image[i]in(0xc2,0xca,0xda,0xd2,0xe2,0xea,0xf2,0xfa,0xc3)and int.from_bytes(image[i+1:i+3],'little')in(0,0x4ea,0x66,0x7ff,0xfab,0x1845,0x1892,0x42fe,0x4876)]
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(scenario=a.scenario,frames=a.frames,branches=branches))+'\n')
 script=ROOT/'tests/stability.lua';archive=Path(v['archive']);digest=sha(script.read_bytes())
 (run/'result.json').unlink(missing_ok=True)
 command=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run',str(a.frames//60+10),'-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')]
 proc=subprocess.run(command,cwd=run,env=dict(os.environ,GYRUSS_STABILITY_CONFIG=str(fixture)),capture_output=True,text=True,timeout=300)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 observed=json.loads((run/'result.json').read_text())
 assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==v['archive_sha256']
 write(out/f'stability-{a.scenario}.json',dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=digest,observations=observed))
 print(observed,flush=True)
 assert observed['resets']==0,observed['last_branches']
 if a.scenario=='initials':assert observed['initials_entered']and observed['initials_finished']and observed['initials_confirmations']==3,observed

if __name__=='__main__':main()
