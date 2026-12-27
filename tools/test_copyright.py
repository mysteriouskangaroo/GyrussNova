"""Compare exact source-built parent/variation packages through title and play."""
import argparse
import json
import os
from pathlib import Path
import subprocess
from project import ROOT, config, current_build, sha, write


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--installed',action='store_true')
    args=parser.parse_args()
    runs={}
    report_path=ROOT/'src/gyruss-nova/build/copyright-test.json'
    report_path.unlink(missing_ok=True)
    for tree in ('originals','gyruss-nova'):
        output,verification=current_build(tree,require_package=True)
        archive=Path(verification['archive'])
        if args.installed and tree=='gyruss-nova':
            archive=Path(config()['deployment']['rom_directory'])/'gyruss.zip'
        if sha(archive.read_bytes())!=verification['archive_sha256']:
            raise ValueError('Archive differs from current build')
        runtime=output/('copyright-installed' if args.installed else 'copyright-test')
        runtime.mkdir(exist_ok=True)
        for name in ('result.json','phases.bin','title-video.bin'):
            (runtime/name).unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_COPYRIGHT_VARIATION']='1' if tree=='gyruss-nova' else '0'
        command=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
                 '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo',
                 '-seconds_to_run','170','-autoboot_delay','0','-autoboot_script',str(ROOT/'tests/copyright.lua'),
                 '-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram'),
                 '-snapshot_directory',str(runtime/'snap')]
        process=subprocess.run(command,cwd=runtime,env=env,text=True,capture_output=True,timeout=120)
        write(runtime/'mame.log',process.stdout+process.stderr)
        if process.returncode or not (runtime/'result.json').is_file():
            raise ValueError('MAME copyright scenario failed: '+str(runtime))
        result=json.loads((runtime/'result.json').read_text())
        if not result['passed']:raise ValueError('Copyright scenario assertions failed: '+str(result))
        if sha(archive.read_bytes())!=verification['archive_sha256']:raise ValueError('Archive changed during test')
        runs[tree]={'runtime':str(runtime),'source_sha256':verification['source_sha256'],
                    'archive':str(archive),'archive_sha256':verification['archive_sha256'],'scenario':result}
    base=Path(runs['originals']['runtime']);game=Path(runs['gyruss-nova']['runtime'])
    same_phases=(base/'phases.bin').read_bytes()==(game/'phases.bin').read_bytes()
    original=(base/'title-video.bin').read_bytes();changed=(game/'title-video.bin').read_bytes()
    diffs=[i+0x8000 for i,(a,b)in enumerate(zip(original,changed))if a!=b]
    intended={0x86bb-i*32 for i in range(12)}
    title_only=set(diffs)<=intended
    result={'passed':same_phases and title_only,'frames_per_run':9000,'same_mode_timer_credit_player_trace':same_phases,
            'only_copyright_video_cells_changed':title_only,'changed_video_addresses':[f'{a:04X}'for a in diffs],
            'installed':args.installed,'runs':runs,
            'limits':'Source-built 9000-frame attract/coin/start scenario; audio disabled. No complete gameplay or physical hardware validation.'}
    write(report_path,result)
    if not result['passed']:raise ValueError('Source-built copyright comparison failed; see '+str(report_path))
    print('PASS copyright: both9000-frame scenarios; matching mode/timer/credit/player traces and only copyright video cells changed')


if __name__=='__main__':main()
