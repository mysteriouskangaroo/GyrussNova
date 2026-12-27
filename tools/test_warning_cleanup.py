"""Physical Z80 cancellation/color-takeover/reset fixtures for warning tiles."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
 out,v=current_build('gyruss-nova',True);archive=Path(v['archive']);cases=[]
 states=((3,7,0xf0),(3,7,0xb4),(3,3,0),(3,4,0xfe),(3,8,255),(3,18,255),(0,7,255))
 for name,entry,drains in (('nmi',0x280,1),('dispatch',0x1136,1),('gate',0x565a,0),('reset',0x56e7,0)):
  for mode,state,player in states:
   for count in (2,4):
    for recolor in (False,True):
     cells=[]
     for i in range(count):
      address=0x84e0+(i*17)%0x200;code=(1,0x74,4,0x9a)[i]
      old=0x83 if i%2==0 else 0x55;oldcolor=(i*3)%16;color=6 if recolor else (0x21 if i%2==0 else 0x2f)
      overwritten=i==count-1
      cells.append(dict(address=address,old=old,oldcolor=oldcolor,code=code,actualcode=0x56 if overwritten else code,color=color,
                        expectedcode=0x56 if overwritten else old,expectedcolor=color if recolor else oldcolor))
     cases.append(dict(path=name,entry=entry,drains=drains,mode=mode,state=state,player=player,count=count,pending=3,cells=cells,preserve_af=name=='reset'))
 for poisoned in (0,2,4,255):
  cases.append(dict(path='cold',entry=0x471,drains=0,mode=0,state=0,player=0,count=poisoned,pending=3,cells=[],preserve_af=True))
 # Native tile/color writes beneath a live paired cue must not erase half the
 # cue. Capture the new underlay, repaint all parts, then restore it on cancel.
 for count in (2,4):
  for blink in (0x21,0x2f):
   for recolor in (False,True):
    cells=[]
    for i in range(count):
     address=0x85f3+32*i;code=(1,0x74,4,0x9a)[i]
     cells.append(dict(address=address,old=0x55,oldcolor=i,code=code,actualcode=0x83,
                       color=6 if recolor else blink,expectedcode=code,expectedcolor=0x21,
                       cancelcode=0x83,cancelcolor=6 if recolor else i))
    cases.append(dict(path='live-overwrite',entry=0x280,drains=1,mode=3,state=7,player=255,
                      count=count,pending=0,cells=cells,preserve_af=False,live=True))
 # Reproduce one disappearing part: a tile-only erase of the last cell, a
 # color-only write to the first cell, and untouched middle cells in a pair.
 for count in (2,4):
  cells=[]
  for i in range(count):
   code=(1,0x74,4,0x9a)[i];erased=i==count-1;recolored=i==0
   cells.append(dict(address=0x85f3+32*i,old=0x55,oldcolor=i,code=code,
                     actualcode=0x83 if erased else code,color=6 if recolored else 0x2f,
                     expectedcode=code,expectedcolor=0x21,
                     cancelcode=0x83 if erased else 0x55,cancelcolor=6 if recolored else i))
  cases.append(dict(path='live-mixed-writes',entry=0x280,drains=1,mode=3,state=7,player=255,
                    count=count,pending=0,cells=cells,preserve_af=False,live=True))
 # Both stream bearings straddle zero. The frame clock alone selects
 # the shade for every cell, even while aiming and firing across the wrap.
 for count in (2,4):
  for frame in (0,7,8,15,16,255):
   gold=0x21 if frame&8 else 0x2f
   for aim in (254,255,0,1,2):
    cells=[dict(address=0x85f3+32*i,old=0x55,oldcolor=i,code=i+1,actualcode=i+1,
                color=0x2f if gold==0x21 else 0x21,expectedcode=i+1,expectedcolor=gold,
                cancelcode=0x55,cancelcolor=i) for i in range(count)]
    cases.append(dict(path='pulse',entry=0x280,drains=1,mode=3,state=7,player=255,aim=aim,
                      frame=frame,count=count,pending=0,cells=cells,preserve_af=False,live=True))
 run=out/'warning-cleanup';run.mkdir(exist_ok=True);fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
 result=run/'result.json';result.unlink(missing_ok=True);script=ROOT/'tests/warning-cleanup.lua'
 p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','100','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_CLEANUP_CONFIG=str(fixture)),capture_output=True,text=True,timeout=120)
 write(run/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and result.exists(),str(run/'mame.log')
 evidence=json.loads(result.read_text());assert evidence['passed']and evidence['cases']==len(cases),evidence
 assert sha(archive.read_bytes())==v['archive_sha256']
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),observations=evidence,limits='Declared RAM fixtures execute shipping reset/NMI code. Live tile/color overwrites are retained beneath a fully repainted cue, then restored on cancellation. Cold initialization reads no uninitialized ownership. NMI drain exactly once; direct resets do not drain. Separate live death/READY and geometry/gameplay tests required.')
 write(out/'warning-cleanup.json',report);print(report,flush=True)
if __name__=='__main__':main()
