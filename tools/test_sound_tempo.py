"""Compare sound-chip events in source-built canonical and Nova MAME packages."""
from project import ROOT, current_build, write
from test_wave_music import run_mame


def trace(tree):
    out, _ = current_build(tree, True)
    folder = out/'tempo'
    folder.mkdir(exist_ok=True)
    log = folder/'tempo.txt'
    log.unlink(missing_ok=True)
    binding = run_mame(tree, folder, ROOT/'tests/sound-tempo.lua', {}, seconds=55)
    events = {}
    for line in log.read_text().splitlines():
        start, frame, addr, value, pc = line.split()
        events.setdefault((int(start), int(addr, 16)), []).append(
            (int(frame), int(value, 16), int(pc, 16)))
    return binding, events


def main():
    original, a = trace('originals')
    nova, b = trace('gyruss-nova')
    results = {}

    # Compare all sweep counter values, note pointers and natural terminations.
    # MAME samples in video frames, while sound runs on its own timer.
    def compare(key, name, rate, limit=None):
        before, after = a[key], b[key]
        if limit is not None:
            before = [row for row in before if row[0] <= limit]
            after = after[:len(before)]
        assert before and len(before) == len(after), name
        for (f, value, _), (g, actual, _) in zip(before, after):
            assert value == actual and abs(f-rate*g) <= 4, (name, f, g, value, actual)
        results[name] = dict(events=len(before), last_frame=[before[-1][0], after[-1][0]])

    compare((730, 0x6080), 'warp', 2)
    compare((1200, 0x60b2), 'planet_sweep', 2)
    compare((1200, 0x600a), 'planet_music', 2, 289)
    compare((1700, 0x600a), 'score_music', 2)
    compare((2300, 0x600a), 'combat_music', 1)
    compare((2620, 0x6000), 'armor_effect', 1)
    for events in (a, b):
        assert events[1700, 0x6004][-1][1:] == (0, 0x03a2)
        for start in (730, 1200, 2620):
            assert events[start, 0x6000][-1][1] == 0
    # After the isolated planet sweep expires, the continuing tune must
    # return to normal tempo. Compare the elapsed motion of the music pointer.
    end = b[1200, 0x6000][-1][0]
    original_at = a[1200, 0x600a][-1][0]
    resumed_at = b[1200, 0x600a][len(a[1200, 0x600a])-1][0]
    assert abs(original_at - (resumed_at+end)) <= 4
    write(ROOT/'src/gyruss-nova/build/sound-tempo.json',
          dict(passed=True, original=original, nova=nova, comparisons=results,
               limits='Isolated board commands. Timings in video frames, separate gameplay and PCM tests required.'))
    print(results)


if __name__ == '__main__':
    main()
