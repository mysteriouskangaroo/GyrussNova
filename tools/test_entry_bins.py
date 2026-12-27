"""Exhaustive retained-fraction/clock proof for source-defined entrance bins."""
import argparse,itertools,json,subprocess
from project import ROOT,current_build,sha,write
from entry_geometry import trajectory
from progression import CONFIG
from entry_formations import selected_arrow_offset

def active_profiles(document=None):
 rows=(document or json.loads(CONFIG.read_text()))['loops']
 return tuple(dict.fromkeys((r['formation_speed_percent'],r['bonus_speed_percent'])for r in rows))

def main():
 parser=argparse.ArgumentParser()
 parser.add_argument('--nova-model',action='store_true',help='Use only Nova source-built tables for the geometric model')
 args=parser.parse_args()
 # Nova's geometric proof needs only the two assembled CPU images. Keep the
 # legacy cross-tree report bound to its packaged candidate as before.
 out,v=current_build('gyruss-nova',require_package=not args.nova_model)
 original,reference=(out,v) if args.nova_model else current_build('originals')
 main=(original/'cpu-main.bin').read_bytes();sub=original/'cpu-sub-physical.bin'
 catalog=ROOT/'src/gyruss-nova/asm/formation-catalog.json'
 base=json.loads(catalog.read_text())['formations']
 profiles=active_profiles()
 formations=[dict(f,id=f['id']+48*p,test_entry=entry,test_speed=speed)
             for p,(entry,speed)in enumerate(profiles)for f in base];cases=[]
 for f in formations:
  for reverse in(0,1):
   for stream,i in enumerate((0,(len(f['records'])+1)//2)if f['paired']else(0,)):
    a,r,_=f['records'][i];a=(-a if reverse else a)&255;r^=reverse*128
    for phase in(range(4)if f['chance']else(0,)):
     model=dict(f,id=f['id']%48)
     path=list(itertools.islice(trajectory(main,sub.read_bytes(),model,a,r,phase,bonus_speed_percent=f['test_speed'],formation_speed_percent=f['test_entry']),128))
     offset=selected_arrow_offset(f,formation_speed_percent=f['test_entry'],bonus_speed_percent=f['test_speed'])
     cases.append(dict(id=f['id'],reverse=reverse,phase=phase,stream=stream,offset=offset*(-1 if r&128 else 1),inner=f['inner'],angles=[e['angle_fixed']for e in path],radii=[e['radius_fixed']for e in path]))
 run=out/'entry-bin-proof';run.mkdir(exist_ok=True)
 fixture=run/'fixture.json';write(fixture,dict(cases=cases,formations=[dict(id=f['id'],bins=f['entry_rotation_bins'])for f in formations]))
 result=run/'proof.json';result.unlink(missing_ok=True)
 proc=subprocess.run(['powershell','-NoProfile','-ExecutionPolicy','Bypass','-File',str(ROOT/'tools/Test-EntryBins.ps1'),'-Fixture',str(fixture),'-SubImage',str(sub),'-Output',str(result)],capture_output=True,text=True,timeout=900)
 write(run/'proof.log',proc.stdout+proc.stderr);assert proc.returncode==0,str(run/'proof.log')
 evidence=json.loads(result.read_text(encoding='utf-8-sig'));assert evidence['passed']
 expected=416*len(profiles)*16*256*256  # stream/sign/clock cases x rotations x both fraction axes
 if (not profiles or len(formations)!=48*len(profiles) or len(cases)!=416*len(profiles)
     or evidence['accepted_phase_cases']!=expected or evidence['center_bearing_steps']>1
     or evidence['outer_bearing_steps']>3 or evidence['max_arrow_error_degrees']>30):
  raise ValueError(f"Incomplete or inaccurate entrance proof. Expected {expected} phase cases.")
 report=dict(evidence,model_tree='gyruss-nova' if args.nova_model else 'originals',relative_profiles=profiles,source_sha256=v['source_sha256'],archive_sha256=v.get('archive_sha256'),reference_source_sha256=reference['source_sha256'],catalog_sha256=sha(catalog.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),validator_sha256=sha((ROOT/'tools/entry_bin_validation.cs').read_bytes()),limits='Independent source-built native vector/projection model. Every65536 retained fractional combination for all active Entry/Bonus pairs; all four bonus phases, both route signs, sixteen bins and both sprite centering modes. Both arrow and shape must intersect the sprite at the first gate tick. Direction error must be <=30 degrees against the next 16 native ticks. Native execution and live timing are separate.')
 write(out/('entry-bin-proof-nova.json' if args.nova_model else 'entry-bin-proof.json'),report)
 print({k:v for k,v in report.items()if k!='formations'},flush=True)

if __name__=='__main__':main()
