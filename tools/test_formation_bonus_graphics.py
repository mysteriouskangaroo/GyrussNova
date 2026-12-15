"""Render all nine score popup views using the native direct-output diagnostic."""
import json
from project import ROOT,current_build,write
from test_wave_music import run_mame


def main():
    out,_=current_build('gyruss-nova',True)
    runtime=out/'formation-bonus-graphics';runtime.mkdir(exist_ok=True)
    report=run_mame('gyruss-nova',runtime,ROOT/'tests/formation-bonus-graphics.lua',{})
    report['observations']=json.loads((runtime/'formation-bonus-graphics.json').read_text())
    report['passed']=report['observations']['passed']
    report['limits']='Mapped-RAM native Konami direct-output mode shows9 actual sprite views with native palette; screenshot requires visual inspection. Gameplay separately tested.'
    write(out/'formation-bonus-graphics.json',report);print(report)


if __name__=='__main__':main()
