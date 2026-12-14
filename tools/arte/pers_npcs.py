"""NPCs del hub /dev/null (24×32; BIT 16×16). Animación quieto(4). Miran a la derecha."""
from pers_base import *  # noqa: F401,F403
from pers_enemigos import _poli, _rect, _bola

MENTA = PERSONAJE['eco']
ECO_R = [oscuro(MENTA, 0.6), oscuro(MENTA, 0.32), MENTA, claro(MENTA, 0.55)]
AMB = PERSONAJE['parche']
AMB_R = [oscuro(AMB, 0.55), oscuro(AMB, 0.25), AMB, claro(AMB, 0.5)]
ROSA = PERSONAJE['luci']
ROSA_R = [oscuro(ROSA, 0.58), oscuro(ROSA, 0.28), ROSA, claro(ROSA, 0.5)]
LIMA = PERSONAJE['bit']
LIMA_R = [oscuro(LIMA, 0.58), oscuro(LIMA, 0.28), LIMA, claro(LIMA, 0.5)]
G = GRIS
GO = GRIS_OSC


# ================================================================ ECO: holograma de la ingeniera
def eco(f):
    L = Lienzo(24, 32)
    bob = [0, -1, -1, 0][f]
    cx = 11
    fig = Lienzo(24, 32)
    # bata (trapecio) con faldón abierto
    _poli(fig, [(cx - 3, 12 + bob), (cx + 3, 12 + bob), (cx + 5, 25 + bob), (cx - 5, 25 + bob)], ECO_R, luz=1, sombra=1)
    for y in range(14 + bob, 25 + bob):
        fig.px(cx + 1, y, ECO_R[1])            # abertura de la bata
    fig.px(cx + 2, 14 + bob, ECO_R[3]); fig.px(cx + 3, 13 + bob, ECO_R[3])   # solapa
    # piernas
    fig.rect(cx - 2, 26 + bob, cx - 1, 27 + bob, ECO_R[1]); fig.rect(cx + 1, 26 + bob, cx + 2, 27 + bob, ECO_R[2])
    # brazo con tableta
    fig.linea(cx + 1, 14 + bob, cx + 4, 18 + bob, ECO_R[2])
    fig.mapa(["tttt", "tTTt", "tTTt"], {'t': ECO_R[1], 'T': ECO_R[3]}, cx + 4, 16 + bob)
    fig.px(cx + 5 + (f % 2), 17 + bob, TINTA)
    # cabeza de perfil con gafas y moño
    fig.mapa([
        ".hhhh..",
        "hhhhhh.",
        "hhhsss.",
        "hhsgGgs",
        "hhssss.",
        ".hsss..",
        "..ss...",
    ], {'h': ECO_R[1], 's': ECO_R[2], 'g': ECO_R[0], 'G': TINTA}, cx - 3, 4 + bob)
    fig.mapa(["hh", "hH", ".h"], {'h': ECO_R[1], 'H': ECO_R[2]}, cx - 5, 3 + bob)   # moño
    fig.px(cx - 2, 4 + bob, ECO_R[3]); fig.px(cx - 1, 4 + bob, ECO_R[3])
    fig.contorno(oscuro(MENTA, 0.75))
    # semitransparencia a trozos: líneas de barrido + franja desplazada
    barrido = (f * 6) % 24 + 4
    for y in range(32):
        for x in range(24):
            if fig.a[y, x, 3] == 0:
                continue
            a = 205
            if (y + f) % 3 == 0:
                a = 110
            if abs(y - barrido) <= 1:
                a = 245
            fig.a[y, x, 3] = a
    if f == 2:
        fig = cortes_glitch(fig, [(9, 10, 1), (20, 20, -1)])
    L.pegar(fig)
    # proyector en el suelo (sólido)
    p = Lienzo(24, 32)
    _poli(p, [(cx - 4, 29), (cx + 4, 29), (cx + 5, 30), (cx - 5, 30)], GO, luz=1, sombra=1)
    for x in range(cx - 3, cx + 4):
        p.px(x, 28, ECO_R[2] if (x + f) % 3 else ECO_R[3])
    p.contorno()
    L.pegar(p)
    # haz del proyector
    for y in range(26, 28):
        for x in (cx - 4, cx + 4):
            L.px(x + (1 if x < cx else -1) * (27 - y), y, alfa(MENTA, 90))
    return L


# ================================================================ PARCHE: daemon comerciante rechoncho
def parche(f):
    L = Lienzo(24, 32)
    resp = [0, 0, 1, 1][f]
    cx = 11
    # piernas cortas
    pi = Lienzo(24, 32)
    _rect(pi, cx - 4, 26, cx - 2, 29, GO, luz=1)
    _rect(pi, cx + 2, 26, cx + 4, 29, G, luz=1)
    pi.rect(cx - 5, 29, cx - 2, 30, GO[1]); pi.rect(cx + 2, 29, cx + 5, 30, G[1])
    pi.contorno()
    L.pegar(pi)
    c = Lienzo(24, 32)
    # cuerpo redondo (respira: se aplasta 1 px)
    _bola(c, cx + 0.5, 19 + resp * 0.5, 8, 8 - resp * 0.5, G, luz=1, sombra=2, fondo=1)
    # barriga más clara
    m = m_elipse(24, 32, cx + 2.5, 22.5, 4, 3.5)
    for y in range(32):
        for x in range(24):
            if m[y, x] and c.lleno(x, y) and y > 19:
                c.px(x, y, G[3] if y == 20 or (y == 21 and x < cx + 1) else G[2])
    # parches (tiritas en aspa)
    c.mapa(["..aa", ".aAa", "aAa.", "aa.."], {'a': AMB_R[2], 'A': AMB_R[3]}, cx - 6, 15 + resp)
    c.mapa(["aa..", "aAa.", ".aAa", "..aa"], {'a': AMB_R[1], 'A': AMB_R[2]}, cx - 6, 15 + resp)
    c.mapa(["aaa", "aAa"], {'a': AMB_R[2], 'A': AMB_R[3]}, cx - 2, 25)
    c.mapa(["aaa", "aAa"], {'a': AMB_R[1], 'A': AMB_R[3]}, cx + 3, 24)
    c.px(cx - 4, 22, GO[0]); c.px(cx - 3, 23, GO[0]); c.px(cx - 4, 24, GO[0])    # costura
    # visera (gorra ámbar)
    v = 11 + resp
    c.mapa([
        "..cccccc...",
        ".cCCCCCcc..",
        "cCCCCCCCcbbb",
    ], {'c': AMB_R[1], 'C': AMB_R[2], 'b': AMB_R[3]}, cx - 5, v - 1)
    c.px(cx - 2, v - 1, AMB_R[3]); c.px(cx - 1, v - 1, AMB_R[3])
    # ojos bajo la visera
    parp = f == 3
    for x in range(cx - 4, cx + 8):          # sombra de la visera sobre la cara
        if c.lleno(x, v + 2):
            c.px(x, v + 2, G[0])
    for ex in (cx + 2, cx + 6):
        c.px(ex - 1, v + 3, GO[0]); c.px(ex, v + 3, GO[0]); c.px(ex - 1, v + 4, GO[0]); c.px(ex, v + 4, GO[0])
        if parp:
            c.px(ex - 1, v + 4, AMB_R[1]); c.px(ex, v + 4, AMB_R[1])
        else:
            c.px(ex - 1, v + 3, AMB_R[2]); c.px(ex, v + 3, TINTA); c.px(ex, v + 4, AMB_R[2])
    # sonrisa pícara
    c.px(cx + 2, v + 6, GO[0]); c.px(cx + 3, v + 7, GO[0]); c.px(cx + 4, v + 7, GO[0]); c.px(cx + 5, v + 7, GO[0]); c.px(cx + 6, v + 6, GO[0])
    c.contorno()
    L.pegar(c)
    # bracito con moneda de datos (gira)
    b = Lienzo(24, 32)
    b.linea(cx + 7, 19, cx + 9, 21, G[2])
    moneda = [["dd", "Dd", "dd"], [".d", ".D", ".d"], ["dd", "dD", "dd"], ["d.", "D.", "d."]][f]
    b.mapa(moneda, {'d': DATOS, 'D': claro(DATOS, 0.6)}, cx + 9, 19 - (1 if f in (1, 2) else 0))
    b.contorno()
    L.pegar(b)
    # bracito trasero
    L.contorno()
    return L


# ================================================================ LUCI: bicho de registro con signo de exclamación
def luci(f):
    L = Lienzo(24, 32)
    cx = 11
    bote = [0, -1, -2, -1][f]
    # patas
    pa = Lienzo(24, 32)
    for i, x in enumerate((cx - 4, cx, cx + 4)):
        d = 1 if (i + f) % 2 else 0
        pa.linea(x, 26, x - 2 + d, 29, ROSA_R[0])
        pa.px(x - 2 + d, 29, G[1])
    pa.contorno()
    L.pegar(pa)
    c = Lienzo(24, 32)
    # caparazón
    _bola(c, cx + 0.5, 23, 7, 5, ROSA_R, luz=1, sombra=1, fondo=1)
    for y in range(18, 28):
        c.px(cx - 1, y, ROSA_R[0]) if c.lleno(cx - 1, y) else None       # línea del élitro
    c.mapa(["ww", "w."], {'w': claro(ROSA, 0.75)}, cx - 4, 20)
    c.px(cx + 2, 21, ROSA_R[1]); c.px(cx + 4, 24, ROSA_R[1]); c.px(cx - 4, 25, ROSA_R[1])   # manchas
    # cabeza
    _bola(c, cx + 7.5, 23, 3.5, 3, G, luz=1, sombra=1)
    c.px(cx + 8, 22, TINTA); c.px(cx + 9, 22, GO[0])
    c.px(cx + 8, 23, GO[0]); c.px(cx + 9, 23, GO[0])
    c.px(cx + 10, 24, ROSA_R[2])
    c.contorno()
    L.pegar(c)
    # antenas
    an = Lienzo(24, 32)
    w = [0, 1, 0, -1][f]
    an.linea(cx + 8, 20, cx + 9 + w, 17, G[2]); an.px(cx + 10 + w, 16, ROSA_R[3])
    an.linea(cx + 6, 20, cx + 6 + w, 17, G[1]); an.px(cx + 6 + w, 16, ROSA_R[2])
    an.contorno()
    L.pegar(an)
    # signo de exclamación flotante
    ex = Lienzo(24, 32)
    ey = 3 + bote
    ex.mapa([".rr.", "rRRr", "rRRr", "rRRr", ".rr.", ".rr.", "....", ".rr.", ".rr."],
            {'r': ROSA_R[2], 'R': claro(ROSA, 0.65)}, cx - 1, ey)
    ex.px(cx, ey + 1, TINTA)
    ex.contorno()
    L.pegar(ex)
    return L


# ================================================================ BIT: programa diminuto lima (16×16)
def bit(f):
    L = Lienzo(16, 16)
    sq = [0, 1, 0, -1][f]          # aplastar/estirar
    salta = [0, 0, -1, -2][f] if False else [0, 0, -1, 0][f]
    c = Lienzo(16, 16)
    top = 6 + sq + salta
    _rect(c, 4 - (1 if sq > 0 else 0), top, 11 + (1 if sq > 0 else 0), 13 + salta, LIMA_R, luz=1, sombra=1)
    c.borrar(4 - (1 if sq > 0 else 0), top); c.borrar(11 + (1 if sq > 0 else 0), top)
    # ojos grandes
    ey = top + 2
    parp = f == 2
    for ex in (7, 10):
        if parp:
            c.px(ex, ey + 1, GO[0]); c.px(ex - 1, ey + 1, GO[0])
        else:
            c.px(ex - 1, ey, GO[0]); c.px(ex, ey, TINTA)
            c.px(ex - 1, ey + 1, GO[0]); c.px(ex, ey + 1, GO[0])
    c.px(8, ey + 3, LIMA_R[0])                       # boquita
    c.contorno()
    L.pegar(c)
    # antena con chispa
    a = Lienzo(16, 16)
    a.px(8, top - 1, LIMA_R[1]); a.px(8, top - 2, LIMA_R[1])
    a.px(8 + (1 if f % 2 else 0), top - 3, TINTA if f % 2 else LIMA_R[3])
    a.contorno()
    L.pegar(a)
    # patitas
    L.px(6, 14 + salta, LIMA_R[1]); L.px(10, 14 + salta, LIMA_R[1])
    L.contorno()
    return L


NPCS = {'eco': (eco, 24, 32), 'parche': (parche, 24, 32), 'luci': (luci, 24, 32), 'bit': (bit, 16, 16)}
INFO = {'quieto': (5, True)}


def animaciones(nid):
    fn = NPCS[nid][0]
    return {'quieto': [fn(i) for i in range(4)]}
