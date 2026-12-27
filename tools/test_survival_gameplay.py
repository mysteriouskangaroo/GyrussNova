"""Live survival input scenario and declared maximum-retention density fixture."""
import argparse,json,os,subprocess
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--escape',action='store_true');p.add_argument('--raster',action='store_true');p.add_argument('--stage',type=int,choices=range(1,97),default=7);p.add_argument('--difficulty',type=int,default=8);a=p.parse_args()
 out,v=current_build('gyruss-nova',True);run=out/('survival-escape'if a.escape else 'survival-input')/(str(a.stage)+('-raster'if a.raster else ''));run.mkdir(parents=True,exist_ok=True)
 gameplay=ROOT/'tests/survival-gameplay.lua';script=ROOT/('tests/survival-raster-audit.lua'if a.raster else 'tests/survival-gameplay.lua');digest=sha(script.read_bytes());result=run/'survival-live.json';result.unlink(missing_ok=True)
 env=dict(os.environ,GYRUSS_SURVIVAL_GAMEPLAY=str(gameplay),GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),GYRUSS_SURVIVAL_ESCAPE=str(int(a.escape)),GYRUSS_SURVIVAL_STAGE=str(a.stage),GYRUSS_SURVIVAL_DIP=str((8-a.difficulty)*16))
 archive=__import__('pathlib').Path(v['archive'])
 cmd=[config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(script),'-snapshot_directory',str(run/'snap'),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')]
 proc=subprocess.run(cmd,cwd=run,env=env,capture_output=True,text=True,timeout=300);write(run/'mame.log',proc.stdout+proc.stderr)
 assert proc.returncode==0 and result.exists(),str(run/'mame.log')
 r=json.loads(result.read_text());report=dict(gameplay_sha256=sha(gameplay.read_bytes()),source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=digest,developer_sha256=sha((ROOT/'tools/developer-controls.lua').read_bytes()),runtime=str(run),observations=r,limits='Existing developer stage selector; real directional/fire inputs. Escape fixture additionally suppresses player hits and applies one declared all-target collision seed after full retention.'if a.escape else 'Existing developer stage selector then real inputs/native DIP only; observer writes no gameplay state.')
 
 if a.raster:
  report['raster']=json.loads((run/'raster-audit.json').read_text());assert report['raster']['gameplay_visible_tails']==0,report['raster']
 write(out/(('survival-escape-'if a.escape else 'survival-input-')+str(a.stage)+('-raster'if a.raster else '')+'.json'),report)
 print(r,flush=True);assert r['passed'],str(result);assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==v['archive_sha256']
if __name__=='__main__':main()
