"""Native READY versus warning ownership, with a prior-source negative control."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def scenario(v,archive,tag):
 script=ROOT/'tests/warning-ready-overwrite.lua';digest=sha(script.read_bytes())
 r=ROOT/'build/warning-ready-overwrite'/tag;r.mkdir(parents=True,exist_ok=True)
 target=r/'warning-ready-overwrite.json';target.unlink(missing_ok=True)
 assert sha(archive.read_bytes())==v['archive_sha256']
 p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','90','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(r/'cfg'),'-nvram_directory',str(r/'nvram'),'-snapshot_directory',str(r/'snap')],cwd=r,env=os.environ,capture_output=True,text=True,timeout=120)
 write(r/'mame.log',p.stdout+p.stderr);assert p.returncode==0 and target.exists(),str(r/'mame.log')
 assert digest==sha(script.read_bytes()) and sha(archive.read_bytes())==v['archive_sha256']
 return dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=digest,observations=json.loads(target.read_text()),runtime=str(r))

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--prior-verification',type=Path);parser.add_argument('--prior-archive',type=Path);args=parser.parse_args()
 out,v=current_build('gyruss-nova',True);runs={}
 if args.prior_verification:
  assert args.prior_archive
  prior=json.loads(args.prior_verification.read_text())
  runs['negative_control']=scenario(prior,args.prior_archive,'before-'+prior['source_sha256'][:8])
  bad=runs['negative_control']['observations']
  assert not bad['passed'] and bad['native_ready_overwrites']>0 and any('gold-bar' in e for e in bad['errors']),bad
 runs['candidate']=scenario(v,Path(v['archive']),'after-'+v['source_sha256'][:8])
 assert runs['candidate']['observations']['passed'],runs['candidate']
 report=dict(passed=True,runs=runs,limits='Observer-only cold boot, coin/start and native deaths/READY with native255-lives DIP. Detects bank1 blank83 in warning colors after NMI cleanup; exact source-built packages, no RAM/ROM injection. Does not prove physical-board timing.')
 write(out/'warning-ready-overwrite.json',report);print(report,flush=True)

if __name__=='__main__':main()
