"""Full physical bullet-field equivalence against source-built prior Nova and math."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
def lua(x):
 if isinstance(x,dict):return '{'+','.join('['+lua(k)+']='+lua(v) for k,v in x.items())+'}'
 if isinstance(x,list):return '{'+','.join(lua(v) for v in x)+'}'
 if isinstance(x,str):return json.dumps(x)
 if isinstance(x,bool):return str(x).lower()
 return str(x)

def main():
 b,v=current_build('gyruss-nova',True);cases=[]
 # All256 radial bytes, both signs and eight angular separations, varied retained
 # fractions, every velocity row and rotations. No refresh-register override.
 for radius in range(256):
  for d in (4,5,7,15,21,31,64,128):
   for sign in (-1,1):
    fraction=(radius*37+d*13+(sign+1)*63)&255;angle=(radius*17+d)&255
    delta=(sign*d)&255;target=(angle+delta)&255
    numerator=(((radius-40)&255)*256+fraction);numerator-=numerator//4
    divisor=d*256;q=numerator//divisor+1;remainder=(numerator-q*divisor)&65535
    fq=((remainder*16)&65535)//divisor+1
    expected={0:255,4:255 if delta>=128 else 1,5:q&255,9:q&255,6:fq&255,10:fq&255}
    cases.append(dict(radius=radius,delta=sign*d,stage=radius%18,fraction=fraction,angle=angle,target=target,expected=expected))
 # Also time the exact 0..255 increment case on the FE00 velocity.
 fe00=cases[::4]
 cases.extend(dict(c,stage=8,full=True) for c in fe00)
 cases.extend(dict(c,stage=8,half=True) for c in fe00)
 parser=argparse.ArgumentParser()
 parser.add_argument('--before',type=Path)
 old=parser.parse_args().before or ROOT/'src/gyruss-nova/build/direction-validation-candidate/9070e015'
 oldv=json.loads((old/'verification.json').read_text())
 assert sha((old/Path(oldv['archive']).name).read_bytes())==oldv['archive_sha256']
 old=old.resolve()
 script=ROOT/'tests/shot-arithmetic.lua';runs=[]
 for name,archive,source in [('baseline',old/Path(oldv['archive']).name,oldv['source_sha256']),('current',Path(v['archive']),v['source_sha256'])]:
  r=b/('shot-arithmetic-'+name);r.mkdir(exist_ok=True);fixture=r/'config.lua';fixture.write_text('return '+lua(dict(cases=cases))+'\n')
  result=r/'result.json';result.unlink(missing_ok=True)
  p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','200','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(r/'cfg'),'-nvram_directory',str(r/'nvram')],cwd=r,env=dict(os.environ,GYRUSS_SHOT_ARITHMETIC_CONFIG=str(fixture)),capture_output=True,text=True,timeout=160)
  write(r/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and result.exists(),str(r/'mame.log')
  d=json.loads(result.read_text());assert d['passed']and d['cases']==len(cases),d
  assert d['changed']['count']+d['repeated']['count']==4096 and d['full']['count']==d['half']['count']==1024
  runs.append(dict(source_sha256=source,archive_sha256=sha(archive.read_bytes()),observations=d,fixture_sha256=sha(fixture.read_bytes())))
 report=dict(passed=True,runs=runs,script_sha256=sha(script.read_bytes()),limits='6144 physical2C55 calls per package. Source-built prior Nova and current code independently match the native failed-subtraction arithmetic, all position/turn/fraction fields, pointer/stack convention and 125%, 133% and 150% speed limits. Refresh randomness may change individual velocities. Complete gameplay/NMI checks remain separate.')
 write(b/'shot-arithmetic.json',report);print(report,flush=True)
if __name__=='__main__':main()
