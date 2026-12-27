"""Actual shot traversal across parked, formation and added routed targets."""
import json
from project import ROOT,current_build,write,sha
from test_wave_music import run_mame
from test_three_warp_formations import lua

def main():
 out,v=current_build('gyruss-nova',True);run=out/'collision-motion';run.mkdir(exist_ok=True)
 cases=[]
 targets=[('parked-inner',0x90b0,0x9860,0,240,0),('parked-middle',0x9170,0x9890,12,216,0),('parked-outer',0x9230,0x98c0,24,192,0)]
 targets += [(name,actor,view,0,160,speed)for name,actor,view in(('formation',0x9010,0x9810),('added-attacker',0x9e00,0x9e80))for speed in(-5,-4,-3,-2,-1,0,1,2)]
 targets += [(f'formation-slot{i}',0x9010+i*16,0x9810+i*8,i,160,-2)for i in range(1,10)]
 targets += [(f'private-slot{i}',0x9e00+i*16,0x9e80+i*8,i,160,-2)for i in range(1,2)]
 for name,actor,output,id,radius,speed in targets:
  for phase in(0,1):
   for double in(False,True):
    width={'parked-inner':10,'parked-middle':8,'parked-outer':6}.get(name)
    offsets=(0,30)
    if not double and speed==0:
     offsets+=(width,-width,width+1,-width-1) if width else (6,)
    for offset in offsets:
     for slot in (range(3)if speed==0 else (0,)):
      cases.append(dict(name=f'{name}/speed{speed}/phase{phase}/double{double}/offset{offset}/slot{slot}',expect_hit=offset==0 or bool(width and not double and abs(offset)<=width),actor=actor,output=output,id=id,radius=radius,speed=speed,phase=phase,double=double,offset=offset,slot=slot))
 # A parked miss must leave the original shot radius in L for the mover
 # sweep, even when the ring selector subtracts a nonzero oscillator offset.
 for actor,output in ((0x9010,0x9810),(0x9e00,0x9e80),(0x9e10,0x9e88)):
  for ring_offset in (233,245,1):
   for phase in (0,1):
    for double in (False,True):
     for offset in (0,30):
      cases.append(dict(name=f'routed-fallback/{actor:04x}/ring{ring_offset}/phase{phase}/double{double}/offset{offset}',
                        actor=actor,output=output,id=0,radius=160,speed=-2,phase=phase,double=double,offset=offset,slot=0,ring_offset=ring_offset))
 assert len(cases)==468
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
 script=ROOT/'tests/collision-motion.lua';digest=sha(script.read_bytes());(run/'result.json').unlink(missing_ok=True)
 binding=run_mame('gyruss-nova',run,script,{'GYRUSS_COLLISION_MOTION_CONFIG':str(fixture)},seconds=700)
 observed=json.loads((run/'result.json').read_text())
 assert sha(script.read_bytes())==digest
 write(out/'collision-motion.json',dict(binding,observations=observed,fixture_sha256=sha(fixture.read_bytes()),limits='Declared straight target paths with packaged590E dispatch and204A projectile motion. Both frame phases, all3 volleys, single/paired, inner/middle/outer parked bands, native/private movers, angular misses. Separate live/timing tests required.'))
 print(observed,flush=True);assert observed['passed'],observed

if __name__=='__main__':main()
