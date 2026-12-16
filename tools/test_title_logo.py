"""Require the native GYRUSS logo and unchanged title integrity path at cold boot."""
import json,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 runs=[];videos=[];script=ROOT/'tests/title-logo.lua'
 for tree in ('originals','gyruss-nova'):
  b,v=current_build(tree,True);archive=Path(v['archive']);r=b/'title-logo';r.mkdir(exist_ok=True)
  (r/'result.json').unlink(missing_ok=True)
  p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','20','-autoboot_delay','0','-autoboot_script',str(script),'-snapshot_directory',str(r/'snap'),'-cfg_directory',str(r/'cfg'),'-nvram_directory',str(r/'nvram')],cwd=r,capture_output=True,text=True,timeout=60)
  write(r/'mame.log',p.stdout+p.stderr)
  assert p.returncode==0 and(r/'result.json').exists(),str(r/'mame.log')
  d=json.loads((r/'result.json').read_text());assert d['passed'],d
  runs.append(dict(tree=tree,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],observations=d))
  videos.append((r/'title-video.bin').read_bytes())
 intended={0x86bb-i*32 for i in range(12)}
 logo={0x8444+32*col+row for col in range(28)for row in range(7)}
 # The requested eight-character scores relocate HUD fields and widen each
 # ranked score; numeric ranks replace their former three-cell suffixes.
 scores={a for start in(0x87a1,0x8521,0x8661)for i in range(8)for a in(start-32*i,start-32*i-1024)}
 for row in range(5):
  for start,count in((0x8711+row*2,3),(0x8691+row*2,8)):
   for i in range(count):scores.update((start-32*i,start-32*i-1024))
 diffs={i+0x8000 for i,(a,b)in enumerate(zip(*videos))if a!=b}
 assert diffs<=intended|logo|scores,sorted(hex(a)for a in diffs-intended-logo-scores)
 assert diffs&logo,'Combined GYRUSS NOVA artwork did not replace the old title'
 report=dict(passed=True,runs=runs,script_sha256=sha(script.read_bytes()),only_logo_copyright_and_score_cells_differ=True,changed_logo_cells=len(diffs&logo),changed_video_addresses=[f'{a:04X}'for a in sorted(diffs)],limits='Read-only600-frame cold boot per complete source-built package, all196 native logo cells and bank/color25, native checksum/draw/failure entries, video comparison outside the explicitly redesigned logo/Cownami and exact HUD/rank/score cell sets. Initials/cursors and all other video cells remain compared. Score format is tested separately; gameplay/timing checks are separate.')
 write(ROOT/'src/gyruss-nova/build/title-logo.json',report);print(report,flush=True)
if __name__=='__main__':main()
