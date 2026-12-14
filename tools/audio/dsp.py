"""Utilidades de sintesis compartidas (numpy puro). Todo el audio de NULL//RUNNER es sintesis propia."""
import zlib
import wave
import numpy as np

SR = 44100


def rng_for(name, seed=1337):
    return np.random.default_rng(zlib.crc32(name.encode()) ^ seed)


def mtof(m):
    return 440.0 * 2.0 ** ((np.asarray(m, dtype=float) - 69.0) / 12.0)


def _filt(x, fc, order, high, pad):
    x = np.asarray(x, dtype=float)
    if pad:
        if x.ndim == 1:
            x = np.concatenate([x, np.zeros(int(0.06 * SR))])
        else:
            x = np.concatenate([x, np.zeros((int(0.06 * SR), x.shape[1]))])
    n = x.shape[0]
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    r = (f / fc) ** order
    H = (r / np.sqrt(1 + r * r)) if high else (1.0 / np.sqrt(1 + r * r))
    if x.ndim == 2:
        H = H[:, None]
    return np.fft.irfft(X * H, n=n, axis=0)


def lp(x, fc, order=2, pad=True):
    n = len(x)
    return _filt(x, fc, order, False, pad)[:n]


def hp(x, fc, order=2, pad=True):
    n = len(x)
    return _filt(x, fc, order, True, pad)[:n]


def white(n, rng):
    return rng.standard_normal(n)


def osc(kind, ph, duty=0.5):
    p = ph % 1.0
    if kind == 'sine':
        return np.sin(2 * np.pi * p)
    if kind == 'square':
        return np.where(p < duty, 1.0, -1.0)
    if kind == 'saw':
        return 2 * p - 1
    if kind == 'tri':
        return 4 * np.abs(p - 0.5) - 1
    raise ValueError(kind)


def tone(dur, f0=440.0, f1=None, kind='sine', duty=0.5, a=0.002, d=None, vol=1.0,
         vib=None, trem=None, freq=None):
    if freq is not None:
        f = np.asarray(freq, dtype=float)
        n = len(f)
    else:
        n = int(dur * SR)
        tt = np.arange(n) / SR
        f = f0 * (f1 / f0) ** (tt / dur) if f1 else np.full(n, float(f0))
    tt = np.arange(n) / SR
    if vib:
        f = f * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * tt))
    ph = np.cumsum(f) / SR
    x = osc(kind, ph, duty)
    if d is None:
        d = (n / SR) / 3
    env = np.minimum(1.0, tt / max(a, 1e-4)) * np.exp(-tt / d)
    if trem:
        env = env * (1 - trem[1] + trem[1] * 0.5 * (1 + np.sin(2 * np.pi * trem[0] * tt)))
    rel = int(0.004 * SR)
    if n > rel:
        env[-rel:] *= np.linspace(1, 0, rel)
    return x * env * vol


def noise(dur, rng, a=0.001, d=None, lo=None, hi=None, vol=1.0):
    n = int(dur * SR)
    tt = np.arange(n) / SR
    x = rng.standard_normal(n)
    if d is None:
        d = dur / 3
    x = x * np.minimum(1.0, tt / max(a, 1e-4)) * np.exp(-tt / d)
    if lo:
        x = hp(x, lo)
    if hi:
        x = lp(x, hi)
    return x * vol


def noise_sweep(dur, fc0, fc1, rng, a=0.002, d=None, vol=1.0, k=8):
    n = int(dur * SR)
    tt = np.arange(n) / SR
    w = rng.standard_normal(n)
    cuts = np.geomspace(fc0, fc1, k)
    pos = np.linspace(0, k - 1, n)
    out = np.zeros(n)
    for i, c in enumerate(cuts):
        wt = np.clip(1 - np.abs(pos - i), 0, 1)
        out += wt * lp(w, c)
    if d is None:
        d = dur / 3
    out = out * np.minimum(1.0, tt / max(a, 1e-4)) * np.exp(-tt / d)
    return out * vol


def bitcrush(x, bits=None, hold=1):
    x = np.asarray(x)
    n = len(x)
    if hold > 1:
        x = np.repeat(x[::hold], hold)[:n]
    if bits:
        q = 2 ** (bits - 1)
        m = max(np.max(np.abs(x)), 1e-9)
        x = np.round(x / m * q) / q * m
    return x


def dist(x, drive=2.0):
    m = max(np.max(np.abs(x)), 1e-9)
    return np.tanh(x / m * drive) / np.tanh(drive) * m


def place(out, x, at_samples, vol=1.0):
    i = int(at_samples)
    if i >= len(out):
        return
    seg = x[:len(out) - i]
    out[i:i + len(seg)] += seg * vol


def write_wav(path, x, sr=SR, channels=1):
    x = np.clip(x, -1, 1)
    pcm = np.round(x * 32767).astype('<i2')
    with wave.open(str(path), 'wb') as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())
