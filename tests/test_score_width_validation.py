"""Reject misconfigured score storage and borrowed constants in source builds."""
import json,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from score_width import validate

class ScoreWidthValidation(unittest.TestCase):
 def setUp(self):
  self.main=bytearray((ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes())
  self.feature=json.loads((ROOT/'src/gyruss-nova/asm/manifest.json').read_text())['features']['eight_character_scores_v1']
 def test_storage_and_overflow_contract(self):
  validate(self.main,self.feature)
  for field,value in (('score_bytes',4),('overflow','saturate'),('high_address',0x9410),('maximum',99999999)):
   with self.subTest(field=field),self.assertRaises(ValueError):validate(self.main,dict(self.feature,**{field:value}))
 def test_native_consumer_and_borrowed_byte_mutations_rejected(self):
  for address in(0x6c1,0x75a,0x76e,0x6d4,0x6d7,0x6d9,0x70f,0x1601,0x1633,0x4bc1,0x4cf0,0x5f74):
   bad=bytearray(self.main);bad[address]^=1
   with self.subTest(address=hex(address)),self.assertRaises(ValueError):validate(bad,self.feature)

if __name__=='__main__':unittest.main()
