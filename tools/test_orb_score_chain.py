"""Preserve opening awards; verify requested spread-orb amounts and popups."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--edge-only',action='store_true');args=parser.parse_args()
    original,_=current_build('originals',True)
    reference=(original/'cpu-main.bin').read_bytes()
    table=list(reference[0x2b22:0x2b2c]);scores=list(reference[0x413d:0x416d])
    runs={};script=ROOT/'tests/orb-score-chain.lua'
    for tree in ('originals','gyruss-nova'):
        out,v=current_build(tree,True);run=out/('orb-score-edge'if args.edge_only else'orb-score-chain');run.mkdir(exist_ok=True)
        assert (out/'cpu-main.bin').read_bytes()[0x2b22:0x2b2c]==bytes(table)
        fixture=run/'config.lua';fixture.write_text('return '+lua(dict(nova=tree=='gyruss-nova',edge_only=args.edge_only,table=table,scores=scores))+'\n')
        (run/'result.json').unlink(missing_ok=True)
        p=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(Path(v['archive']).parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','300','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_ORB_SCORE_CONFIG=str(fixture)),capture_output=True,text=True,timeout=240)
        write(run/'mame.log',p.stdout+p.stderr)
        assert p.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
        d=json.loads((run/'result.json').read_text())
        runs[tree]=dict(source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),observations=d)
        assert sha(Path(v['archive']).read_bytes())==v['archive_sha256']
        print(tree,d,flush=True)
    passed=all(r['observations']['passed']for r in runs.values())
    name='orb-score-edge.json'if args.edge_only else'orb-score-chain.json'
    write(ROOT/'src/gyruss-nova/build'/name,dict(passed=passed,runs=runs,limits='Packaged CPU calls to2A4B/5192 through native2B2C queue/animation/return, then native05F7 dequeue and score commit through its05F4 return. Canonical first3 hits; Nova both opening groups with native awards, spread-group all256 prior hit counters, both powers/players/orientations. Requested spread glyphs, bounded500-point packets and actual BCD totals; other player unchanged. Edge-only mode separately checks the shared native last-enemy tail, eight cases per tree. Test-only mapped RAM and stop points; live gameplay tested separately.'))
    assert passed,'Orb score-chain fixture failed'

if __name__=='__main__':main()
