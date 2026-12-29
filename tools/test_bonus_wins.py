"""Observe all 24 perfect headings and partial results in the packaged game."""
from concurrent.futures import ThreadPoolExecutor

from bonus_wins import GLYPHS, messages
from project import ROOT, current_build, write
from test_three_warp_formations import lua
from test_wave_music import run_mame


def test_bonus_wins():
    out, _ = current_build('gyruss-nova', True)
    rows = messages()
    root = out / 'bonus-wins'

    def tiles(text):
        return [GLYPHS[c] for c in text.center(24)]

    def play(trip):
        cases = []
        for n in range(6):
            i = trip * 6 + n
            a, b = rows[i]
            if n == 0:
                cases.append(dict(board=4*i+4, partial=True, first=tiles('FAILURE BONUS'), second=tiles('')))
            cases.append(dict(board=4*i+4, first=tiles(a), second=tiles(b)))
        folder = root / str(trip+1)
        folder.mkdir(parents=True, exist_ok=True)
        config = folder / 'cases.lua'
        config.write_text('return ' + lua(cases))
        log = folder / 'wins.log'
        log.unlink(missing_ok=True)
        binding = run_mame('gyruss-nova', folder, ROOT/'tests/bonus-wins.lua',
                           {'NOVA_WINS': str(config), 'GYRUSS_DEV_CONTROLS': str(ROOT/'tools/developer-controls.lua')},
                           seconds=560)
        assert log.exists() and log.read_text().endswith(" PASS\n") and 'FAIL' not in log.read_text(), folder
        return dict(binding=binding, cases=cases)

    with ThreadPoolExecutor(max_workers=4) as pool:
        runs = list(pool.map(play, range(4)))
    write(root / 'report.json', dict(passed=True, runs=runs))
    print('PASS 24 perfect headings, 4 partial results, award tiers, hold and cleanup')


if __name__ == '__main__':
    test_bonus_wins()
