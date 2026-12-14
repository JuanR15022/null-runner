"""Jefes de NULL//RUNNER (64×64): CERBERO (3/2/1 cabezas), LA ARCHIVISTA y ARCONTE.
Animaciones: quieto(4), atacar(4), danado(1), muerte(8)."""
import math

from pers_base import *  # noqa: F401,F403
from pers_enemigos import ROJO, NARANJA, _chispa, _poli, _rect, _bola

W = H = 64
G = GRIS
GO = GRIS_OSC
AZUL = [oscuro(ZONA[1][1], 0.5), oscuro(ZONA[1][1], 0.2), ZONA[1][1], claro(ZONA[1][1], 0.35)]
MAGENTA = [oscuro(ZONA[2][0], 0.55), oscuro(ZONA[2][0], 0.25), ZONA[2][0], claro(ZONA[2][0], 0.45)]
VIOLETA = [oscuro(ZONA[2][1], 0.6), oscuro(ZONA[2][1], 0.3), ZONA[2][1], claro(ZONA[2][1], 0.4)]
AMBAR = [oscuro(ZONA[3][0], 0.55), oscuro(ZONA[3][0], 0.25), ZONA[3][0], claro(ZONA[3][0], 0.5)]
MARFIL = [mezclar(PARED_2, ZONA[3][1], t) for t in (0.42, 0.62, 0.82, 1.0)]


def _anillo(L, cx, cy, rx, ry, c, paso=1, fase=0, n=48):
    hechos = set()
    for k in range(n):
        if (k + fase) % paso:
            continue
        a = 2 * math.pi * k / n
        p = (int(round(cx + math.cos(a) * rx)), int(round(cy + math.sin(a) * ry)))
        if p not in hechos:
            L.px(p[0], p[1], c)
            hechos.add(p)


def _bala(L, x, y, c=ROJO):
    L.mapa([".aa.", "abwa", "abba", ".aa."], {'a': c[1], 'b': c[2], 'w': TINTA}, x - 2, y - 2)


# ================================================================ CERBERO

def _cabeza_cerbero(L, x, y, w, h, estado, grande=False):
    """Cabeza-compuerta: marco con arco, orejas de perro, visor-rendija rojo y mandíbula de rastrillo."""
    c = Lienzo(W, H)
    # orejas
    oj = 3 if grande else 2
    _poli(c, [(x + 1, y + 3), (x + 2, y - oj - 1), (x + 5, y + 1)], G, luz=1, sombra=1)
    _poli(c, [(x + w - 2, y + 3), (x + w - 3, y - oj - 1), (x + w - 6, y + 1)], G, luz=1, sombra=1)
    # marco
    m = m_poli(W, H, [(x, y + 3), (x + 3, y), (x + w - 3, y), (x + w, y + 3), (x + w, y + h), (x, y + h)])
    sombrear(c, m, G, luz=1, sombra=2, fondo=1)
    # puerta interior
    abre = estado in ('abre', 'fuego')
    ix0, ix1 = x + 2, x + w - 2
    iy0, iy1 = y + 3, y + h - 1
    c.rect(ix0, iy0, ix1, iy1, GO[0])
    # visor-rendija
    vy = iy0 + 1
    col = NARANJA if estado in ('carga', 'abre', 'fuego') else ROJO
    for xx in range(ix0 + 1, ix1):
        c.px(xx, vy, col[2])
        c.px(xx, vy + 1, col[1])
    c.px(ix1 - 2, vy, col[3]); c.px(ix1 - 3, vy, TINTA if estado != 'normal' else col[3])
    # boca
    by0 = vy + 3
    if abre:
        c.rect(ix0 + 1, by0, ix1 - 1, iy1, ROJO[1])
        c.rect(ix0 + 2, by0 + 1, ix1 - 2, iy1 - 1, ROJO[2] if estado == 'abre' else NARANJA[3])
        if estado == 'fuego':
            c.rect(ix0 + 3, by0 + 2, ix1 - 3, iy1 - 1, TINTA)
        # rastrillo alzado (dientes arriba)
        for xx in range(ix0, ix1 + 1, 2):
            c.px(xx, by0, G[3])
    else:
        for xx in range(ix0, ix1 + 1, 2):
            for yy in range(by0, iy1 + 1):
                c.px(xx, yy, G[2] if yy > by0 else G[3])
            c.px(xx, iy1, ROJO[2])      # puntas de los dientes
        c.rect(ix0, by0, ix1, by0, G[1])
    # remaches y luz azul de estado
    c.px(x + 2, y + 2, G[3]); c.px(x + w - 2, y + 2, G[1])
    c.px(x + w // 2, y + 1, AZUL[3]); c.px(x + w // 2 - 1, y + 1, AZUL[2])
    c.contorno()
    L.pegar(c)


def _munon(L, x, y, w):
    """Cuello cortado: muñón dentado con cables y chispas."""
    c = Lienzo(W, H)
    cx = x + w // 2
    _poli(c, [(cx - 4, y + 16), (cx - 4, y + 9), (cx - 2, y + 11), (cx, y + 8), (cx + 2, y + 10), (cx + 4, y + 9),
              (cx + 4, y + 16)], GO, luz=1, sombra=1)
    c.px(cx - 1, y + 10, NARANJA[3]); c.px(cx + 2, y + 11, NARANJA[2])
    c.linea(cx - 2, y + 10, cx - 4, y + 6, AZUL[2]); c.px(cx - 5, y + 5, AZUL[3])
    c.linea(cx + 1, y + 9, cx + 3, y + 6, ROJO[2])
    c.contorno()
    L.pegar(c)


def cerbero(n_cab, estado, f):
    L = Lienzo(W, H)
    resp = [0, 1, 1, 0][f % 4] if estado == 'quieto' else 0
    ataque = estado == 'atacar'
    retro = [1, -1, 0, 0][f] if ataque else 0
    # patas traseras
    pt = Lienzo(W, H)
    _rect(pt, 6, 50, 12, 60, GO, luz=1, sombra=1)
    _rect(pt, 51, 50, 57, 60, GO, luz=1, sombra=1)
    pt.contorno()
    L.pegar(pt)
    # patas delanteras con garras
    pd = Lienzo(W, H)
    for x0 in (14, 42):
        _rect(pd, x0, 50, x0 + 7, 60, G, luz=1, sombra=1)
        pd.rect(x0 - 1, 60, x0 + 8, 61, G[1])
        for k in range(3):
            pd.px(x0 + 1 + k * 3, 62, ROJO[2])
        pd.px(x0 + 1, 52, G[3])
    pd.contorno()
    L.pegar(pd)
    # cuerpo: chasis-cortafuegos
    by = 28 + resp
    c = Lienzo(W, H)
    _poli(c, [(8, by + 5), (18, by), (45, by), (55, by + 5), (60, by + 12), (57, by + 24), (6, by + 24), (3, by + 12)],
          G, luz=2, sombra=2, fondo=1)
    # placas de blindaje del lomo
    for x0 in (10, 40):
        _poli(c, [(x0, by + 6), (x0 + 3, by + 3), (x0 + 11, by + 3), (x0 + 13, by + 6), (x0 + 13, by + 9), (x0, by + 9)],
              G, luz=1, sombra=1)
        c.px(x0 + 2, by + 6, AZUL[3]); c.px(x0 + 11, by + 6, AZUL[2])
    # franja de ladrillos (firewall) con juntas azules
    for y in range(by + 12, by + 21):
        for x in range(8, 56):
            if not c.lleno(x, y):
                continue
            fila = (y - by - 12) // 3
            junta = (y - by - 12) % 3 == 2 or (x + (3 if fila % 2 else 0)) % 6 == 0
            c.px(x, y, AZUL[1] if junta else (G[1] if (x // 6 + fila) % 2 else G[0]))
    # núcleo azul en el pecho
    pul = estado == 'atacar' and f in (1, 2)
    c.mapa(["..aaaa..", ".aAAAAa.", "aAwwAAAa", "aAwAAAAa", "aAAAAAAa", ".aAAAAa.", "..aaaa.."],
           {'a': AZUL[1], 'A': AZUL[2] if not pul else NARANJA[2], 'w': AZUL[3] if not pul else TINTA}, 28, by + 2)
    for x in (10, 16, 46, 52):
        c.px(x, by + 4, G[3])
    c.px(8, by + 22, G[0]); c.px(55, by + 22, G[0])
    c.contorno()
    L.pegar(c)
    # cuellos y cabezas
    cabezas = [('izq', 1, 11, 17), ('cen', 22, 2, 20), ('der', 45, 11, 17)]
    vivas = {3: ('izq', 'cen', 'der'), 2: ('cen', 'der'), 1: ('cen',)}[n_cab]
    for i, (nom, x, y, w) in enumerate(cabezas):
        fase = [0, 1, 1, 0][(f + i) % 4] if estado == 'quieto' else 0
        yy = y + fase + resp + retro * (1 if nom == 'cen' else 0)
        if estado == 'atacar':
            yy += [1, -1, -1, 0][f]
        cuello = Lienzo(W, H)
        cx = x + w // 2
        _rect(cuello, cx - 3, yy + 10, cx + 3, by + 3, GO, luz=1, sombra=1)
        for k in range(yy + 12, by + 2, 3):
            cuello.rect(cx - 3, k, cx + 3, k, GO[0])
        cuello.contorno()
        L.pegar(cuello)
        if nom not in vivas:
            _munon(L, x, yy, w)
            continue
        est = 'normal'
        if estado == 'atacar':
            est = ['carga', 'abre', 'fuego', 'normal'][f]
        elif estado == 'quieto' and n_cab == 1:
            est = 'carga' if f % 2 else 'normal'
        _cabeza_cerbero(L, x, yy, w, 15 if w < 18 else 17, est, grande=w > 18)
        if estado == 'atacar' and f == 2:
            _bala(L, cx + 1, yy + 16, ROJO)
        if estado == 'atacar' and f == 3:
            _bala(L, cx + 3, yy + 20, ROJO)
    return _fin(L)


# ================================================================ LA ARCHIVISTA

def _carpeta(L, x, y, abierta=False, peligro=False):
    """Mano-fichero: carpeta de expedientes con pestaña."""
    c = Lienzo(W, H)
    cuerpo = MAGENTA if not peligro else ROJO
    c.mapa(["ttt.....", "pppppppp", "pPPPPPPp", "pPwwwwPp", "pPPPPPPp", "pppppppp"],
           {'t': cuerpo[2], 'p': cuerpo[1], 'P': G[3], 'w': G[1]}, x, y)
    if abierta:
        c.mapa(["..ss.", ".sSs.", "sSSs.", ".ss.."], {'s': TINTA, 'S': G[3]}, x + 2, y - 5)
    c.contorno()
    L.pegar(c)


def archivista(estado, f):
    L = Lienzo(W, H)
    bob = [0, -1, -2, -1][f % 4] if estado == 'quieto' else [-1, -2, 0, 0][f] if estado == 'atacar' else 0
    cx = 30
    ty = 20 + bob
    # túnica-cuerpo flotante (alto y estrecho, termina en flecos de datos)
    c = Lienzo(W, H)
    _poli(c, [(cx - 6, ty), (cx + 6, ty), (cx + 9, ty + 26), (cx + 5, ty + 36), (cx - 5, ty + 36),
              (cx - 9, ty + 26)], G, luz=2, sombra=2, fondo=1)
    # cajones del archivador en el torso
    for k in range(3):
        y = ty + 6 + k * 8
        ancho = 5 + k
        c.rect(cx - ancho, y, cx + ancho, y + 5, G[1])
        c.rect(cx - ancho + 1, y + 1, cx + ancho - 1, y + 4, G[2])
        c.rect(cx - ancho + 1, y + 1, cx + ancho - 1, y + 1, G[3])
        c.rect(cx - 1, y + 3, cx + 1, y + 3, MAGENTA[2] if (k + f) % 3 else MAGENTA[3])
    # flecos (bits que caen)
    for i, x in enumerate(range(cx - 4, cx + 5, 2)):
        largo = 2 + (i + f) % 3
        for k in range(largo):
            c.px(x, ty + 37 + k, MAGENTA[1] if k < largo - 1 else MAGENTA[2])
    c.contorno()
    L.pegar(c)
    # cuello y cabeza con un gran ojo-índice
    h = Lienzo(W, H)
    _rect(h, cx - 2, ty - 3, cx + 2, ty, GO, luz=1, sombra=1)
    hy = ty - 15
    _poli(h, [(cx - 9, hy + 2), (cx - 6, hy - 1), (cx + 6, hy - 1), (cx + 9, hy + 2), (cx + 9, hy + 10),
              (cx + 4, hy + 13), (cx - 4, hy + 13), (cx - 9, hy + 10)], G, luz=1, sombra=2)
    h.px(cx - 7, hy + 11, GO[0]); h.px(cx + 7, hy + 11, GO[0])
    # pestañas de índice sobre la cabeza (como un fichero)
    for k, (dx, alto) in enumerate(((-6, 3), (-2, 4), (2, 3))):
        col = [MAGENTA, VIOLETA, MAGENTA][k]
        h.rect(cx + dx, hy - 1 - alto, cx + dx + 3, hy - 1, col[1])
        h.rect(cx + dx, hy - 1 - alto, cx + dx + 3, hy - 1 - alto, col[3])
        h.rect(cx + dx + 1, hy - alto, cx + dx + 2, hy - 2, col[2])
    # ojo
    mira = [0, 1, 0, -1][f % 4] if estado == 'quieto' else 1
    ojo = MAGENTA if estado != 'atacar' or f in (0, 3) else ROJO
    h.mapa(["..kkkkkkk..", ".kWWWWWWWk.", "kWWWWWWWWWk", "kWWWWWWWWWk", "kGWWWWWWWGk", ".kGGGGGGGk.", "..kkkkkkk.."],
           {'k': GO[0], 'W': BLANCO, 'G': G[3]}, cx - 5, hy + 2)
    h.mapa([".ppp.", "pPPwp", "pPkPp", "pPPPp", ".ppp."], {'p': ojo[1], 'P': ojo[2], 'w': TINTA, 'k': GO[0]},
           cx - 2 + mira, hy + 3)
    # líneas de índice en el iris
    h.px(cx - 4, hy + 5, G[2]); h.px(cx + 5, hy + 5, G[2])
    h.contorno()
    L.pegar(h)
    # brazos largos y finos que terminan en carpetas
    b = Lienzo(W, H)
    if estado == 'atacar':
        alto = [6, 14, 14, 8][f]
        abierta = f in (1, 2)
    else:
        alto = [0, 1, 2, 1][f % 4]
        abierta = False
    hombros = ((cx - 6, ty + 2), (cx + 6, ty + 2))
    manos = ((cx - 16, ty + 14 - alto), (cx + 15, ty + 12 - alto))
    for (sx, sy), (mx, my) in zip(hombros, manos):
        codo = ((sx + mx) // 2 + (-3 if mx < sx else 3), (sy + my) // 2 + 3)
        b.linea(sx, sy, codo[0], codo[1], G[2])
        b.linea(codo[0], codo[1], mx, my, G[2])
        b.px(codo[0], codo[1], G[3])
    b.contorno()
    L.pegar(b)
    _carpeta(L, manos[0][0] - 6, manos[0][1], abierta, peligro=abierta)
    _carpeta(L, manos[1][0] - 1, manos[1][1], abierta, peligro=abierta)
    if estado == 'atacar' and f == 2:      # expedientes lanzados
        for (x, y) in ((10, 8), (54, 10), (58, 24)):
            L.mapa(["rrrr.", "rwwr.", "rrrr."], {'r': ROJO[2], 'w': TINTA}, x - 2, y)
            L.contorno()
    if estado == 'atacar' and f == 1:
        _chispa(L, cx, hy + 5, MAGENTA, grande=True)
    return _fin(L)


# ================================================================ ARCONTE

def arconte(estado, f):
    L = Lienzo(W, H)
    bob = [0, -1, -1, 0][f % 4] if estado == 'quieto' else [0, -2, -2, -1][f] if estado == 'atacar' else 0
    cx = 32
    sy = 24 + bob
    # halo detrás
    halo_r = 13 if not (estado == 'atacar' and f in (1, 2)) else 16
    fase = f % 4
    _anillo(L, cx, sy - 8, halo_r, halo_r * 0.9, AMBAR[1], n=64)
    _anillo(L, cx, sy - 8, halo_r, halo_r * 0.9, AMBAR[3], paso=8, fase=fase * 2, n=64)
    # manto triangular
    c = Lienzo(W, H)
    _poli(c, [(cx - 7, sy), (cx + 7, sy), (cx + 15, sy + 34), (cx + 4, sy + 36), (cx, sy + 33), (cx - 4, sy + 36),
              (cx - 15, sy + 34)], MARFIL, luz=2, sombra=2, fondo=1)
    # pliegues del manto
    for (x0, y0, x1, y1) in ((cx - 4, sy + 8, cx - 9, sy + 33), (cx + 4, sy + 8, cx + 9, sy + 33),
                             (cx - 2, sy + 14, cx - 4, sy + 33)):
        for (x, y) in puntos_linea(x0, y0, x1, y1):
            if c.lleno(x, y):
                c.px(x, y, MARFIL[1])
                if c.lleno(x - 1, y):
                    c.px(x - 1, y, MARFIL[3])
    # franja central ámbar con glifos
    for y in range(sy + 4, sy + 33):
        c.px(cx, y, AMBAR[2] if (y + f) % 4 else AMBAR[3])
        if y % 4 == 0:
            c.px(cx - 1, y, AMBAR[1]); c.px(cx + 1, y, AMBAR[1])
    # bordes dorados del manto
    for y in range(sy + 2, sy + 34):
        for x in range(W):
            if c.lleno(x, y) and not c.lleno(x - 1, y):
                c.px(x, y, AMBAR[2])
                break
    # hombreras angulares
    _poli(c, [(cx - 14, sy + 3), (cx - 9, sy - 2), (cx - 4, sy), (cx - 5, sy + 6), (cx - 12, sy + 7)], MARFIL,
          luz=1, sombra=1)
    _poli(c, [(cx + 4, sy), (cx + 9, sy - 2), (cx + 14, sy + 3), (cx + 12, sy + 7), (cx + 5, sy + 6)], MARFIL,
          luz=1, sombra=1)
    c.px(cx - 9, sy + 1, AMBAR[3]); c.px(cx + 9, sy + 1, AMBAR[2])
    c.contorno()
    L.pegar(c)
    # cabeza: máscara en diamante
    h = Lienzo(W, H)
    hy = sy - 13
    _poli(h, [(cx, hy - 1), (cx + 6, hy + 5), (cx + 4, hy + 12), (cx, hy + 14), (cx - 4, hy + 12), (cx - 6, hy + 5)],
          MARFIL, luz=1, sombra=2)
    ojo = AMBAR if estado != 'atacar' else ([AMBAR, NARANJA, NARANJA, AMBAR][f])
    for x in range(cx - 4, cx + 5):
        h.px(x, hy + 6, ojo[2])
    h.px(cx + 1, hy + 6, TINTA if (estado == 'atacar' or f % 2) else ojo[3]); h.px(cx + 2, hy + 6, ojo[3])
    h.px(cx, hy + 9, MARFIL[0]); h.px(cx, hy + 10, MARFIL[0])
    h.contorno()
    L.pegar(h)
    # corona de datos: bloques flotantes
    co = Lienzo(W, H)
    picos = [(-8, 3), (-4, 5), (0, 7), (4, 5), (8, 3)]
    for i, (dx, alto) in enumerate(picos):
        fl = [0, -1, 0, 1][(f + i) % 4] if estado == 'quieto' else (-2 if estado == 'atacar' and f in (1, 2) else 0)
        x0 = cx + dx - 1
        ytop = hy - 3 - alto + fl
        _rect(co, x0, ytop, x0 + 2, hy - 3 + fl, [AMBAR[1], AMBAR[2], AMBAR[3], claro(AMBAR[3], 0.5)], luz=1, sombra=1)
        co.px(x0 + 1, ytop - 2 + fl * 0, TINTA if i == 2 else AMBAR[3])
    co.contorno()
    L.pegar(co)
    # manos geométricas flotantes
    m = Lienzo(W, H)
    if estado == 'atacar':
        alto = [4, 12, 12, 6][f]
    else:
        alto = [0, 1, 1, 0][f % 4]
    for lado in (-1, 1):
        mx, my = cx + lado * 19, sy + 14 - alto
        _poli(m, [(mx, my - 3), (mx + 3, my), (mx, my + 3), (mx - 3, my)], MARFIL, luz=1, sombra=1)
        m.px(mx, my, AMBAR[3])
    m.contorno()
    L.pegar(m)
    if estado == 'atacar' and f == 2:    # ráfaga radial
        for k in range(12):
            a = math.radians(k * 30 + 15)
            _bala(L, int(cx + math.cos(a) * 27), int(sy - 4 + math.sin(a) * 26), AMBAR if k % 2 else NARANJA)
    if estado == 'atacar' and f == 1:
        for lado in (-1, 1):
            _chispa(L, cx + lado * 19, sy + 2, AMBAR, grande=True)
    return _fin(L)


def _fin(L):
    L.contorno()
    return L


# ================================================================ conjunto

def _muerte(base, color):
    mu = [destello(base, 0.75), base.copia(), destello(base, 0.75, color),
          cortes_glitch(base, [(10, 15, 3), (26, 30, -4), (40, 44, 2), (52, 55, -2)])]
    for k in range(4):
        mu.append(disolver(base, k + 1, 6, color, bloque=3))
    return mu


JEFES = {
    'cerbero_3': (lambda e, f: cerbero(3, e, f), AZUL[2]),
    'cerbero_2': (lambda e, f: cerbero(2, e, f), AZUL[2]),
    'cerbero_1': (lambda e, f: cerbero(1, e, f), AZUL[2]),
    'archivista': (archivista, MAGENTA[2]),
    'arconte': (arconte, AMBAR[2]),
}
INFO = {'quieto': (6, True), 'atacar': (8, False), 'danado': (10, False), 'muerte': (8, False)}


def animaciones(jid):
    fn, color = JEFES[jid]
    an = {'quieto': [fn('quieto', i) for i in range(4)], 'atacar': [fn('atacar', i) for i in range(4)]}
    base = an['quieto'][0]
    an['danado'] = [destello(base.desplazado(-1, 0), 0.6)]
    an['muerte'] = _muerte(base, color)
    return an
