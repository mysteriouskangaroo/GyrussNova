"""Compare matched gameplay captures before/after the explicit title redesign."""
import argparse,json
from pathlib import Path
from project import ROOT,current_build,sha,write

def main():
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--baseline',type=Path,required=True)
 args=parser.parse_args();b,v=current_build('gyruss-nova',True)
 previous=json.loads((args.baseline/'verification.json').read_text());runs=[]
 for name in ('formation-warning-full-fire-walk','formation-warning-stage-walk'):
  d=json.loads((b/(name+'.json')).read_text());old=json.loads((args.baseline/(name+'.json')).read_text())
  assert d['passed']and old['passed']and d['source_sha256']==v['source_sha256']and d['archive_sha256']==v['archive_sha256']
  assert old['source_sha256']==previous['source_sha256']and old['archive_sha256']==previous['archive_sha256']
  assert d['observations']==old['observations'],'Matched stage-tour observations changed'
  current=Path(d['runtime'])/'snap/gyruss';prior=args.baseline/name/'snap/gyruss'
  files=sorted(prior.glob('*.png'));assert len(files)==48
  identical=[]
  for p in files:
   assert (current/p.name).read_bytes()==p.read_bytes(),'Changed non-title gameplay art: '+name+'/'+p.name
   identical.append(dict(file=p.name,sha256=sha(p.read_bytes())))
  runs.append(dict(tour=name,identical_screenshots=identical))
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],baseline_source_sha256=previous['source_sha256'],baseline_archive_sha256=previous['archive_sha256'],identical_gameplay_screenshots=96,runs=runs,limits='Byte-identical rendered PNGs and complete tour observations for matched source-built pre-logo/current24-stage runs, every combat/chance batch on all six planets. These96 scenes supplement explicit source allocation and title-screen checks; they do not exhaust every pixel state or diagnostic.')
 write(b/'title-gameplay-art.json',report);print('PASS:96 rendered gameplay screenshots and both tour observations identical to pre-logo build')
if __name__=='__main__':main()
