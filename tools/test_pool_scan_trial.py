"""Check exact source-built experimental packages; no original CPU ROM inputs."""
import argparse,json,os,subprocess,sys
from pathlib import Path
from project import ROOT,config,sha,write
from test_three_warp_formations import lua


def main():
    p=argparse.ArgumentParser();p.add_argument('--trial',help='Historical isolated configuration. Omit for the current source build.');a=p.parse_args()
    trial=ROOT/'build/pool-scan-trials'/a.trial if a.trial else ROOT
    if a.trial:assert trial.resolve().parent==(ROOT/'build/pool-scan-trials').resolve()
    subprocess.run([sys.executable,'tools/check_current.py','gyruss-nova'],cwd=trial,check=True)
    out=trial/'src/gyruss-nova/build';v=json.loads((out/'verification.json').read_text())
    if a.trial:
        meta=json.loads((trial/'POOL_TRIAL.json').read_text())
    else:
        compiled=v['capacity_trial']
        meta=dict(extra_slots=compiled['ordinary_movers']-10,enemy_bullet_slots=compiled['enemy_bullet_slots'])
    run=out/'pool-scan-fixture';run.mkdir(exist_ok=True)
    fixture=run/'config.lua';fixture.write_text('return '+lua(dict(extra=meta['extra_slots'],bullets=meta['enemy_bullet_slots'],dedicated=not a.trial))+'\n')
    target=run/'result.json';target.unlink(missing_ok=True);script=ROOT/'tests/pool-scan-trial.lua'
    proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),
        '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','120',
        '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),
        '-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_POOL_SCAN_CONFIG=str(fixture)),
        capture_output=True,text=True,timeout=120)
    write(run/'mame.log',proc.stdout+proc.stderr)
    assert proc.returncode==0 and target.exists(),str(run/'mame.log')
    result=json.loads(target.read_text());assert result['passed'],result
    assert sha(Path(v['archive']).read_bytes())==v['archive_sha256']
    report=dict(trial=meta,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],
        script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),observations=result,
        limits='Declared mapped RAM/register fixtures check private mover and shot scan bounds, shared-copy gaps and all256 stage/entry admission prefixes. Not full gameplay, regional rendering or hardware timing validation.')
    write(out/'pool-scan-fixture.json',report);print(a.trial,result)


if __name__=='__main__':main()
