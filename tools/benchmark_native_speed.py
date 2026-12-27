"""Compare identical native/scaled workloads in preserved source-built packages."""
import json,subprocess,argparse,os
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--before',type=Path,required=True);args=p.parse_args()
 out,v=current_build('gyruss-nova',True);before=args.before.resolve()
 binding=json.loads((before/'verification.json').read_text());script=ROOT/'tests/native-speed-benchmark.lua'
 # Formation-only builds share the 100% reference with both other modes.
 # Accelerated comparisons additionally require matching pose clocks.
 native=any(r.get('capacity_trial',{}).get('actor_dispatch') in ('native','formation') for r in (binding,v))
 profiles=(0,) if native else (0,129,194)
 cases=768*len(profiles)
 extra=ROOT/'tests/combat-state.lua'
 compare=v['capacity_trial'].get('actor_dispatch')=='native' and v['capacity_trial']['ordinary_movers']==12 and v['capacity_trial']['enemy_bullet_slots']==10
 results={}
 for name,archive in (('before',before/Path(binding['archive']).name),('after',Path(v['archive']))):
  run=out/f'native-speed-{name}';run.mkdir(exist_ok=True);target=run/'result.json';target.unlink(missing_ok=True)
  (run/'comparisons.txt').unlink(missing_ok=True)
  (run/'paired.json').unlink(missing_ok=True)
  digest=sha(archive.read_bytes());assert digest==(binding if name=='before'else v)['archive_sha256']
  process=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','200','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,NATIVE_ONLY=str(int(native)),GYRUSS_COMBAT_STATE=str(extra) if compare else ""),capture_output=True,text=True,timeout=180)
  write(run/'mame.log',process.stdout+process.stderr);assert process.returncode==0 and target.exists(),str(run/'mame.log')
  observed=json.loads(target.read_text());assert observed['passed']and len(observed['rows'])==cases,observed.keys()
  assert sha(archive.read_bytes())==digest
  pairs=json.loads((run/'paired.json').read_text())
  assert len(pairs)==448
  results[name]=dict(archive_sha256=digest,pairs=pairs,**observed)
 def state(r):return[(x['chance'],x['stage'],x['art'],x['profile'],x['frame'],x['state'])for x in r['rows']]
 assert state(results['before'])==state(results['after']),'Native actor/view bytes differ'
 groups=[]
 for chance in (False,True):
  for art in (0,1):
   for profile in profiles:
    row=dict(chance=chance,art=art,profile=profile)
    for name,result in results.items():
     values=[r['us']for r in result['rows']if(r['chance'],r['art'],r['profile'])==(chance,art,profile)]
     row[name+'_mean_us']=sum(values)/len(values);row[name+'_max_us']=max(values)
     row[name+'_lookups']=sum(r['vectors'] for r in result['rows'] if
         (r['chance'],r['art'],r['profile'])==(chance,art,profile))
    row['saved_mean_us']=row['before_mean_us']-row['after_mean_us'];groups.append(row)
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],before_source_sha256=binding['source_sha256'],before_archive_sha256=binding['archive_sha256'],script_sha256=sha(script.read_bytes()),cases=cases,profiles=profiles,groups=groups,limits='Identical actor-only fixtures; all24 actor/view bytes and restored real frame/subtick state agree. Six planets, regular/chance, both art modes, shared movement profiles. No frame-budget or hardware approval implied.')
 report['matched_updates']={}
 for old,new in zip(results['before']['pairs'],results['after']['pairs']):
  for field in ('kind','frame','state','fire','phase','eligible'):
   assert old[field]==new[field],(field,old,new)
 for kind in sorted({r['kind'] for r in pairs}):
  report['matched_updates'][kind]={}
  for name,result in results.items():
   us=[r['us']for r in result['pairs'] if r['kind']==kind]
   assert len(us)==64
   report['matched_updates'][kind][name+'_mean_us']=sum(us)/len(us)
 if not native and v['capacity_trial'].get('combined_entry_steps'):
  # This fixture starts on a live straight, timer 200, animation phase 0.
  # The first virtual frame is previous phase plus one, even across wrap.
  for row in results['after']['rows']:
   n=row['ticks'];rate=(4+(row['profile']&3))*(4+(row['profile']>>6) if row['chance'] else 4)
   first=row['frame']*rate//16+1
   due=any((first+k)%8==0 for k in range(n-1))
   assert row['vectors']==(n if due else 1),row
  report['combined']={str(n):sum(x['ticks']==n and x['vectors']==1 for x in results['after']['rows']) for n in (2,3)}
  assert all(report['combined'].values())
 if compare:
  a,b=[(out/f'native-speed-{key}'/'comparisons.txt').read_text().splitlines() for key in ('before','after')]
  assert len(a)==len(b)==2805
  for i,(x,y) in enumerate(zip(a,b)):
   assert x==y,(i,x,y)
  report['combat_state']=dict(script_sha256=sha(extra.read_bytes()),matched_lines=len(a),
      vector_cases=1536,appearance_cases=768,actor_batches=96,bullet_batches=32,parked_saves=4,travel_initializations=4,star_quotas=41)
 write(out/'native-speed-benchmark.json',report);print(json.dumps(report,indent=2),flush=True)
if __name__=='__main__':main()
