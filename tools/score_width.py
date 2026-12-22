"""Eight-character score storage and audited source-only integrity balancing."""
import re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
P1=0x9b30
P2=0x9b35
HIGH=0x940b
LEADERS=0x9b40
MAXIMUM=359999999

def validate(main,feature):
 if feature!={'player_addresses':[P1,P2],'high_address':HIGH,'leaderboard_address':LEADERS,
             'score_bytes':5,'maximum':MAXIMUM,'overflow':'wrap_to_zero'}:
  raise ValueError('Unreviewed eight-character scoring storage/range')
 from capacity import addresses
 guards={0x6c0:'11309b3a6296a7c81e35c9',0x755:'11a18721349b0e10',
         0x75f:'11218521399b0e10',0x769:'116186210f940e11',
         0x5f73:'c3'+addresses()['TUNE_NEW_GAME'].to_bytes(2,'little').hex(),
         0x4bc0:'3a0116',0x4cf0:'3a0f07',0x1428:'21f44a11409b012800edb0c9',
         # JP0796 makes07DB compensation unreachable;07DD remains star code.
         0x7c9:'0601e5216233fe0a380321d24dcfe1c39607'}
 for a,expected in guards.items():
  if main[a:a+len(bytes.fromhex(expected))]!=bytes.fromhex(expected):
   raise ValueError(f'Eight-character scoring entry/consumer changed at{a:04X}')
 for a,v in ((0x688,0x3a),(0x6d4,5),(0x6d7,7),(0x6d9,3),(0x70f,6),(0x1601,8)):
  if main[a]!=v:raise ValueError(f'Borrowed scoring constant changed at{a:04X}')
 return ['Eight-character scoring: P1/P2 five-byte9B30/9B35, high940B..0F, five score+initials records9B40..67; existing RAM/chips only',
         'Eight-character scoring: native point values unchanged, periodic life awards checked separately; numeric0..9 then A..Z;359999999 wraps to zero; borrowed constants retained']

def balance(main):
 changed=False
 # Command6's life-HUD target is inside the native attract additive range.
 # Retain its ADD, loop and conditional reset; update only the expected sum.
 expected=(-sum(main[0x560:0x660]))&255
 if main[0x1b81]!=expected:
  from survival import replace_db
  replace_db(ROOT/'src/gyruss-nova/asm/chips/gyrussk_1.asm',{0x1b81:expected})
  main[0x1b81]=expected;changed=True
 sites=((0x7db,'scoring/score-digits.asm','SCORE_MARS_LIFE_COMPENSATION'),
        (0x6dc,'scoring/score-apply.asm','SCORE_INTEGRITY_COMPENSATION'),
        (0x155c,'chips/gyrussk_1.asm','ENTRY_RESUME_STATE_BALANCE'),
        (0x1616,'scoring/score-leader-insert.asm','SCORE_LEADER_SUM_COMPENSATION'))
 for address,file,label in sites:
  if address==0x7db:value=(main[address]+0x40-sum(main[0x6e0:0x7e0]))&255
  elif address==0x6dc:
   value=0x2d
   for i in range(0x500,0x700):
    if i!=address:value^=main[i]
  elif address==0x155c:value=(main[address]+0x6c-sum(main[0x1556:0x15d6]))&255
  else:value=(main[address]+main[0x2e37]-sum(main[0x1550:0x1650]))&255
  if main[address]==value:continue
  path=ROOT/'src/gyruss-nova/asm'/file
  source,count=re.subn('('+label+r':\s+DB \$)[0-9A-F]{2}',lambda m:m[1]+f'{value:02X}',path.read_text())
  assert count==1,label
  path.write_text(source);main[address]=value;changed=True
 return changed
