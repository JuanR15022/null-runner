"""Retratos 96×96 (busto, fondo liso #141a33, luz arriba-izquierda, un acento por personaje).
Cada uno con variante 'habla' (boca/visor distinto)."""
import math

from pers_base import *  # noqa: F401,F403
from pers_null import CAPA, INTERIOR
from pers_enemigos import ROJO, NARANJA
from pers_jefes import AZUL, MAGENTA, VIOLETA, AMBAR, MARFIL
from pers_npcs import ECO_R, AMB_R, ROSA_R, LIMA_R, MENTA, ROSA, LIMA

S = 96
G = GRIS
GO = GRIS_OSC
CIAN = [oscuro(JUGADOR, 0.6), oscuro(JUGADOR, 0.3), JUGADOR, JUGADOR_BRILLO]


def poli(pts):
    return m_poli(S, S, pts)


def elip(cx, cy, rx, ry):
    return m_elipse(S, S, cx, cy, rx, ry)


def capa():
    return Lienzo(S, S)


def montar(capas):
    """Compone las capas (cada una con su contorno) sobre el fondo liso del retrato."""
    L = Lienzo(S, S)
    L.a[:, :] = PARED_1
    for c in capas:
        L.pegar(c)
    return L


def _ondas(L, x0, y0, ancho, alto, c_bajo, c_alto, alturas):
    """Ecualizador (para visores que 'hablan')."""
    for i, h in enumerate(alturas):
        x = x0 + i * 2
        if x >= x0 + ancho:
            break
        mid = y0 + alto // 2
        for y in range(mid - h, mid + h + 1):
            L.px(x, y, c_alto if abs(y - mid) < max(1, h - 1) else c_bajo)


# ================================================================ NULL
def null(habla):
    abrigo = capa()
    m = poli([(6, 96), (12, 80), (28, 71), (68, 71), (84, 80), (90, 96)])
    sombrear_vol(abrigo, m, CAPA, foco=(-0.5, -0.8))
    for y in range(76, 96):                     # cremallera-circuito
        abrigo.px(54, y, CIAN[1] if y % 5 else CIAN[3])
    abrigo.linea(54, 84, 62, 84, CIAN[1]); abrigo.px(63, 84, CIAN[2])
    abrigo.linea(54, 90, 46, 90, CIAN[1]); abrigo.px(45, 90, CIAN[2])
    abrigo.contorno()

    hood = capa()
    pts = [(22, 76), (17, 54), (19, 36), (25, 22), (22, 6), (36, 12), (54, 11), (68, 18), (77, 34), (79, 54), (75, 76)]
    m = poli(pts)
    sombrear_vol(hood, m, CAPA, foco=(-0.45, -0.55))
    # pliegue de la capucha
    for (x, y) in puntos_linea(30, 22, 26, 60):
        hood.px(x, y, CAPA[1])
    for (x, y) in puntos_linea(31, 22, 28, 50):
        hood.px(x, y, CAPA[3])
    # abertura de la cara
    cara = elip(54, 49, 17, 20)
    hood.a[cara] = INTERIOR
    sombra = elip(54, 47, 17, 18) & ~elip(55, 52, 15, 17)
    hood.a[sombra & cara] = FONDO
    # ribete cian en el borde de la abertura
    ar, iz, ab, de = None, None, None, None
    d = dilatar(cara) & ~cara & m
    ys, xs = np.nonzero(d)
    for y, x in zip(ys, xs):
        if x < 58:
            hood.px(x, y, CIAN[1] if (x + y) % 7 else CIAN[2])
    # circuito en el costado
    hood.linea(24, 64, 34, 64, CIAN[0]); hood.linea(34, 64, 38, 60, CIAN[0]); hood.px(38, 59, CIAN[2])
    hood.px(24, 64, CIAN[2])
    # visor
    vm = poli([(40, 43), (68, 40), (70, 47), (41, 50)])
    ys, xs = np.nonzero(vm)
    for y, x in zip(ys, xs):
        hood.px(x, y, CIAN[2])
    borde_luz(hood, vm, CIAN[3], 'arriba')
    borde_luz(hood, vm, CIAN[1], 'abajo')
    if habla:
        hood.a[vm] = CIAN[1]
        alturas = [1, 2, 3, 2, 3, 1, 2, 3, 2, 1, 2, 1, 1, 2]
        _ondas(hood, 43, 41, 25, 7, CIAN[2], CIAN[3], alturas)
    else:
        for k in range(3):
            hood.px(46 + k, 42, TINTA)
        hood.px(60, 41, TINTA); hood.px(61, 41, TINTA)
        hood.linea(51, 48, 55, 44, CIAN[3])
    # luz del visor sobre el interior
    for x in range(44, 66, 2):
        hood.px(x, 52, CIAN[0])
    for x in range(47, 63, 3):
        hood.px(x, 54, CIAN[0])
    borde_luz(hood, m & ~cara, oscuro(JUGADOR, 0.45), 'der')
    hood.contorno()
    return montar([abrigo, hood])


# ================================================================ ECO
def eco(habla):
    fig = capa()
    # bata con solapas
    m = poli([(10, 96), (16, 80), (34, 72), (62, 72), (80, 80), (86, 96)])
    sombrear_vol(fig, m, ECO_R, foco=(-0.5, -0.8))
    fig.a[poli([(40, 72), (56, 72), (48, 92)])] = ECO_R[0]
    fig.a[poli([(34, 72), (40, 72), (48, 92), (42, 96), (34, 78)])] = ECO_R[3]
    fig.a[poli([(56, 72), (62, 72), (62, 78), (54, 96), (48, 92)])] = ECO_R[2]
    fig.mapa(["tt", "tT"], {'t': ECO_R[1], 'T': TINTA}, 66, 82)     # credencial
    # cuello
    fig.a[poli([(44, 60), (56, 60), (56, 74), (44, 74)])] = ECO_R[1]
    # moño y pelo (detrás)
    pelo = elip(30, 22, 9, 9) | poli([(28, 52), (26, 32), (32, 18), (46, 11), (60, 13), (69, 22), (70, 30),
                                       (58, 24), (46, 28), (40, 40), (38, 56)])
    sombrear_vol(fig, pelo, [oscuro(MENTA, 0.7), ECO_R[0], ECO_R[1], ECO_R[2]], foco=(-0.4, -0.6))
    # cara 3/4
    cara = poli([(40, 30), (48, 24), (62, 24), (68, 32), (69, 44), (66, 54), (58, 62), (50, 62), (42, 56), (39, 44)])
    sombrear_vol(fig, cara, ECO_R, foco=(-0.2, -0.5), umbrales=(0.7, 0.35, 0.1), borde=False)
    fig.a[cara & ~elip(56, 40, 13, 22)] = ECO_R[1]
    # flequillo
    fleq = poli([(40, 30), (46, 22), (60, 18), (70, 26), (64, 26), (56, 29), (50, 26), (44, 34)])
    sombrear_vol(fig, fleq, [ECO_R[0], ECO_R[1], ECO_R[2], ECO_R[3]], foco=(-0.5, -0.5), borde=False)
    # gafas y ojos
    for (x0, x1) in ((46, 55), (59, 67)):
        fig.rect(x0, 37, x1, 37, oscuro(MENTA, 0.75))
        fig.rect(x0, 43, x1, 43, oscuro(MENTA, 0.75))
        fig.rect(x0, 37, x0, 43, oscuro(MENTA, 0.75)); fig.rect(x1, 37, x1, 43, oscuro(MENTA, 0.75))
        fig.rect(x0 + 1, 38, x1 - 1, 42, claro(MENTA, 0.3))
        fig.px(x0 + 1, 38, TINTA); fig.px(x0 + 2, 38, TINTA)
        ex = (x0 + x1) // 2 + 1
        fig.rect(ex - 1, 40, ex, 41, oscuro(MENTA, 0.8))
        fig.px(ex, 40, TINTA)
    fig.linea(56, 39, 58, 39, oscuro(MENTA, 0.75))
    fig.linea(45, 38, 41, 37, oscuro(MENTA, 0.75))
    fig.linea(57, 31, 51, 33, ECO_R[0]); fig.linea(60, 32, 66, 31, ECO_R[0])   # cejas
    # nariz y boca
    fig.linea(64, 45, 65, 49, ECO_R[1]); fig.px(63, 50, ECO_R[1])
    if habla:
        fig.mapa([".kkk.", "kkkkk", ".kpk."], {'k': oscuro(MENTA, 0.8), 'p': ECO_R[1]}, 56, 53)
    else:
        fig.linea(57, 55, 61, 55, ECO_R[0]); fig.px(62, 54, ECO_R[0])
    fig.contorno(oscuro(MENTA, 0.75))
    # holograma: líneas de barrido y franjas desplazadas
    holo = capa()
    holo.a[:] = fig.a
    for y in range(S):
        if y % 3 == 0:
            for x in range(S):
                if holo.a[y, x, 3]:
                    holo.a[y, x] = mezclar(tuple(int(v) for v in holo.a[y, x]), PARED_1, 0.55)
    holo = cortes_glitch(holo, [(19, 20, 2), (66, 67, -2), (84, 85, 3)])
    # proyección: un par de píxeles sueltos
    for (x, y) in ((22, 60), (76, 50), (80, 66), (18, 40)):
        holo.px(x, y, ECO_R[2]); holo.px(x + 1, y, ECO_R[1])
    return montar([holo])


# ================================================================ PARCHE
def parche(habla):
    c = capa()
    cuerpo = elip(48, 70, 36, 36)
    sombrear_vol(c, cuerpo, G, foco=(-0.45, -0.5))
    # remiendo cosido en el costado
    c.a[poli([(16, 70), (28, 66), (31, 80), (19, 84)])] = AMB_R[1]
    c.a[poli([(18, 70), (27, 67), (29, 78), (20, 81)])] = AMB_R[2]
    for k in range(5):
        c.px(17 + k * 3, 68 - k + 0, GO[0])
    for (x, y) in puntos_linea(16, 70, 19, 84):
        if y % 2 == 0:
            c.px(x - 1, y, GO[0])
    # tirita en aspa en la mejilla
    for (x, y) in puntos_linea(66, 60, 76, 70):
        c.rect(x, y, x + 2, y + 1, AMB_R[3] if (x + y) % 4 else AMB_R[2])
    for (x, y) in puntos_linea(76, 60, 66, 70):
        c.rect(x, y, x + 2, y + 1, AMB_R[2])
    c.px(71, 65, AMB_R[0]); c.px(70, 64, AMB_R[0])
    c.contorno()
    # gorra con visera
    g = capa()
    copa = elip(46, 36, 28, 18) & (np.mgrid[0:S, 0:S][0] <= 40)
    sombrear_vol(g, copa, AMB_R, foco=(-0.5, -0.6))
    for x in range(20, 74):
        if g.lleno(x, 40):
            g.px(x, 40, AMB_R[0])
    vis = poli([(40, 39), (86, 36), (89, 40), (84, 44), (44, 45)])
    sombrear(g, vis, AMB_R, luz=1, sombra=2)
    g.mapa([".pp.", "pPPp", "pPPp", ".pp."], {'p': GO[0], 'P': AMB_R[3]}, 40, 26)   # botón/logo
    g.rect(42, 24, 42, 25, AMB_R[1])
    g.contorno()
    # sombra de la visera y cara
    cara = capa()
    cara.a[poli([(26, 41), (82, 42), (80, 47), (28, 46)]) & cuerpo] = G[0]
    for ex in (56, 72):
        cara.a[elip(ex, 52, 5, 4)] = GO[0]
        cara.a[elip(ex, 52, 3.5, 2.6)] = AMB_R[2]
        cara.px(ex - 2, 51, TINTA); cara.px(ex - 1, 51, AMB_R[3])
    # sonrisa con diente de oro
    if habla:
        boca = poli([(52, 62), (76, 60), (72, 70), (58, 71)])
        cara.a[boca] = GO[0]
        cara.a[poli([(56, 66), (70, 65), (68, 70), (59, 70)])] = ROJO[0]
        cara.rect(62, 61, 65, 63, DATOS); cara.px(62, 61, claro(DATOS, 0.6))
    else:
        for (x, y) in puntos_linea(52, 63, 58, 66):
            cara.px(x, y, GO[0])
        for (x, y) in puntos_linea(58, 66, 74, 63):
            cara.px(x, y, GO[0]); cara.px(x, y + 1, GO[0])
        cara.rect(64, 66, 66, 67, DATOS)
        cara.px(75, 62, GO[0])
    return montar([c, cara, g])


# ================================================================ LUCI
def luci(habla):
    cap = capa()
    m = elip(36, 82, 36, 26)
    sombrear_vol(cap, m, ROSA_R, foco=(-0.4, -0.6))
    for y in range(58, 96):
        cap.px(36 + (y - 58) // 8, y, ROSA_R[0])
    for (x, y, r) in ((18, 80, 3), (50, 74, 2.5), (26, 92, 2.5)):
        cap.a[elip(x, y, r, r) & m] = ROSA_R[1]
    cap.mapa(["www.", "ww..", "w..."], {'w': claro(ROSA, 0.75)}, 10, 66)
    cap.contorno()
    # antenas
    an = capa()
    for (pts, tip) in (([(44, 34), (40, 22), (32, 14)], (30, 12)), ([(60, 34), (66, 20), (74, 14)], (76, 12))):
        for a, b in zip(pts, pts[1:]):
            an.linea(a[0], a[1], b[0], b[1], G[2], 2)
        an.a[elip(tip[0], tip[1], 3, 3)] = ROSA_R[2]
        an.px(tip[0] - 1, tip[1] - 1, ROSA_R[3])
    an.contorno()
    # cabeza
    h = capa()
    cm = elip(53, 54, 23, 21)
    sombrear_vol(h, cm, G, foco=(-0.45, -0.55))
    for (ex, ey) in ((44, 51), (64, 51)):
        h.a[elip(ex, ey, 8, 9)] = FONDO
        h.a[elip(ex + 1, ey + 1, 6, 7)] = GO[0]
        h.a[elip(ex - 3, ey - 4, 2.5, 2.5)] = TINTA
        h.px(ex + 3, ey + 4, ROSA_R[2]); h.px(ex + 2, ey + 5, ROSA_R[1])
    # mandíbulas
    if habla:
        h.a[poli([(46, 66), (60, 66), (57, 73), (49, 73)])] = FONDO
        h.mapa(["mm......mm", ".mm....mm."], {'m': ROSA_R[1]}, 44, 64)
        h.rect(50, 70, 56, 71, ROSA_R[1])
    else:
        h.mapa(["mmm..mmm", ".mmmmmm."], {'m': ROSA_R[1]}, 45, 66)
    h.contorno()
    # exclamación
    ex = capa()
    ex.a[poli([(78, 6), (88, 6), (86, 34), (80, 34)])] = ROSA_R[2]
    ex.a[poli([(79, 7), (82, 7), (81, 32), (80, 32)])] = claro(ROSA, 0.6)
    ex.a[elip(83, 42, 4, 4)] = ROSA_R[2]
    ex.px(81, 40, claro(ROSA, 0.6))
    if habla:
        for (x, y) in ((74, 10), (92, 12), (73, 30), (93, 32)):
            ex.px(x, y, ROSA_R[3])
    ex.contorno()
    return montar([cap, an, h, ex])


# ================================================================ BIT
def bit(habla):
    c = capa()
    m = poli([(28, 34), (68, 34), (74, 40), (74, 78), (68, 84), (28, 84), (22, 78), (22, 40)])
    sombrear_vol(c, m, LIMA_R, foco=(-0.5, -0.55))
    for (ex) in (38, 58):
        c.a[poli([(ex - 6, 48), (ex + 5, 48), (ex + 5, 62), (ex - 6, 62)])] = FONDO
        c.a[poli([(ex - 4, 50), (ex + 3, 50), (ex + 3, 60), (ex - 4, 60)])] = GO[0]
        c.rect(ex - 3, 51, ex - 1, 53, TINTA)
        c.px(ex + 2, 59, LIMA_R[2])
    c.rect(28, 64, 31, 65, claro(LIMA, 0.6)); c.rect(64, 64, 67, 65, claro(LIMA, 0.6))   # mejillas
    if habla:
        c.a[elip(48, 72, 5, 4)] = FONDO
        c.a[elip(48, 73, 3, 2)] = ROJO[1]
    else:
        c.linea(45, 70, 47, 72, FONDO); c.linea(48, 72, 51, 70, FONDO)
    c.contorno()
    a = capa()
    a.rect(47, 20, 49, 34, LIMA_R[1]); a.rect(47, 20, 47, 34, LIMA_R[2])
    a.a[elip(48, 16, 5, 5)] = LIMA_R[2]
    a.a[elip(47, 15, 2.5, 2.5)] = TINTA if habla else LIMA_R[3]
    a.contorno()
    bits = capa()
    for (x, y, k) in ((10, 30, 3), (84, 46, 2), (12, 70, 2), (86, 80, 3), (80, 20, 2)):
        bits.rect(x, y, x + k - 1, y + k - 1, LIMA_R[2])
        bits.px(x, y, LIMA_R[3])
    bits.contorno()
    return montar([bits, a, c])


# ================================================================ ARCONTE
def arconte(habla):
    halo = capa()
    for k in range(120):
        a = 2 * math.pi * k / 120
        for r in (36, 37):
            halo.px(int(round(48 + math.cos(a) * r)), int(round(40 + math.sin(a) * r)), AMBAR[1])
        if k % 10 == 0:
            halo.px(int(round(48 + math.cos(a) * 36)), int(round(40 + math.sin(a) * 36)), AMBAR[3])
    hom = capa()
    for pts in ([(4, 96), (8, 78), (24, 68), (40, 72), (40, 96)], [(56, 96), (56, 72), (72, 68), (88, 78), (92, 96)]):
        mm = poli(pts)
        sombrear_vol(hom, mm, MARFIL, foco=(-0.5, -0.7))
        borde_luz(hom, mm, AMBAR[2], 'arriba')
    cuello = poli([(38, 66), (58, 66), (62, 96), (34, 96)])
    sombrear(hom, cuello, MARFIL, luz=2, sombra=3)
    for y in range(70, 96):
        hom.px(48, y, AMBAR[2] if y % 4 else AMBAR[3])
    hom.contorno()
    h = capa()
    mm = poli([(48, 14), (66, 34), (63, 62), (48, 76), (33, 62), (30, 34)])
    sombrear_vol(h, mm, MARFIL, foco=(-0.4, -0.5))
    for (a, b) in (((38, 52), (44, 66)), ((58, 52), (52, 66)), ((48, 18), (48, 30))):
        h.linea(a[0], a[1], b[0], b[1], MARFIL[1])
    # línea-ojo
    ojo = AMBAR
    for x in range(34, 63):
        h.px(x, 41, ojo[2]); h.px(x, 42, ojo[1])
    h.rect(50, 40, 54, 41, ojo[3]); h.px(52, 40, TINTA)
    if habla:
        for i, x in enumerate(range(40, 58, 2)):
            hh = [1, 2, 3, 2, 1, 2, 3, 1, 1][i]
            h.rect(x, 58 - hh, x, 58 + hh, AMBAR[3] if hh > 1 else AMBAR[2])
    else:
        h.rect(42, 58, 54, 58, MARFIL[0])
    h.contorno()
    co = capa()
    for i, (dx, alto) in enumerate(((-16, 6), (-8, 10), (0, 14), (8, 10), (16, 6))):
        x0 = 48 + dx - 2
        y1 = 12 - abs(dx) // 4
        mm = poli([(x0, y1 - alto), (x0 + 4, y1 - alto), (x0 + 4, y1), (x0, y1)])
        sombrear(co, mm, [AMBAR[1], AMBAR[2], AMBAR[3], claro(AMBAR[3], 0.5)], luz=1, sombra=1)
        co.px(x0 + 2, y1 - alto - 3, TINTA if i == 2 else AMBAR[3])
    co.contorno()
    return montar([halo, hom, h, co])


# ================================================================ CERBERO
def _compuerta(c, x, y, w, h, habla, oscura=False):
    r = G if not oscura else GO
    for pts in ([(x + 2, y + 8), (x + 5, y - 8), (x + 13, y + 2)], [(x + w - 2, y + 8), (x + w - 5, y - 8), (x + w - 13, y + 2)]):
        mm = poli(pts)
        sombrear_vol(c, mm, r, foco=(-0.5, -0.5))
    marco = poli([(x, y + 8), (x + 8, y), (x + w - 8, y), (x + w, y + 8), (x + w, y + h), (x, y + h)])
    sombrear_vol(c, marco, r, foco=(-0.5, -0.5))
    ix0, ix1, iy0, iy1 = x + 5, x + w - 5, y + 8, y + h - 4
    c.rect(ix0, iy0, ix1, iy1, GO[0])
    vy = iy0 + 4
    col = ROJO if not oscura else [ROJO[0], ROJO[0], ROJO[1], ROJO[2]]
    c.rect(ix0 + 2, vy, ix1 - 2, vy + 2, col[2])
    c.rect(ix0 + 2, vy + 2, ix1 - 2, vy + 2, col[1])
    c.rect(ix1 - 8, vy, ix1 - 4, vy, col[3])
    by0 = vy + 6
    if habla and not oscura:
        c.rect(ix0 + 1, by0 + 2, ix1 - 1, iy1, ROJO[0])
        mx, my = (ix0 + ix1) / 2 + 0.5, (by0 + iy1) / 2 + 1.5
        rx, ry = (ix1 - ix0) / 2 - 2, (iy1 - by0) / 2 - 2
        c.a[elip(mx, my, rx, ry)] = ROJO[1]
        c.a[elip(mx, my + 1, rx * 0.7, ry * 0.65)] = ROJO[2]
        c.a[elip(mx, my + 2, rx * 0.35, ry * 0.32)] = NARANJA[3]
        c.px(int(mx) - 1, int(my) + 1, TINTA)
        for xx in range(ix0, ix1 + 1, 4):        # rastrillo alzado: dientes arriba
            c.rect(xx, by0, xx + 1, by0 + 3, r[3])
            c.px(xx, by0 + 4, r[2])
        for xx in range(ix0 + 2, ix1 - 1, 5):    # dientes de abajo
            c.rect(xx, iy1 - 2, xx + 2, iy1, r[2])
            c.px(xx + 1, iy1 - 3, r[3])
    else:
        for xx in range(ix0, ix1 + 1, 4):
            c.rect(xx, by0, xx + 1, iy1, r[2])
            c.rect(xx, by0, xx, iy1, r[3])
            c.rect(xx, iy1 - 1, xx + 1, iy1, col[2])
        c.rect(ix0, by0, ix1, by0 + 1, r[1])
    c.px(x + w // 2, y + 3, AZUL[3]); c.rect(x + w // 2 - 2, y + 3, x + w // 2 - 1, y + 3, AZUL[2])
    c.px(x + 4, y + 10, r[3]); c.px(x + w - 4, y + 10, r[1])


def cerbero(habla):
    lados = capa()
    _compuerta(lados, -14, 40, 30, 34, False, oscura=True)
    _compuerta(lados, 80, 40, 30, 34, False, oscura=True)
    lados.contorno()
    cu = capa()
    mm = poli([(30, 74), (66, 74), (74, 96), (22, 96)])
    sombrear_vol(cu, mm, G, foco=(-0.5, -0.8))
    for y in range(78, 96, 4):
        for x in range(24, 74):
            if cu.lleno(x, y):
                cu.px(x, y, G[0])
    cu.a[elip(48, 88, 6, 5) & mm] = AZUL[2]
    cu.px(46, 86, AZUL[3])
    cu.contorno()
    c = capa()
    _compuerta(c, 22, 18, 52, 58, habla)
    c.contorno()
    return montar([lados, cu, c])


# ================================================================ ARCHIVISTA
def archivista(habla):
    hom = capa()
    mm = poli([(8, 96), (14, 80), (32, 72), (64, 72), (82, 80), (88, 96)])
    sombrear_vol(hom, mm, G, foco=(-0.5, -0.8))
    for k, y in enumerate((80, 88)):
        hom.rect(30, y, 66, y + 5, G[1]); hom.rect(31, y + 1, 65, y + 4, G[2]); hom.rect(31, y + 1, 65, y + 1, G[3])
        hom.rect(45, y + 3, 51, y + 3, MAGENTA[2] if k == 0 else MAGENTA[1])
    hom.rect(43, 64, 53, 74, GO[2]); hom.rect(43, 64, 44, 74, GO[3])
    hom.contorno()
    h = capa()
    # pestañas del índice
    for (x0, alto, col) in ((24, 10, MAGENTA), (40, 14, VIOLETA), (56, 10, MAGENTA)):
        tm = poli([(x0, 18 - alto), (x0 + 13, 18 - alto), (x0 + 13, 20), (x0, 20)])
        sombrear(h, tm, col, luz=1, sombra=2)
        h.rect(x0 + 3, 21 - alto, x0 + 9, 21 - alto, col[3])
    cab = poli([(20, 26), (30, 16), (66, 16), (76, 26), (76, 52), (66, 66), (30, 66), (20, 52)])
    sombrear_vol(h, cab, G, foco=(-0.45, -0.5))
    # ojo-índice
    h.a[elip(48, 39, 19, 13)] = GO[0]
    h.a[elip(48, 39, 17, 11)] = BLANCO
    h.a[elip(48, 41, 17, 9) & ~elip(48, 38, 17, 10)] = G[3]
    mira = 2
    h.a[elip(48 + mira, 39, 8, 8)] = MAGENTA[1]
    h.a[elip(48 + mira, 39, 6, 6)] = MAGENTA[2]
    h.a[elip(48 + mira, 39, 3, 3)] = FONDO
    h.a[elip(45 + mira, 36, 2, 2)] = TINTA
    for k in range(8):                         # marcas de índice en el iris
        a = 2 * math.pi * k / 8
        h.px(int(round(48 + mira + math.cos(a) * 7)), int(round(39 + math.sin(a) * 7)), MAGENTA[3])
    # rejilla-altavoz (boca)
    for i, y in enumerate(range(55, 62, 2)):
        ancho = [8, 10, 10, 8][i]
        col = MAGENTA[3] if habla and i in (1, 2) else MAGENTA[2] if habla else GO[1]
        h.rect(48 - ancho, y, 48 + ancho, y, col)
    h.contorno()
    return montar([hom, h])


RETRATOS = {'null': null, 'eco': eco, 'parche': parche, 'luci': luci, 'bit': bit,
            'arconte': arconte, 'cerbero': cerbero, 'archivista': archivista}
