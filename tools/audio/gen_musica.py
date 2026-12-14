"""Genera assets/audio/musica/<id>.ogg por sintesis propia (estereo, 44100 Hz, libvorbis q4).
Cada pista dura un numero exacto de compases y todo (colas de reverb/delay, notas) se envuelve al
principio, asi que hace loop perfecto. 'muerte' es un jingle sin loop.
Uso: python tools/audio/gen_musica.py [id ...]   (semilla fija: salida reproducible)"""
import os
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from dsp import SR, mtof, lp, hp, osc, noise_sweep

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'audio' / 'musica'
TARGET_RMS = 0.085      # ~ -21 dBFS: por debajo de los sfx (pico -3 dBFS)
CEIL = 0.80             # techo suave (-1.9 dBFS), deja margen al codec

CH = {'m': [0, 3, 7, 10], 'M': [0, 4, 7, 11], 'D': [0, 4, 7, 10], 'd': [0, 3, 6, 9], 's': [0, 5, 7, 10]}

# ---------------------------------------------------------------- patrones
DRUMS = {
    'four':  dict(k='9...9...9...9...', s='....9.......9...', h='..9...9...9...9.', o='..............5.'),
    'sync':  dict(k='9..9..9.9..9..9.', s='....9.......9.9.', h='7.7.7.7.7.7.7.7.', o='......5.......5.'),
    'half':  dict(k='9.......9.......', s='........9.......', h='5.5.5.5.5.5.5.5.', o='..............5.'),
    'chill': dict(k='9.....9...9..9..', s='....9.......9...', h='5.5.5.5.5.5.5.5.', o='..............5.'),
    'drive': dict(k='9...9...9...9...', s='....9.......9...', h='7.7.7.7.7.7.7.7.', o='.5.5.5.5.5.5.5.5'),
    'boss':  dict(k='9..9..9...9.9...', s='....9.......9..9', h='9.9.9.9.9.9.9.9.', o='.......5.......5'),
    'heart': dict(k='9.7.............', s='................', h='................', o='................'),
}
BASS = {
    'sus': 'r...............', 'half': 'r.......f.......', 'eighth': 'r.r.r.r.r.r.r.r.',
    'oct': 'r.o.r.o.r.o.r.o.', 'gallop': 'r.rrr.rrr.rrr.rr', 'sync': 'r..r..r.r..r..o.',
    'boss': 'rr.rrr.rrr.rrr.o', 'chill': 'r..r..f.r..r..o.', 'pulse': 'r.rr.rr.r.rr.rr.',
}
ARP = {
    'slow': '0...2...1...3...', 'a8': '0.1.2.1.0.1.2.3.', 'a16': '0123432101234321',
    'syn': '0.12.01.2.12.0.3', 'up': '0.1.2.3.4.3.2.1.', 'a16b': '0121232123432343',
}
TEMPL = [
    [[(0, 8), (8, 4), (12, 4)], [(0, 6), (6, 2), (8, 4), (12, 4)]],
    [[(0, 3), (3, 1), (4, 4), (8, 2), (10, 2), (12, 4)], [(0, 6), (6, 2), (8, 4), (12, 4)],
     [(0, 3), (3, 3), (6, 2), (8, 3), (11, 3), (14, 2)]],
    [[(0, 2), (2, 2), (4, 2), (6, 2), (8, 4), (12, 2), (14, 2)], [(0, 1), (2, 1), (4, 2), (6, 3), (10, 2), (12, 4)],
     [(0, 3), (3, 3), (6, 2), (8, 3), (11, 3), (14, 2)], [(0, 3), (3, 1), (4, 4), (8, 2), (10, 2), (12, 4)]],
]


def S(bars, prog, drums=0, bass=None, arp=None, pad=1.0, lead=None, shift=0, crash=False,
      riser=False, fill=True, dp=None):
    return dict(bars=bars, prog=prog, drums=drums, bass=bass, arp=arp, pad=pad, lead=lead,
                shift=shift, crash=crash, riser=riser, fill=fill, dp=dp)


# lead = (variante 'A'/'B'/'C', ancla de acorde-tono, desplazamiento de octava en semitonos)
SONGS = {
    'menu': dict(
        bpm=70, key=9, drumpat='half', snare='clap', lead_kind='tri', arp_duty=.5, arp7=True, dens=0,
        kick=(52, 100, .16, 1.0), duck=.25, reverb=.55, delay=.40, seed=11,
        lv=dict(pad=.55, arp=.30, lead=.40, bass=.60, drums=.55),
        progs={'A': [(0, 'm'), (8, 'M'), (3, 'M'), (10, 'D')],
               'B': [(5, 'm'), (0, 'm'), (8, 'M'), (7, 'D')],
               'C': [(0, 'm'), (10, 'M'), (8, 'M'), (7, 'D')]},
        sections=[S(4, 'A', 0, None, 'slow', 1.0),
                  S(8, 'A', 1, 'sus', 'slow', 1.0, ('A', 3, 0)),
                  S(8, 'B', 1, 'half', 'a8', 1.0, ('B', 3, 0)),
                  S(4, 'C', 0, 'sus', 'slow', 1.0, None)]),
    'hub': dict(
        bpm=90, key=2, drumpat='chill', snare='snare', lead_kind='tri', arp_duty=.5, arp7=True, dens=1,
        kick=(50, 105, .18, 1.0), duck=.20, reverb=.45, delay=.35, seed=23,
        lv=dict(pad=.50, arp=.34, lead=.42, bass=.62, drums=.55),
        progs={'A': [(0, 'm'), (8, 'M'), (5, 'm'), (7, 'D')],
               'B': [(3, 'M'), (10, 'M'), (8, 'M'), (7, 'D')]},
        sections=[S(4, 'A', 1, None, 'a8', 1.0),
                  S(8, 'A', 2, 'chill', 'a8', 1.0, ('A', 3, 0)),
                  S(8, 'B', 2, 'chill', 'up', 1.0, ('B', 3, 0)),
                  S(8, 'A', 2, 'chill', 'a8', 1.0, ('A', 4, 12)),
                  S(4, 'B', 1, 'sus', 'slow', 1.0)]),
    'zona1': dict(
        bpm=120, key=4, drumpat='four', snare='snare', lead_kind='square', arp_duty=.25, arp7=False, dens=1,
        kick=(48, 120, .14, 1.0), duck=.45, reverb=.30, delay=.35, seed=31,
        lv=dict(pad=.40, arp=.34, lead=.42, bass=.70, drums=.80),
        progs={'A': [(0, 'm'), (8, 'M'), (3, 'M'), (10, 'M')],
               'B': [(5, 'm'), (0, 'm'), (8, 'M'), (7, 'D')]},
        sections=[S(4, 'A', 1, 'eighth', 'a16', 1.0),
                  S(8, 'A', 2, 'eighth', 'a16', 1.0, ('A', 3, 0), crash=True),
                  S(8, 'B', 2, 'oct', 'a16b', 1.0, ('B', 3, 0), crash=True),
                  S(4, 'A', 0, 'sus', 'slow', 1.0, None, riser=True),
                  S(8, 'A', 3, 'eighth', 'a16', 1.0, ('A', 4, 12), crash=True),
                  S(8, 'B', 3, 'oct', 'a16b', 1.0, ('B', 4, 0), crash=True)]),
    'zona2': dict(
        bpm=126, key=1, drumpat='sync', snare='clap', lead_kind='saw', arp_duty=.5, arp7=True, dens=1,
        kick=(46, 115, .15, 1.4), duck=.50, reverb=.32, delay=.40, seed=47,
        lv=dict(pad=.42, arp=.34, lead=.38, bass=.72, drums=.80),
        progs={'A': [(0, 'm'), (1, 'M'), (0, 'm'), (10, 'M')],
               'B': [(5, 'm'), (3, 'M'), (1, 'M'), (7, 'D')]},
        sections=[S(4, 'A', 1, 'sync', 'syn', 1.0),
                  S(8, 'A', 2, 'sync', 'syn', 1.0, ('A', 3, 0), crash=True),
                  S(8, 'B', 2, 'sync', 'a16', 1.0, ('B', 3, 0), crash=True),
                  S(4, 'A', 0, 'sus', 'slow', 1.0, None, riser=True),
                  S(8, 'A', 3, 'sync', 'syn', 1.0, ('A', 4, 12), crash=True),
                  S(8, 'B', 3, 'sync', 'a16', 1.0, ('B', 4, 0), crash=True)]),
    'zona3': dict(
        bpm=138, key=7, drumpat='drive', snare='snare', lead_kind='square', arp_duty=.25, arp7=False, dens=2,
        kick=(48, 125, .13, 1.5), duck=.55, reverb=.28, delay=.35, seed=59,
        lv=dict(pad=.38, arp=.34, lead=.40, bass=.72, drums=.82),
        progs={'A': [(0, 'm'), (8, 'M'), (10, 'M'), (7, 'D')],
               'B': [(0, 'm'), (5, 'm'), (8, 'M'), (10, 'M')]},
        sections=[S(4, 'A', 1, 'gallop', 'a16', 1.0, riser=True),
                  S(8, 'A', 2, 'gallop', 'a16', 1.0, ('A', 3, 0), crash=True),
                  S(8, 'B', 2, 'pulse', 'a16b', 1.0, ('B', 3, 0), crash=True),
                  S(4, 'A', 0, 'sus', 'a8', 1.0, None, riser=True),
                  S(8, 'A', 3, 'gallop', 'a16', 1.0, ('A', 4, 12), crash=True),
                  S(8, 'B', 3, 'pulse', 'a16b', 1.0, ('B', 4, 0), crash=True),
                  S(4, 'A', 3, 'gallop', 'a16', 1.0, ('A', 4, 12), crash=True)]),
    'jefe': dict(
        bpm=150, key=11, drumpat='boss', snare='snare', lead_kind='saw', arp_duty=.25, arp7=False, dens=2,
        kick=(46, 130, .12, 2.0), duck=.55, reverb=.25, delay=.30, seed=71,
        lv=dict(pad=.36, arp=.32, lead=.40, bass=.74, drums=.85),
        progs={'A': [(0, 'm'), (1, 'M'), (0, 'm'), (7, 'M')],
               'B': [(8, 'M'), (7, 'M'), (0, 'm'), (1, 'M')]},
        sections=[S(4, 'A', 2, 'boss', 'a16', 0.8, riser=True),
                  S(8, 'A', 3, 'boss', 'a16', 1.0, ('A', 3, 0), crash=True),
                  S(8, 'B', 3, 'boss', 'a16b', 1.0, ('B', 3, 0), crash=True),
                  S(4, 'A', 0, 'sus', 'a8', 1.0, None, riser=True),
                  S(8, 'A', 3, 'boss', 'a16', 1.0, ('A', 4, 12), crash=True),
                  S(8, 'B', 3, 'boss', 'a16b', 1.0, ('B', 4, 0), crash=True),
                  S(8, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 0), crash=True)]),
    'jefe_final': dict(
        bpm=160, key=2, drumpat='boss', snare='snare', lead_kind='saw', arp_duty=.25, arp7=True, dens=2,
        kick=(46, 130, .12, 2.2), duck=.55, reverb=.38, delay=.35, seed=83,
        lv=dict(pad=.45, arp=.32, lead=.42, bass=.72, drums=.85),
        progs={'A': [(0, 'm'), (8, 'M'), (3, 'M'), (10, 'M')],
               'B': [(8, 'M'), (10, 'M'), (0, 'm'), (7, 'D')]},
        sections=[S(4, 'A', 2, 'gallop', 'a16', 1.0, riser=True),
                  S(8, 'A', 3, 'boss', 'a16', 1.0, ('A', 3, 0), crash=True),
                  S(8, 'B', 3, 'boss', 'a16b', 1.0, ('B', 3, 0), crash=True),
                  S(4, 'B', 0, None, 'slow', 1.4, ('C', 3, 12), riser=True),
                  S(12, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), shift=2, crash=True),
                  S(8, 'A', 3, 'gallop', 'a16b', 1.0, ('B', 4, 0), crash=True),
                  S(4, 'B', 2, 'sus', 'a8', 1.2, None)]),
    'final_a': dict(
        bpm=80, key=0, drumpat='half', snare='snare', lead_kind='tri', arp_duty=.5, arp7=True, dens=1,
        kick=(52, 100, .16, 1.0), duck=.20, reverb=.55, delay=.40, seed=97,
        lv=dict(pad=.55, arp=.32, lead=.42, bass=.60, drums=.55),
        progs={'A': [(0, 'M'), (7, 'D'), (9, 'm'), (5, 'M')],
               'B': [(5, 'M'), (0, 'M'), (7, 'D'), (9, 'm')]},
        sections=[S(4, 'A', 0, None, 'a8', 1.0),
                  S(8, 'A', 1, 'half', 'a8', 1.0, ('A', 3, 0)),
                  S(8, 'B', 2, 'chill', 'up', 1.0, ('B', 3, 0)),
                  S(8, 'A', 2, 'chill', 'a8', 1.0, ('A', 4, 12))]),
    'final_b': dict(
        bpm=60, key=5, drumpat='heart', snare='snare', lead_kind='saw', arp_duty=.5, arp7=True, dens=0,
        kick=(44, 90, .22, 1.0), duck=.15, reverb=.65, delay=.45, seed=101,
        lv=dict(pad=.60, arp=.28, lead=.30, bass=.60, drums=.60),
        progs={'A': [(0, 'm'), (1, 'M'), (0, 'm'), (6, 'd')],
               'B': [(0, 'm'), (5, 'm'), (1, 'M'), (7, 'D')]},
        sections=[S(4, 'A', 0, None, 'slow', 1.0),
                  S(8, 'A', 1, 'sus', 'slow', 1.0, ('A', 3, 0)),
                  S(4, 'B', 1, 'half', 'a8', 1.0, ('B', 4, 0)),
                  S(4, 'A', 1, 'sus', 'slow', 1.0, ('C', 2, 12))]),
}

_rng = np.random.default_rng(7)
_cache = {}


def cached(key, fn):
    if key not in _cache:
        _cache[key] = fn()
    return _cache[key]


# ---------------------------------------------------------------- voces
def kick(f0, f1, dec, drive):
    def f():
        n = int(.32 * SR)
        t = np.arange(n) / SR
        fr = f0 + (f1 - f0) * np.exp(-t / .028)
        x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / dec)
        x += _rng.standard_normal(n) * np.exp(-t / .003) * .25
        x = np.tanh(x * drive * 1.4) / np.tanh(drive * 1.4)
        x[-200:] *= np.linspace(1, 0, 200)
        return x * .95
    return cached(('kick', f0, f1, dec, drive), f)


def snare(kind):
    def f():
        n = int(.3 * SR)
        t = np.arange(n) / SR
        nz = _rng.standard_normal(n)
        if kind == 'clap':
            env = np.exp(-t / .09)
            for k in (.0, .011, .022):
                env += np.where((t >= k) & (t < k + .006), 1.2, 0)
            x = lp(hp(nz, 1000), 8000) * env * .7
            x += np.sin(2 * np.pi * 200 * t) * np.exp(-t / .03) * .25
        else:
            x = lp(hp(nz, 1400), 9000) * np.exp(-t / .075) * .7
            x += (4 * np.abs((np.cumsum(np.full(n, 185.0)) / SR) % 1 - .5) - 1) * np.exp(-t / .05) * .6
        x[-200:] *= np.linspace(1, 0, 200)
        return x
    return cached(('snare', kind), f)


def hat(open_):
    def f():
        n = int((.35 if open_ else .09) * SR)
        t = np.arange(n) / SR
        x = lp(hp(_rng.standard_normal(n), 7000), 13000) * np.exp(-t / (.11 if open_ else .018))
        x[-100:] *= np.linspace(1, 0, 100)
        return x
    return cached(('hat', open_), f)


def crash():
    def f():
        n = int(1.4 * SR)
        t = np.arange(n) / SR
        x = lp(hp(_rng.standard_normal(n), 4500), 12000) * np.exp(-t / .45)
        x[-400:] *= np.linspace(1, 0, 400)
        return x
    return cached('crash', f)


def bass_note(m, n, kind):
    def f():
        t = np.arange(n) / SR
        ph = np.cumsum(np.full(n, float(mtof(m)))) / SR
        sub = np.sin(2 * np.pi * ph)
        top = osc('saw', ph) if kind != 'sq' else osc('square', ph, .5)
        x = sub * .9 + top * (.30 + .25 * np.exp(-t / .07))
        x = np.tanh(x * 1.4)
        x = lp(x, 1100)
        env = np.minimum(1, t / .004) * (.75 + .25 * np.exp(-t / .12))
        r = min(n, int(.015 * SR))
        env[-r:] *= np.linspace(1, 0, r)
        return x * env
    return cached(('bass', m, n, kind), f)


def arp_note(m, n, duty):
    def f():
        t = np.arange(n) / SR
        ph = np.cumsum(np.full(n, float(mtof(m)))) / SR
        x = osc('square', ph, duty) * .8 + osc('tri', ph) * .3
        x = lp(x, 5500)
        env = np.minimum(1, t / .002) * np.exp(-t / .085)
        r = min(n, int(.006 * SR))
        env[-r:] *= np.linspace(1, 0, r)
        return x * env
    return cached(('arp', m, n, duty), f)


def pad_note(m, n, var):
    def f():
        rel = int(.5 * SR)
        tot = n + rel
        t = np.arange(tot) / SR
        det = (-9, 4, 11) if var == 0 else (-4, 9, -11)
        x = np.zeros(tot)
        for c in det:
            ph = np.cumsum(np.full(tot, float(mtof(m + c / 100.0)))) / SR
            x += osc('saw', ph) * .3
        ph = np.cumsum(np.full(tot, float(mtof(m)))) / SR
        x += np.sin(2 * np.pi * ph) * .4
        x = lp(x, 1900)
        env = np.minimum(1, t / .35)
        env[n:] *= np.linspace(1, 0, rel)
        return x * env
    return cached(('pad', m, n, var), f)


def lead_note(m, n, kind):
    def f():
        rel = int(.07 * SR)
        tot = n + rel
        t = np.arange(tot) / SR
        fr = float(mtof(m)) * (1 + .005 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - .15) / .2, 0, 1))
        ph = np.cumsum(fr) / SR
        if kind == 'square':
            x = osc('square', ph, .5) * .5 + osc('saw', ph) * .3
        elif kind == 'saw':
            x = osc('saw', ph) * .5 + osc('saw', ph * 1.006) * .4
        elif kind == 'tri':
            x = osc('tri', ph) * .8 + np.sin(4 * np.pi * ph) * .15
        else:
            x = osc('square', ph, .3) * .6
        x = lp(x, 4200)
        env = np.minimum(1, t / .012) * (.78 + .22 * np.exp(-t / .15))
        env[n:] *= np.linspace(1, 0, rel)
        return x * env
    return cached(('lead', m, n, kind), f)


# ---------------------------------------------------------------- motor
class Mix:
    def __init__(self, N):
        self.N = N
        self.b = {k: np.zeros((N, 2), dtype=np.float32) for k in ('dr', 'sn', 'bass', 'pad', 'arp', 'lead')}

    def add(self, bus, x, pos, pan=0.0, vol=1.0):
        N = self.N
        pos = int(pos) % N
        gl = np.cos((pan + 1) * np.pi / 4) * vol
        gr = np.sin((pan + 1) * np.pi / 4) * vol
        L = len(x)
        buf = self.b[bus]
        e = min(L, N - pos)
        buf[pos:pos + e, 0] += x[:e] * gl
        buf[pos:pos + e, 1] += x[:e] * gr
        if e < L:
            rest = x[e:]
            while len(rest):
                k = min(len(rest), N)
                buf[:k, 0] += rest[:k] * gl
                buf[:k, 1] += rest[:k] * gr
                rest = rest[k:]


def circ_conv(x, ir):
    N = x.shape[0]
    L = ir.shape[0]
    nf = 1 << int(np.ceil(np.log2(N + L)))
    y = np.fft.irfft(np.fft.rfft(x, nf, axis=0) * np.fft.rfft(ir, nf, axis=0), nf, axis=0)
    out = y[:N].copy()
    tail = y[N:N + L - 1]
    out[:len(tail)] += tail
    return out


def make_ir(seconds, tau, seed):
    r = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = np.stack([r.standard_normal(n), r.standard_normal(n)], axis=1) * np.exp(-t / tau)[:, None]
    ir = lp(ir, 5500, pad=False)
    ir = hp(ir, 180, pad=False)
    pre = int(.012 * SR)
    ir = np.concatenate([np.zeros((pre, 2)), ir])
    return ir / np.sqrt(np.sum(ir ** 2)) * 1.2


def circ_delay(x, d, fb=.45, taps=6):
    out = np.zeros_like(x)
    for k in range(1, taps + 1):
        y = np.roll(x, k * d, axis=0)
        if k % 2 == 1:
            y = y[:, ::-1]
        out += y * (fb ** k)
    return out


def make_phrase(seed, dens):
    r = np.random.default_rng(seed)
    pool = TEMPL[dens]
    ta, tb, tc = (pool[int(r.integers(len(pool)))] for _ in range(3))

    def motif(t, end=None):
        d = 0
        o = []
        for k, (s, l) in enumerate(t):
            if k > 0:
                d += int(r.choice([-2, -1, -1, 0, 1, 1, 2]))
            d = max(-3, min(3, d))
            o.append([s, l, d])
        if end is not None:
            o[-1][2] = end
        return o
    m1, m2, m3, m4, m5 = motif(ta), motif(tb), motif(ta), motif(tc, 0), motif(tc, 2)
    return [m1, m2, m1, m4, m1, m2, m3, m5]


def tone_midi(base_low, pc, off):
    return base_low + ((pc - base_low) % 12) + off


def seq_tone(offs, i, use7):
    seq = offs if use7 else offs[:3]
    return seq[i % len(seq)] + 12 * (i // len(seq))


def render_song(sp, N_override=None, jingle=None):
    bpm, key = sp['bpm'], sp['key']
    SS = int(round(SR * 15.0 / bpm))
    total_bars = sum(s['bars'] for s in sp['sections'])
    N = total_bars * 16 * SS
    M = Mix(N)
    sd = sp['seed']
    kk = kick(*sp['kick'])
    sn = snare(sp['snare'])
    dp = DRUMS[sp['drumpat']]
    rr = np.random.default_rng(sd)
    phrases = {v: make_phrase(sd * 10 + i, sp['dens']) for i, v in enumerate('ABC')}
    kicks = []
    bar_g = 0
    for sec in sp['sections']:
        prog = sp['progs'][sec['prog']]
        pat = DRUMS[sec['dp']] if sec['dp'] else dp
        lvl = sec['drums']
        prev = None
        run = None
        for b in range(sec['bars']):
            root, q = prog[b % len(prog)]
            offs = CH[q]
            pc = (key + sec['shift'] + root) % 12
            b0 = (bar_g + b) * 16
            last = b == sec['bars'] - 1
            # --- batería
            if lvl:
                fill = sec['fill'] and last and lvl >= 2 and sec['bars'] >= 4
                for s in range(16):
                    pos = (b0 + s) * SS
                    kv = pat['k'][s]
                    if kv != '.' and not (fill and s >= 12):
                        v = int(kv) / 9.0
                        M.add('dr', kk, pos, 0, v)
                        kicks.append((pos, v))
                    if lvl >= 2 and pat['s'][s] != '.' and not (fill and s >= 12):
                        M.add('sn', sn, pos, 0.05, int(pat['s'][s]) / 9.0 * .85)
                    hv = pat['h'][s]
                    if hv != '.':
                        M.add('dr', hat(False), pos, .25 if s % 4 == 2 else -.25,
                              int(hv) / 9.0 * (.8 + .2 * rr.random()) * .5)
                    elif lvl >= 3:
                        M.add('dr', hat(False), pos, -.2 if s % 2 else .2, .12 * (.7 + .3 * rr.random()))
                    if lvl >= 2 and pat['o'][s] != '.':
                        M.add('dr', hat(True), pos, .3, int(pat['o'][s]) / 9.0 * .5)
                if fill:
                    for j, s in enumerate(range(12, 16)):
                        M.add('sn', sn, (b0 + s) * SS, 0.05, .45 + .15 * j)
                if b == 0 and sec['crash'] and lvl >= 2:
                    M.add('dr', crash(), b0 * SS, -.2, .45)
                    kicks.append((b0 * SS, 1.0))
            if last and sec['riser']:
                dur = 16 * SS / SR
                n = int(dur * SR)
                tt = np.arange(n) / SR
                rz = noise_sweep(dur, 400, 9000, rr, a=dur, d=1e6, vol=.5, k=6) * (tt / dur)
                M.add('sn', rz, b0 * SS, 0, .55)
                M.add('sn', np.sin(2 * np.pi * np.cumsum(220 * (4 ** (tt / dur))) / SR) * (tt / dur) * .15, b0 * SS, 0, .5)
            # --- bajo
            if sec['bass']:
                bp = BASS[sec['bass']]
                toks = [i for i, c in enumerate(bp) if c != '.']
                for ti, i in enumerate(toks):
                    j = toks[ti + 1] if ti + 1 < len(toks) else 16
                    off = {'r': 0, 'o': 12, 'f': 7, 't': offs[1]}[bp[i]]
                    m = tone_midi(28, pc, off)
                    nlen = int((j - i) * SS * (.9 if j - i <= 2 else .96))
                    M.add('bass', bass_note(m, nlen, 'sq' if sp['lead_kind'] == 'square' else 'saw'),
                          (b0 + i) * SS, 0, 1)
            # --- arpegio
            if sec['arp']:
                ap = ARP[sec['arp']]
                for i, c in enumerate(ap):
                    if c == '.':
                        continue
                    m = tone_midi(55, pc, seq_tone(offs, int(c), sp['arp7']))
                    M.add('arp', arp_note(m, int(SS * 1.8), sp['arp_duty']), (b0 + i) * SS,
                          .45 if (i // 1) % 2 else -.45, 1)
            # --- pad (acordes que se repiten se sostienen)
            if sec['pad'] > 0:
                key_c = (pc, q)
                if run and run['c'] == key_c:
                    run['bars'] += 1
                else:
                    if run:
                        _emit_pad(M, run, SS, sp)
                    run = dict(c=key_c, b0=b0, bars=1, pc=pc, offs=offs, lv=sec['pad'])
            # --- melodía
            if sec['lead']:
                var, anchor, octs = sec['lead']
                for s, l, d in phrases[var][b % 8]:
                    idx = max(0, anchor + d)
                    m = tone_midi(64, pc, seq_tone(offs, idx, True)) + octs
                    while m > 88:
                        m -= 12
                    nlen = int(l * SS * .94)
                    M.add('lead', lead_note(m, nlen, sp['lead_kind']), (b0 + s) * SS, .08, 1)
        if run:
            _emit_pad(M, run, SS, sp)
        bar_g += sec['bars']
    return M, N, SS, kicks


def _emit_pad(M, run, SS, sp):
    n = run['bars'] * 16 * SS
    pc, offs = run['pc'], run['offs']
    base = 48 + ((pc - 48) % 12)
    voicing = [offs[0], offs[2], offs[1] + 12, offs[3] + 12]
    for i, o in enumerate(voicing):
        m = base + o
        M.add('pad', pad_note(m, n, 0), run['b0'] * SS, -.35, .5 * run['lv'])
        M.add('pad', pad_note(m, n, 1), run['b0'] * SS, .35, .5 * run['lv'])


def duck_env(N, kicks, depth, tau=.09):
    duck = np.ones(N, dtype=np.float32)
    L = int(.35 * SR)
    shape = 1 - depth * np.exp(-np.arange(L) / (tau * SR))
    for pos, v in kicks:
        idx = (int(pos) + np.arange(L)) % N
        duck[idx] = np.minimum(duck[idx], 1 - (1 - shape) * v)
    return duck


def mixdown(sp, M, N, SS, kicks):
    b = M.b
    lv = sp['lv']
    dk = duck_env(N, kicks, sp['duck'])[:, None]
    dr = b['dr'] * lv['drums'] + b['sn'] * lv['drums'] * 1.0
    bass = b['bass'] * lv['bass'] * (1 - (1 - dk) * .6)
    pad = b['pad'] * lv['pad'] * dk
    arp = b['arp'] * lv['arp'] * (1 - (1 - dk) * .5)
    lead = b['lead'] * lv['lead']
    pad = lp(pad, 5000, pad=False)
    dry = dr + bass + pad + arp + lead
    # sends
    dly_in = arp * .5 + lead * .55
    delay = circ_delay(dly_in, 3 * SS, .45) * sp['delay']
    ir = make_ir(2.4, .6, sp['seed'])
    rv_in = pad * .35 + lead * .45 + arp * .20 + b['sn'] * lv['drums'] * .35 + delay * .4
    rev = circ_conv(rv_in.astype(np.float64), ir) * sp['reverb']
    return dry + delay + rev


def finish(x, target=TARGET_RMS):
    x = x.astype(np.float64)
    x -= x.mean(axis=0, keepdims=True)
    x = hp(x, 28, pad=False)
    rms = np.sqrt(np.mean(x ** 2))
    x *= target / rms
    knee = .55
    a = np.abs(x)
    x = np.where(a < knee, x, np.sign(x) * (knee + (CEIL - knee) * np.tanh((a - knee) / (CEIL - knee))))
    return x


def write_stereo_wav(path, x):
    pcm = np.round(np.clip(x, -1, 1) * 32767).astype('<i2')
    with wave.open(str(path), 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def encode(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.gettempdir()) / f'nr_{name}.wav'
    write_stereo_wav(tmp, x)
    ff = shutil.which('ffmpeg')
    dest = OUT / f'{name}.ogg'
    try:
        r = subprocess.run([ff, '-y', '-loglevel', 'error', '-i', str(tmp), '-map_metadata', '-1',
                            '-c:a', 'libvorbis', '-q:a', '4', str(dest)], capture_output=True, text=True)
        if r.returncode != 0:
            raise RuntimeError(r.stderr)
    finally:
        if tmp.exists():
            os.remove(tmp)
    return dest


def build_song(name):
    sp = SONGS[name]
    _cache.clear()
    M, N, SS, kicks = render_song(sp)
    x = finish(mixdown(sp, M, N, SS, kicks))
    dur = N / SR
    assert 60 <= dur <= 100, (name, dur)
    encode(name, x)
    print(f'{name:12s} {dur:6.1f}s  bpm {sp["bpm"]}  compases {N // (16 * SS)}')


def build_muerte():
    """Jingle de 5.5 s: caida en La menor, sin loop (cola de reverb dentro de la duracion)."""
    _cache.clear()
    bpm = 80
    SS = int(round(SR * 15.0 / bpm))
    N = int(9 * SR)
    M = Mix(N)
    kk = kick(46, 110, .2, 1.6)
    M.add('dr', kk, 0, 0, 1)
    M.add('dr', kk, 12 * SS, 0, .8)
    M.add('sn', snare('clap'), 12 * SS, 0, .6)
    notes = [(76, 0, 4), (72, 4, 4), (69, 8, 4), (64, 12, 14)]
    for m, s, l in notes:
        M.add('lead', lead_note(m, int(l * SS * .95), 'saw'), s * SS, .05, 1)
        M.add('lead', lead_note(m - 12, int(l * SS * .95), 'tri'), s * SS, -.1, .6)
    for i, m in enumerate((45, 48, 52, 57)):
        M.add('pad', pad_note(m, int(24 * SS), i % 2), 0, -.3 if i % 2 else .3, .5)
    M.add('bass', bass_note(33, int(26 * SS), 'saw'), 0, 0, 1)
    M.add('bass', bass_note(29, int(14 * SS), 'saw'), 12 * SS, 0, .6)
    sp = dict(lv=dict(pad=.6, arp=.3, lead=.5, bass=.7, drums=.8), duck=.0, delay=.35, reverb=.55, seed=5)
    mixd = mixdown(sp, M, N, SS, [])
    L = int(5.6 * SR)
    mixd = mixd[:L].copy()
    x = finish(mixd)
    fo = int(1.0 * SR)
    x[-fo:] *= (0.5 * (1 + np.cos(np.linspace(0, np.pi, fo))))[:, None]
    fo2 = int(.004 * SR)
    x[:fo2] *= np.linspace(0, 1, fo2)[:, None]
    encode('muerte', x)
    print(f'muerte       {L / SR:6.1f}s  (jingle, sin loop)')


def main():
    names = sys.argv[1:] or list(SONGS) + ['muerte']
    for n in names:
        if n == 'muerte':
            build_muerte()
        else:
            build_song(n)


if __name__ == '__main__':
    main()
