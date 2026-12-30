import json,math,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(1,str(ROOT/'tools'))
from formation_model import transform
from entry_formations import arrows,encode_glyph,preview
from entry_geometry import warning_cells
from export_graphics import tile

class EntryFormationsTests(unittest.TestCase):
 def test_explicit_directions_follow_primary_gate_sweep(self):
  from entry_formations import direction_reversal
  catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
  for f in catalog:
   for flip in ('none','x','y','xy'):
    for direction in ('clockwise','counterclockwise'):
     reverse=direction_reversal(f,direction,flip=flip)
     for rotation in (0,1,64,127,255):
      records=transform(f['records'],flip,rotation=rotation,reverse=reverse)
      offset=(1 if f['direction_reference_clockwise'] else -1)*(-1 if records[0][1]&128 else 1)
      self.assertEqual(offset>0,direction=='clockwise')
      # Direction reflects the entire batch, preserving waits and low route IDs.
      for old,new in zip(f['records'],records):
       self.assertEqual(old[1]&127,new[1]&127);self.assertEqual(old[2],new[2])
   for sample in (False,True):
    self.assertEqual(direction_reversal(f,'random',flip='x',random_reverse=sample),sample)
  with self.assertRaises(ValueError):direction_reversal(catalog[0],'unknown')
 def test_complete_rotation_and_direction_geometry(self):
  records=[(a,a,255-a)for a in range(256)]
  for reverse in (False,True):
   for rotation in range(256):
    got=transform(records,rotation=rotation,reverse=reverse)
    for (a,r,d),(b,s,e)in zip(records,got):
     self.assertEqual(b,((-a if reverse else a)+rotation)&255)
     self.assertEqual(s,r^(128 if reverse else 0));self.assertEqual(d,e)
 def test_preview_footprints_and_glyph_encoding(self):
  catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
  for f in catalog:
   self.assertEqual(len(encode_glyph(f['glyph'])),16)
   base=catalog[f['storage_id']]
   self.assertEqual(transform(base['records'],rotation=f['storage_rotation'],reverse=f['storage_reverse']),[tuple(r)for r in f['records']])
   self.assertIn(f['icon_family'],('pincer','fan','column','sweep','zigzag','cross'))
  for x in range(-15,224):
   for y in range(256):
    shape,arrow,packed=warning_cells((x,y,x+15,min(255,y+15)))
    self.assertEqual(abs(shape-arrow),32)
    self.assertEqual(packed&0xbfff,max(shape,arrow))
    self.assertEqual(bool(packed&0x4000),arrow>shape)
    self.assertTrue(all(2<=(cell-0x8400)//32<=29 and cell%32>=3 for cell in (shape,arrow)))
  self.assertEqual(len(arrows()),32)
  self.assertEqual(len({bytes(encode_glyph(a))for a in arrows()}),32)
 def test_preview_keeps_paired_arrows_in_separate_cells(self):
  doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
  main=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
  sub=(ROOT/'src/gyruss-nova/build/cpu-sub-physical.bin').read_bytes()
  shared=0
  for f in doc['formations']:
   for rotation in (0,63,127,255):
    for reverse in (False,True):
     items=preview(f,main=main,sub=sub,rotation=rotation,reverse=reverse,arrow_codes=doc['arrow_codes'])
     cells=[a for item in items for a in (item['address'],item['arrow_address'])]
     self.assertEqual(len(cells),len(set(cells)))
     self.assertTrue(all(0x8400<=a<0x8800 for a in cells))
     self.assertTrue(all(item['glyph']==f['glyph_code'] and item['arrow']in doc['arrow_codes']for item in items))
     shared+=int(items[0].get('shared_badge',False))
  # The closer outer gate separates the real catalog samples. Exercise the
  # collision case explicitly with two streams on the same native path.
  f=dict(doc['formations'][0]);f['records']=[f['records'][0][:]for _ in f['records']]
  items=preview(f,main=main,sub=sub)
  self.assertTrue(all(item.get('shared_badge')for item in items))
  self.assertEqual(len({a for item in items for a in(item['address'],item['arrow_address'])}),4)
 def test_inner_route_variants_cross_the_yellow_cell(self):
  # The whole stream must pass through its cue, including non-leader routes.
  from entry_geometry import trajectory
  doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
  main=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
  sub=(ROOT/'src/gyruss-nova/build/cpu-sub-physical.bin').read_bytes()
  checks=0
  for f in doc['formations']:
   if not f['inner']:continue
   second=(len(f['records'])+1)//2
   for rotation in range(0,256,16):
    for reverse in (False,True):
     cues=preview(f,main=main,sub=sub,rotation=rotation,reverse=reverse)
     for j,(angle,route,wait)in enumerate(transform(f['records'],rotation=rotation,reverse=reverse)):
      cue=cues[int(f['paired']and j>=second)]
      wx=232-((cue['address']-0x8400)//32)*8;wy=cue['address']%32*8
      parity=(wait+wait//4)&1 if f['chance']else 0
      crossed=False
      for point in trajectory(main,sub,f,angle,route,parity):
       # Only the first small outward approach counts, never a later loop.
       if sub[point['radius']]>32:break
       if point['box']is None:continue
       left,top,right,bottom=point['box']
       if all(max(wx-right,left-(wx+7),wy-(bottom-shift),(top-shift)-(wy+7),0)==0 for shift in (0,4)):
        crossed=True;break
      self.assertTrue(crossed,(f['id'],j,rotation,reverse))
      checks+=1
  self.assertEqual(checks,4096)
 def test_all_regular_and_bonus_arrows_mark_the_first_crossing(self):
  asm=ROOT/'src/gyruss-nova/asm'
  catalog=json.loads((asm/'formation-catalog.json').read_text())['formations']
  main=(asm.parent/'build/cpu-main.bin').read_bytes()
  sub=(asm.parent/'build/cpu-sub-physical.bin').read_bytes()
  sides=set()
  for f in catalog:
   for rotation in f['entry_rotation_bins']:
    for reverse in (False,True):
     cues=preview(f,main=main,sub=sub,rotation=rotation,reverse=reverse)
     cells=set()
     for cue in cues:
      if f['inner'] and f['paired']:
       # The 16px single-stream gate forces one Neptune tile off its ship.
       self.assertIn(f['id'], (0,1,2,3,32,34))
       self.assertEqual((sub[cue['entry']['radius']],cue['entry']['tick']),
                        (19,51 if f['chance'] else 32), (f['id'],rotation,reverse))
      arrow=cue['arrow_address']
      shape=cue['address']
      cells.update((arrow,shape))
      sides.add(arrow-shape)
      left,top,right,bottom=cue['entry']['box']
      for address in (arrow,shape):
       col,row=divmod(address-0x8400,32)
       x,y=232-8*col,8*row
       for shift in (0,4):
        self.assertTrue(x<=right and x+7>=left and y<=bottom-shift and y+7>=top-shift,
                        (f['id'],rotation,reverse,address,x,y,left,top,shift))
     self.assertEqual(len(cells),2*len(cues))
  self.assertEqual(sides,{-32,32})
 def test_jupiter_and_mars_ships_cross_arrow_center_on_first_outward_pass(self):
  from entry_geometry import is_entry,trajectory
  asm=ROOT/'src/gyruss-nova/asm'
  catalog=json.loads((asm/'formation-catalog.json').read_text())['formations']
  main=(asm.parent/'build/cpu-main.bin').read_bytes()
  sub=(asm.parent/'build/cpu-sub-physical.bin').read_bytes()
  for f in catalog[12:20]:
   self.assertTrue(f['inner'] and not f['paired'])
   for rotation in range(0,256,16):
    for reverse in (False,True):
     cue,=preview(f,main=main,sub=sub,rotation=rotation,reverse=reverse)
     col,row=divmod(cue['arrow_address']-0x8400,32)
     x,y=232-8*col,8*row
     # Check every route in the stream, including the trailing ships.
     for angle,route,_ in set(transform(f['records'],rotation=rotation,reverse=reverse)):
      exit_point=next(p for p in trajectory(main,sub,f,angle,route) if is_entry(sub,f,p))
      # The later bend at radius 24 could also overlap a correct
      # bounding box, but it is far from where the ships first emerge.
      self.assertEqual((sub[exit_point['radius']],exit_point['tick']),
                       (15,17) if f['id']>=16 else (15,25) if f['id']%2 else (16,28))
      left,top,right,bottom=exit_point['box']
      for shift in (0,4):
       self.assertTrue(left<=x+3 and x+4<=right and top-shift<=y+3 and y+4<=bottom-shift,
                       (f['id'],rotation,reverse,angle,route,shift))
 def test_low_curl_arrow_leads_the_d_in_both_directions(self):
  from itertools import islice
  from entry_geometry import trajectory
  asm=ROOT/'src/gyruss-nova/asm'
  catalog=json.loads((asm/'formation-catalog.json').read_text())['formations']
  main=(asm.parent/'build/cpu-main.bin').read_bytes()
  sub=(asm.parent/'build/cpu-sub-physical.bin').read_bytes()
  lower_left=set()
  for ident in (13,15):
   f=catalog[ident]
   for rotation in range(0,256,16):
    for reverse in (False,True):
     cue,=preview(f,main=main,sub=sub,rotation=rotation,reverse=reverse)
     angle,route,_=transform(f['records'],rotation=rotation,reverse=reverse)[0]
     tick=cue['entry']['tick']
     path=list(islice(trajectory(main,sub,f,angle,route),tick,tick+17))
     def tile_x(addr):return 232-8*((addr-0x8400)//32)
     ax=tile_x(cue['arrow_address'])
     sx=tile_x(cue['address'])
     self.assertEqual(abs(ax-sx),8)
     self.assertEqual(len(path),17)
     for step,point in enumerate(path):
      # The 16px ship center relative to an 8px tile center.
      x=point['box'][0]+4
      self.assertLessEqual(abs(x-ax),abs(x-sx),(ident,rotation,reverse,step))
     if 64<=cue['entry']['angle']<128:
      lower_left.add((ident,route>>7,rotation))
      self.assertEqual(ax<sx,not bool(route&128))
      # In this quadrant the arrowhead itself intersects the first
      # crossing in both sprite centering modes, including carry.
      theta=(cue['arrow']%16)*math.pi/8
      bend=1 if cue['arrow']<16 else -1
      tx=ax+round(3.5+2.5*math.cos(theta)+0.5*bend*math.sin(theta))
      ty=(cue['arrow_address']%32)*8+round(3.5+2.5*math.sin(theta)-0.5*bend*math.cos(theta))
      for frac in (0,255):
       point=next(islice(trajectory(main,sub,f,angle,route,angle_fraction=frac),tick,None))
       l,t,r,b=point['box']
       self.assertTrue(l<=tx<=r and t<=ty<=b-4,(ident,rotation,reverse,frac))
  self.assertEqual(len(lower_left),16)

 def test_bonus_starts_clear_both_sides_and_keep_independent_direction(self):
  from collections import Counter
  from entry_formations import rotation_for_sample
  from entry_geometry import first_entry
  formations=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
  main=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
  sub=(ROOT/'src/gyruss-nova/build/cpu-sub-physical.bin').read_bytes()
  for f in formations:
   pattern=f['id']
   if pattern<40:
    for value in range(256):
     self.assertEqual(rotation_for_sample(pattern,value),value&0xf0)
    continue
   self.assertEqual(len(f['allowed_rotations']),8)
   for reverse in (0,1):
    choices=Counter(rotation_for_sample(pattern,value) for value in range(reverse,256,2))
    self.assertEqual(choices,{angle:16 for angle in f['allowed_rotations']})
    for angle in choices:
     self.assertIn(angle^128,choices)
     for a,r,_ in f['records'][::5]:
      start=(angle+(-a if reverse else a))&255
      box=first_entry(main,sub,f,start,r^(reverse<<7))['box']
      self.assertTrue(0<=box[0] and box[2]<224,(pattern,angle,reverse,box))

 def test_regular_symbols_and_full_sixteen_rotation_proof_grid(self):
  from entry_formations import ROTATION_BINS
  doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
  kinds={}
  for f in doc['formations']:
   self.assertEqual(f['entry_rotation_bins'],list(ROTATION_BINS))
   self.assertEqual(f['entry_rotation_bins'][-1]+16,256)
   if f['chance']:
    self.assertEqual(f['icon_variant'],0)
   else:
    value=(f['glyph_code'],bytes(encode_glyph(f['glyph'])))
    self.assertEqual(kinds.setdefault(f['formation_type'],value),value)
  self.assertEqual(len(kinds),10)
  self.assertEqual(len({value[0]for value in kinds.values()}),10)
  self.assertEqual(len({value[1]for value in kinds.values()}),10)
 def test_bonus_symbols_follow_route_pairs_across_planets(self):
  from entry_formations import bonus_icon_index, flags, profile
  from generate_warning_art import icon_banks
  doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
  formations=doc['formations']
  regular,bonus=icon_banks(formations)
  self.assertFalse(set(bonus)&(set(regular)|set(doc['arrow_codes'])))
  self.assertEqual(len(set(bonus)),12)
  for f in formations[24:]:
   # 046B strips the safe-start offset before the layout is published.
   layout=flags(f) if f['id']<40 else flags(f)&~5
   slot=(profile(f)&7)+(layout&4)
   self.assertEqual(slot,bonus_icon_index(f))
   self.assertEqual(bonus[slot],f['glyph_code'])
   self.assertEqual(f['glyph'],formations[f['id']^2]['glyph'])
   self.assertNotEqual(f['glyph'],formations[f['id']^1]['glyph'])
 def test_glyph_layout_round_trip_matches_rot90_display(self):
  catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
  for pixels in [f['glyph']for f in catalog]+arrows():
   raw=encode_glyph(pixels)+bytes(8192-16)
   decoded=tile(raw,0)
   displayed=[[decoded[7-x][y]for x in range(8)]for y in range(8)]
   self.assertEqual(displayed,pixels)
 def test_invalid_rotation_controls(self):
  for r in (-1,256,True):
   with self.assertRaises(ValueError):transform([],rotation=r)
  with self.assertRaises(ValueError):transform([],reverse=1)

if __name__=='__main__':unittest.main()
