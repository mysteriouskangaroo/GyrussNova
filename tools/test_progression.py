"""Physical Z80 fixtures for native parameter copying and every tuning selector."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from progression import DESTINATIONS
from test_three_warp_formations import lua

def main():
    out,v=current_build('gyruss-nova',True)
    original=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
    from survival import analysis_view,active
    physical=(out/'cpu-main.bin').read_bytes();main=analysis_view(physical)
    word=lambda m,a:int.from_bytes(m[a:a+2],'little')
    cases=[]
    for stage in range(256):
        for phase in (0,1,2,255):
            d=stage%8;difficulty=stage%18
            pointer=word(original,0x41df+(difficulty+(d>=4))*6+2*min(phase,2))
            cases.append(dict(kind='parameters',stage=stage,dip=d,difficulty=difficulty,phase=phase,
                              expected=list(original[pointer:pointer+15])))
    # Additional full native19-row / DIP / parameter-phase coverage.
    for difficulty in range(18):
        for d in range(8):
            for phase in range(3):
                pointer=word(original,0x41df+(difficulty+(d>=4))*6+2*phase)
                cases.append(dict(kind='parameters',stage=100,dip=d,difficulty=difficulty,phase=phase,
                                  expected=list(original[pointer:pointer+15])))
    for code in range(4):
        for kind,stages in (('enemy',range(18)),('formation',range(24)),('chance',range(2))):
            for stage in stages:
                if kind=='formation'and stage%4==3:continue
                for heading in range(0,256,17):
                    native=(word(main,0x44a2+stage*2) if kind=='enemy' else
                            (0x9d40 if active(physical)else 0x5092) if kind=='chance' else word(main,0x37b9+2*max((stage&252)-1,0)))
                    base=native if not code else word(main,0x44a2+8*code)
                    q=(heading+4)&255;offset=(q>>2)&62
                    signed=lambda a:int.from_bytes(main[a:a+2],'little',signed=True)
                    ticks=1 if kind=='enemy'else 2 if kind=='formation'else 1+stage
                    angular=signed(base+offset)*ticks
                    radial=signed(base+offset+(48 if q<64 else -16))*ticks
                    cases.append(dict(kind=kind,stage=stage,heading=heading,profile=code*(4 if kind=='enemy'else 1)+(0x40 if kind=='chance' else 0),
                                      angle=(0x6b79+angular)&65535,radius=(0x91b3+radial)&65535))
    for c in list(cases):
        if c['kind']=='chance':
            base=(0x9d40 if active(physical)else 0x5092) if not c['profile']&3 else word(main,0x44a2+8*(c['profile']&3))
            q=(c['heading']+4)&255;offset=(q>>2)&62
            angular=int.from_bytes(main[base+offset:base+offset+2],'little',signed=True)
            p=base+offset+(48 if q<64 else -16)
            radial=int.from_bytes(main[p:p+2],'little',signed=True)
            cases.append(dict(c,profile=c['profile']&~0x40,angle=(0x6b79+angular)&65535,radius=(0x91b3+radial)&65535))
    for profile in (0,0x10,0x30,0xc0,0xf0):
        for frame in range(64):
            cases.append(dict(kind='fire',profile=profile,frame=frame,expected=frame & ~profile & 0x30))
    run=out/'progression-test';run.mkdir(exist_ok=True)
    fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases,destinations=list(DESTINATIONS)))+'\n')
    script=ROOT/'tests/progression.lua';archive=Path(v['archive'])
    env=dict(os.environ,GYRUSS_PROGRESSION_CONFIG=str(fixture))
    result=run/'result.json';result.unlink(missing_ok=True)
    proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','300','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=180)
    write(run/'mame.log',proc.stdout+proc.stderr)
    assert proc.returncode==0 and result.exists(),str(run/'mame.log')
    observed=json.loads(result.read_text());assert observed['passed'],observed
    assert sha(archive.read_bytes())==v['archive_sha256']
    report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),observations=observed,
                limits='Mapped-RAM isolated Z80 calls. A declared test-only read tap supplies distinct profile-table values to verify all256 stage selections; shipped table defaults inherit native behavior. This is not gameplay or hardware timing validation.')
    write(out/'progression-test.json',report);print(report,flush=True)

if __name__=='__main__':main()
