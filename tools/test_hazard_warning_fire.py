"""Targeted bug fixtures; does not run package smoke or a general gameplay tour."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--baseline',action='store_true');args=p.parse_args()
    out,v=current_build('gyruss-nova',True)
    if args.baseline:
        archive=ROOT/'build/warning-hazard-before/gyruss.7z'
        binding=json.loads((archive.parent/'verification.json').read_text())
    else:archive=Path(v['archive']);binding=v
    run=out/('hazard-warning-fire-baseline'if args.baseline else 'hazard-warning-fire');run.mkdir(exist_ok=True)
    script=ROOT/'tests/hazard-warning-fire.lua'
    (run/'result.json').unlink(missing_ok=True)
    process=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','120','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,capture_output=True,text=True,timeout=90)
    write(run/'mame.log',process.stdout+process.stderr)
    assert process.returncode==0 and(run/'result.json').is_file(),str(run/'mame.log')
    observed=json.loads((run/'result.json').read_text());assert sha(archive.read_bytes())==binding['archive_sha256']
    report=dict(source_sha256=binding['source_sha256'],archive_sha256=binding['archive_sha256'],script_sha256=sha(script.read_bytes()),observations=observed,limits='Declared RAM/register fixtures for actual six/ten-slot entry barrier, display fallback and all18 progression indices x4 DIP values x3 parameter phases. Executes parameter loading, timer and real shot allocator, plus chance veto. Not package smoke or hardware timing validation.')
    write(out/('hazard-warning-fire-baseline.json'if args.baseline else 'hazard-warning-fire.json'),report)
    print(observed,flush=True)
    if args.baseline:assert not observed['passed'] and any('visible warning' in e for e in observed['errors'])
    else:assert observed['passed']

if __name__=='__main__':main()
