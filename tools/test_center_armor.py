"""Exercise center armor and both player-shot paths on the packaged game."""
from project import ROOT, current_build, write
from test_wave_music import run_mame


def main():
    out, _ = current_build('gyruss-nova', True)
    run = out/'center-armor'
    result = run/'result.txt'
    result.unlink(missing_ok=True)
    evidence = run_mame('gyruss-nova', run, ROOT/'tests/center-armor.lua', {}, seconds=90)
    outcome = result.read_text()
    assert outcome.startswith('PASS '), outcome
    write(run/'report.json', dict(evidence, outcome=outcome))
    print(outcome)


if __name__ == '__main__':
    main()
