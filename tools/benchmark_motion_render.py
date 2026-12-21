"""Compare identical workloads in two locally source-built, complete archives."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write


def main():
    out,v=current_build('gyruss-nova',True)
    script=ROOT/'tests/motion-render-benchmark.lua'
    # Historical extra Chance multipliers require the general clock.
    # The single-pass build and its predecessor share the native phase.
    flight=v['capacity_trial'].get('actor_dispatch')=='formation'
    profiles=(0,) if flight else (0,129,194)
    results={}
    for name,archive in (('before',ROOT/'build/optimization-before/gyruss.7z'),('after',Path(v['archive']))):
        run=out/f'motion-render-{name}';run.mkdir(exist_ok=True)
        target=run/'result.json';target.unlink(missing_ok=True)
        digest=sha(archive.read_bytes())
        proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
            '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','120',
            '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),
            '-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,NATIVE_ONLY=str(int(flight))),capture_output=True,text=True,timeout=120)
        write(run/'mame.log',proc.stdout+proc.stderr)
        assert proc.returncode==0 and target.exists(),str(run/'mame.log')
        r=json.loads(target.read_text());assert r['passed'] and len(r['rows'])==384*len(profiles),r.keys()
        assert sha(archive.read_bytes())==digest
        results[name]=dict(archive_sha256=digest,**r)
    assert [(r['stage'],r['art'],r['profile'],r['frame'],r['state'])for r in results['before']['rows']]==[
        (r['stage'],r['art'],r['profile'],r['frame'],r['state'])for r in results['after']['rows']], 'Actor/view mismatch'
    groups=[]
    for art in (0,1):
        for profile in profiles:
            g=dict(art=art,profile=profile)
            for name,r in results.items():
                values=[row['us']for row in r['rows']if(row['art'],row['profile'])==(art,profile)]
                g[name+'_mean_us']=sum(values)/len(values);g[name+'_max_us']=max(values)
            groups.append(g)
    report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
        before_archive_sha256=results['before']['archive_sha256'],script_sha256=sha(script.read_bytes()),
        equivalent_cases=1152,groups=groups,
        limits='Actor-only identical synthetic workloads across six planets, both art modes and the shared speed profiles; all24 actor/view bytes equal. Does not establish whole-frame timing or physical hardware readiness.')
    write(out/'motion-render-benchmark.json',report);print(json.dumps(report,indent=2))


if __name__=='__main__':main()
