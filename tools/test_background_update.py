"""Physical equality and timing of the compact native parked-enemy update."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
 out,v=current_build('gyruss-nova',True);prior=out/'survival-layout-timing-rejected/c3015551f06f'
 previous=json.loads((prior/'verification.json').read_text());fixture=ROOT/'tests/fixtures/background-frame.json';data=json.loads(fixture.read_text())
 assert data['source_sha256']==previous['source_sha256']
 script=ROOT/'tests/background-update.lua';script_sha=sha(script.read_bytes());runs={}
 for name,archive,source in (('before',prior/'gyruss.7z',previous['source_sha256']),('after',Path(v['archive']),v['source_sha256'])):
  run=out/('background-update-'+name);run.mkdir(exist_ok=True);cfg=run/'config.lua';cfg.write_text('return '+lua(data)+'\n')
  (run/'result.json').unlink(missing_ok=True)
  p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','40','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_BACKGROUND_CONFIG=str(cfg)),capture_output=True,text=True,timeout=90)
  write(run/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
  runs[name]=dict(source_sha256=source,archive_sha256=sha(archive.read_bytes()),cases=json.loads((run/'result.json').read_text())['cases'])
 assert len(runs['before']['cases'])==len(runs['after']['cases'])==34
 savings=[]
 for a,b in zip(runs['before']['cases'],runs['after']['cases']):
  assert a['mode']==b['mode']and a['phase']==b['phase']
  assert a['memory']==b['memory'],(a['mode'],a['phase'],'RAM differs',[(hex(i+0x9000),x,y)for i,(x,y)in enumerate(zip(bytes.fromhex(a['memory']),bytes.fromhex(b['memory'])))if x!=y][:12])
  assert a['writes']==b['writes'],(a['mode'],a['phase'],'write order differs')
  if a['mode']!='full-nmi':
   for name in a['registers']:
    if name!='BC':assert a['registers'][name]==b['registers'][name],(a['mode'],a['phase'],name)
   assert a['registers']['BC']==((a['phase']>>1)&31)and b['registers']['BC']==b['phase']
  savings.append(a['cycles']-b['cycles'])
 saved=savings[0];projected=16831.380-saved/3.072
 assert projected<1e6/60.606,(saved,projected)
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=script_sha,fixture_sha256=sha(fixture.read_bytes()),baseline_source_sha256=previous['source_sha256'],cases=34,captured_background_cycles_saved=saved,captured_frame_projection_us=projected,minimum_cycles_saved=min(savings),maximum_cycles_saved=max(savings),full_nmi_refresh_seed=27,limits='Declared source-built RAM/PC fixtures: exact RAM and ordered writes across captured background state, full-NMI continuation, all animation phases, live/empty/mixed/effect pools. The full-NMI case normalizes R=27 once at2C86 to isolate the background comparison from intentionally changed controller instruction history; native retries and sampler execute. BC low byte is the private cached-frame contract; callers traced dead. Frame projection is a cost comparison, not a replacement for complete live NMI tours.')
 write(out/'background-update.json',report);print(report,flush=True);assert sha(script.read_bytes())==script_sha
if __name__=='__main__':main()
