"""Compare real-input wave transitions in exact source-built packages."""
import argparse
import json
from pathlib import Path
import subprocess
from project import ROOT, config, current_build, sha, write


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--installed',action='store_true')
    args=parser.parse_args()
    runs={}
    report_path=ROOT/'src/gyruss-nova/build/gameplay-test.json'
    report_path.unlink(missing_ok=True)
    for tree in ('originals','gyruss-nova'):
        output,verification=current_build(tree,require_package=True)
        archive=Path(verification['archive'])
        if args.installed and tree=='gyruss-nova':archive=Path(config()['deployment']['rom_directory'])/'gyruss.zip'
        if sha(archive.read_bytes())!=verification['archive_sha256']:raise ValueError('Archive differs from build')
        runtime=output/('gameplay-installed'if args.installed else'gameplay-test')
        runtime.mkdir(exist_ok=True)
        for name in ('result.json','events.txt','gameplay.bin'):(runtime/name).unlink(missing_ok=True)
        command=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none',
                 '-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','270','-autoboot_delay','0',
                 '-autoboot_script',str(ROOT/'tests/gameplay.lua'),'-cfg_directory',str(runtime/'cfg'),
                 '-nvram_directory',str(runtime/'nvram'),'-snapshot_directory',str(runtime/'snap')]
        process=subprocess.run(command,cwd=runtime,text=True,capture_output=True,timeout=180)
        write(runtime/'mame.log',process.stdout+process.stderr)
        if process.returncode or not(runtime/'result.json').is_file():raise ValueError('MAME scenario failed: '+str(runtime))
        result=json.loads((runtime/'result.json').read_text())
        if sha(archive.read_bytes())!=verification['archive_sha256']:raise ValueError('Archive changed during test')
        runs[tree]={'runtime':str(runtime),'source_sha256':verification['source_sha256'],'archive':str(archive),
                    'archive_sha256':verification['archive_sha256'],'scenario':result}
    base=Path(runs['originals']['runtime']);game=Path(runs['gyruss-nova']['runtime'])
    a=(base/'gameplay.bin').read_bytes();b=(game/'gameplay.bin').read_bytes()
    # The NMI's saved registers on the stack can hold different ROM-byte
    # operands during integrity tests. Compare actors and rule/output state;
    # the stack9A00..9FFF is deliberately outside the observed range.
    ignored={}
    first=None
    for i,(x,y)in enumerate(zip(a,b)):
        if x==y:continue
        offset=i%2560
        frame=i//2560
        actor=offset&~15
        # Only the unused0C/0D coordinate copies for challenge IDs36..39
        # may differ. The Lua tap separately requires zero native reads of
        # those fields; every other actor/rule/score/output byte must match.
        unused=0x10<=actor<=0xa0 and offset%16 in (12,13) and 36<=a[frame*2560+actor+9]<=39
        if unused:
            ignored[f'{0x9000+offset:04X}']=ignored.get(f'{0x9000+offset:04X}',0)+1
        elif first is None:first=i
    same=first is None and len(a)==len(b)
    result={'passed':same and all(r['scenario']['passed']for r in runs.values()),'installed':args.installed,
            'same_gameplay_state_trace':same,'first_difference':None if first is None else{'frame':first//2560+1,'address':f'{0x9000+first%2560:04X}'},
            'frames_per_run':15000,'runs':runs,
            'raw_trace_identical':a==b,'unused_challenge_coordinate_differences':ignored,
            'limits':'Physical 255-lives DIP, rotating joystick and fire pulses. No memory injection. Scripted wave transitions only; no physical hardware or complete gameplay validation.'}
    write(report_path,result)
    if not result['passed']:raise ValueError('Gameplay comparison failed: '+str(report_path))
    print('PASS gameplay: matching native wave transitions and actor/rule/score/output state, no restarts')


if __name__=='__main__':main()
