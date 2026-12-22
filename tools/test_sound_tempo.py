"""Compare sound-chip events in source-built canonical and Nova MAME packages."""
from project import ROOT, current_build, write
from test_wave_music import run_mame


def trace(tree):
    out, _ = current_build(tree, True)
    folder = out/'tempo'
    folder.mkdir(exist_ok=True)
    log = folder/'tempo.txt'
    log.unlink(missing_ok=True)
    binding = run_mame(tree, folder, ROOT/'tests/sound-tempo.lua',
                       {'GYRUSS_FIRE_NOVA': str(int(tree == 'gyruss-nova'))}, seconds=105)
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
    compare((2800, 0x6080), 'new_credit', 1)
    compare((3240, 0x6080), 'next_warp', 2)
    assert [v for _,v,_ in b[2800, 0x6000]] == [0x2b, 5, 0]
    assert [v for _,v,_ in b[2800, 0x6001]][:3] == [0, 2, 0]
    assert [v for _,v,_ in b[3240, 0x6001]][:3] == [0, 1, 0]
    assert b[3240, 0x6000][0][1] == 5
    compare((1200, 0x60b2), 'planet_sweep', 2)
    compare((1200, 0x600a), 'planet_music', 2, 289)
    compare((1700, 0x600a), 'score_music', 2)
    compare((2300, 0x600a), 'combat_music', 1)
    compare((2620, 0x6000), 'armor_effect', 1)
    # Follow the original through both phrases, including the rest at
    # $0DBD. The next music tick starts the same stream as a direct $26.
    intro, handoff = b[3700, 0x6004]
    at, song, pc = handoff
    assert intro[1] == 1 and 880 <= at <= 892 and (song,pc) == (2,0x03a2)
    for address in (0x600a,0x600b):
        compare((3700,address), 'opening_%04x' % address, 1, 874)
        continuation = [(f-at,v) for f,v,_ in b[3700,address] if f >= at]
        direct = a[2300,address]
        # Skip the final pointer write of the intro's end instruction.
        first = continuation.index((0,0)) if (0,0) in continuation else continuation.index((1,0))
        continuation = continuation[first:]
        assert len(continuation) >= len(direct)
        for (f,v), (expected,w,_) in zip(continuation,direct):
            assert v == w and abs(f-expected) <= 4, (address,f,v,expected,w)
    assert [v for _,v,_ in b[5000,0x6004]] == [1,3]
    results['intro_handoff_frame'] = at
    for events in (a, b):
        assert events[1700, 0x6004][-1][1:] == (0, 0x03a2)
        for start in (730, 1200, 2620, 2800, 3240):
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
