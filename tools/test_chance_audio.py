"""Check score-music recordings from exact packaged gameplay tests."""
import array
import json
import math
import wave
from project import ROOT, current_build, sha, write

FPS = 60.6060606060606

def main():
    out, built = current_build('gyruss-nova', True)
    game_path = out/'combat-challenge-gameplay.json'
    gameplay = json.loads(game_path.read_text())
    assert gameplay['passed']
    runs = []
    for run in gameplay['runs']:
        assert run['source_sha256'] == built['source_sha256']
        assert run['archive_sha256'] == built['archive_sha256']
        evidence = run['challenge']
        path = out/('combat-challenge-gameplay-'+run['mode'])/'chance-audio.wav'
        with wave.open(str(path)) as recording:
            assert recording.getsampwidth() == 2
            rate, channels = recording.getframerate(), recording.getnchannels()
            duration = recording.getnframes()/rate
            def rms(start, seconds):
                recording.setpos(round(start*rate))
                samples = array.array('h', recording.readframes(round(seconds*rate)))
                assert len(samples) == round(seconds*rate)*channels
                return math.sqrt(sum(x*x for x in samples)/len(samples))
            music_at = evidence['music_frame']/FPS
            exit_at = evidence['clear_frame']/FPS
            audible = rms(music_at+3, 1)
            faded = rms(exit_at-0.15, 0.1)
            assert duration >= exit_at and audible > 100 and faded < 5, (path, audible, faded)
            assert 0x2a in evidence['result_sounds']
            assert not {3, 0x13}.intersection(evidence['result_sounds'])
        runs.append({'mode':run['mode'], 'wave_file':str(path),
                     'wave_sha256':sha(path.read_bytes()), 'duration_seconds':duration,
                     'mid_tune_rms':audible, 'pre_exit_rms':faded,
                     'result_frames':evidence['result_music_frames']})
    report = {'passed':True, 'source_sha256':built['source_sha256'],
              'archive_sha256':built['archive_sha256'],
              'script_sha256':sha((ROOT/'tools/test_chance_audio.py').read_bytes()),
              'gameplay_report_sha256':sha(game_path.read_bytes()), 'runs':runs,
              'limits':'MAME16-bit PCM recordings. Audible midpoint and silent final100ms before advancement in three scenarios; not subjective listening or physical sound-board validation.'}
    write(out/'chance-audio-test.json', report)
    print('PASS: score music audible and fully faded before all three exits.')

if __name__ == '__main__':
    main()
