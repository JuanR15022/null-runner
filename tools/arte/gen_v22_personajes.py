"""V2.2 · Arte de los 9 personajes jugables (tools/arte/pers_v22.py) 100 % por código.

Uso:  python tools/arte/gen_v22_personajes.py [--hojas CARPETA]
  - Escribe en assets/sprites/v22/ (tiras PNG), assets/retratos/v22/ (retrato normal y «habla» de cada personaje) y
    assets/sprites/manifiesto_v22.json. DatosArte.MANIFIESTOS lo lee PRIMERO: sus `null_<clase>`, `null_<clase>_<arma>`
    y retratos `null_<clase>` mandan sobre los de V2-4 y anteriores (que se quedan en disco sin tocarse).
  - --hojas: además guarda hojas de contacto ampliadas para revisión, fuera de assets.
Contenido: cada personaje con su arma de base y sus otras armas (reposo, correr, atacar, dash, habilidad, golpe, muerte),
FX de las armas y habilidades nuevas (obús, baliza, bala del revólver, moneda, reloj de 0 ms), iconos 16/32 de las 4
armas, las 4 habilidades y los 8 exploits exclusivos nuevos, y los 9 retratos 96×96.
"""
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

import exp_base as EB  # noqa: E402
from exp_base import *  # noqa: E402,F401,F403
import exp_iconos as EI  # noqa: E402
from mundo_iconos import Ico, flecha  # noqa: E402
import pers_v22 as V  # noqa: E402

EB.DIR_EXP = os.path.join(RAIZ, 'assets', 'sprites', 'v22')
EB.MANIFIESTO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_v22.json')
DIR_RET_V22 = os.path.join(RAIZ, 'assets', 'retratos', 'v22')

NAR = AVISO
AMA = hx('ffe84a')
OLIVA = hx('6b7a3a')
ORO = hx('ffcc4a')


# ================================================================ FX

def obus(f):
    L = Lienzo(8, 8)
    L.rect(2, 2, 5, 5, METAL[2]); L.rect(2, 2, 3, 3, METAL[3]); L.rect(4, 4, 5, 5, METAL[1])
    L.px(1, 3 + f % 2, NAR); L.px(0, 4 - f % 2, alfa(NAR, 150))
    L.px(6, 3, OLIVA); L.px(6, 4, OLIVA)
    return L.contorno()


def baliza(f):
    L = Lienzo(12, 12)
    c = MENTA if f % 2 == 0 else claro(MENTA, 0.4)
    for (x, y) in ((6, 1 + f % 2), (10 - f % 2, 6), (6, 10 - f % 2), (1 + f % 2, 6)):
        L.px(x, y, alfa(c, 200))
    L.rect(4, 4, 7, 7, oscuro(MENTA, 0.5)); L.rect(5, 5, 6, 6, c)
    return L.contorno()


def bala_revolver(f):
    L = Lienzo(6, 6)
    L.rect(1, 2, 4, 3, ORO); L.px(4, 2, BLANCO); L.px(0, 2 + f % 2, alfa(PELIGRO, 180))
    return L.contorno()


def moneda(f):
    L = Lienzo(10, 10)
    ancho = [4, 2, 0, 2][f % 4]
    L.rect(5 - ancho // 2 - 1, 1, 5 + ancho // 2, 8, ORO)
    L.px(5 - ancho // 2 - 1, 2, BLANCO)
    if ancho >= 2:
        L.px(5, 4, PELIGRO); L.px(5, 5, PELIGRO)
    return L.contorno()


def reloj_cero(f):
    L = Lienzo(32, 32)
    r = 8 + f * 3
    for a in range(0, 360, 10):
        L.px(16 + math.cos(math.radians(a)) * r, 16 + math.sin(math.radians(a)) * r, alfa(AMA, 230 - f * 35))
    for a in range(0, 360, 90):
        L.px(16 + math.cos(math.radians(a)) * (r - 2), 16 + math.sin(math.radians(a)) * (r - 2), alfa(BLANCO, 200))
    L.linea(16, 16, 16, 16 - min(r - 3, 8), alfa(BLANCO, 230))
    return L


FX = [  # id, frames, fps, loop, origen
    ('obus', [obus(i) for i in range(2)], 12, True, [4, 4]),
    ('baliza_nodo', [baliza(i) for i in range(4)], 8, True, [6, 6]),
    ('bala_revolver', [bala_revolver(i) for i in range(2)], 14, True, [3, 3]),
    ('moneda_doble', [moneda(i) for i in range(4)], 14, True, [5, 5]),
    ('reloj_cero', [reloj_cero(i) for i in range(5)], 14, False, [16, 16]),
]


# ================================================================ iconos (16/32)

OSC = EI.OSC
G = EI.G


def w_mortero(I):
    I.capa(G, lambda u: u.seg(3, 13, 12, 4, 4.2))
    I.det(NAR, lambda u: u.seg(9, 6.5, 10.5, 5, 4.4))
    I.capa(OLIVA, lambda u: u.rect(1, 12, 7, 15), sep=True)


def w_bujia(I):
    I.capa(G, lambda u: u.rect(2, 6, 9, 12))
    I.det(OSC, lambda u: u.rect(3, 8, 8, 10))
    I.capa(AMA, lambda u: u.poli([(10, 2), (15, 7), (12, 8), (14, 14), (9, 9), (11, 8)]), sep=True)


def w_baliza(I):
    I.capa(MADERA[2], lambda u: u.seg(5, 15, 9, 6, 1.6))
    I.capa(MENTA, lambda u: u.poli([(10, 0.5), (14.5, 5), (10, 9.5), (5.5, 5)]), sep=True, luz=TINTA)
    I.det(TINTA, lambda u: u.px(10, 5))


def w_revolver(I):
    I.capa(ORO, lambda u: (u.rect(2, 4, 15, 8), u.poli([(3, 8), (7, 8), (6, 15), (2, 15)])), luz=TINTA)
    I.det(PELIGRO, lambda u: u.circ(9, 6, 1.6))


def h_bombardeo(I):
    I.capa(NAR, lambda u: u.anillo(8, 10, 4.5, 6.2), bisel=False)
    I.det(NAR, lambda u: (u.seg(8, 3, 8, 16, 1), u.seg(1, 10, 15, 10, 1)))
    for (x, y) in ((4, 1.5), (9, 0.5), (13, 3)):
        I.capa(G, lambda u, x=x, y=y: u.circ(x, y + 1, 1.5), sep=True)


def h_cero_ms(I):
    I.capa(AMA, lambda u: u.anillo(8, 8, 5.5, 7.4))
    I.det(TINTA, lambda u: (u.seg(8, 8, 8, 3.5, 1.2), u.seg(8, 8, 11, 8, 1.2)))
    I.det(OSC, lambda u: u.rect(7, 13, 9, 15))


def h_chmod(I):
    for i in range(3):
        for j in range(3):
            c = MENTA if (i + j) % 2 == 0 else oscuro(MENTA, 0.5)
            I.capa(c, lambda u, i=i, j=j: u.rect(1.5 + i * 4.5, 1.5 + j * 4.5, 5.5 + i * 4.5, 5.5 + j * 4.5), sep=True)
    I.det(TINTA, lambda u: u.rect(7, 7, 9, 9))


def h_doble_o_nada(I):
    I.capa(ORO, lambda u: u.circ(6, 9, 5), luz=TINTA)
    I.capa(G, lambda u: u.circ(11, 6, 4.2), luz=TINTA)
    I.det(PELIGRO, lambda u: (u.rect(5, 7, 7, 11), u.rect(10, 5, 12, 7)))


def x_carga_hueca(I):
    I.capa(NAR, lambda u: u.anillo(8, 8, 3, 7))
    I.det(TINTA, lambda u: u.circ(8, 8, 1.6))


def x_fuego_cobertura(I):
    for k in range(3):
        I.capa(G, lambda u, k=k: u.seg(2 + k * 5, 2, 4 + k * 5, 9, 2.2), sep=True)
    I.capa(NAR, lambda u: u.rect(1, 12, 15, 14.5))


def x_estela_ionica(I):
    for k in range(3):
        I.capa(AMA if k != 1 else TINTA, lambda u, k=k: u.seg(1, 4 + k * 4, 12 - k * 2, 4 + k * 4, 1.6), bisel=False)
    I.capa(V.PAL['ping']['cuerpo'][2], lambda u: u.circ(13, 8, 2.4), sep=True)


def x_jitter(I):
    I.capa(AMA, lambda u: u.poli([(2, 8), (6, 3), (6, 6), (14, 6), (14, 10), (6, 10), (6, 13)]), luz=TINTA)


def x_malla_densa(I):
    pts = [(3, 3), (13, 4), (8, 13)]
    for (a, b) in ((0, 1), (1, 2), (2, 0)):
        I.capa(MENTA, lambda u, a=a, b=b: u.seg(pts[a][0], pts[a][1], pts[b][0], pts[b][1], 1.0), bisel=False)
    for (x, y) in pts:
        I.capa(TINTA, lambda u, x=x, y=y: u.circ(x, y, 1.8), sep=True)


def x_permisos_777(I):
    I.capa(G, lambda u: u.rect(1, 3, 15, 13), luz=TINTA)
    I.det(MENTA, lambda u: [u.seg(3 + k * 4, 5, 5.5 + k * 4, 5, 1.2) or u.seg(5.5 + k * 4, 5, 3.5 + k * 4, 11, 1.2) for k in range(3)])


def x_all_in(I):
    I.capa(ORO, lambda u: u.poli([(8, 1), (15, 8), (8, 15), (1, 8)]), luz=TINTA)
    I.det(PELIGRO, lambda u: u.circ(8, 8, 2.4))


def x_martingala(I):
    I.capa(ORO, lambda u: u.circ(5, 11, 3.4), luz=TINTA)
    I.capa(ORO, lambda u: u.circ(11, 9, 3.4), luz=TINTA)
    flecha(I, 3, 6, 12, 2, PELIGRO, t=1.2, cab=2.6)


ICONOS = {
    'armas': [('mortero', w_mortero), ('bujia', w_bujia), ('baliza', w_baliza), ('revolver', w_revolver)],
    'habilidades': [('bombardeo', h_bombardeo), ('cero_ms', h_cero_ms), ('chmod', h_chmod), ('doble_o_nada', h_doble_o_nada)],
    'exploits_clase': [('carga_hueca', x_carga_hueca), ('fuego_cobertura', x_fuego_cobertura), ('estela_ionica', x_estela_ionica),
                       ('jitter', x_jitter), ('malla_densa', x_malla_densa), ('permisos_777', x_permisos_777),
                       ('all_in', x_all_in), ('martingala', x_martingala)],
}


# ================================================================ manifiesto

def generar():
    M = Man()
    M.d['generador'] = 'tools/arte/gen_v22_personajes.py'
    M.d['notas'] = ('V2.2: los 9 personajes jugables con cuerpo, silueta, paleta y animaciones propios (28×28; '
                    'animación «habilidad» nueva). ') + M.d['notas']
    for clase, armas in V.ARMAS.items():
        for i, arma in enumerate(armas):
            vid = 'null_%s' % clase if i == 0 else 'null_%s_%s' % (clase, arma)
            for nombre, frames in V.animaciones(clase, arma).items():
                fps, loop = V.INFO[nombre]
                M.anim(vid, nombre, frames, fps, loop, 'personajes/' + vid, tipo='jugador', archivo=nombre + '.png', cat='v22_' + clase)
            M.d['sprites'][vid]['sombra'] = 'res://assets/sprites/personajes/sombra_16.png'
            M.d['sprites'][vid]['clase'] = clase
    for fid, frames, fps, loop, origen in FX:
        M.anim(fid, 'default', frames, fps, loop, 'fx', tipo='fx', extra={'origen': origen}, cat='fx')
    base = os.path.join(EB.DIR_EXP, 'iconos')
    for grupo, lista in ICONOS.items():
        for nombre, fn in lista:
            e = {}
            for k in (1, 2):
                I = Ico(k)
                fn(I)
                im = I.fin()
                p = os.path.join(base, str(16 * k), grupo, nombre + '.png')
                guardar_png(im, p)
                e[str(16 * k)] = res(p)
                M.hojas.setdefault('iconos_%d' % (16 * k), []).append((nombre, [a_lienzo(im)]))
            M.d['iconos'].setdefault(grupo, {})[nombre] = e
    for clase in V.ARMAS:
        rutas = {}
        for habla in (False, True):
            ruta = os.path.join(DIR_RET_V22, clase + ('_habla' if habla else '') + '.png')
            L = V.retrato(clase, habla)
            guardar_png(L, ruta)
            rutas['habla' if habla else 'normal'] = res(ruta)
            M.hojas.setdefault('retratos', []).append((clase, [L]))
        M.d['retratos']['null_' + clase] = dict(rutas, ancho=96, alto=96)
    return M


def main():
    M = generar()
    M.escribir()
    if '--hojas' in sys.argv:
        M.hojas_contacto(sys.argv[sys.argv.index('--hojas') + 1])
    print('sprites: %d, retratos: %d, iconos: %d -> %s' % (len(M.d['sprites']), len(M.d['retratos']),
                                                        sum(len(g) for g in M.d['iconos'].values()), EB.MANIFIESTO))


if __name__ == '__main__':
    main()
