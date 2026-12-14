"""Genera assets/audio/sfx/<id>.wav por sintesis propia (44100 Hz, 16 bit, mono, pico -3 dBFS).
Uso: python tools/audio/gen_sfx.py [id ...]   (semilla fija por id: salida reproducible; sin ids, todos)"""
from pathlib import Path
import numpy as np
from dsp import *

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'audio' / 'sfx'
PEAK = 10 ** (-3 / 20)
REG = {}
R = None


def sfx(fn):
    REG[fn.__name__] = fn
    return fn


def mix(parts, dur):
    out = np.zeros(int(dur * SR))
    for x, at, v in parts:
        place(out, x, at * SR, v)
    return out


def arp(notes, step, kind='square', duty=0.5, d=0.08, vol=1.0, tail=0.06, a=0.002):
    dur = step * len(notes) + tail
    out = np.zeros(int(dur * SR))
    for i, f in enumerate(notes):
        place(out, tone(step + tail, f, kind=kind, duty=duty, a=a, d=d, vol=vol), i * step * SR)
    return out


def steppy(dur, step, fmin, fmax):
    n = int(dur * SR)
    k = int(np.ceil(dur / step))
    fr = np.exp(R.uniform(np.log(fmin), np.log(fmax), k))
    return np.resize(np.repeat(fr, int(step * SR)), n)


def shape(x, a, d):
    t = np.arange(len(x)) / SR
    return x * np.minimum(1, t / a) * np.exp(-t / d)


def explo(dur, vol=1.0, low=110):
    return mix([(noise_sweep(dur, 5500, 150, R, a=0.002, d=dur / 3.2), 0, 1.0 * vol),
                (tone(dur, low, low / 4, 'sine', d=dur / 3, vol=1.2 * vol), 0, 1)], dur)


@sfx
def disparo():
    x = mix([(tone(.14, 1100, 260, 'square', duty=.25, d=.05, vol=.8), 0, 1),
             (tone(.14, 500, 120, 'saw', d=.06, vol=.5), 0, 1),
             (noise(.06, R, d=.015, hi=3500, vol=.5), 0, 1)], .14)
    return lp(bitcrush(x, bits=7), 3800)


@sfx
def disparo_enemigo():
    x = mix([(tone(.2, 520, 140, 'saw', d=.09, vol=.7, vib=(30, .03)), 0, 1),
             (tone(.2, 260, 70, 'square', duty=.35, d=.08, vol=.5), 0, 1),
             (noise(.08, R, d=.02, hi=2500, vol=.3), 0, 1)], .2)
    return lp(x, 3000)


@sfx
def tajo():
    x = mix([(shape(noise_sweep(.2, 6000, 1200, R), .03, .08), 0, 1),
             (tone(.2, 900, 250, 'saw', a=.01, d=.07, vol=.25), 0, 1)], .2)
    return lp(x, 6500)


@sfx
def dagas():
    def one(v):
        return mix([(shape(noise_sweep(.12, 7000, 2000, R), .015, .045), 0, 1),
                    (tone(.12, 1300, 400, 'saw', a=.005, d=.04, vol=.2), 0, 1)], .12) * v
    x = mix([(one(1), 0, 1), (one(.8), .09, 1), (tone(.15, 2200, 1800, 'sine', d=.03, vol=.12), .09, 1)], .25)
    return lp(x, 7000)


@sfx
def golpe():
    x = mix([(tone(.12, 200, 55, 'sine', d=.05, vol=1), 0, 1),
             (tone(.1, 320, 90, 'square', d=.025, vol=.3), 0, 1),
             (noise(.05, R, d=.012, hi=2200, vol=.45), 0, 1)], .12)
    return lp(x, 3500)


@sfx
def golpe_critico():
    x = mix([(tone(.25, 220, 45, 'sine', d=.1, vol=1.1), 0, 1),
             (tone(.2, 420, 90, 'square', d=.05, vol=.4), 0, 1),
             (bitcrush(noise(.15, R, d=.04, hi=5000, vol=.6), 6), 0, 1),
             (arp([1318, 1760, 2349], .045, 'sine', d=.1, vol=.35), .03, 1)], .32)
    return lp(x, 6000)


@sfx
def golpe_pared():
    x = mix([(noise(.1, R, d=.03, hi=1400, vol=1), 0, 1),
             (tone(.1, 130, 70, 'sine', d=.04, vol=.8), 0, 1),
             (tone(.1, 90, 60, 'square', d=.03, vol=.2), 0, 1)], .1)
    return lp(x, 1800)


@sfx
def dash():
    x = mix([(shape(noise_sweep(.22, 500, 5000, R), .05, .07), 0, 1),
             (tone(.22, 180, 800, 'saw', a=.02, d=.08, vol=.3), 0, 1)], .22)
    return lp(x, 7000)


@sfx
def habilidad_embestida():
    x = mix([(tone(.5, 70, 260, 'saw', a=.05, d=.25, vol=.8), 0, 1),
             (shape(noise_sweep(.5, 300, 3000, R), .15, .2), 0, .6),
             (tone(.5, 50, 40, 'sine', d=.3, vol=.8), 0, 1)], .5)
    return lp(dist(x, 3), 5000)


@sfx
def habilidad_forkbomb():
    parts = []
    for k in range(4):
        parts.append((arp([330, 440, 554, 659], .05, 'square', duty=.25, d=.05, vol=.35), k * .07, 1))
    x = mix(parts, .75)
    place(x, explo(.3, .9, 100), .42 * SR)
    return lp(x, 6000)


@sfx
def habilidad_camuflaje():
    x = mix([(tone(.6, 1400, 260, 'sine', a=.02, d=.25, trem=(18, .5), vol=.7), 0, 1),
             (tone(.6, 2100, 390, 'tri', d=.2, vol=.3, vib=(7, .02)), 0, 1),
             (noise(.4, R, d=.15, lo=3000, vol=.2), 0, 1)], .6)
    return lp(x, 5000)


@sfx
def mina_explota():
    x = dist(explo(.6, 1.0, 140), 1.6)
    place(x, bitcrush(noise(.2, R, d=.06, hi=4000, vol=.4), 5), .06 * SR)
    return x


@sfx
def jugador_danado():
    x = mix([(tone(.3, 420, 90, 'saw', d=.12, vol=.8, vib=(25, .05)), 0, 1),
             (noise(.12, R, d=.04, lo=300, hi=4000, vol=.5), 0, 1)], .3)
    return lp(bitcrush(x, 6, 3), 4500)


@sfx
def jugador_muerte():
    x = mix([(tone(1.1, 520, 35, 'saw', a=.005, d=.5, vol=.8, vib=(14, .08)), 0, 1),
             (tone(1.1, 260, 25, 'square', duty=.4, d=.45, vol=.5), 0, 1),
             (noise_sweep(1.1, 4000, 150, R, d=.4, vol=.5), 0, 1)], 1.1)
    t = np.arange(len(x)) / SR
    gate = np.where((t < .45) | (np.sin(2 * np.pi * 14 * t) > -.5), 1.0, 0.0)
    return lp(bitcrush(x, 6, 4) * gate, 4500)


@sfx
def escudo_roto():
    parts = [(noise(.4, R, d=.07, lo=2500, hi=9000, vol=.6), 0, 1),
             (tone(.3, 600, 120, 'square', d=.06, vol=.5), 0, 1)]
    for f in (2300, 3170, 4420):
        parts.append((tone(.35, f, kind='sine', d=.12, vol=.2), 0, 1))
    return lp(mix(parts, .4), 8000)


@sfx
def enemigo_muerte():
    x = mix([(tone(.3, 640, 70, 'square', d=.1, vol=.7), 0, 1),
             (noise(.15, R, d=.04, hi=4000, vol=.5), 0, 1)], .3)
    return lp(bitcrush(x, 5, 2), 5000)


@sfx
def enemigo_aparece():
    x = mix([(tone(.35, 160, 820, 'tri', a=.02, d=.2, vol=.8, trem=(25, .3)), 0, 1),
             (tone(.35, 320, 1640, 'sine', a=.02, d=.15, vol=.3), 0, 1),
             (shape(noise_sweep(.35, 500, 3000, R), .1, .1), 0, .2)], .35)
    return lp(x, 5000)


@sfx
def enemigo_aviso():
    x = mix([(tone(.11, 880, 880, 'square', d=.06, vol=.6), 0, 1),
             (tone(.11, 740, 740, 'square', d=.06, vol=.6), .14, 1)], .28)
    return lp(x, 3000)


@sfx
def elite_aparece():
    x = mix([(tone(.8, 60, 120, 'saw', a=.05, d=.5, vol=.9), 0, 1),
             (tone(.8, 62, 126, 'square', a=.05, d=.5, vol=.4), 0, 1),
             (arp([330, 392, 494, 392, 494, 659], .07, 'square', duty=.25, d=.06, vol=.3), .1, 1),
             (tone(.8, 800, 1600, 'tri', a=.3, d=.3, vol=.25, trem=(12, .5)), 0, 1),
             (tone(.4, 90, 40, 'sine', d=.15, vol=1), 0, 1)], .8)
    return lp(dist(x, 2.5), 5000)


@sfx
def explosion():
    x = explo(.9, 1.0, 110)
    place(x, tone(.9, 45, 30, 'saw', d=.35, vol=.3), 0)
    return dist(x, 2)


@sfx
def rayo():
    n = int(.4 * SR)
    gate = np.repeat(R.random(n // 220 + 1) > .45, 220)[:n]
    crk = hp(white(n, R) * np.exp(-np.arange(n) / SR / .12), 1500) * gate
    x = mix([(crk, 0, .8),
             (tone(.4, 0, kind='saw', d=.12, vol=.4, freq=steppy(.4, .012, 800, 3000)), 0, 1),
             (tone(.1, 100, 50, 'sine', d=.05, vol=.8), 0, 1)], .4)
    return lp(bitcrush(x, 6), 7000)


@sfx
def fuego():
    n = int(.5 * SR)
    flick = np.interp(np.arange(n), np.linspace(0, n, 40), .55 + .45 * R.random(40))
    x = shape(noise_sweep(.5, 2500, 700, R), .05, .25) * flick
    x = mix([(x, 0, .8), (tone(.5, 90, 70, 'saw', a=.05, d=.25, vol=.35), 0, 1)], .5)
    return lp(x, 4000)


@sfx
def hielo():
    x = mix([(arp([1175, 1568, 1760, 2349], .05, 'sine', d=.12, vol=.5, tail=.15), 0, 1),
             (noise(.1, R, d=.08, lo=4000, vol=.15), 0, 1),
             (tone(.4, 800, 1200, 'tri', d=.15, vol=.2), 0, 1)], .45)
    return lp(x, 6000)


@sfx
def corrupcion():
    n = int(.6 * SR)
    x = mix([(tone(.6, 0, kind='square', d=.5, vol=.5, freq=steppy(.6, .04, 80, 900)), 0, 1),
             (tone(.6, 55, 52, 'saw', d=.4, vol=.6, vib=(9, .1)), 0, 1),
             (noise(.6, R, d=.3, lo=2000, vol=.25), 0, 1)], .6)
    t = np.arange(n) / SR
    gate = np.where(np.sin(2 * np.pi * 9 * t) > -.3, 1.0, 0.0)
    return lp(bitcrush(x, 4, 5) * gate, 5000)


@sfx
def recoger_xp():
    x = mix([(tone(.06, 660, kind='tri', d=.03, vol=.8), 0, 1),
             (tone(.07, 880, kind='tri', d=.04, vol=.8), .035, 1)], .1)
    return lp(x, 2500)


@sfx
def recoger_bits():
    x = arp([784, 1175], .06, 'square', duty=.25, d=.05, vol=.5, tail=.04)
    return lp(x, 3500)


@sfx
def recoger_datos():
    x = mix([(arp([523, 659, 784, 1047], .055, 'square', duty=.25, d=.06, vol=.5, tail=.08), 0, 1),
             (arp([262, 330, 392, 523], .055, 'sine', d=.1, vol=.4, tail=.08), 0, 1)], .3)
    return lp(x, 4000)


@sfx
def recoger_vida():
    base = arp([523, 659, 784, 1047], .07, 'tri', d=.15, vol=.8, tail=.15)
    x = mix([(base, 0, 1), (base, .004, .6),
             (arp([1047, 1319, 1568, 2093], .07, 'sine', d=.12, vol=.2, tail=.15), 0, 1)], .45)
    return lp(x, 4500)


@sfx
def recoger_artefacto():
    x = mix([(arp([392, 494, 587, 740, 988, 1175], .07, 'sine', d=.25, vol=.6, tail=.4), 0, 1),
             (arp([784, 988, 1175, 1480, 1975, 2349], .07, 'tri', d=.2, vol=.2, tail=.4), 0, 1),
             (shape(noise(.8, R, lo=5000, hi=9000), .3, .3), 0, .12),
             (tone(.8, 98, 196, 'tri', a=.3, d=.4, vol=.3), 0, 1)], .85)
    return lp(x, 7000)


@sfx
def subir_nivel():
    parts = [(arp([523, 659, 784, 1047, 1319, 1568], .075, 'square', duty=.25, d=.09, vol=.4, tail=.1), 0, 1),
             (arp([523, 659, 784, 1047, 1319, 1568], .075, 'tri', d=.1, vol=.5, tail=.1), 0, 1)]
    for f in (523, 659, 784, 1047):
        parts.append((tone(.5, f, kind='tri', d=.35, vol=.25), .45, 1))
    return lp(mix(parts, .95), 5000)


@sfx
def exploit_elegir():
    parts = [(tone(.3, 300, 1200, 'saw', a=.005, d=.1, vol=.4), 0, 1),
             (noise(.1, R, d=.05, lo=3000, vol=.2), .12, 1)]
    for f in (440, 554, 659):
        parts.append((tone(.33, f, kind='square', duty=.25, d=.2, vol=.3), .12, 1))
    return lp(mix(parts, .45), 5000)


@sfx
def sinergia():
    x = mix([(arp([330, 392, 494, 659], .07, 'tri', d=.1, vol=.6, tail=.1), 0, 1),
             (arp([1319, 988, 784, 659], .07, 'sine', d=.1, vol=.4, tail=.1), 0, 1),
             (arp([1568, 2093], .08, 'sine', d=.1, vol=.2, tail=.2), .35, 1)] +
            [(tone(.35, f, kind='tri', d=.3, vol=.3), .35, 1) for f in (330, 494, 659, 988)], .7)
    return lp(x, 6000)


@sfx
def puerta_abre():
    x = mix([(shape(noise_sweep(.5, 300, 2500, R), .1, .2), 0, .5),
             (tone(.55, 90, 180, 'saw', a=.05, d=.3, vol=.5), 0, 1),
             (tone(.12, 140, 60, 'sine', d=.05, vol=.8), 0, 1),
             (noise(.08, R, d=.02, hi=1500, vol=.7), .45, 1)], .6)
    return lp(x, 4000)


@sfx
def puerta_entra():
    x = mix([(shape(noise_sweep(.7, 6000, 300, R), .02, .3), 0, .6),
             (tone(.7, 600, 60, 'saw', d=.3, vol=.5), 0, 1),
             (tone(.4, 80, 30, 'sine', d=.2, vol=1.0), .35, 1)], .7)
    return lp(dist(x, 2), 5000)


@sfx
def compra():
    x = mix([(arp([988, 1319], .08, 'square', d=.08, vol=.5, tail=.12), 0, 1),
             (tone(.2, 1976, kind='sine', d=.06, vol=.2), .08, 1)], .3)
    return lp(x, 4000)


@sfx
def compra_denegada():
    x = mix([(tone(.1, 150, 140, 'saw', d=.1, vol=.8), 0, 1), (tone(.12, 120, 110, 'saw', d=.1, vol=.8), .13, 1),
             (tone(.25, 75, 70, 'square', d=.1, vol=.3), 0, 1)], .28)
    return lp(bitcrush(x, 6), 1800)


@sfx
def menu_mover():
    return lp(tone(.06, 520, 600, 'tri', d=.025, vol=.8), 2500)


@sfx
def menu_aceptar():
    x = mix([(arp([587, 880], .06, 'tri', d=.07, vol=.7, tail=.06), 0, 1),
             (arp([587, 880], .06, 'square', d=.05, vol=.2, tail=.06), 0, 1)], .16)
    return lp(x, 3500)


@sfx
def menu_atras():
    x = mix([(tone(.14, 700, 420, 'tri', d=.07, vol=.8), 0, 1),
             (tone(.14, 700, 420, 'square', d=.05, vol=.2), 0, 1)], .16)
    return lp(x, 3000)


@sfx
def pausa():
    x = mix([(tone(.3, 640, 320, 'sine', d=.12, vol=.7), 0, 1),
             (tone(.3, 960, 480, 'tri', d=.1, vol=.3), 0, 1)], .3)
    return lp(x, 3000)


@sfx
def dialogo_letra():
    return lp(tone(.05, 420, 400, 'tri', a=.001, d=.02, vol=.8), 2000)


@sfx
def dialogo_avanza():
    x = mix([(tone(.14, 480, 720, 'tri', d=.06, vol=.8), 0, 1),
             (tone(.14, 480, 720, 'square', d=.04, vol=.15), 0, 1)], .14)
    return lp(x, 3000)


@sfx
def jefe_aviso():
    parts = [(tone(.3, 220 if k % 2 == 0 else 165, kind='saw', d=.2, vol=.7), k * .3, 1) for k in range(4)]
    parts += [(tone(.5, 70, 35, 'sine', d=.4, vol=.8), 0, 1), (tone(.5, 70, 35, 'sine', d=.4, vol=.8), .6, 1)]
    return lp(dist(mix(parts, 1.2), 3), 3000)


@sfx
def jefe_fase():
    x = mix([(tone(.7, 100, 500, 'saw', a=.1, d=.5, vol=.6, vib=(20, .04)), 0, 1),
             (tone(.4, 100, 28, 'sine', d=.3, vol=1.1), .7, 1),
             (noise_sweep(.3, 5000, 200, R, d=.1), .7, .7)], 1.0)
    x[:int(.5 * SR)] = bitcrush(x[:int(.5 * SR)], 7, 2)
    return lp(dist(x, 2.2), 5500)


@sfx
def jefe_muerte():
    x = np.zeros(int(1.2 * SR))
    for at, v in ((0, .6), (.18, .55), (.38, .7), (.58, .8), (.82, 1.0)):
        place(x, explo(.4 if v < 1 else .38, v, 120), at * SR)
    place(x, bitcrush(tone(1.2, 700, 30, 'saw', d=.6, vol=.4), 5, 3), 0)
    return lp(dist(x, 1.8), 5500)


@sfx
def laser_carga():
    x = mix([(tone(1.0, 180, 1500, 'sine', a=.05, d=3, vol=.6, trem=(28, .4)), 0, 1),
             (tone(1.0, 90, 750, 'saw', d=3, vol=.25), 0, 1),
             (shape(noise(1.0, R, lo=4000, hi=8000), .9, 1), 0, .1)], 1.0)
    return lp(x * np.linspace(.35, 1, len(x)), 5000)


@sfx
def laser_dispara():
    x = mix([(tone(.5, 2200, 140, 'saw', a=.002, d=.18, vol=.5), 0, 1),
             (noise_sweep(.5, 7000, 500, R, d=.12, vol=.5), 0, 1),
             (tone(.4, 110, 45, 'sine', d=.12, vol=1), 0, 1)], .5)
    return lp(dist(x, 2.5), 6000)


@sfx
def teletransporte():
    x = mix([(tone(.2, 300, 1800, 'sine', d=.1, vol=.7), 0, 1),
             (tone(.22, 1800, 200, 'tri', d=.08, vol=.5), .17, 1),
             (noise(.15, R, d=.05, lo=3000, vol=.2), .15, 1)], .4)
    t = np.arange(len(x)) / SR
    return lp(bitcrush(x, 6, 2) * np.where(np.sin(2 * np.pi * 30 * t) > -.7, 1.0, 0.0), 6000)


@sfx
def invocar():
    parts = [(tone(.7, f, f * 1.5, 'saw', a=.2, d=.5, vol=.3), 0, 1) for f in (110, 165, 220, 110.8)]
    parts += [(tone(.7, 200, 900, 'sine', trem=(15, .5), vol=.3, d=.4), 0, 1),
              (noise_sweep(.7, 400, 2500, R, a=.3, d=.4, vol=.25), 0, 1)]
    return lp(mix(parts, .7), 3000)


@sfx
def onda_choque():
    x = mix([(tone(.5, 160, 28, 'sine', d=.18, vol=1.1), 0, 1),
             (noise_sweep(.5, 4000, 150, R, a=.01, d=.2, vol=.5), 0, 1),
             (tone(.5, 500, 100, 'square', d=.1, vol=.25), 0, 1)], .5)
    return lp(dist(x, 1.5), 5000)


@sfx
def decision():
    parts = [(tone(.8, 196, kind='tri', a=.01, d=.5, vol=.7), 0, 1),
             (tone(.8, 233, kind='tri', a=.01, d=.5, vol=.6), 0, 1)]
    for at in (0, .3):
        parts.append((tone(.5, 784, kind='sine', d=.4, vol=.3), at, 1))
        parts.append((tone(.5, 1568 * 1.002, kind='sine', d=.3, vol=.12), at, 1))
    return lp(mix(parts, .8), 4000)


@sfx
def glitch():
    n = int(.3 * SR)
    x = mix([(tone(.3, 0, kind='square', d=1, vol=.6, freq=steppy(.3, .035, 100, 2500)), 0, 1),
             (noise(.3, R, d=1, lo=500, vol=.3), 0, 1)], .3)
    gate = np.repeat(R.random(n // 450 + 1) > .35, 450)[:n]
    return lp(bitcrush(x, 5, 3) * gate, 6000)


# --- Fase 7AF: sonidos que faltaban a los efectos de 7A1/7A2 ---

@sfx
def cofre_abre():
    # Pestillo metálico, bisagra que cruje al levantar la tapa y destello de monedas al abrirse.
    bisagra = tone(.28, 240, 420, 'saw', a=.02, d=.12, vol=.35, vib=(22, .06))
    x = mix([(noise(.04, R, d=.01, lo=1500, hi=6000, vol=.8), 0, 1),
             (tone(.06, 900, 600, 'square', duty=.3, d=.02, vol=.35), 0, 1),
             (lp(bisagra, 2500), .05, 1),
             (tone(.12, 110, 70, 'sine', d=.05, vol=.7), .3, 1),
             (arp([1047, 1319, 1568, 2093], .045, 'sine', d=.12, vol=.35, tail=.18), .34, 1),
             (shape(noise(.3, R, lo=6000, hi=10000), .02, .1), .34, .1)], .72)
    return lp(x, 7000)


@sfx
def recoger_llave():
    # Tintineo de llavero: dos golpes metálicos inarmónicos y un brillo corto.
    def tin(f, v):
        return mix([(tone(.3, f, kind='sine', d=.09, vol=v), 0, 1),
                    (tone(.3, f * 2.76, kind='sine', d=.05, vol=v * .5), 0, 1),
                    (tone(.3, f * 5.4, kind='sine', d=.03, vol=v * .25), 0, 1)], .3)
    x = mix([(tin(1480, .6), 0, 1), (tin(1975, .5), .07, 1),
             (noise(.03, R, d=.008, lo=4000, vol=.3), 0, 1),
             (arp([2637, 3136], .05, 'tri', d=.06, vol=.2, tail=.08), .14, 1)], .4)
    return lp(x, 9000)


@sfx
def pagina():
    # Hoja que pasa: barrido de ruido de papel con un leve golpe al asentarse.
    x = mix([(shape(noise_sweep(.22, 1800, 5500, R), .06, .07), 0, .8),
             (shape(noise(.22, R, lo=600, hi=2500), .1, .05), .04, .4),
             (noise(.03, R, d=.01, hi=1800, vol=.4), .2, 1)], .26)
    return lp(x, 7000)


@sfx
def sello():
    # Sello de goma que cae: golpe grave y seco con un poco de cuerpo de madera.
    x = mix([(tone(.18, 150, 55, 'sine', d=.06, vol=1.1), 0, 1),
             (noise(.05, R, d=.012, lo=200, hi=1600, vol=.8), 0, 1),
             (tone(.12, 420, 300, 'tri', d=.03, vol=.25), 0, 1),
             (noise(.02, R, d=.006, lo=2000, hi=5000, vol=.15), .1, 1)], .22)
    return lp(x, 3500)


# --- V2-3: armas con rareza, comerciante y consumibles ---

@sfx
def arma_cae():
    # Arma que cae al suelo: golpe metálico corto y un brillo ascendente de datos.
    x = mix([(tone(.12, 320, 180, 'tri', d=.04, vol=.7), 0, 1),
             (noise(.04, R, d=.012, lo=1800, hi=7000, vol=.6), 0, 1),
             (arp([784, 988, 1319], .04, 'square', duty=.25, d=.06, vol=.25, tail=.1), .06, 1)], .34)
    return lp(x, 8000)


@sfx
def arma_legendaria():
    # Fanfarria corta: arpegio mayor ascendente con cola brillante y un golpe grave debajo.
    x = mix([(tone(.5, 110, 82, 'sine', d=.2, vol=.9), 0, 1),
             (arp([523, 659, 784, 1047], .07, 'square', duty=.5, d=.14, vol=.4, tail=.3), 0, 1),
             (arp([1047, 1319, 1568, 2093], .07, 'sine', d=.2, vol=.3, tail=.35), .05, 1),
             (shape(noise(.5, R, lo=6000, hi=11000), .05, .2), .28, .12)], .95)
    return lp(x, 9000)


@sfx
def arma_equipar():
    # Cerrojo que encaja y un zumbido de arranque.
    x = mix([(noise(.03, R, d=.008, lo=2000, hi=7000, vol=.8), 0, 1),
             (tone(.05, 700, 420, 'square', duty=.3, d=.02, vol=.4), 0, 1),
             (tone(.22, 180, 360, 'saw', a=.02, d=.12, vol=.3), .05, 1)], .3)
    return lp(x, 6000)


@sfx
def comerciante():
    # PROXY se descarga: chirrido de módem y una campanilla de tienda.
    modem = tone(.3, 1200, 2400, 'square', duty=.5, d=.2, vol=.18, vib=(30, .2))
    x = mix([(shape(noise_sweep(.2, 600, 4000, R), .01, .08), 0, .4),
             (lp(modem, 4000), .02, 1),
             (tone(.4, 1568, kind='sine', d=.15, vol=.45), .3, 1),
             (tone(.4, 2093, kind='sine', d=.12, vol=.3), .38, 1)], .8)
    return lp(x, 8000)


@sfx
def consumible():
    # Cápsula que se rompe: chasquido y burbuja ascendente.
    x = mix([(noise(.03, R, d=.01, lo=1500, hi=6000, vol=.7), 0, 1),
             (tone(.2, 300, 900, 'sine', d=.1, vol=.6), .02, 1),
             (tone(.15, 900, 1400, 'tri', d=.06, vol=.25), .1, 1)], .3)
    return lp(x, 7000)


# --- V2-4: Daemonista y Phreaker ---
@sfx
def modem():
    # Onda sónica del módem: chirrido de acoplador acústico que sube y un soplido.
    x = mix([(tone(.16, 1200, 2200, 'square', duty=.5, d=.09, vol=.35, vib=(45, .15)), 0, 1),
             (tone(.16, 600, 1100, 'tri', d=.08, vol=.4), 0, 1),
             (shape(noise_sweep(.12, 2500, 800, R), .005, .05), 0, .35)], .18)
    return lp(bitcrush(x, bits=8), 6000)


@sfx
def tono_2600():
    # El tono de 2600 Hz de los phreakers: limpio, con un anillo que se abre.
    x = mix([(tone(.45, 2600, kind='sine', a=.004, d=.25, vol=.55), 0, 1),
             (tone(.45, 1300, kind='square', duty=.5, a=.004, d=.18, vol=.15), 0, 1),
             (tone(.3, 180, 90, 'sine', d=.12, vol=.6), 0, 1)], .5)
    return lp(x, 9000)


@sfx
def proceso():
    # Disparo de un proceso de la Daemonista: bip corto y agudo.
    x = mix([(tone(.07, 1800, 2400, 'square', duty=.25, d=.03, vol=.5), 0, 1),
             (noise(.02, R, d=.006, lo=3000, hi=8000, vol=.3), 0, 1)], .08)
    return lp(bitcrush(x, bits=6), 7000)


@sfx
def cron():
    # Lanzamiento de procesos kamikaze: tres bips que suben y un zumbido.
    x = mix([(arp([880, 1175, 1568], .05, kind='square', duty=.3, d=.04, vol=.5), 0, 1),
             (tone(.3, 140, 220, 'saw', a=.02, d=.15, vol=.3), .05, 1)], .36)
    return lp(x, 6500)


REQUIRED = ("disparo disparo_enemigo tajo dagas golpe golpe_critico golpe_pared dash habilidad_embestida "
            "habilidad_forkbomb habilidad_camuflaje mina_explota jugador_danado jugador_muerte escudo_roto "
            "enemigo_muerte enemigo_aparece enemigo_aviso elite_aparece explosion rayo fuego hielo corrupcion "
            "recoger_xp recoger_bits recoger_datos recoger_vida recoger_artefacto subir_nivel exploit_elegir "
            "sinergia puerta_abre puerta_entra compra compra_denegada menu_mover menu_aceptar menu_atras pausa "
            "dialogo_letra dialogo_avanza jefe_aviso jefe_fase jefe_muerte laser_carga laser_dispara "
            "teletransporte invocar onda_choque decision glitch "
            "cofre_abre recoger_llave pagina sello "
            "arma_cae arma_legendaria arma_equipar comerciante consumible "
            "modem tono_2600 proceso cron").split()  # V2-4


def finalize(x):
    x = np.asarray(x, dtype=float)
    x = x - np.mean(x)
    n = len(x)
    fi = int(.001 * SR)
    fo = min(int(.012 * SR), n // 3)
    x[:fi] *= np.linspace(0, 1, fi)
    x[-fo:] *= 0.5 * (1 + np.cos(np.linspace(0, np.pi, fo)))
    return x / np.max(np.abs(x)) * PEAK


def main(solo=None):
    """`solo`: lista de ids a regenerar (por defecto todos). Cada id tiene su semilla: el resto no cambia."""
    global R
    OUT.mkdir(parents=True, exist_ok=True)
    missing = [i for i in REQUIRED if i not in REG]
    assert not missing, missing
    desconocidos = [i for i in (solo or []) if i not in REQUIRED]
    assert not desconocidos, desconocidos
    for name in REQUIRED:
        if solo and name not in solo:
            continue
        R = rng_for(name)
        x = finalize(REG[name]())
        dur = len(x) / SR
        assert .05 <= dur <= 1.2, (name, dur)
        write_wav(OUT / (name + '.wav'), x)
        print(f'{name:24s} {dur:5.2f}s')


if __name__ == '__main__':
    import sys
    main(sys.argv[1:] or None)
