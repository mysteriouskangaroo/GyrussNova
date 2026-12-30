"""Independently replay native routes/projection against shipped Z80 prediction."""
import json,os,subprocess,math
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua
from entry_geometry import trajectory,is_entry,marker_box
from entry_formations import arrow_index,profile
from progression import CONFIG,encode

def main():
 out,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
 main=(out/'cpu-main.bin').read_bytes();sub=(out/'cpu-sub-physical.bin').read_bytes()
 document=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text());catalog=document['formations']
 cases=[];max_radius=max_ticks=0;max_arrow_error=0;arrow_styles=set();bearings=set()
 settings=json.loads(CONFIG.read_text());pairs={}
 for row,cache in zip(settings['loops'],encode(settings)):
  pairs.setdefault((row['formation_speed_percent'],row['bonus_speed_percent']),cache)
 variants=[(entry,bonus,cache)for(entry,bonus),cache in pairs.items()]
 for f in [dict(f,test_entry=entry,test_speed=bonus,test_cache=cache)for entry,bonus,cache in variants for f in catalog]:
  for i in ((0,(len(f['records'])+1)//2)if f['paired']else(0,)):
   for angle in sorted({(((-f['records'][i][0] if reverse else f['records'][i][0])+rotation)&255) for rotation in f['entry_rotation_bins']for reverse in (0,128)}):
    for reverse in (0,128):
     for parity in (range(4)if f['chance']else(0,)):
      route=f['records'][i][1]^reverse
      af=(angle*7+route*3)&255;rf=(angle*11+f['id']*17)&255
      wait=f['records'][i][2]+parity
      path=trajectory(main,sub,f,angle,route,0,bonus_speed_percent=f['test_speed'],formation_speed_percent=f['test_entry'])
      e=next(point for point in path if is_entry(sub,f,point))
      from entry_geometry import warning_cells
      _,_,e['address']=warning_cells(marker_box(sub,f,e),inner=f['inner'],
          low_curl_route=route if f['id'] in (13,15) else None)
      # Exact sprite/cell crossing is verified by the separate all-fraction
      # proof; this test compares the native predictor's radial sample output.
      for _ in range(16):endpoint=next(path)
      def native_point(point):
       a=point['angle'];r=sub[point['radius']]
       return tuple((r*sub[p+2*a+1]//256)*(-1 if sub[p+2*a]&128 else 1)for p in (0x400,0x600))
      x,y=native_point(e);xx,yy=native_point(endpoint)
      assert (xx,yy)!=(x,y),'No measurable direction in16 native movement frames'
      actual=math.atan2(yy-y,xx-x)*128/math.pi
      speeds=dict(formation_speed_percent=f['test_entry'],bonus_speed_percent=f['test_speed'])
      index=arrow_index(f,e['angle'],route,**speeds)
      error=abs((index%16*16-actual+128)%256-128)*360/256
      selected=angle in {(((-f['records'][i][0]if reverse else f['records'][i][0])+rotation)&255)for rotation in f['entry_rotation_bins']}
      if selected:
       # Exact retained-fraction crossing/direction is covered by the independent
       # exhaustive proof. This fixture compares physical predictor output.
       max_arrow_error=max(max_arrow_error,error);arrow_styles.add(index//16);bearings.add(index%16)
      assert e['tick']<64
      if 12<=f['id']<16:assert sub[e['radius']]==(15 if f['id']%2 else 16)
      elif f['inner']:assert sub[e['radius']]==(19 if f['paired'] else 15)
      if not f['inner']:
       max_radius=max(max_radius,e['radius']);max_ticks=max(max_ticks,e['tick'])
      cases.append(dict(id=f['id'],stage=(f['id']%24//4)*4+(3 if f['chance']else 0),chance=f['chance'],inner=f['inner'],paired=f['paired'],cache=f['test_cache'],profile=profile(f,**speeds),angle=angle,route=route,parity=parity,wait=wait,af=af,rf=rf,expected=e['address'],arrow=document['arrow_codes'][index]))
      # A mixed-stage regular group uses its ordinary path and arrow even
      # though the game is now in chance mode. Check each randomized source.
      if f['id'] in (0,4,8,9,12,13,16,18):
       cases.append(dict(cases[-1],stage=3,chance=True))
 assert max_radius<45 and max_ticks<64
 run=out/'entry-warning-origin-test';run.mkdir(exist_ok=True)
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
 result=run/'origin-result.json';result.unlink(missing_ok=True)
 script=ROOT/'tests/entry-warning-origin.lua'
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','4000','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_ORIGIN_CONFIG=str(fixture)),capture_output=True,text=True,timeout=900)
 write(run/'mame.log',proc.stdout+proc.stderr)
 assert proc.returncode==0 and result.exists(),str(run/'mame.log')
 evidence=json.loads(result.read_text());assert evidence['passed']and evidence['checks']==len(cases),evidence
 assert arrow_styles=={0,1} and bearings==set(range(16))
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),cases=len(cases),max_outer_radius_index=max_radius,max_approach_frames=max_ticks,first_radial_sample_arrow_diagnostic_degrees=max_arrow_error,arrow_styles=sorted(arrow_styles),bearings=len(bearings),limits='Independent native fixed-point/renderer replay vs physical Z80 origin and per-formation arrow for all streams, selected discrete bins, both route signs and all four bonus phases for every active Entry/Bonus pair. Raw first-radial-sample angle is a diagnostic; the separate exhaustive bin proof establishes the30-degree bound at the same actual sprite/cell crossing for every retained fractional start. Complete native path replay and live rendered arrivals/NMI checks remain separate.')
 write(out/'entry-warning-origins.json',report);print(report,flush=True)

if __name__=='__main__':main()
