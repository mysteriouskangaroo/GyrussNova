"""Controlled scan costs complement live tests; never extrapolate whole-NMI safety."""
import json,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from project import ROOT,config,sha,write


def run(name=None):
    root=ROOT if name in (None,'13-10')else ROOT/'build/pool-scan-trials'/name
    subprocess.run([sys.executable,'tools/check_current.py','gyruss-nova'],cwd=root,check=True)
    out=root/'src/gyruss-nova/build';v=json.loads((out/'verification.json').read_text())
    run=out/'pool-cost-benchmark';run.mkdir(exist_ok=True);target=run/'result.json';target.unlink(missing_ok=True)
    script=ROOT/'tests/pool-cost-benchmark.lua'
    proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),
        '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','120',
        '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),
        '-nvram_directory',str(run/'nvram')],cwd=run,capture_output=True,text=True,timeout=120)
    write(run/'mame.log',proc.stdout+proc.stderr)
    assert proc.returncode==0 and target.exists(),str(run/'mame.log')
    native=v.get('capacity_trial',{}).get('actor_dispatch')=='native'
    cases=128 if native else 256
    r=json.loads(target.read_text());assert r['passed'] and len(r['rows'])==cases,str(run/'mame.log')
    assert sha(Path(v['archive']).read_bytes())==v['archive_sha256']
    groups=[]
    for kind,speed in [('actors',100),('actors',125),('actors',150),('bullets',100)]:
        if native and speed!=100:continue
        for active in (0,1):
            values=[x['us']for x in r['rows']if(x['kind'],x['speed'],x['active'])==(kind,speed,active)]
            groups.append(dict(kind=kind,speed=speed,active=active,mean_us=sum(values)/len(values),max_us=max(values)))
    if name is None:
        caps=v['capacity_trial']
        name=f"{caps['ordinary_movers']+1}-{caps['enemy_bullet_slots']}"
    result=dict(pool=name,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
        script_sha256=sha(script.read_bytes()),cases=cases,groups=groups,
        limits='Same32 declared phases/seeds per workload and actual compiled scans; actor and bullet routine times only. No collision/copy/ship/obstacle/NMI overhead included. Does not establish hardware-safe configurations.')
    write(out/'pool-cost-benchmark.json',result);return result


def main():
    if sys.argv[1:]==['--current']:
        print(json.dumps(run()))
        return
    with ThreadPoolExecutor(max_workers=2)as executor:
        results=list(executor.map(run,('13-10','12-10','13-9','12-9','11-8')))
    write(ROOT/'build/pool-cost-benchmark.json',dict(results=results))
    for r in results:
        print(r['pool'],[(g['kind'],g['speed'],round(g['mean_us'],3),round(g['max_us'],3))for g in r['groups']if g['active']])


if __name__=='__main__':main()
