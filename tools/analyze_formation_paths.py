"""Play native entry paths and fit compact per-formation warning directions.

Inputs are assembly-built CPU images only. Calibration changes source metadata;
the generated preview is a local development artifact, never a ROM dependency.
"""
import argparse,itertools,json,math,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from entry_geometry import trajectory,project,tile_address,is_entry
from formation_model import transform

WINDOW=16
BASE_CODES=[26,30,34,49,71,73,79,85,104,116,121,123,126,136,138,153]


def point(sub,entry):
    radius=sub[entry['radius']];angle=entry['angle']
    return tuple(radius*sub[p+angle*2+1]//256*(-1 if sub[p+angle*2]&128 else 1)for p in (0x400,0x600))


def motion(main,sub,f,angle,route,parity=0,af=0,rf=0):
    path=trajectory(main,sub,f,angle,route,parity,angle_fraction=af,radius_fraction=rf)
    start=next(e for e in path if is_entry(sub,f,e))
    following=list(itertools.islice(path,WINDOW))
    assert len(following)==WINDOW,(f['id'],angle,route,'short entry')
    x,y=point(sub,start);xx,yy=point(sub,following[-1])
    assert (x,y)!=(xx,yy)
    return start,math.atan2(yy-y,xx-x)*128/math.pi


def calibrate():
    out,v=current_build('originals')
    main=(out/'cpu-main.bin').read_bytes();sub=(out/'cpu-sub-physical.bin').read_bytes()
    path=ROOT/'src/gyruss-nova/asm/formation-catalog.json';doc=json.loads(path.read_text())
    results=[]
    for f in doc['formations']:
        measurements=[]
        for i in ((0,(len(f['records'])+1)//2)if f['paired']else(0,)):
            for angle in range(0,256,4):
                for reverse in (0,128):
                    for parity in ((0,1)if f['chance']else(0,)):
                        route=f['records'][i][1]^reverse
                        wait=f['records'][i][2]+parity
                        af=(angle*7+route*3)&255;rf=(angle*11+f['id']*17)&255
                        start,direction=motion(main,sub,f,angle,route,(wait+wait//4)&1,af,rf)
                        measurements.append((start['angle'],route,direction))
        def errors(offset):
            return [abs(((((a+(-offset if r&128 else offset)+8)&255)//16)*16-d+128)%256-128)*360/256 for a,r,d in measurements]
        choices=[o for o in range(-120,128,8)if o] if f['inner'] else (range(8,128,8)if f['low_route_clockwise']else range(-120,0,8))
        offset=min(choices,key=lambda n:(max(errors(n)),sum(e*e for e in errors(n))))
        maximum=max(errors(offset));assert maximum<=30,(f['id'],maximum)
        f['arrow_offset']=offset
        f['arrow_window_frames']=WINDOW
        f['arrow_max_error_degrees']=round(maximum,6)
        results.append(dict(id=f['id'],offset=offset,cases=len(measurements),max_error_degrees=maximum))
    # Direction calibration must retain the independently owned scheduler setting.
    doc['arrow_directions']=16
    doc['arrow_codes']=BASE_CODES+[c+1 for c in BASE_CODES]
    path.write_text(json.dumps(doc,indent=2)+'\n')
    write(ROOT/'build/formation-arrow-calibration.json',dict(reference_source_sha256=v['source_sha256'],window=WINDOW,formations=results))
    print('Calibrated48 formations:',sum(r['cases']for r in results),'native-motion measurements; max error',max(r['max_error_degrees']for r in results),flush=True)


def replay():
    from test_three_warp_formations import lua
    out,v=current_build('gyruss-nova',True);doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
    cases=[]
    for f in doc['formations']:
        for phase in ((0,1,2)if f['id']<4 else (0,)):
            for j,record in enumerate(f['records']):
                cases.append(dict(kind='route',record=record,p=0,side=0,stage=(f['id']%24//4)*4+(3 if f['chance']else phase),bonus=f['chance'],rotation=0,reverse=0,reflection=phase,key=f"{f['id']}/{j}/{phase}"))
    run=out/'formation-path-review';run.mkdir(exist_ok=True)
    fixture=run/'config.lua';fixture.write_text('return '+lua(dict(nova=True,dense=True,cases=cases))+'\n')
    script=ROOT/'tests/three-warp-formations.lua';archive=Path(v['archive'])
    (run/'result.json').unlink(missing_ok=True)
    proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','2000','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_FORMATION_CONFIG=str(fixture)),capture_output=True,text=True,timeout=450)
    write(run/'mame.log',proc.stdout+proc.stderr)
    assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
    result=json.loads((run/'result.json').read_text());assert result['passed'],result['errors']
    traces={t['key']:t['samples']for t in result['traces']}
    main=(out/'cpu-main.bin').read_bytes();sub=(out/'cpu-sub-physical.bin').read_bytes();updates=0
    for case in cases:
        fid,j,phase=map(int,case['key'].split('/'));f=doc['formations'][fid]
        angle,route,wait=transform([case['record']],('none','x','y')[phase])[0]
        parity=wait&1 if f['chance']else 0
        expected=[e for e in trajectory(main,sub,f,angle,route,parity)if e['tick']>0]
        actual=[e for e in traces[case['key']]if e[6]==1]
        assert len(actual)==len(expected),(case['key'],len(actual),len(expected))
        for a,e in zip(actual,expected):
            assert a[0]==e['tick']and a[1]==e['radius_fixed']and a[2]==e['angle_fixed']and a[3]==e['heading'],(case['key'],a,e)
            updates+=1
    report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),full_actor_paths=len(cases),catalog_types=48,opening_wave_phases=[0,1,2],native_movement_updates=updates,limits='Declared native26CF route calls, every movement frame through route termination. Chance parity follows actual stock per-actor waits. Whole-path agreement with independent fixed-point model; real-input live validation remains separate.')
    write(out/'formation-path-review.json',report)
    review_page(run,doc,traces,main,sub)
    print(report,flush=True)


def review_page(run,doc,traces,main,sub):
    from entry_formations import arrows,preview
    cues={f"{f['id']}/{phase}":preview(f,main=main,sub=sub,flip=('none','x','y')[phase],arrow_codes=doc['arrow_codes'])for f in doc['formations']for phase in range(3)}
    data=dict(catalog=doc,traces=traces,cues=cues,radius=list(sub[:256]),cos=[(-1 if sub[0x400+2*a]&128 else 1)*sub[0x401+2*a]for a in range(256)],sin=[(-1 if sub[0x600+2*a]&128 else 1)*sub[0x601+2*a]for a in range(256)],glyphs=arrows())
    html='''<!doctype html><meta charset="utf-8"><title>Gyruss native formation path review</title>
<style>body{background:#11151c;color:#eee;font:16px system-ui;margin:24px}canvas{background:#020308;image-rendering:pixelated;width:448px;height:512px;border:1px solid #546}label{display:inline-block;margin:6px}button,select,input{font:inherit}p{max-width:800px}#info{white-space:pre-line}</style>
<h1>Native formation path review</h1><p>Every actor was replayed through the physical source-built Z80 route interpreter. The opening three wave reflections were replayed separately. The cue describes16 movement frames after its displayed outer entrance or inner24px gate; faint paths show later turns. This page is a development viewer.</p>
<label>Formation <select id="formation"></select></label><label>Wave reflection <select id="phase"><option value="0">Original / wave1</option><option value="1">Left/right / wave2</option><option value="2">Top/bottom / wave3</option></select></label><br>
<button id="play">Pause</button><label>Frame <input id="frame" type="range" min="0" max="500" value="0"><span id="number"></span></label><label><input type="checkbox" id="paths" checked>Show complete paths</label><br>
<canvas id="view" width="224" height="256"></canvas><p id="info"></p><script>
const D=__DATA__,sel=document.querySelector('#formation'),phase=document.querySelector('#phase'),slider=document.querySelector('#frame'),ctx=document.querySelector('#view').getContext('2d');let running=true,last=0,time=0;
for(const f of D.catalog.formations){let o=document.createElement('option');o.value=f.id;o.textContent=`${f.id}: ${f.planet} ${f.chance?'chance':'combat'} group${f.batch}`;sel.append(o)}
function position(s,p){let a=s[2];if(p==1)a=(32768-a)&65535;if(p==2)a=(-a)&65535;a=(a>>>8)&255;let r=D.radius[(s[1]>>>8)&255];return [111+Math.trunc(r*D.cos[a]/256),132+Math.trunc(r*D.sin[a]/256)]}
function glyph(g,x,y){ctx.fillStyle='#ffcb45';for(let j=0;j<8;j++)for(let i=0;i<8;i++)if(g[j][i])ctx.fillRect(x+i,y+j,1,1)}
function draw(){let f=D.catalog.formations[+sel.value],p=+phase.value,t=+slider.value;ctx.clearRect(0,0,224,256);document.querySelector('#number').textContent=t;document.querySelector('#info').textContent=`${f.planet}: ${f.chance?'chance':'combat'}, group${f.batch}. Measured16-frame direction offset: ${f.arrow_offset*360/256}°. Viewer preroll: ${D.catalog.warning_frames} frames. In game, cues queue during the prior entry and end at native release without delaying enemies.`;
f.records.forEach((r,j)=>{let ss=D.traces[`${f.id}/${j}/0`],wait=D.catalog.warning_frames+r[2]+(f.chance?Math.floor(r[2]/4):0),color=(r[1]&128)?'#6ad8ff':'#ffb44d';if(document.querySelector('#paths').checked){ctx.strokeStyle=color+'55';ctx.beginPath();ss.forEach((s,k)=>{let [x,y]=position(s,p);if(k)ctx.lineTo(x,y);else ctx.moveTo(x,y)});ctx.stroke()}
let s=ss[Math.floor(t-wait)-1];if(s&&s[6]==1){let[x,y]=position(s,p);ctx.fillStyle=color;ctx.fillRect(x-2,y-2,5,5)}
});if(t<D.catalog.warning_frames)for(const cue of D.cues[`${f.id}/${p}`]){let x=232-Math.floor((cue.address-0x8400)/32)*8,y=(cue.address%32)*8;glyph(f.glyph,x,y);glyph(D.glyphs[D.catalog.arrow_codes.indexOf(cue.arrow)],x+8,y);}}
sel.onchange=phase.onchange=()=>{time=0;slider.value=0;draw()};slider.oninput=()=>{time=+slider.value;draw()};document.querySelector('#play').onclick=()=>{running=!running;document.querySelector('#play').textContent=running?'Pause':'Play'};
function tick(now){if(running){time=(time+(now-last)*.060606)%501;slider.value=Math.floor(time)}last=now;draw();requestAnimationFrame(tick)}requestAnimationFrame(tick);
</script>'''
    write(run/'index.html',html.replace('__DATA__',json.dumps(data,separators=(',',':'))))


if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--calibrate',action='store_true');parser.add_argument('--replay',action='store_true');parser.add_argument('--render-only',action='store_true');args=parser.parse_args()
    if args.calibrate:calibrate()
    if args.replay:replay()
    if args.render_only:
        out,_=current_build('gyruss-nova',True);run=out/'formation-path-review'
        doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
        traces={t['key']:t['samples']for t in json.loads((run/'result.json').read_text())['traces']}
        review_page(run,doc,traces,(out/'cpu-main.bin').read_bytes(),(out/'cpu-sub-physical.bin').read_bytes())
