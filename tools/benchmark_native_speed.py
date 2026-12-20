"""Compare identical native/scaled workloads in preserved source-built packages."""
import json,subprocess,argparse
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--before',type=Path,required=True);args=p.parse_args()
 out,v=current_build('gyruss-nova',True);before=args.before.resolve()
 binding=json.loads((before/'verification.json').read_text());script=ROOT/'tests/native-speed-benchmark.lua'
 results={}
 for name,archive in (('before',before/'gyruss.7z'),('after',Path(v['archive']))):
  run=out/f'native-speed-{name}';run.mkdir(exist_ok=True);target=run/'result.json';target.unlink(missing_ok=True)
  digest=sha(archive.read_bytes());assert digest==(binding if name=='before'else v)['archive_sha256']
  process=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','200','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,capture_output=True,text=True,timeout=180)
  write(run/'mame.log',process.stdout+process.stderr);assert process.returncode==0 and target.exists(),str(run/'mame.log')
  observed=json.loads(target.read_text());assert observed['passed']and len(observed['rows'])==2304,observed.keys()
  assert sha(archive.read_bytes())==digest
  results[name]=dict(archive_sha256=digest,**observed)
 def state(r):return[(x['chance'],x['stage'],x['art'],x['profile'],x['frame'],x['state'])for x in r['rows']]
 assert state(results['before'])==state(results['after']),'Native actor/view bytes differ'
 groups=[]
 for chance in (False,True):
  for art in (0,1):
   for profile in (0,129,194):
    row=dict(chance=chance,art=art,profile=profile)
    for name,result in results.items():
     values=[r['us']for r in result['rows']if(r['chance'],r['art'],r['profile'])==(chance,art,profile)]
     row[name+'_mean_us']=sum(values)/len(values);row[name+'_max_us']=max(values)
    row['saved_mean_us']=row['before_mean_us']-row['after_mean_us'];groups.append(row)
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],before_source_sha256=binding['source_sha256'],before_archive_sha256=binding['archive_sha256'],script_sha256=sha(script.read_bytes()),cases=2304,groups=groups,limits='Identical actor-only fixtures; all24 actor/view bytes and restored real frame/subtick state agree. Six planets, regular/chance, both art modes, native and two accelerated speed combinations. No frame-budget or hardware approval implied.')
 write(out/'native-speed-benchmark.json',report);print(json.dumps(report,indent=2),flush=True)
if __name__=='__main__':main()
