"""Iconos 16x16 y 32x32 (exploits, artefactos, recompensas, estados, sinergias, árbol de meta).

Cada icono se describe en una rejilla de 16 unidades; con k=2 se rasteriza a 32 px (más fino) y se añaden detalles extra
(`if I.k == 2`). Capas con bisel automático (luz arriba-izquierda) y contorno #0a0d1a de 1 px.
"""
import math
from mundo_base import *

AMBAR = ZONA[3][0]
LUCI = PERSONAJE['luci']
VIOLETA = ZONA[2][1]
TAG = {
    'FUEGO': AVISO, 'HIELO': BITS, 'RAYO': DATOS, 'VENENO': mezclar(PERSONAJE['eco'], RECOMPENSA, 0.25),
    'CRIT': LUCI, 'DASH': JUGADOR, 'INVOC': claro(VIOLETA, 0.3), 'DEF': claro(ZONA[1][1], 0.25),
    'ATQ': mezclar(TINTA, FONDO, 0.1), 'UTIL': RECOMPENSA, 'MOV': JUGADOR_BRILLO,
}
GRIS = mezclar(TINTA, FONDO, 0.45)
METAL = mezclar(PARED_2, TINTA, 0.35)
OSC = mezclar(PARED_2, FONDO, 0.2)


class U:
    """Dibujo en unidades (rejilla de 16) sobre un lienzo de 16*k."""

    def __init__(s, l, k, c):
        s.l, s.k, s.c = l, k, c

    def _f(s, fn, c):
        k = s.k
        s.l.forma(lambda x, y: fn(x / k, y / k), c or s.c)

    def rect(s, x0, y0, x1, y1, c=None):
        s._f(lambda x, y: x0 <= x < x1 and y0 <= y < y1, c)

    def circ(s, cx, cy, r, c=None):
        s._f(lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= r * r, c)

    def elipse(s, cx, cy, rx, ry, c=None):
        s._f(lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1, c)

    def anillo(s, cx, cy, r0, r1, a0=None, a1=None, c=None):
        def f(x, y):
            d = (x - cx) ** 2 + (y - cy) ** 2
            if not (r0 * r0 <= d <= r1 * r1):
                return False
            if a0 is None:
                return True
            a = math.degrees(math.atan2(y - cy, x - cx)) % 360
            lo, hi = a0 % 360, a1 % 360
            return lo <= a <= hi if lo <= hi else (a >= lo or a <= hi)
        s._f(f, c)

    def poli(s, pts, c=None):
        s._f(lambda x, y: dentro_poli(x, y, pts), c)

    def seg(s, x0, y0, x1, y1, t=1.6, c=None):
        s._f(lambda x, y: dist_seg(x, y, x0, y0, x1, y1) <= t / 2, c)

    def px(s, x, y, c=None):
        """Un píxel nativo en la posición de unidad (x, y)."""
        s.l.set(int(x * s.k), int(y * s.k), c or s.c)

    def bloque(s, x, y, c=None):
        s.rect(x, y, x + 1, y + 1, c)


class Ico:
    def __init__(s, k):
        s.k, s.n = k, 16 * k
        s.out = L(s.n, s.n)

    def capa(s, c, fn, bisel=True, sep=False, luz=None, sombra=None):
        m = L(s.n, s.n)
        fn(U(m, s.k, c))
        if bisel:
            m.bisel(luz or claro(c, 0.45), sombra or oscuro(c, 0.42))
        if sep:
            o = m.copia(); o.contorno()
            for y in range(s.n):
                for x in range(s.n):
                    if o.p[y][x] is not None and m.p[y][x] is None:
                        s.out.p[y][x] = CONTORNO
        s.out.pegar(m)

    def det(s, c, fn):
        fn(U(s.out, s.k, c))

    def fin(s):
        s.out.contorno()
        return s.out


# ------------------------------------------------------------------ primitivas compuestas
def flama(I, cx, by, h, w, c=AVISO, core=True):
    def f(u):
        u.poli([(cx - w, by), (cx - w * 1.1, by - h * 0.45), (cx - w * 0.4, by - h * 0.7), (cx - w * 0.2, by - h * 0.5),
                (cx, by - h), (cx + w * 0.7, by - h * 0.55), (cx + w * 1.05, by - h * 0.25), (cx + w, by)])
        u.circ(cx, by - w * 0.6, w)
    I.capa(c, f)
    if core:
        def g(u):
            r = w * 0.55
            u.circ(cx, by - r - 0.3, r)
            u.poli([(cx - r * 0.95, by - r - 0.5), (cx + r * 0.2, by - h * 0.55), (cx + r * 0.95, by - r - 0.5)])
        I.capa(DATOS, g, luz=claro(DATOS, 0.6))


def copo(I, cx, cy, r, c=TAG['HIELO']):
    def f(u):
        for a in (90, 30, 150):
            ra = math.radians(a)
            u.seg(cx - math.cos(ra) * r, cy - math.sin(ra) * r, cx + math.cos(ra) * r, cy + math.sin(ra) * r, 1.7)
        for a in range(0, 360, 60):
            ra = math.radians(a + 90)
            px, py = cx + math.cos(ra) * r * 0.62, cy + math.sin(ra) * r * 0.62
            for d in (-50, 50):
                rb = ra + math.radians(d)
                u.seg(px, py, px + math.cos(rb) * r * 0.35, py + math.sin(rb) * r * 0.35, 1.2)
    I.capa(c, f)


def bolt(I, x, y, s=1.0, c=DATOS):
    pts = [(9, 0), (3, 9), (7, 9), (5, 16), (13, 6), (9, 6), (11, 0)]
    I.capa(c, lambda u: u.poli([(x + (px - 8) * s, y + (py - 8) * s) for px, py in pts]), luz=claro(c, 0.65))


def gota(I, cx, cy, r, c):
    I.capa(c, lambda u: (u.circ(cx, cy, r), u.poli([(cx - r * 0.87, cy - r * 0.5), (cx, cy - r * 2.3), (cx + r * 0.87, cy - r * 0.5)])))


def corazon(I, cx, cy, r, c):
    def f(u):
        u.circ(cx - r * 0.5, cy - r * 0.2, r * 0.58)
        u.circ(cx + r * 0.5, cy - r * 0.2, r * 0.58)
        u.poli([(cx - r * 1.05, cy), (cx + r * 1.05, cy), (cx, cy + r * 1.05)])
    I.capa(c, f)


def escudo(I, x0, y0, x1, y1, c):
    cx = (x0 + x1) / 2.0
    I.capa(c, lambda u: u.poli([(x0, y0), (x1, y0), (x1, y0 + (y1 - y0) * 0.5), (cx, y1), (x0, y0 + (y1 - y0) * 0.5)]))


def flecha(I, x0, y0, x1, y1, c, t=2.2, cab=3.2, sep=False):
    ang = math.atan2(y1 - y0, x1 - x0)
    bx, by = x1 - math.cos(ang) * cab, y1 - math.sin(ang) * cab
    nx, ny = -math.sin(ang), math.cos(ang)

    def f(u):
        u.seg(x0, y0, bx, by, t)
        u.poli([(x1 + math.cos(ang) * 0.4, y1 + math.sin(ang) * 0.4), (bx + nx * cab * 0.85, by + ny * cab * 0.85),
                (bx - nx * cab * 0.85, by - ny * cab * 0.85)])
    I.capa(c, f, sep=sep)


def calavera(I, cx, cy, r, c, ojos=CONTORNO, ojos_x=False):
    def f(u):
        u.circ(cx, cy - r * 0.15, r)
        u.rect(cx - r * 0.55, cy + r * 0.5, cx + r * 0.55, cy + r * 1.15)
    I.capa(c, f)

    def d(u):
        if ojos_x:
            for ex in (cx - r * 0.42, cx + r * 0.42):
                u.seg(ex - r * 0.25, cy - r * 0.35, ex + r * 0.25, cy + r * 0.15, 1.0, ojos)
                u.seg(ex + r * 0.25, cy - r * 0.35, ex - r * 0.25, cy + r * 0.15, 1.0, ojos)
        else:
            u.circ(cx - r * 0.42, cy - r * 0.1, r * 0.3, ojos)
            u.circ(cx + r * 0.42, cy - r * 0.1, r * 0.3, ojos)
        u.poli([(cx, cy + r * 0.2), (cx - r * 0.18, cy + r * 0.5), (cx + r * 0.18, cy + r * 0.5)], CONTORNO)
        for i in (-1, 0, 1):
            u.rect(cx + i * r * 0.36 - 0.1, cy + r * 0.75, cx + i * r * 0.36 + 0.5, cy + r * 1.15, oscuro(c, 0.5))
    I.det(c, d)


def chip(I, x0, y0, x1, y1, c=METAL, die=OSC):
    def pins(u):
        for x in range(int(x0) + 1, int(x1), 2):
            u.rect(x, y0 - 1.5, x + 1, y0, GRIS); u.rect(x, y1, x + 1, y1 + 1.5, GRIS)
        for y in range(int(y0) + 1, int(y1), 2):
            u.rect(x0 - 1.5, y, x0, y + 1, GRIS); u.rect(x1, y, x1 + 1.5, y + 1, GRIS)
    I.capa(GRIS, pins, bisel=False)
    I.capa(c, lambda u: u.rect(x0, y0, x1, y1))
    I.det(die, lambda u: u.rect(x0 + 1.5, y0 + 1.5, x1 - 1.5, y1 - 1.5))


def mira(I, cx, cy, r, c):
    def f(u):
        u.anillo(cx, cy, r - 1.6, r)
        u.rect(cx - 0.8, cy - r - 1.5, cx + 0.8, cy - r + 2.5)
        u.rect(cx - 0.8, cy + r - 2.5, cx + 0.8, cy + r + 1.5)
        u.rect(cx - r - 1.5, cy - 0.8, cx - r + 2.5, cy + 0.8)
        u.rect(cx + r - 2.5, cy - 0.8, cx + r + 1.5, cy + 0.8)
    I.capa(c, f)


def mas(I, cx, cy, s, c):
    I.capa(c, lambda u: (u.rect(cx - s, cy - s * 0.35, cx + s, cy + s * 0.35), u.rect(cx - s * 0.35, cy - s, cx + s * 0.35, cy + s)),
           sep=True)


def chevron(I, x, cy, h, c, t=2.0):
    I.capa(c, lambda u: (u.seg(x, cy - h, x + h, cy, t), u.seg(x + h, cy, x, cy + h, t)))


def dron_g(I, cx, cy, c):
    I.capa(GRIS, lambda u: (u.rect(cx - 6, cy - 3.5, cx + 6, cy - 2.5), u.rect(cx - 7.5, cy - 5, cx - 3.5, cy - 4),
                            u.rect(cx + 3.5, cy - 5, cx + 7.5, cy - 4)))
    I.capa(c, lambda u: u.circ(cx, cy + 1, 4))
    I.det(JUGADOR, lambda u: (u.rect(cx, cy, cx + 3, cy + 1.6), u.px(cx + 2.4, cy, JUGADOR_BRILLO)))


def torreta_g(I, cx, cy, c):
    I.capa(GRIS, lambda u: (u.seg(cx - 4, cy + 7, cx, cy + 2, 1.6), u.seg(cx + 4, cy + 7, cx, cy + 2, 1.6)))
    I.capa(c, lambda u: (u.rect(cx - 4.5, cy - 3, cx + 3.5, cy + 2.5), u.rect(cx + 3.5, cy - 1.6, cx + 7.5, cy + 0.4)))
    I.det(JUGADOR, lambda u: u.rect(cx - 2.5, cy - 1, cx + 1.5, cy + 0.2))


def nodo_red(I, c, cx=8, cy=8, r=5.8):
    pos = [(cx + math.cos(math.radians(a)) * r, cy + math.sin(math.radians(a)) * r) for a in (-90, 0, 90, 180)]
    I.capa(GRIS, lambda u: [u.seg(cx, cy, x, y, 1.2) for x, y in pos], bisel=False)
    I.capa(c, lambda u: [u.circ(x, y, 2.3) for x, y in pos])
    I.capa(c, lambda u: u.circ(cx, cy, 3.3), sep=True)


# ================================================================== EXPLOITS
def overclock(I):
    c = TAG['ATQ']
    I.capa(c, lambda u: (u.anillo(8, 10.5, 4.2, 7, 180, 360), u.rect(1, 10.5, 15, 12.5)))
    I.det(LUCI, lambda u: u.anillo(8, 10.5, 4.2, 7, 300, 360))
    I.capa(c, lambda u: (u.seg(8, 10.5, 12.5, 4.5, 1.8), u.circ(8, 10.5, 1.9)), sep=True)
    if I.k == 2:
        I.det(OSC, lambda u: [u.px(8 + math.cos(math.radians(a)) * 5.6, 10.5 + math.sin(math.radians(a)) * 5.6)
                               for a in (200, 230, 260, 290)])


def buffer_overflow(I):
    c = TAG['ATQ']
    I.capa(GRIS, lambda u: (u.rect(2, 7, 3.5, 15), u.rect(12.5, 7, 14, 15), u.rect(2, 13.5, 14, 15)))
    for y in (11, 8.5):
        I.capa(c, lambda u, y=y: u.rect(4.5, y, 11.5, y + 1.8))
    I.capa(c, lambda u: (u.rect(3, 5, 13, 6.8), u.rect(5, 2.5, 15, 4.3)))
    I.capa(LUCI, lambda u: (u.rect(13.5, 6, 15, 7.5), u.rect(14, 9, 15.5, 10.5)))


def ram_extra(I):
    c = TAG['DEF']
    I.capa(c, lambda u: (u.rect(1, 6, 15, 12), u.rect(7, 12, 8, 13)))
    I.det(OSC, lambda u: [u.rect(x, 7.5, x + 2, 10) for x in (2.5, 5.5, 9, 12)])
    I.det(DATOS, lambda u: [u.rect(x, 12, x + 1, 13.5) for x in range(2, 15, 2) if x != 8])
    mas(I, 12, 3.5, 2.6, TINTA)


def cache_veloz(I):
    c = TAG['MOV']
    flecha(I, 5, 8, 15, 8, c, t=3.2, cab=4.5)
    I.capa(c, lambda u: (u.rect(1, 4, 5, 5.2), u.rect(0, 7.4, 3, 8.6), u.rect(1, 10.8, 5, 12)))


def blindaje(I):
    c = TAG['DEF']
    escudo(I, 2.5, 1.5, 13.5, 15, c)
    I.det(oscuro(c, 0.45), lambda u: (u.rect(3.5, 5.5, 12.5, 6.3), u.rect(3.5, 9.5, 12.5, 10.3), u.rect(7.6, 1.5, 8.4, 14)))
    I.det(claro(c, 0.6), lambda u: [u.px(x, y) for x, y in ((4.5, 3.5), (11, 3.5), (4.5, 7.5), (11, 7.5))])


def ojo_critico(I):
    c = TAG['CRIT']
    mira(I, 8, 8, 6.5, c)
    I.capa(TINTA, lambda u: u.circ(8, 8, 1.6 if I.k == 1 else 1.3))
    if I.k == 2:
        I.det(LUCI, lambda u: u.anillo(8, 8, 2.6, 3.2))


def stack_smash(I):
    c = TAG['CRIT']
    for i, y in enumerate((12.5, 9.5, 6.5)):
        I.capa(GRIS if i else METAL, lambda u, y=y, i=i: u.rect(1.5 + i, y, 9.5 - i, y + 2.6), sep=True)
    I.capa(METAL, lambda u: u.seg(10.5, 4, 15, 13, 1.6))
    I.capa(c, lambda u: u.poli([(6.5, 2.5), (12, 0.5), (13.6, 4.2), (8.2, 6.2)]), sep=True)
    I.det(DATOS, lambda u: (u.px(3, 5.4), u.px(10.5, 6.6), u.px(2, 3.5)))


def sanguijuela(I):
    c = TAG['DEF']
    gota(I, 8, 10.5, 4.2, c)
    I.capa(TINTA, lambda u: (u.poli([(3, 1), (6.5, 1), (5, 6)]), u.poli([(9.5, 1), (13, 1), (11, 6)])), sep=True)
    I.det(claro(c, 0.7), lambda u: u.rect(6, 9, 7, 11))


def recolector(I):
    c = TAG['UTIL']
    I.capa(c, lambda u: (u.anillo(8, 7, 2.6, 6.2, 180, 360), u.rect(1.8, 7, 5.4, 12), u.rect(10.6, 7, 14.2, 12)))
    I.capa(TINTA, lambda u: (u.rect(1.8, 12, 5.4, 15), u.rect(10.6, 12, 14.2, 15)))
    I.det(BITS, lambda u: (u.bloque(7.5, 11), u.bloque(7.5, 14)))


def minero(I):
    c = TAG['UTIL']
    I.capa(mezclar(PARED_2, AMBAR, 0.6), lambda u: u.seg(3, 14, 11, 4, 2.0))
    I.capa(c, lambda u: u.anillo(12, 11, 9, 11.2, 205, 300), sep=True)
    I.capa(BITS, lambda u: u.rect(11, 11, 15, 15), sep=True)
    I.det(oscuro(BITS, 0.4), lambda u: u.rect(12.6, 12, 13.6, 14))


def firewall_personal(I):
    c = TAG['DEF']
    escudo(I, 2.5, 3, 13.5, 15.5, c)
    I.det(oscuro(c, 0.45), lambda u: (u.rect(3, 6.5, 13, 7.2), u.rect(3, 9.8, 13, 10.5), u.rect(8, 3, 8.8, 6.5),
                                       u.rect(5.5, 7.2, 6.3, 9.8), u.rect(10.5, 7.2, 11.3, 9.8)))
    flama(I, 8, 4.5, 5, 2.4, AVISO, core=False)


def dash_extra(I):
    c = TAG['DASH']
    chevron(I, 1.5, 9, 5, c, 2.4)
    chevron(I, 6.5, 9, 5, c, 2.4)
    mas(I, 13, 3.5, 2.5, TINTA)


def estela_fuego(I):
    flama(I, 4, 14, 9, 2.6)
    flama(I, 8.5, 14, 6, 2.0, core=False)
    flecha(I, 5, 8, 15.5, 8, TAG['DASH'], t=2.8, cab=4.2, sep=True)


def dash_golpe(I):
    I.capa(GRIS, lambda u: (u.poli([(6, 1), (10, 1), (8.6, 6), (10, 8.5), (6, 8.5)]),
                            u.poli([(6, 10), (10, 10), (8.4, 12.5), (10, 15), (6, 15)])))
    flecha(I, 0.5, 9, 15.5, 9, TAG['DASH'], t=2.6, cab=4, sep=True)
    I.det(TINTA, lambda u: (u.px(11, 5), u.px(12, 13)))


def dash_onda(I):
    I.capa(TAG['RAYO'], lambda u: u.anillo(10, 8, 4.4, 6))
    bolt(I, 10, 8, 0.5)
    flecha(I, 0.5, 8, 6.5, 8, TAG['DASH'], t=2.4, cab=3.2, sep=True)


def sobrecalentar(I):
    flama(I, 9.5, 15, 13, 4.5)
    I.capa(TINTA, lambda u: (u.rect(2, 2, 5, 12), u.circ(3.5, 12.5, 2.4)), sep=True)
    I.det(PELIGRO, lambda u: (u.rect(3, 5, 4, 12), u.circ(3.5, 12.5, 1.3)))


def combustion(I):
    c = TAG['FUEGO']
    pts = []
    for i in range(16):
        r = 7.5 if i % 2 == 0 else 3.6
        a = math.radians(i * 22.5 - 90)
        pts.append((8 + math.cos(a) * r, 8.5 + math.sin(a) * r))
    I.capa(c, lambda u: u.poli(pts))
    I.capa(DATOS, lambda u: u.circ(8, 8.5, 3), luz=claro(DATOS, 0.6))
    I.det(TINTA, lambda u: u.circ(7.5, 8, 1.1))


def ping_alto(I):
    c = TAG['HIELO']
    for n, x in enumerate((1.5, 5, 8.5, 12)):
        h = 4 + n * 3.2
        I.capa(c if n < 2 else claro(c, 0.35), lambda u, x=x, h=h: u.rect(x, 15 - h, x + 2.6, 15), sep=True)
    I.det(TINTA, lambda u: (u.px(12.6, 3.5), u.px(13.6, 4.5), u.px(12.6, 5.5), u.px(14.0, 3.0)))


def congelar_proceso(I):
    c = TAG['HIELO']
    I.capa(claro(c, 0.3), lambda u: u.poli([(2, 5), (7, 2), (14, 4), (9, 7)]))
    I.capa(c, lambda u: u.poli([(2, 5), (9, 7), (9, 15), (2, 12)]))
    I.capa(oscuro(c, 0.2), lambda u: u.poli([(9, 7), (14, 4), (14, 12), (9, 15)]))
    I.det(TINTA, lambda u: (u.rect(3.8, 7, 5, 12), u.rect(6, 7.6, 7.2, 12.6)))


def arco(I):
    c = TAG['RAYO']
    I.capa(c, lambda u: (u.poli([(2, 0.5), (6.5, 0.5), (5, 4.5), (8.5, 4.5), (6, 9), (3.5, 9), (4.5, 6), (1, 6)]),
                         u.seg(6.5, 8, 13, 4, 1.6), u.seg(6, 8.5, 11, 14, 1.6)), luz=claro(c, 0.6))
    I.capa(LUCI, lambda u: (u.circ(13.5, 3.5, 2.2), u.circ(11.5, 14, 2.2)), sep=True)


def tormenta(I):
    nube = mezclar(PARED_2, TINTA, 0.5)
    I.capa(nube, lambda u: (u.circ(5, 6, 3), u.circ(9, 4.5, 3.8), u.circ(12.5, 7, 2.6), u.rect(3, 6, 13, 9.5)))
    bolt(I, 8.5, 11.5, 0.62)


def troyano(I):
    c = TAG['VENENO']
    I.capa(c, lambda u: u.poli([(4, 15), (13, 15), (12.5, 12.5), (10.5, 11.5), (11.5, 8), (12.5, 5.5), (11.5, 3),
                                (8.5, 1), (6.5, 1.5), (5.5, 0.5), (5, 2.5), (2.5, 5.5), (1.5, 8.5), (3, 9.5),
                                (5.5, 8), (7, 8.5), (5, 11.5)]))
    I.det(CONTORNO, lambda u: (u.bloque(6, 4), u.px(3.5, 7.5)))
    I.det(oscuro(c, 0.45), lambda u: u.rect(4.5, 12.5, 12.6, 13.4))


def virus(I):
    c = TAG['VENENO']
    def f(u):
        for i in range(8):
            a = math.radians(i * 45)
            u.seg(8, 8, 8 + math.cos(a) * 6.2, 8 + math.sin(a) * 6.2, 1.3)
    I.capa(c, f, bisel=False)
    I.capa(c, lambda u: [u.circ(8 + math.cos(math.radians(i * 45)) * 6.4, 8 + math.sin(math.radians(i * 45)) * 6.4, 1.4)
                         for i in range(8)])
    I.capa(c, lambda u: u.circ(8, 8, 4.2), sep=True)
    I.det(VIOLETA, lambda u: (u.circ(6.8, 8.6, 1.0), u.circ(9.4, 6.8, 0.9)))


def dron(I):
    dron_g(I, 8, 9, TAG['INVOC'])


def torreta(I):
    torreta_g(I, 7, 7.5, TAG['INVOC'])


def botnet(I):
    nodo_red(I, TAG['INVOC'])
    I.det(DATOS, lambda u: (u.rect(6.6, 7.2, 9.4, 8.6), u.px(6.6, 6.4), u.px(8, 6.0), u.px(9.2, 6.4)))


def multihilo(I):
    c = TAG['ATQ']
    for y1 in (2.5, 8, 13.5):
        flecha(I, 1.5, 8, 14.5, y1, c, t=1.8, cab=3.2)


def perforar(I):
    c = TAG['ATQ']
    for x in (5, 10.5):
        I.capa(LUCI, lambda u, x=x: u.circ(x, 8, 2.8))
    flecha(I, 0.5, 8, 15.5, 8, c, t=1.6, cab=3.4, sep=True)


def rebote(I):
    c = TAG['ATQ']
    I.capa(GRIS, lambda u: u.rect(13.5, 1, 15.5, 15))
    I.capa(c, lambda u: u.seg(1.5, 14, 12, 8, 1.8))
    flecha(I, 12, 8, 2.5, 2.5, c, t=1.8, cab=3.6)
    I.det(TINTA, lambda u: u.px(12.6, 8))


def ejecutar(I):
    calavera(I, 8, 7.5, 6, TAG['CRIT'], ojos_x=True)


def berserker(I):
    corazon(I, 8, 9, 6.2, oscuro(LUCI, 0.2))
    I.det(CONTORNO, lambda u: (u.seg(8, 5.5, 6.5, 8.5, 1.0), u.seg(6.5, 8.5, 9, 10.5, 1.0), u.seg(9, 10.5, 7.5, 14, 1.0)))
    flecha(I, 12, 15, 12, 1, TAG['ATQ'], t=2.0, cab=3.2, sep=True)


def espinas(I):
    c = TAG['DEF']
    I.capa(TINTA, lambda u: [u.poli([(x - 1.2, y), (x + 1.2, y), (x + dx, y + dy)]) for x, y, dx, dy in
                             ((3, 8, -3, -1), (3, 12, -3, 1), (13, 8, 3, -1), (13, 12, 3, 1))])
    I.capa(c, lambda u: (u.circ(8, 10, 5.4), u.rect(4.5, 3, 11.5, 6)))
    I.capa(claro(c, 0.3), lambda u: u.rect(3.5, 2, 12.5, 4), sep=True)
    I.capa(DATOS, lambda u: (u.rect(5.5, 4, 9, 7), u.rect(6, 7, 7.5, 10), u.circ(6.8, 10, 1)))


def regenerar(I):
    c = TAG['DEF']
    corazon(I, 7, 9.5, 6, c)
    mas(I, 12.5, 3.5, 2.6, RECOMPENSA)


def reloj(I):
    c = TAG['UTIL']
    I.capa(c, lambda u: (u.circ(8, 9, 6.5), u.rect(6.5, 0.5, 9.5, 2.5)))
    I.det(oscuro(c, 0.8), lambda u: u.circ(8, 9, 4.6))
    I.det(TINTA, lambda u: (u.rect(7.5, 5, 8.6, 9.5), u.rect(7.5, 8.6, 11, 9.6)))
    if I.k == 2:
        I.det(c, lambda u: [u.bloque(8 + math.cos(math.radians(a)) * 3.9 - 0.5, 9 + math.sin(math.radians(a)) * 3.9 - 0.5)
                            for a in (0, 90, 180, 270)])


def segunda_vida(I):
    c = TAG['DEF']
    I.capa(c, lambda u: (u.anillo(8, 8.5, 4.6, 6.8, 300, 220), u.poli([(1, 3.5), (6, 3.5), (2.2, 8)])))
    corazon(I, 8, 9, 3, LUCI)


def suerte(I):
    c = TAG['UTIL']
    I.capa(oscuro(c, 0.3), lambda u: u.seg(8, 9, 11, 15, 1.4))
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        I.capa(c, lambda u, dx=dx, dy=dy: (u.circ(8 + dx * 3.6, 8 + dy * 1.6, 2.5), u.circ(8 + dx * 1.6, 8 + dy * 3.6, 2.5)), sep=True)


EXPLOITS = ['overclock', 'buffer_overflow', 'ram_extra', 'cache_veloz', 'blindaje', 'ojo_critico', 'stack_smash',
            'sanguijuela', 'recolector', 'minero', 'firewall_personal', 'dash_extra', 'estela_fuego', 'dash_golpe',
            'dash_onda', 'sobrecalentar', 'combustion', 'ping_alto', 'congelar_proceso', 'arco', 'tormenta', 'troyano',
            'virus', 'dron', 'torreta', 'botnet', 'multihilo', 'perforar', 'rebote', 'ejecutar', 'berserker', 'espinas',
            'regenerar', 'reloj', 'segunda_vida', 'suerte']


# ================================================================== ARTEFACTOS
def a_llave_maestra(I):
    I.capa(DATOS, lambda u: (u.anillo(5, 5, 1.8, 4.2), u.seg(7.5, 7.5, 14, 14, 2.4), u.rect(10, 12, 12, 15), u.rect(12.5, 9.5, 15, 11.5)))
    I.det(claro(DATOS, 0.7), lambda u: u.px(3, 3))


def a_disco_rayado(I):
    I.capa(METAL, lambda u: u.circ(8, 8, 7), luz=TINTA)
    I.det(BITS, lambda u: u.anillo(8, 8, 3.5, 5, 200, 250))
    I.det(RAREZA['epico'], lambda u: u.anillo(8, 8, 3.5, 5, 20, 70))
    I.det(OSC, lambda u: u.circ(8, 8, 1.6))
    I.det(TINTA, lambda u: u.seg(3, 11, 12, 4, 0.7))


def a_ventilador(I):
    I.capa(METAL, lambda u: u.rect(1, 1, 15, 15))
    I.det(OSC, lambda u: u.circ(8, 8, 6))
    for a in (0, 90, 180, 270):
        ra = math.radians(a)
        I.capa(BITS, lambda u, ra=ra: u.poli([(8, 8), (8 + math.cos(ra) * 5.6, 8 + math.sin(ra) * 5.6),
                                              (8 + math.cos(ra + 0.9) * 5, 8 + math.sin(ra + 0.9) * 5)]))
    I.capa(GRIS, lambda u: u.circ(8, 8, 1.5))
    I.det(GRIS, lambda u: [u.bloque(x, y) for x, y in ((1.5, 1.5), (13.5, 1.5), (1.5, 13.5), (13.5, 13.5))])


def a_bateria(I):
    I.capa(METAL, lambda u: (u.elipse(7.5, 8, 7, 5.6), u.rect(13.5, 6, 16, 10)), luz=TINTA)
    I.det(oscuro(RECOMPENSA, 0.75), lambda u: u.elipse(7.5, 8, 5.2, 3.8))
    I.det(RECOMPENSA, lambda u: [u.rect(x, 5.5, x + 1.6, 10.5) for x in (3, 5.5, 8, 10.5)])
    I.det(AVISO, lambda u: (u.rect(7, 12.4, 8, 13.4), u.px(2.5, 4.5), u.px(12.5, 11.5)))


def a_parche_beta(I):
    piel = mezclar(AMBAR, TINTA, 0.35)
    I.capa(piel, lambda u: u.poli([(0.5, 11), (11, 0.5), (15.5, 5), (5, 15.5)]))
    I.capa(TINTA, lambda u: u.poli([(4, 8), (8, 4), (12, 8), (8, 12)]), bisel=False)
    def beta(u):
        c = PERSONAJE['luci']
        u.seg(6.8, 6, 6.8, 12.6, 1.1, c)
        u.seg(6.8, 5.8, 8.6, 6.1, 1.1, c); u.seg(8.6, 6.1, 8.6, 7.8, 1.1, c); u.seg(8.6, 7.8, 6.8, 8.4, 1.1, c)
        u.seg(6.8, 8.4, 9.2, 9.0, 1.1, c); u.seg(9.2, 9.0, 9.2, 10.4, 1.1, c); u.seg(9.2, 10.4, 6.8, 10.9, 1.1, c)
    I.det(None, beta)
    I.det(oscuro(piel, 0.35), lambda u: [u.px(x, y) for x, y in ((2.5, 11), (3.5, 12), (12.5, 4), (11.5, 3))])


def a_cable_rojo(I):
    r = PELIGRO
    def f(u):
        u.seg(1.5, 14.5, 4, 9.5, 2.2); u.anillo(7, 9.5, 1.8, 4.2, 180, 360)
        u.anillo(10, 9.5, 1.0, 3.2, 0, 180); u.seg(13, 9.5, 13, 6, 2.2)
    I.capa(r, f)
    I.capa(METAL, lambda u: u.rect(11, 2, 15, 6.5), sep=True, luz=TINTA)
    I.det(DATOS, lambda u: (u.rect(11.8, 0, 12.8, 2), u.rect(13.2, 0, 14.2, 2)))


def a_antena(I):
    I.capa(METAL, lambda u: (u.rect(7, 6, 9, 15), u.rect(4, 13.5, 12, 15.5)))
    I.capa(JUGADOR, lambda u: u.circ(8, 4.5, 2))
    I.capa(JUGADOR, lambda u: (u.anillo(8, 4.5, 4, 5.2, 200, 340), u.anillo(8, 4.5, 6.4, 7.6, 205, 335)), bisel=False)


def a_copia_seguridad(I):
    c = claro(ZONA[1][1], 0.15)
    I.capa(c, lambda u: u.poli([(1, 1), (12.5, 1), (15, 3.5), (15, 15), (1, 15)]))
    I.capa(METAL, lambda u: u.rect(4, 1, 11, 6), luz=TINTA)
    I.det(OSC, lambda u: u.rect(8.5, 2, 10, 5))
    I.capa(TINTA, lambda u: u.rect(3, 9, 13, 15), luz=TINTA, sombra=GRIS)
    I.det(GRIS, lambda u: (u.rect(4.5, 11, 11.5, 11.7), u.rect(4.5, 13, 9.5, 13.7)))


def a_cursor_dorado(I):
    I.capa(DATOS, lambda u: (u.poli([(3, 1), (3, 14), (6.5, 10.8), (9, 15.5), (11, 14.5), (8.6, 10), (13, 10)])),
           luz=claro(DATOS, 0.7))
    I.det(TINTA, lambda u: u.px(4, 3))


def a_nucleo_frio(I):
    chip(I, 3, 3, 13, 13, METAL)
    copo(I, 8, 8, 3.4, BITS)


def a_script_auto(I):
    papel = mezclar(TINTA, AMBAR, 0.15)
    I.capa(papel, lambda u: (u.rect(3, 2, 13, 14), u.circ(3, 14, 1.5), u.circ(13, 2, 1.5)), sombra=mezclar(papel, FONDO, 0.4))
    I.det(GRIS, lambda u: (u.rect(5, 4, 11, 4.8), u.rect(5, 6, 9, 6.8)))
    I.capa(RECOMPENSA, lambda u: u.poli([(6, 8), (6, 13.5), (11, 10.75)]), sep=True)


def a_semilla_rota(I):
    s = mezclar(PARED_2, AMBAR, 0.6)
    I.capa(s, lambda u: u.elipse(8, 10, 5, 5.6))
    I.det(CONTORNO, lambda u: (u.seg(8, 4.5, 6.8, 8, 0.9), u.seg(6.8, 8, 9, 10.5, 0.9), u.seg(9, 10.5, 7.6, 15, 0.9)))
    I.capa(RECOMPENSA, lambda u: (u.seg(8, 5, 9.5, 1.5, 1.2), u.elipse(11.5, 2, 2, 1.2)), sep=True)


ARTEFACTOS = ['llave_maestra', 'disco_rayado', 'ventilador', 'bateria', 'parche_beta', 'cable_rojo', 'antena',
              'copia_seguridad', 'cursor_dorado', 'nucleo_frio', 'script_auto', 'semilla_rota']


# ================================================================== RECOMPENSAS / MARCAS / ESTADOS
def r_exploit(I):
    chip(I, 3, 4, 13, 14, mezclar(PARED_2, JUGADOR, 0.45), OSC)
    flecha(I, 8, 12.5, 8, 5.5, JUGADOR, t=2.0, cab=3.2)


def r_bits(I):
    for i, (x, y) in enumerate(((2, 9), (7, 10), (5, 4), (10, 5))):
        I.capa(BITS, lambda u, x=x, y=y: u.rect(x, y, x + 5, y + 5), sep=True)
        I.det(oscuro(BITS, 0.45), lambda u, x=x, y=y: u.rect(x + 2.2, y + 1.3, x + 3.2, y + 3.8))


def r_reparacion(I):
    I.capa(METAL, lambda u: (u.seg(5, 11, 10.5, 5.5, 2.8), u.anillo(11.5, 4.5, 1.6, 4.2, 100, 10)), luz=TINTA)
    mas(I, 4.5, 11.5, 3.8, RECOMPENSA)


def r_artefacto(I):
    c = RAREZA['epico']
    I.capa(c, lambda u: u.poli([(4, 2), (12, 2), (15, 6), (8, 15), (1, 6)]))
    I.det(claro(c, 0.5), lambda u: u.poli([(4, 2), (8, 2), (6, 6), (1, 6)]))
    I.det(oscuro(c, 0.4), lambda u: u.poli([(8, 15), (15, 6), (10, 6)]))
    I.det(TINTA, lambda u: u.px(4, 4))


def m_tienda(I):
    I.capa(METAL, lambda u: (u.seg(1, 2, 4, 3, 1.4), u.poli([(3.5, 4), (15, 4), (13.5, 10), (5, 10)])), luz=TINTA)
    I.det(OSC, lambda u: [u.rect(x, 5.4, x + 1.4, 8.6) for x in (6, 9, 12)])
    I.capa(AMBAR, lambda u: (u.circ(6, 13.5, 1.8), u.circ(12.5, 13.5, 1.8)), sep=True)


def m_elite(I):
    I.capa(ELITE, lambda u: u.poli([(1.5, 13), (1.5, 4), (5, 8), (8, 2), (11, 8), (14.5, 4), (14.5, 13)]), luz=claro(ELITE, 0.6))
    I.det(oscuro(ELITE, 0.45), lambda u: u.rect(1.5, 11, 14.5, 13))
    I.det(LUCI, lambda u: u.bloque(7.5, 9))


def m_jefe(I):
    I.capa(PELIGRO, lambda u: (u.poli([(2, 6), (0.5, 0.5), (5.5, 4)]), u.poli([(14, 6), (15.5, 0.5), (10.5, 4)])))
    calavera(I, 8, 8.5, 5.8, mezclar(TINTA, PELIGRO, 0.2), ojos=PELIGRO)


def e_quemado(I):
    flama(I, 8, 15, 14, 5)


def e_lag(I):
    c = TAG['HIELO']
    I.capa(METAL, lambda u: (u.rect(3, 1, 13, 2.8), u.rect(3, 13.2, 13, 15)), luz=TINTA)
    I.capa(claro(c, 0.5), lambda u: u.poli([(4, 2.8), (12, 2.8), (8.8, 8), (12, 13.2), (4, 13.2), (7.2, 8)]))
    I.det(c, lambda u: (u.poli([(5.5, 4), (10.5, 4), (8, 7)]), u.poli([(8, 9.5), (11, 13.2), (5, 13.2)])))


def e_corrupto(I):
    v = TAG['VENENO']
    calavera(I, 8, 7.5, 6, v)
    I.det(VIOLETA, lambda u: (u.rect(1, 5, 7, 6), u.rect(10, 10, 15.5, 11)))
    I.det(FONDO, lambda u: u.rect(12, 3, 15, 4))


def e_aturdido(I):
    I.capa(GRIS, lambda u: u.anillo(8, 9, 4.5, 5.6), bisel=False)
    for a in (200, 330, 90):
        ra = math.radians(a)
        cx, cy = 8 + math.cos(ra) * 5, 9 + math.sin(ra) * 3
        pts = [(cx + math.cos(math.radians(i * 36 - 90)) * (3.2 if i % 2 == 0 else 1.3),
                cy + math.sin(math.radians(i * 36 - 90)) * (3.2 if i % 2 == 0 else 1.3)) for i in range(10)]
        I.capa(DATOS, lambda u, pts=pts: u.poli(pts), sep=True, luz=claro(DATOS, 0.6))


# ================================================================== SINERGIAS
def s_choque_termico(I):
    flama(I, 5.5, 15, 13, 4.2)
    I.capa(TAG['HIELO'], lambda u: u.poli([(10, 1), (15, 6), (12.5, 15), (8.5, 15), (8, 7)]), sep=True, luz=claro(BITS, 0.6))
    I.det(TINTA, lambda u: (u.px(10.5, 4), u.px(11, 5)))


def s_fuga_memoria(I):
    flama(I, 8, 11, 10.5, 4.5)
    gota(I, 4, 13.5, 1.6, TAG['VENENO'])
    gota(I, 12, 14, 1.4, TAG['VENENO'])


def s_superconductor(I):
    copo(I, 8, 8, 6.5, TAG['HIELO'])
    bolt(I, 8, 8, 0.75)


def s_red_en_malla(I):
    pos = [(3, 3), (13, 4), (8, 13)]
    I.capa(DATOS, lambda u: [u.seg(a[0], a[1], b[0], b[1], 1.8) for a, b in ((pos[0], pos[1]), (pos[1], pos[2]), (pos[2], pos[0]))],
           bisel=False)
    for x, y in pos:
        I.capa(TAG['INVOC'], lambda u, x=x, y=y: u.circ(x, y, 2.6), sep=True)
    I.det(TINTA, lambda u: u.px(8, 6))


def s_dia_cero(I):
    calavera(I, 6.5, 9.2, 5.4, TAG['VENENO'])
    I.capa(TAG['CRIT'], lambda u: (u.anillo(12, 4, 2.2, 3.6), u.rect(11.4, -0.2, 12.6, 8.2), u.rect(7.8, 3.4, 16, 4.6)), sep=True)


def s_condicion_carrera(I):
    flecha(I, 0.5, 5, 12, 5, TAG['DASH'], t=2.2, cab=3.4)
    flecha(I, 0.5, 11, 15, 11, TAG['CRIT'], t=2.2, cab=3.4, sep=True)


def s_disipador(I):
    escudo(I, 3, 4, 13, 15.5, TAG['DEF'])
    flama(I, 8, 12, 9, 3)


def s_enjambre(I):
    for x, y in ((4, 4.5), (12, 4.5), (8, 12)):
        I.capa(GRIS, lambda u, x=x, y=y: u.rect(x - 3.5, y - 3.6, x + 3.5, y - 2.6), bisel=False)
        I.capa(TAG['INVOC'], lambda u, x=x, y=y: u.circ(x, y + 0.5, 2.8), sep=True)
        I.det(TAG['VENENO'], lambda u, x=x, y=y: u.rect(x, y - 0.2, x + 2, y + 1.2))


SINERGIAS = {'choque_termico': s_choque_termico, 'fuga_memoria': s_fuga_memoria, 'superconductor': s_superconductor,
             'red_en_malla': s_red_en_malla, 'dia_cero': s_dia_cero, 'condicion_carrera': s_condicion_carrera,
             'disipador': s_disipador, 'enjambre': s_enjambre}


# ================================================================== ÁRBOL DE META (PARCHE)
RAMA = {'ataque': LUCI, 'defensa': TAG['DEF'], 'utilidad': RECOMPENSA}


def espada(I, c, x=8):
    I.capa(c, lambda u: u.poli([(x - 1.6, 11), (x - 1.6, 3), (x, 0.8), (x + 1.6, 3), (x + 1.6, 11)]), luz=claro(c, 0.6))
    I.capa(METAL, lambda u: (u.rect(x - 4.5, 11, x + 4.5, 12.6), u.rect(x - 0.9, 12.6, x + 0.9, 15.5)), sep=True)


def m_dano(I):
    espada(I, RAMA['ataque'], 7)
    mas(I, 12.5, 4, 2.4, TINTA)


def m_critico(I):
    mira(I, 8, 8, 6.5, RAMA['ataque'])
    I.capa(TINTA, lambda u: u.circ(8, 8, 1.6))


def m_exploit_inicial(I):
    chip(I, 2.5, 4, 11.5, 13, mezclar(PARED_2, LUCI, 0.4), OSC)
    I.capa(DATOS, lambda u: u.poli([(13, 0.5), (14, 3), (16, 3.2), (14.4, 4.6), (15, 7), (13, 5.6), (11, 7), (11.6, 4.6),
                                    (10, 3.2), (12, 3)]), sep=True, luz=claro(DATOS, 0.6))


def m_dano_jefes(I):
    calavera(I, 8, 9.5, 5.6, mezclar(TINTA, PELIGRO, 0.15), ojos=PELIGRO)
    I.capa(RAMA['ataque'], lambda u: u.poli([(2.5, 4), (2.5, 0.5), (5.5, 2.5), (8, 0), (10.5, 2.5), (13.5, 0.5), (13.5, 4)]),
           sep=True)


def m_enfriamiento(I):
    c = RAMA['ataque']
    I.capa(c, lambda u: u.anillo(8, 8, 4.6, 7, 290, 250))
    I.capa(c, lambda u: u.poli([(10.5, 0), (10.5, 5.5), (14.5, 2.5)]))
    I.det(TINTA, lambda u: (u.rect(7.4, 4.5, 8.6, 8.6), u.rect(7.4, 7.6, 11, 8.6)))


def m_epicos(I):
    c = RAREZA['epico']
    I.capa(c, lambda u: u.poli([(8, 0.5), (14, 7), (8, 15.5), (2, 7)]))
    I.det(claro(c, 0.55), lambda u: u.poli([(8, 0.5), (8, 7), (2, 7)]))
    I.det(oscuro(c, 0.4), lambda u: u.poli([(8, 15.5), (14, 7), (8, 7)]))
    mas(I, 13, 13, 2.4, RAMA['ataque'])


def m_vida(I):
    corazon(I, 7.5, 9, 6, RAMA['defensa'])
    mas(I, 12.5, 3.5, 2.4, TINTA)


def m_armadura(I):
    escudo(I, 2.5, 1.5, 13.5, 15, RAMA['defensa'])
    I.det(claro(RAMA['defensa'], 0.6), lambda u: u.poli([(5, 4), (8, 4), (8, 11.5), (5, 8)]))


def m_reinicio(I):
    c = RAMA['defensa']
    I.capa(c, lambda u: (u.anillo(8, 8.5, 4.8, 7, 300, 220), u.poli([(1, 3.5), (6, 3.5), (2.2, 8)])))
    I.capa(TINTA, lambda u: (u.rect(7, 5.5, 9, 11.5), u.rect(5.5, 10, 9, 11.8)), sep=True)


def m_curacion_tienda(I):
    m_tienda(I)
    mas(I, 12, 12.5, 3.2, RECOMPENSA)


def m_invulnerable(I):
    escudo(I, 2, 2, 12, 14.5, RAMA['defensa'])
    I.capa(TINTA, lambda u: u.poli([(13, 0.5), (14, 3.5), (16, 4.5), (14, 5.5), (13, 8.5), (12, 5.5), (10, 4.5), (12, 3.5)]),
           sep=True)


def m_regenerar_sala(I):
    corazon(I, 8, 10, 5.6, RAMA['defensa'])
    flecha(I, 3, 6, 3, 0.5, RECOMPENSA, t=1.6, cab=2.6)
    flecha(I, 13, 6, 13, 0.5, RECOMPENSA, t=1.6, cab=2.6)


def m_datos(I):
    w = 6.5
    I.capa(DATOS, lambda u: u.poli([(8 - w, 4.5), (8, 1), (8 + w, 4.5), (8 + w, 11.5), (8, 15), (8 - w, 11.5)]), luz=claro(DATOS, 0.6))
    I.det(oscuro(DATOS, 0.4), lambda u: u.poli([(8, 8), (8 + w, 4.5), (8 + w, 11.5), (8, 15)]))
    mas(I, 12.5, 12.5, 2.4, RAMA['utilidad'])


def m_bits(I):
    I.capa(BITS, lambda u: u.rect(2, 3, 11, 13))
    I.det(oscuro(BITS, 0.45), lambda u: (u.rect(6, 5, 7.6, 11), u.rect(4.6, 6, 6, 7.2)))
    mas(I, 12.5, 12.5, 2.4, RAMA['utilidad'])


def m_retirada(I):
    c = RAMA['utilidad']
    I.capa(TINTA, lambda u: u.rect(3, 3, 13, 13), luz=TINTA, sombra=GRIS)
    I.det(OSC, lambda u: [u.circ(x, y, 1.1) for x, y in ((5.5, 5.5), (10.5, 10.5), (8, 8), (10.5, 5.5), (5.5, 10.5))])
    I.capa(c, lambda u: (u.anillo(12, 12, 2, 3.6, 120, 20), u.poli([(15.5, 9), (15.5, 13.5), (12.5, 11.5)])), sep=True)


def m_tienda_extra(I):
    m_tienda(I)
    mas(I, 12.5, 12.5, 3, RAMA['utilidad'])


def m_suerte(I):
    suerte(I)


def m_mapa(I):
    c = RAMA['utilidad']
    I.capa(mezclar(PARED_2, c, 0.35), lambda u: u.poli([(1, 3), (5.5, 1), (10.5, 3), (15, 1), (15, 13), (10.5, 15), (5.5, 13), (1, 15)]))
    I.det(oscuro(c, 0.55), lambda u: (u.rect(5.2, 1.5, 5.9, 13), u.rect(10.2, 3, 10.9, 14.5)))
    I.det(c, lambda u: (u.seg(3, 11, 7.5, 7, 0.8), u.seg(7.5, 7, 12.5, 9, 0.8)))
    I.det(PELIGRO if False else TINTA, lambda u: u.rect(12, 5, 14, 7))


META = {'ataque': ['m_dano', 'm_critico', 'm_exploit_inicial', 'm_dano_jefes', 'm_enfriamiento', 'm_epicos'],
        'defensa': ['m_vida', 'm_armadura', 'm_reinicio', 'm_curacion_tienda', 'm_invulnerable', 'm_regenerar_sala'],
        'utilidad': ['m_datos', 'm_bits', 'm_retirada', 'm_tienda_extra', 'm_suerte', 'm_mapa']}
META_NOMBRES = {'m_dano': 'dano', 'm_critico': 'critico', 'm_exploit_inicial': 'exploit_inicial', 'm_dano_jefes': 'dano_jefes',
                'm_enfriamiento': 'enfriamiento', 'm_epicos': 'epicos', 'm_vida': 'vida', 'm_armadura': 'armadura',
                'm_reinicio': 'reinicio', 'm_curacion_tienda': 'curacion_tienda', 'm_invulnerable': 'invulnerable',
                'm_regenerar_sala': 'regenerar_sala', 'm_datos': 'datos', 'm_bits': 'bits', 'm_retirada': 'retirada',
                'm_tienda_extra': 'tienda_extra', 'm_suerte': 'suerte', 'm_mapa': 'mapa'}


def grupos():
    g = {}
    g['exploits'] = [(n, globals()[n]) for n in EXPLOITS]
    g['artefactos'] = [(n, globals()['a_' + n]) for n in ARTEFACTOS]
    g['recompensas'] = [('exploit', r_exploit), ('bits', r_bits), ('reparacion', r_reparacion), ('artefacto', r_artefacto)]
    g['marcas'] = [('tienda', m_tienda), ('elite', m_elite), ('jefe', m_jefe)]
    g['estados'] = [('quemado', e_quemado), ('lag', e_lag), ('corrupto', e_corrupto), ('aturdido', e_aturdido)]
    g['sinergias'] = list(SINERGIAS.items())
    g['meta'] = [('%s_%s' % (rama, META_NOMBRES[n]), globals()[n]) for rama, lst in META.items() for n in lst]
    return g


def dibujar(fn, k):
    I = Ico(k)
    fn(I)
    return I.fin()


def generar(MAN, ver):
    for grupo, lista in grupos().items():
        for nombre, fn in lista:
            ims = {}
            for k in (1, 2):
                im = dibujar(fn, k)
                p = guardar(im, 'assets', 'sprites', 'iconos', str(16 * k), grupo, nombre + '.png')
                ims[16 * k] = rel(p)
                ver('iconos_%d' % (16 * k), nombre, im)
            MAN.d['iconos'].setdefault(grupo, {})[nombre] = ims
