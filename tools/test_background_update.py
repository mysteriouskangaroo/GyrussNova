"""Physical equality and timing of the compact native parked-enemy update."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
 parser=argparse.ArgumentParser()
 parser.add_argument('--before',type=Path,help='Compare two builds of the parked-enemy loop')
 args=parser.parse_args()
 out,v=current_build('gyruss-nova',True)
 # The old capture predates both the resident code pages and the live input
 # controller. Compare complete NMIs against the last build before the gate.
 prior=args.before.resolve() if args.before else out/'combat-speed/pre-chance'
 previous=json.loads((prior/'verification.json').read_text())
 assert sha((prior/'gyruss.7z').read_bytes())==previous['archive_sha256']
 if not args.before:
  assert previous['source_sha256']=='0c4458c9c68f822683bc26e884a2ea46fbda896c13aa466432f23c96ab8e9248'
 fixture=ROOT/'tests/fixtures/background-frame.json';data=json.loads(fixture.read_text())
 historical=out/'survival-layout-timing-rejected/c3015551f06f'
 original=json.loads((historical/'verification.json').read_text())
 assert data['source_sha256']==original['source_sha256']
 script=ROOT/'tests/background-update.lua';script_sha=sha(script.read_bytes());runs={}
 for name,archive,source in (('historical',historical/'gyruss.7z',original['source_sha256']),('before',prior/'gyruss.7z',previous['source_sha256']),('after',Path(v['archive']),v['source_sha256'])):
  run=out/('background-update-'+name);run.mkdir(exist_ok=True);cfg=run/'config.lua';cfg.write_text('return '+lua(dict(data,standalone=name=='historical'))+'\n')
  (run/'result.json').unlink(missing_ok=True)
  p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','40','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_BACKGROUND_CONFIG=str(cfg)),capture_output=True,text=True,timeout=90)
  write(run/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
  runs[name]=dict(source_sha256=source,archive_sha256=sha(archive.read_bytes()),cases=json.loads((run/'result.json').read_text())['cases'])
 assert len(runs['before']['cases'])==len(runs['after']['cases'])==34
 def check_cursor(before,after):
  # 22FC consumes only RAM. 23B0 now returns the cursor bank selected.
  # Derive the last occupied slot from the fixture input, including
  # effects that expire while being processed. Check both banks.
  regs=data['registers']
  mode=before['mode']
  initial=bytes.fromhex(data['memory'])
  if mode=='captured':
   last=max(i for i in range(36) if initial[0xb0+i*16])
  else:
   last=None if mode=='empty' else 35
  r=before['registers']
  # 36 advances end at 92F0 and 98F0. The final EC + 4 sets
  # sign, half carry and flag bit 5, leaving AF at F0B0.
  # The recent baseline already returned the cursor bank selected.
  bank='2' if r['HL']==0x92f0 else ''
  ram=bytes.fromhex(after['memory'])
  expected=dict(r,BC=0xf0,HL=0x92f0,DE=16,HL2=r['HL'+bank],DE2=r['DE'+bank],
                BC2=(ram[0x475]<<8)|ram[0x476],
                AF=0xf0b0,
                IX=regs['IX'] if last is None else 0x90b0+16*last,
                IY=(0x9800|(regs['IY']&255)) if last is None else 0x9860+4*last)
  assert expected==after['registers'],(mode,before['phase'],expected,after['registers'])
 savings=[]
 for a,b in zip(runs['before']['cases'],runs['after']['cases']):
  assert a['mode']==b['mode']and a['phase']==b['phase']
  # Lua checks both installed pages byte-for-byte against each package.
  # The collision and view stubs differ within the capacity page.
  def resident(p):
   return (0x9680<=p<0x9780 or 0x9a8e<=p<0x9a9b or p in (0x9aa0,0x9aa5)
           or 0x9abb<=p<0x9ad1)
  assert not any(resident(p) for case in (a,b) for p,_ in case['writes'])
  diff=[(hex(p),x,y) for p,(x,y) in enumerate(zip(bytes.fromhex(a['memory']),bytes.fromhex(b['memory'])),0x9000)
        if x!=y and not resident(p)]
  assert len(a['memory'])==len(b['memory'])==0xb40*2 and not diff,(a['mode'],a['phase'],'RAM differs',diff[:12])
  assert a['writes']==b['writes'],(a['mode'],a['phase'],'write order differs')
  if a['mode']!='full-nmi':
   check_cursor(a,b)
  else:
   assert a['registers']==b['registers']
  savings.append(a['cycles']-b['cycles'])
 # Retain the historical budget check and exact ordered writes for all 33
 # isolated calls. Only the two resident code pages differ in their inputs.
 old=runs['historical']['cases']
 new=[c for c in runs['after']['cases'] if c['mode']!='full-nmi']
 assert len(old)==len(new)==33
 def state(case):
  ram=bytes.fromhex(case['memory'])
  return ram[:0x680]+ram[0x780:0xa00]+ram[0xb00:]
 for a,b in zip(old,new):
  assert (a['mode'],a['phase'],a['writes'])==(b['mode'],b['phase'],b['writes'])
  assert state(a)==state(b) and a['registers']['BC']==((a['phase']>>1)&31)
  check_cursor(a,b)
 saved=old[0]['cycles']-new[0]['cycles']
 projected=16831.380-saved/3.072
 assert projected<1e6/60.606,(saved,projected)
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=script_sha,fixture_sha256=sha(fixture.read_bytes()),baseline_source_sha256=previous['source_sha256'],cases=34,historical_cases=33,historical_cycles_saved=saved,captured_background_cycles_saved=savings[0],captured_frame_projection_us=projected,minimum_cycles_saved=min(savings),maximum_cycles_saved=max(savings),full_nmi_refresh_seed=27,limits='Declared source-built RAM/PC fixtures: exact RAM and ordered writes across captured background state, full-NMI continuation, all animation phases, live/empty/mixed/effect pools. The full-NMI case normalizes R=27 once at2C86 to isolate the background comparison from intentionally changed controller instruction history; native retries and sampler execute. Alternate BC holds the bearing and radius offsets after the cursor loop; callers traced dead. Frame projection is a cost comparison, not a replacement for complete live NMI tours.')
 write(out/'background-update.json',report);print(report,flush=True);assert sha(script.read_bytes())==script_sha
if __name__=='__main__':main()
