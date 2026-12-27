"""Execute all planet/phase initializers, complete entry routes and fixed2x vectors."""
import os,json,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def lua(x):
    if isinstance(x,bool):return 'true'if x else'false'
    if isinstance(x,(int,float)):return str(x)
    if isinstance(x,str):return json.dumps(x)
    if isinstance(x,list):return '{'+','.join(lua(v)for v in x)+'}'
    return '{'+','.join('['+lua(k)+']='+lua(v)for k,v in x.items())+'}'

def chance_batches(out, run):
    """Supply decoded launch records to isolated actor fixtures."""
    from project import unpack_batch
    program=(out/'cpu-main.bin').read_bytes()
    batches={}
    for row in range(2,24,4):
        for batch in range(4):
            slot=0x5152+row*8+batch*2
            p=int.from_bytes(program[slot:slot+2],"little")
            batches[p]=[list(record) for record in unpack_batch(program,p)]
    path=run/'batches.lua'
    path.write_text('return '+lua(batches))
    return path


def main():
    canonical,_=current_build('originals',True)
    program=(canonical/'cpu-main.bin').read_bytes();word=lambda a:int.from_bytes(program[a:a+2],'little')
    runs={}
    for tree in ('originals','gyruss-nova'):
        nova=tree=='gyruss-nova';out,v=current_build(tree,True);run=out/'three-warp-formations';run.mkdir(exist_ok=True)
        from progression import CONFIG
        row=json.loads(CONFIG.read_text())['loops'][0]
        cases=[]
        for stage in range(24):
            old=(stage-1)%24 if nova else stage
            bonus=stage%4==(3 if nova else 2)
            base=old if not nova or bonus else(0 if old in (23,0,1)else((old+1)//4)*4-1)
            if not bonus:
                cases.append(dict(kind='caption',stage=stage,warp=0x12c+(stage%4 if nova else(stage+1)%4),planet=0x126+(stage//4 if nova else((stage+1)//4)%6)))
            for batch in range(4):
                p=word(0x5152+base*8+batch*2)
                records=[list(program[p+1+i*3:p+4+i*3])for i in range(program[p])]
                if nova:
                    # Four catalog groups were rotated as a unit to fit the
                    # shared source records. Check every relative angle, route
                    # and unscaled delay against the canonical source.
                    group=(24 if bonus else 0)+4*(stage//4)+batch
                    shift={6:-48,7:48,27:96,30:64}.get(group,0)
                    for record in records:
                        record[0]=(record[0]+shift)%256
                for side in (0,1):cases.append(dict(kind='init',stage=stage,batch=batch,side=side,bonus=bonus,phase=stage%4 if nova else 0,records=records,
                    spacing=row['bonus_launch_spacing_percent' if bonus else 'formation_launch_spacing_percent'] if nova else 100))
        tables=sorted({0x4f6f}|{word(0x37b9+2*b)for b in (0,3,7,11,15,19)})
        for table in tables:
            if nova:
                from survival import BASES
                table=0x9c00+BASES.index(table)*64
            for heading in range(256):cases.append(dict(kind='vector',table=table,heading=heading))
        for planet,base in enumerate((0,3,7,11,15,19)):
            shapes={}
            for batch in range(4):
                p=word(0x5152+base*8+batch*2)
                for i in range(program[p]):
                    p2=p+1+i*3;shapes.setdefault(tuple(program[p2:p2+2]),p2)
            for (a,r),p in shapes.items():
                # All base route headings are multiples8; native lookup then has exact reflection symmetry.
                route=word(0x577e+(r&127)*2)
                while program[route]<254:
                    assert program[route]%8==0
                    route+=2
                for side in (0,1):
                    for phase in(range(3)if nova else(0,)):
                        cases.append(dict(kind='route',p=p,record=list(program[p:p+3]),side=side,stage=planet*4+phase if nova else base,reflection=phase,key=f'{planet}/{a}/{r}/{side}'))
        fixture=run/'config.lua';fixture.write_text('return '+lua(dict(nova=nova,cases=cases))+'\n')
        (run/'result.json').unlink(missing_ok=True)
        env=dict(os.environ,GYRUSS_FORMATION_CONFIG=str(fixture))
        script=ROOT/'tests/three-warp-formations.lua';archive=Path(v['archive'])
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','500','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=240)
        write(run/'mame.log',p.stdout+p.stderr)
        assert p.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
        r=json.loads((run/'result.json').read_text());assert r['passed'],r['errors']
        assert sha(archive.read_bytes())==v['archive_sha256']
        runs[tree]=dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),scenario=r)
        print(tree,dict(cases=r['cases'],actor_initializations=r['actor_initializations'],vector_cases=len(r['vectors']),route_traces=len(r['traces'])),flush=True)
    original=runs['originals']['scenario'];modified=runs['gyruss-nova']['scenario']
    # RST18 returns the indexed table address's low byte in A. S/Z/PV
    # likewise come from that8-bit pointer addition, while H/N/C come from
    # the final fixed-point add. Relocation changes those dead address results;
    # every actual caller overwrites them before consuming A/S/Z/PV. Validate
    # their exact pointer-derived values, not an unexplained ignored mismatch.
    from survival import BASES
    for i,(before,after) in enumerate(zip(original['vectors'],modified['vectors'])):
        assert before[:4]+before[5:]==after[:4]+after[5:],'Fixed2x positions/BC/DE/HL changed'
        assert before[4]&0x13==after[4]&0x13,'Fixed-point H/N/C flags changed'
        base=tables[i//256];heading=i%256;offset=(((heading+4)&255)>>2)&62
        for observed,pointer in ((before,base),(after,0x9c00+BASES.index(base)*64)):
            low=pointer&255;value=(low+offset)&255
            overflow=((~(low^offset)&(low^value))&128)!=0
            expected=(value&128)|(64 if value==0 else 0)|(4 if overflow else 0)
            if low+offset>255:
                high=((pointer>>8)+1)&255
                expected=(high&128)|(64 if high==0 else 0)|(4 if high==128 else 0)
            assert observed[4]>>8==value and observed[4]&0xc4==expected,'Unexpected address-derived A/S/Z/PV'

    originals={t['key']:t for t in original['traces']};samples=0
    for trace in modified['traces']:
        old=originals[trace['key']]['samples'];new=trace['samples'];assert len(old)==len(new),(trace['key'],len(old),len(new))
        phase=trace['phase']
        for a,b in zip(old,new):
            assert a[0]==b[0]and a[1]==b[1]and a[4:]==b[4:],(trace['key'],phase,a,b)
            expected=a[2]if phase==0 else(((128*256 if phase==1 else 0)-a[2])%65536)
            assert b[2]==expected,(trace['key'],phase,a,b)
            assert b[3]==(a[3]if phase==0 else(128-a[3])%256)
            samples+=1
    report=dict(passed=True,runs=runs,matched_vector_cases=len(original['vectors']),warp_caption_cases=len(modified['captions']),mirrored_route_samples=samples,limits='Declared source-built Z80 fixtures: all24 rows/four batches/both orientations, original first-wave records reused, exact fixed-point route reflections and identical2x positions/documented registers. Gameplay, deaths, warp captions and NMI timing validated separately; no physical-board claim.')
    write(ROOT/'src/gyruss-nova/build/three-warp-formations.json',report)
    print('PASS: all three planet-wave formation phases and native2x vector arithmetic.',flush=True)
if __name__=='__main__':main()
