"""Exercise actual spinner initialization, approach, orbit and departure code."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,config,current_build,sha,write

def main():
    target=ROOT/'src/gyruss-nova/build/spinner-circles-test.json';target.unlink(missing_ok=True)
    runs={}
    for tree in ('originals','gyruss-nova'):
        output,v=current_build(tree,True);archive=Path(v['archive'])
        runtime=output/'spinner-circles-test';runtime.mkdir(exist_ok=True)
        (runtime/'result.json').unlink(missing_ok=True)
        env=os.environ.copy();env['GYRUSS_FIRE_NOVA']='1'if tree=='gyruss-nova'else'0'
        script=ROOT/'tests/spinner-circles.lua'
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','150','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(runtime/'cfg'),'-nvram_directory',str(runtime/'nvram')],cwd=runtime,env=env,capture_output=True,text=True,timeout=150)
        write(runtime/'mame.log',p.stdout+p.stderr)
        if p.returncode or not(runtime/'result.json').is_file():raise ValueError('Spinner fixtures failed; see '+str(runtime/'mame.log'))
        result=json.loads((runtime/'result.json').read_text())
        runs[tree]={'source_sha256':v['source_sha256'],'archive_sha256':v['archive_sha256'],'script_sha256':sha(script.read_bytes()),'scenario':result}
        print(tree,result,flush=True)
        if sha(archive.read_bytes())!=v['archive_sha256']or not result['passed']:raise ValueError('Spinner fixture assertions failed')
    # Native Konami1 F273/F2DC: radial tableE000, signed-magnitude
    # trig wordsE400/E600,8-bit MUL high byte. Two8x16 halves form16x16.
    # Exhaust all entry/orbit radii33..191 and every allowed angular pair.
    sub=(ROOT/'src/gyruss-nova/build/cpu-sub-physical.bin').read_bytes()
    margin=256
    for r in range(33,192):
        points=[]
        for angle in range(256):
            p=[]
            for table in (0x400,0x600):
                offset=table+2*angle;n=sub[r]*sub[offset+1]//256
                p.append(-n if sub[offset]&128 else n)
            points.append(p)
        for a in range(256):
            for gap in range(64,129):
                b=(a+gap)%256;dx=abs(points[a][0]-points[b][0]);dy=abs(points[a][1]-points[b][1])
                margin=min(margin,max(dx,dy))
                if dx<16 and dy<16:raise ValueError('Native16x16 spinner bounds overlap')
    geometry={'passed':True,'radius_parameters':[33,191],'minimum_angle_gap':64,'minimum_axis_separation_pixels':margin,'sprite_bounds_pixels':[16,16],'pairs_checked':159*256*65}
    write(target,{'passed':True,'runs':runs,'native_renderer_geometry':geometry,'limits':'Source-built packaged code with mapped-RAM fixtures and exhaustive native-table bounding boxes. Real-input transitions and interrupt timing require separate gameplay evidence.'})
    print('geometry',geometry,flush=True)

if __name__=='__main__':main()
