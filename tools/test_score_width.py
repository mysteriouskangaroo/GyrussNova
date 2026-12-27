"""Physical Z80 score boundaries, HUD/leaderboard rendering and insertion."""
import argparse,json,os,random
from project import ROOT,current_build,write,sha
from test_wave_music import run_mame
from test_three_warp_formations import lua
from score_width import MAXIMUM

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--quick',action='store_true');args=parser.parse_args()
 out,v=current_build('gyruss-nova',True);run=out/'score-width';run.mkdir(exist_ok=True)
 b=(out/'cpu-main.bin').read_bytes();cases=[]
 def bcd(a):return sum(((b[a+i]>>4)*10+(b[a+i]&15))*100**i for i in range(3))
 amounts={i:bcd(0x413d+3*i)for i in range(1,16)}
 values=[0,1,49,50,9999,99999,999499,999949,999999,1000000,9999999,10000000,99999999,100000000,109999999,259999999,349999999,359999499,MAXIMUM]
 rng=random.Random(1983)
 values+= [rng.randrange(MAXIMUM+1)for _ in range(30)]
 # The compact letter lookup must still draw every leading code0..35.
 values+= [i*10000000+1234567 for i in range(36)]
 for player in(0,1):
  for n in values:
   for command,amount in amounts.items():
    expected=(n+amount)%(MAXIMUM+1)
    for high in(0,n,MAXIMUM):cases.append(dict(kind='award',player=player,score=n,other=123456789,high=high,command=command,expected=expected))
 for n in values:
  for entry,ram,address,color in((0x755,0x9b30,0x87a1,16),(0x75f,0x9b35,0x8521,16),(0x769,0x940b,0x8661,17)):
   cases.append(dict(kind='draw',score=n,entry=entry,ram=ram,address=address,color=color))
 leaders=[359999999,150000000,99999999,10000000,10000]
 for player in(0,1):
  for score in values+leaders:
   rank=next((i for i,n in enumerate(leaders)if score>=n),None)
   expected=[dict(score=n,initials=[0x41+i]*3)for i,n in enumerate(leaders)]
   if rank is not None:expected.insert(rank,dict(score=score,initials=[0x83]*3));expected=expected[:5]
   cases.append(dict(kind='insert',player=player,score=score,leaders=leaders,qualifies=rank is not None,rank=rank or 0,expected=expected))
 cases.append(dict(kind='new',leaders=leaders,high=MAXIMUM))
 # Include the reported 41 in first place, blank defaults and the ALL marker.
 tags=[41,97,96,1,0]+list(range(1,96))
 for i in range(0,len(tags),5):
  cases.append(dict(kind='rows',leaders=leaders,colors=[1,0,15,13,14],stages=tags[i:i+5]))
 for player in(0,1):
  # Each saved milestone is the last paid multiple of the selected interval.
  # Test just before, on, and past it, including a repeated check and rollover.
  def milestone(n):
   k=n//1000%100
   return (k//10)*16+k%10
  for dip in range(4):
   step=dip*25000
   for n in (1,2,3,4,5,8,13,20,39,40,41,133,1333,4800):
    target=n*(step or 25000)
    for delta in (-50,0,50,9950):
     for paid in ([False,True] if delta>=0 else [False]):
      previous=(target if paid else target-step) if step else 0
      award=bool(step and not paid and delta>=0)
      cases.append(dict(kind='life',player=player,dip=dip,score=(target+delta)%(MAXIMUM+1),
                        flag=milestone(previous),award=award,expected=milestone(previous+step*award)))
 if args.quick:cases=[c for c in cases if c['kind']!='award']
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
 target=run/'score-width.json';target.unlink(missing_ok=True)
 binding=run_mame('gyruss-nova',run,ROOT/'tests/score-width.lua',{'GYRUSS_SCORE_CONFIG':str(fixture)})
 observed=json.loads(target.read_text());assert observed['passed']and observed['cases']==len(cases),observed
 write(out/'score-width.json',dict(binding,observations=observed,fixture_sha256=sha(fixture.read_bytes()),limits='Declared RAM/PC fixtures execute packaged Z80 score, high-score, display, insertion and new-game routines. Separate real-input play/timing tests required.'))
 print(observed,flush=True)

if __name__=='__main__':main()
