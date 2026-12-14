"""Verifica assets/audio: existencia, duracion, silencio, clipping, loop de la musica, RMS.
Uso: python tools/audio/verificar_audio.py"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_sfx

ROOT = Path(__file__).resolve().parents[2] / 'assets' / 'audio'
MUSIC = ['menu', 'hub', 'zona1', 'zona2', 'zona3', 'jefe', 'jefe_final', 'final_a', 'final_b', 'muerte']
bad = []


def db(v):
    return 20 * np.log10(max(v, 1e-9))


print('== SFX ==')
for name in gen_sfx.REQUIRED:
    p = ROOT / 'sfx' / f'{name}.wav'
    if not p.exists():
        bad.append(f'falta {p.name}')
        continue
    with wave.open(str(p)) as w:
        assert (w.getframerate(), w.getsampwidth(), w.getnchannels()) == (44100, 2, 1), name
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768.0
    dur = len(x) / 44100
    pk = np.max(np.abs(x))
    rms = np.sqrt(np.mean(x ** 2))
    ok = .05 <= dur <= 1.2 and rms > .005 and pk < .75 and abs(x[-1]) < .01 and abs(x[0]) < .05
    if not ok:
        bad.append(f'sfx {name}: dur={dur:.2f} pk={db(pk):.1f} rms={db(rms):.1f}')
    print(f'{name:22s} {dur:5.2f}s  pico {db(pk):6.1f} dBFS  rms {db(rms):6.1f}  {"OK" if ok else "MAL"}')

print('== MUSICA ==')
for name in MUSIC:
    p = ROOT / 'musica' / f'{name}.ogg'
    if not p.exists():
        bad.append(f'falta {p.name}')
        continue
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(p), '-f', 'f32le', '-ac', '2', '-ar', '44100', '-'],
                         capture_output=True).stdout
    x = np.frombuffer(raw, '<f4').reshape(-1, 2)
    dur = len(x) / 44100
    pk = np.max(np.abs(x))
    rms = np.sqrt(np.mean(x ** 2))
    d = np.abs(np.diff(x, axis=0)).mean(axis=1)
    typ = np.percentile(d, 99)
    jump = np.abs(x[0] - x[-1]).mean()
    ratio = jump / typ
    # energia de la ultima y primera centesima de segundo (sin saltos de nivel)
    ok = rms > .02 and pk <= 10 ** (-1 / 20)
    if name != 'muerte':
        ok = ok and 60 <= dur <= 100 and ratio < 1.5
    else:
        ok = ok and 4 <= dur <= 6 and np.abs(x[-200:]).max() < .01
    if not ok:
        bad.append(f'musica {name}: dur={dur:.1f} pk={db(pk):.1f} ratio={ratio:.2f}')
    print(f'{name:11s} {dur:6.1f}s  pico {db(pk):6.2f} dBFS  rms {db(rms):6.1f}  '
          f'salto_loop/p99diff {ratio:4.2f}  {"OK" if ok else "MAL"}')

print('\nPROBLEMAS:' if bad else '\nTODO OK')
for b in bad:
    print(' -', b)
sys.exit(1 if bad else 0)
