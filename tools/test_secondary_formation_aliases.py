"""All32 native secondary selections retain geometry, waits and fractions."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua
from formation_model import transform

def main():
 out,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
 program=(out/'cpu-main.bin').read_bytes();word=lambda a:int.from_bytes(program[a:a+2],'little')
 catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations'];cases=[]
 for selection in range(8):
  p=word(0x36ba+selection*3);row=program[0x36bc+selection*3]
  for batch in range(4):
   f=catalog[((row+1)&0xfc)+batch]
   for phase in range(4):
    for side in (0,1):
     records=transform(f['records'],('none','x','y','none')[phase])
     expected=[[(a+side*128)&255,r,w]for a,r,w in records]
     cases.append(dict(pointer=word(p+batch*2),row=row,batch=batch,phase=phase,side=side,records=f['records'],expected=expected))
 run=out/'secondary-formation-aliases';run.mkdir(exist_ok=True)
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
 result=run/'secondary-result.json';result.unlink(missing_ok=True)
 script=ROOT/'tests/secondary-formation-aliases.lua'
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','150','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_SECONDARY_CONFIG=str(fixture)),capture_output=True,text=True,timeout=180)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and result.exists(),str(run/'mame.log')
 evidence=json.loads(result.read_text());assert evidence['passed']and evidence['groups']==256,evidence
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),observations=evidence,limits='Declared physical-Z80 calls: all32 secondary selections,4 native wave phases,both cockpit sides. Original records reconstructed through storage aliases, with native waits and retained fractions. No added warnings.')
 write(out/'secondary-formation-aliases.json',report);print(report,flush=True)

if __name__=='__main__':main()
