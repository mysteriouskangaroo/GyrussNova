"""Real parked-ring updates, displayed-position hits and travelling shots."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--before',type=Path,help='Preserved source-built package; require reproduction of the defect')
    args=parser.parse_args()
    out=ROOT/'src/gyruss-nova/build'
    if args.before:
        held=args.before.resolve();v=json.loads((held/'verification.json').read_text())
        archive=held/'gyruss.zip';image=(held/'cpu-main.bin').read_bytes()
    else:
        out,v=current_build('gyruss-nova',True);archive=Path(v['archive']);image=(out/'cpu-main.bin').read_bytes()
    # Reconstruct only the native oscillator inputs, never collision outcomes.
    # The packaged CPU still produces every tested target coordinate.
    timeline=[];angle=radial=counter=0
    for frame in range(256):
        timeline.append(dict(frame=frame,angle=angle,radial=radial,counter=counter))
        angle=(angle+image[0x241b+((frame>>1)&31)])&255
        counter=(counter+1)&255
        radial=(radial+image[0x243b+((counter>>1)&31)])&255
    cases=[]
    # Moving targets. The four frame-92 and four frame-233 rays share
    # a pixel on the skipped pass. The upper-left cases graze by one pixel.
    # (identity, oscillator frame, bearing), starting at the live first radius.
    for identity,frame,aim in ((2,21,127),(14,92,67),(17,92,131),(20,92,195),
                               (23,92,3),(26,36,135),(28,233,62),(30,233,126),
                               (32,233,190),(34,233,254)):
        cases.append(dict(mode='travel',start=45,identity=identity,double=False,
                          offset=0,aim=aim,**timeline[frame]))
    # At the innermost ring one screen pixel can alias up to eight bearings.
    # Derive real examples from the supplied source-built projection tables.
    sub=(out/'cpu-sub-physical.bin').read_bytes()
    def project(radius, angle):
        a=2*(angle&255)
        return tuple((sub[radius]*sub[base+a+1]//256)*(-1 if sub[base+a]&128 else 1)
                     for base in (0x400,0x600))
    for identity,width in ((0,8),(12,6),(24,4)):
        radius=image[0x3761+2*identity]
        for delta in range(4,width+1):
            for sign in (-1,1):
                offset=sign*delta
                bearing=next(a for a in range(256) if project(radius,a)==project(radius,a+offset))
                cases.append(dict(mode='displayed',identity=identity,double=False,offset=offset,
                                  pixel_match=True,frame=0,angle=bearing,radial=0,counter=0))
        for offset in (width+3,-width-3):
            cases.append(dict(mode='displayed',identity=identity,double=False,offset=offset,
                              frame=0,angle=0,radial=0,counter=0))
    for identity in range(36):
        for frame in (0,5,10,16,29,40,60,127):
            for double in (False,True):
                for offset in (0,18):
                    cases.append(dict(mode='displayed',identity=identity,double=double,offset=offset,**timeline[frame]))
    for identity in (0,12,24):
        for frame in (0,5,10,16,29,40,60,127):
            for double in (False,True):
                for radial_offset in (-7,7):
                    cases.append(dict(mode='displayed',identity=identity,double=double,offset=0,radial_offset=radial_offset,**timeline[frame]))
        for frame in range(64):
            for double in (False,True):
                for offset in (0,18):
                    # Fixed launch bearing chosen for the point of closest approach.
                    # No steering, target jumps, widened angular checks or forced hits.
                    base_angle=image[0x3760+2*identity];base_radius=image[0x3761+2*identity]
                    # 1F88 launches at 40 and 204A advances the shot before
                    # the next collision pass. Retain the older 28-unit stress cases.
                    for start in ((28,45) if not double and offset==0 else (28,)):
                        near=min(range(48),key=lambda tick:abs(start+5*tick-((base_radius+timeline[(frame+tick)&255]['radial'])&255)))
                        aim=(base_angle+timeline[(frame+near)&255]['angle']+offset)&255
                        cases.append(dict(mode='travel',start=start,identity=identity,double=double,offset=offset,aim=aim,**timeline[frame]))
    run=out/('hovering-collision-before-'+v['source_sha256'][:12]if args.before else'hovering-collision')
    run.mkdir(exist_ok=True);fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
    script=ROOT/'tests/hovering-collision.lua';digest=sha(script.read_bytes());archive_digest=sha(archive.read_bytes())
    assert archive_digest==v['archive_sha256']
    (run/'result.json').unlink(missing_ok=True)
    process=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),
        '-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','1200',
        '-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),
        '-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_HOVER_CONFIG=str(fixture)),capture_output=True,text=True,timeout=240)
    write(run/'mame.log',process.stdout+process.stderr)
    assert process.returncode==0 and(run/'result.json').exists(),(process.returncode,str(run/'mame.log'))
    observed=json.loads((run/'result.json').read_text())
    assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==archive_digest
    report=dict(source_sha256=v['source_sha256'],archive_sha256=archive_digest,script_sha256=digest,
        fixture_sha256=sha(fixture.read_bytes()),observations=observed,
        limits='Declared oscillator/actor fixtures execute packaged50ED destinations,22F3 complete mover/parked update,590E collisions,204A shot movement and05F7 real score commits. All36 parked identities, native hovering phases, single/paired shots, fixed-ray travel and angular misses. Does not establish subjective aiming, full-game timing or physical hardware safety.')
    write(run/'report.json',report)
    print({k:v for k,v in observed.items()if k!='errors'},'first errors:',observed['errors'][:5],flush=True)
    assert observed['cases']==len(cases)
    if args.before:assert not observed['passed'] and observed['missed_hits']>0,'Old image must reproduce the hovering defect'
    else:assert observed['passed'],str(run/'result.json')

if __name__=='__main__':main()
