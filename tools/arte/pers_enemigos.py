"""Enemigos de NULL//RUNNER (GDD §10). Geométricos y 'de software': cuerpo gris azulado + acento rojo/naranja.
Miran a la derecha. Animaciones: mover(4), aviso(2), atacar(2), danado(1), muerte(5)."""
import math

from pers_base import *  # noqa: F401,F403

ROJO = [oscuro(PELIGRO, 0.55), oscuro(PELIGRO, 0.25), PELIGRO, claro(PELIGRO, 0.45)]
NARANJA = [oscuro(AVISO, 0.55), oscuro(AVISO, 0.25), AVISO, claro(AVISO, 0.5)]
G = GRIS
GO = GRIS_OSC


def _bola(L, cx, cy, rx, ry, r=G, **kw):
    m = m_elipse(L.w, L.h, cx, cy, rx, ry)
    sombrear(L, m, r, **kw)
    return m


def _poli(L, pts, r=G, **kw):
    m = m_poli(L.w, L.h, pts)
    sombrear(L, m, r, **kw)
    return m


def _rect(L, x0, y0, x1, y1, r=G, **kw):
    m = m_rect(L.w, L.h, x0, y0, x1, y1)
    sombrear(L, m, r, **kw)
    return m


def _lente(L, x, y, estado='normal', grande=False):
    """Ojo-lente rojo: aro oscuro, pupila roja, brillo."""
    c = ROJO if estado != 'aviso' else NARANJA
    if grande:
        L.mapa([".kkk.", "kpPpk", "kPwPk", "kpppk", ".kkk."],
               {'k': GO[0], 'p': c[1], 'P': c[2], 'w': c[3]}, x - 2, y - 2)
        if estado == 'aviso':
            L.px(x, y, TINTA)
    else:
        L.mapa(["kk.", "Pwk", "ppk"][:3], {'k': GO[0], 'p': c[1], 'P': c[2], 'w': c[3]}, x - 1, y - 1)
        L.mapa(["Pw", "pP"], {'p': c[1], 'P': c[2], 'w': c[3] if estado != 'aviso' else TINTA}, x - 1, y - 1)


def _chispa(L, x, y, c=NARANJA, grande=False):
    L.px(x, y, TINTA)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        L.px(x + dx, y + dy, c[3])
    if grande:
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
            L.px(x + dx, y + dy, c[2])
        for dx, dy in ((1, 1), (-1, -1), (1, -1), (-1, 1)):
            L.px(x + dx, y + dy, c[1])


def _final(L):
    L.contorno()
    return L


# ================================================================ ESCÁNER: dron-lente que muerde
def escaner(estado, f, W=24):
    L = Lienzo(W, W)
    bob = [0, -1, -1, 0][f % 4] if estado == 'mover' else 0
    dx = 0
    abre = 0
    if estado == 'aviso':
        dx, abre = -1, 1
    if estado == 'atacar':
        dx, abre = (3, 2) if f == 0 else (4, 0)
    cx, cy = 11 + dx, 12 + bob
    capa = Lienzo(W, W)
    # aletas traseras (antenas)
    capa.mapa(["a..", ".a.", "..a"], {'a': G[2]}, cx - 6, cy - 7)
    capa.px(cx - 6, cy - 7, ROJO[2] if (f % 2 == 0 or estado != 'mover') else ROJO[1])
    capa.mapa(["b..", ".b."], {'b': G[1]}, cx - 7, cy - 3)
    # mandíbulas (delante-abajo)
    capa.mapa(["mmm.", ".mmw"], {'m': G[1], 'w': ROJO[2]}, cx + 2, cy + 3 + abre)
    capa.mapa(["mmm.", ".mmw"], {'m': G[2], 'w': ROJO[3]}, cx + 2, cy + 1 - abre if abre else cy + 2)
    capa.contorno()
    L.pegar(capa)
    # cuerpo esférico
    c = Lienzo(W, W)
    _bola(c, cx, cy, 5.5, 5.0, G, luz=1, sombra=2)
    # banda/costura y remaches
    for x in range(cx - 5, cx + 3):
        if c.lleno(x, cy + 1):
            c.px(x, cy + 1, G[0])
    c.px(cx - 3, cy - 2, G[3]); c.px(cx - 4, cy, G[1])
    _lente(c, cx + 2, cy - 1, 'aviso' if estado in ('aviso', 'atacar') else 'normal', grande=True)
    c.contorno()
    L.pegar(c)
    if estado == 'atacar' and f == 1:
        _chispa(L, cx + 7, cy + 2, ROJO)
    if estado == 'mover':     # haz de escaneo tenue
        y = cy - 2 + f
        for k in range(3):
            L.px(cx + 6 + k, y + (k if f % 2 else -k // 2), alfa(PELIGRO, 150 - k * 40))
    return _final(L)


# ================================================================ CENTINELA: torreta trípode
def centinela(estado, f, W=24):
    L = Lienzo(W, W)
    paso = f % 4 if estado == 'mover' else 0
    bob = [0, -1, 0, -1][paso]
    retro = -1 if (estado == 'atacar' and f == 0) else 0
    cx, cy = 10 + retro, 9 + bob
    patas = Lienzo(W, W)
    # trípode: atrás, centro, delante
    pa = [(-1, 0), (0, -1), (1, 0), (0, 0)][paso]
    for (x0, x1, ex) in ((cx - 2, cx - 5, pa[0]), (cx + 3, cx + 6, -pa[0])):
        patas.linea(x0, cy + 6, x1 + ex, 21 + (pa[1] if ex else 0), G[1])
        patas.px(x1 + ex, 21 + (pa[1] if ex else 0), G[3])
        patas.px(x1 + ex - 1, 21 + (pa[1] if ex else 0), G[2])
    patas.linea(cx + 1, cy + 6, cx + 1, 20, GO[2])
    patas.px(cx + 1, 21, GO[3])
    patas.contorno()
    L.pegar(patas)
    # cañón
    can = Lienzo(W, W)
    largo = 6 if not (estado == 'atacar' and f == 0) else 5
    _rect(can, cx + 5, cy + 2, cx + 5 + largo, cy + 3, GO, luz=1, sombra=1)
    _rect(can, cx + 5 + largo - 1, cy + 1, cx + 5 + largo, cy + 4, G, luz=1, sombra=1)
    can.contorno()
    L.pegar(can)
    # cabeza: caja con visera
    cab = Lienzo(W, W)
    _poli(cab, [(cx - 3, cy + 1), (cx - 1, cy - 1), (cx + 5, cy - 1), (cx + 6, cy + 1), (cx + 6, cy + 5),
                (cx - 3, cy + 5)], G, luz=1, sombra=1)
    for x in range(cx - 3, cx + 7):
        cab.px(x, cy + 4, G[1])
    cab.px(cx - 1, cy + 2, G[0]); cab.px(cx, cy + 2, G[0])     # rejilla
    cab.px(cx - 1, cy + 3, G[1]); cab.px(cx, cy + 3, G[1])
    est = 'aviso' if estado in ('aviso',) else 'normal'
    _lente(cab, cx + 4, cy + 2, est)
    # antena
    cab.linea(cx - 1, cy - 2, cx - 2, cy - 4, G[2])
    cab.px(cx - 2, cy - 5, ROJO[2] if (f % 2 == 0) else ROJO[3])
    cab.contorno()
    L.pegar(cab)
    if estado == 'aviso':         # línea roja de apuntado
        for k in range(8):
            if (k + f) % 2 == 0 or k < 3:
                L.px(cx + 13 + k, cy + 2, alfa(PELIGRO, 230 - k * 18))
    if estado == 'atacar':
        mx, my = cx + 13, cy + 2
        if f == 0:
            L.mapa(["..o..", ".oYo.", "oYwYo", ".oYo.", "..o.."], {'o': NARANJA[2], 'Y': NARANJA[3], 'w': TINTA},
                   mx - 1, my - 2)
        else:
            L.px(mx, my - 2, alfa(G[3], 160)); L.px(mx + 1, my - 3, alfa(G[2], 110))
    return _final(L)


# ================================================================ CUARENTENA: bloque embestidor
def cuarentena(estado, f, W=24):
    L = Lienzo(W, W)
    agacha = 0
    dx = 0
    bob = [0, 0, -1, 0][f % 4] if estado == 'mover' else 0
    if estado == 'aviso':
        agacha, dx = 1, -1 - f
    if estado == 'atacar':
        dx = 2 + f
    x0, y0 = 4 + dx, 9 + agacha + bob
    x1, y1 = x0 + 12, y0 + 9 - agacha
    # orugas
    oru = Lienzo(W, W)
    _rect(oru, x0, y1 - 1, x1 - 1, y1 + 2, GO, luz=1, sombra=1)
    fase = f % 2 if estado != 'aviso' else 0
    for x in range(x0 + 1 + fase, x1 - 1, 2):
        oru.px(x, y1 + 1, GO[0])
    oru.px(x0 + 1, y1, G[2]); oru.px(x1 - 2, y1, G[2])
    oru.contorno()
    L.pegar(oru)
    # cuerpo
    c = Lienzo(W, W)
    _poli(c, [(x0, y0 + 1), (x0 + 1, y0), (x1 - 3, y0), (x1 - 3, y1 - 1), (x0, y1 - 1)], G, luz=1, sombra=1)
    # placa frontal con franjas de peligro
    m = m_poli(W, W, [(x1 - 3, y0 - 1), (x1, y0 + 1), (x1, y1 - 1), (x1 - 3, y1)])
    ys, xs = np.nonzero(m)
    brillo = estado in ('aviso', 'atacar')
    for y, x in zip(ys, xs):
        franja = ((x + y) // 2) % 2 == 0
        c.px(x, y, (NARANJA[3] if brillo else NARANJA[2]) if franja else GO[0])
    # cuernos-ariete
    for (hy, cc) in ((y0 + 1, G[3]), (y1 - 2, G[2])):
        c.px(x1 + 1, hy, cc); c.px(x1 + 2, hy, cc); c.px(x1 + 3, hy, ROJO[3] if brillo else ROJO[2])
    # ranura-visor y símbolo de cuarentena (aspa)
    for x in range(x0 + 5, x1 - 4):
        c.px(x, y0 + 2, ROJO[2] if not brillo else ROJO[3])
    c.px(x1 - 4, y0 + 2, ROJO[3])
    c.mapa(["s.s", ".s.", "s.s"], {'s': G[0]}, x0 + 2, y0 + 4)
    c.px(x0 + 2, y0 + 1, G[3]); c.px(x0 + 3, y0 + 1, G[3])
    c.contorno()
    L.pegar(c)
    if estado == 'atacar':        # líneas de velocidad
        for k, y in enumerate((y0 + 1, y0 + 4, y1 - 1)):
            for i in range(3 + f * 2):
                L.px(x0 - 2 - i - k % 2, y, alfa(NARANJA[3], 200 - i * 35))
    if estado == 'aviso':
        L.px(x0 - 2, y1 + 1, alfa(G[3], 180)); L.px(x0 - 3 - f, y1, alfa(G[2], 140))
    return _final(L)


# ================================================================ GUSANO / GUSANITO: segmentos
def _gusano(estado, f, W, n, rs, cabeza_r):
    L = Lienzo(W, W)
    fase = f * math.pi / 2
    alza = 0
    dx = 0
    abre = 0
    if estado == 'aviso':
        alza, abre = 2 + f, 1
    if estado == 'atacar':
        dx, abre = (2, 2) if f == 0 else (3, 0)
    total = sum(rs) + cabeza_r * 2
    x = (W - total) // 2 + dx
    base = W // 2 + 2
    segs = []
    for i in range(n):
        r = rs[i]
        y = base + int(round(math.sin(fase + i * 1.3) * 1.2)) if estado == 'mover' else base
        segs.append((x + r / 2, y, r))
        x += r - 1
    hx = x + cabeza_r - 1
    hy = base - alza + (int(round(math.sin(fase + n * 1.3) * 1.2)) if estado == 'mover' else 0)
    for i, (sx, sy, r) in enumerate(segs):
        s = Lienzo(W, W)
        _bola(s, sx + 0.5, sy, r / 2 + 0.5, r / 2 + 0.3, G if i % 2 else [G[0], G[1], G[2], G[3]], luz=1, sombra=1)
        # anillo de datos
        s.px(int(sx), int(sy - r / 2 + 1), NARANJA[2] if i % 2 == 0 else G[3])
        s.contorno()
        L.pegar(s)
    h = Lienzo(W, W)
    # mandíbulas
    rr = cabeza_r
    h.mapa(["mm.", ".mw"], {'m': G[2], 'w': ROJO[3]}, int(hx + rr - 2), int(hy - 2 - abre))
    h.mapa([".mw", "mm."], {'m': G[1], 'w': ROJO[2]}, int(hx + rr - 2), int(hy + 1 + abre))
    _bola(h, hx + 0.5, hy, rr + 0.4, rr, G, luz=1, sombra=1)
    _lente(h, int(hx + rr / 2 + 0.5), int(hy - 1), 'aviso' if estado != 'mover' else 'normal')
    h.px(int(hx - rr + 2), int(hy - rr + 1), G[3])
    h.contorno()
    L.pegar(h)
    if estado == 'atacar' and f == 1:
        _chispa(L, int(hx + rr + 3), int(hy), ROJO)
    return _final(L)


def gusano(estado, f, W=24):
    return _gusano(estado, f, W, 4, [4, 5, 5, 6], 4)


def gusanito(estado, f, W=16):
    return _gusano(estado, f, W, 2, [3, 4], 3)


# ================================================================ CORTAFUEGOS: escudo frontal
def cortafuegos(estado, f, W=24):
    L = Lienzo(W, W)
    paso = f % 4 if estado == 'mover' else 0
    bob = [0, -1, 0, -1][paso]
    esc_dx = 0
    if estado == 'aviso':
        esc_dx = -1
    if estado == 'atacar':
        esc_dx = 3 if f == 0 else 2
    cx = 8
    # piernas
    pi = Lienzo(W, W)
    pa = [(1, -1), (0, 0), (-1, 0), (0, 0)][paso]
    _rect(pi, cx - 2 + pa[0], 18, cx - 1 + pa[0], 21 + 0, GO, luz=1)
    _rect(pi, cx + 2 - pa[0], 18, cx + 3 - pa[0], 21, G, luz=1)
    pi.contorno()
    L.pegar(pi)
    # cuerpo
    c = Lienzo(W, W)
    _poli(c, [(cx - 4, 10 + bob), (cx + 4, 10 + bob), (cx + 5, 18 + bob), (cx - 4, 18 + bob)], G, luz=1, sombra=1)
    _bola(c, cx + 1, 9 + bob, 3.5, 3, G, luz=1, sombra=1)          # cúpula
    _lente(c, cx + 3, 9 + bob, 'aviso' if estado != 'mover' else 'normal')
    c.px(cx - 3, 13 + bob, G[0]); c.px(cx - 3, 15 + bob, G[0])       # remaches
    c.px(cx - 1, 12 + bob, G[3])
    c.contorno()
    L.pegar(c)
    # escudo (muro de fuego en ladrillos)
    e = Lienzo(W, W)
    ex = cx + 6 + esc_dx
    ey = 5 + bob
    m = m_poli(W, W, [(ex, ey + 1), (ex + 1, ey), (ex + 4, ey), (ex + 5, ey + 1), (ex + 5, ey + 15),
                      (ex + 4, ey + 16), (ex + 1, ey + 16), (ex, ey + 15)])
    sombrear(e, m, G, luz=1, sombra=1)
    caliente = estado in ('aviso', 'atacar')
    ys, xs = np.nonzero(m)
    for y, x in zip(ys, xs):
        fila = (y - ey) // 3
        junta = (y - ey) % 3 == 0 or (x - ex + (2 if fila % 2 else 0)) % 4 == 0
        borde = x in (ex, ex + 5) or y in (ey, ey + 16)
        if borde:
            continue
        if junta:
            e.px(x, y, NARANJA[3] if caliente else NARANJA[1])
        else:
            e.px(x, y, ROJO[2] if (x + fila) % 3 else ROJO[3]) if caliente else e.px(x, y, ROJO[1] if (x + fila) % 3 else ROJO[2])
    e.px(ex + 1, ey + 1, G[3]); e.px(ex + 4, ey + 1, G[3])
    e.contorno()
    L.pegar(e)
    # brazo que sujeta el escudo
    L.linea(cx + 3, 13 + bob, ex, 13 + bob, G[2])
    if estado == 'atacar' and f == 0:
        _chispa(L, ex + 7, 12 + bob, NARANJA, grande=True)
    return _final(L)


# ================================================================ ENCRIPTADOR: octógono-candado con bits orbitando
def encriptador(estado, f, W=24):
    L = Lienzo(W, W)
    bob = [0, -1, -1, 0][f % 4] if estado == 'mover' else 0
    cx, cy = 12, 11 + bob
    # bits orbitando (detrás los de arriba)
    n = 3
    ang0 = f * 30 if estado == 'mover' else 0
    bits = []
    for i in range(n):
        a = math.radians(ang0 + i * 120)
        if estado == 'aviso':
            r = 6 - f
            a = math.radians(-60 + i * 60)
        elif estado == 'atacar':
            r = 9 + f * 2
            a = math.radians(-40 + i * 40)
        else:
            r = 9
        bits.append((cx + math.cos(a) * r, cy + math.sin(a) * r * 0.55))
    detras = [b for b in bits if b[1] < cy]
    delante = [b for b in bits if b[1] >= cy]

    def bit(x, y):
        b = Lienzo(W, W)
        x, y = int(round(x)), int(round(y))
        b.px(x, y, NARANJA[3]); b.px(x + 1, y, NARANJA[2]); b.px(x, y + 1, NARANJA[2]); b.px(x + 1, y + 1, NARANJA[1])
        b.contorno()
        L.pegar(b)

    for b in detras:
        bit(*b)
    c = Lienzo(W, W)
    pts = [(cx - 3, cy - 6), (cx + 2, cy - 6), (cx + 5, cy - 3), (cx + 5, cy + 2), (cx + 2, cy + 5),
           (cx - 3, cy + 5), (cx - 6, cy + 2), (cx - 6, cy - 3)]
    _poli(c, pts, G, luz=1, sombra=1)
    # anillo interior
    m2 = m_poli(W, W, [(cx - 2, cy - 4), (cx + 1, cy - 4), (cx + 3, cy - 2), (cx + 3, cy + 1), (cx + 1, cy + 3),
                       (cx - 2, cy + 3), (cx - 4, cy + 1), (cx - 4, cy - 2)])
    sombrear(c, m2, [GO[0], GO[1], GO[1], GO[2]], luz=1, sombra=1)
    # candado: asa + cuerpo con ojo de cerradura
    k = NARANJA if estado != 'mover' else [NARANJA[0], NARANJA[1], NARANJA[2], NARANJA[3]]
    c.mapa([".aa.", "a..a", "bbbb", "bkbb", "bkbb", "bbbb"],
           {'a': G[3], 'b': G[2], 'k': ROJO[3] if estado != 'mover' else ROJO[2]}, cx - 2, cy - 3)
    c.px(cx - 2, cy - 1, G[3])
    # cifras alrededor (píxeles de datos)
    c.px(cx + 4, cy - 1, k[2] if f % 2 else k[1]); c.px(cx - 5, cy, k[1] if f % 2 else k[2])
    c.contorno()
    L.pegar(c)
    # propulsor
    L.px(cx - 1, cy + 7, NARANJA[2] if f % 2 == 0 else NARANJA[3]); L.px(cx, cy + 7, NARANJA[3])
    L.px(cx - 1, cy + 8, alfa(NARANJA[1], 160))
    for b in delante:
        bit(*b)
    if estado == 'atacar' and f == 0:
        for i in range(5):
            a = math.radians(-50 + i * 25)
            L.px(int(cx + 9 + math.cos(a) * 3), int(cy + math.sin(a) * 4), ROJO[3])
    return _final(L)


# ================================================================ ESPEJO: prisma que dispara láser
def espejo(estado, f, W=24):
    L = Lienzo(W, W)
    bob = [0, -1, -1, 0][f % 4] if estado == 'mover' else 0
    cx, cy = 10, 11 + bob
    # fragmentos orbitando
    fr = Lienzo(W, W)
    for i in range(2):
        a = math.radians(f * 45 + i * 180)
        x, y = int(round(cx + math.cos(a) * 7)), int(round(cy + 2 + math.sin(a) * 3))
        fr.px(x, y, BLANCO); fr.px(x, y + 1, G[2])
    fr.contorno()
    L.pegar(fr)
    c = Lienzo(W, W)
    pts_i = [(cx, cy - 9), (cx - 4, cy), (cx, cy + 8), (cx, cy - 9)]
    pts_d = [(cx + 1, cy - 9), (cx + 5, cy), (cx + 1, cy + 8)]
    m_i = m_poli(W, W, [(cx, cy - 9), (cx - 4, cy), (cx, cy + 8)])
    m_d = m_poli(W, W, [(cx + 1, cy - 9), (cx + 5, cy), (cx + 1, cy + 8)])
    sombrear(c, m_i, [G[1], G[2], G[3], BLANCO], luz=1, sombra=0)
    sombrear(c, m_d, [GO[0], GO[1], G[0], G[1]], luz=0, sombra=1)
    # destello que recorre la cara
    sy = cy - 6 + (f % 4) * 3 if estado == 'mover' else cy - 4
    for k in range(2):
        c.px(cx - 1 + k, sy + k, BLANCO) if c.lleno(cx - 1 + k, sy + k) else None
    # ojo-rendija
    abierto = estado != 'mover'
    col = ROJO if estado != 'aviso' else NARANJA
    c.px(cx, cy, col[2]); c.px(cx + 1, cy, col[3]); c.px(cx + 2, cy, col[2])
    if abierto:
        c.px(cx + 1, cy - 1, col[2]); c.px(cx + 1, cy + 1, col[2]); c.px(cx + 1, cy, TINTA)
    c.contorno()
    L.pegar(c)
    if estado == 'aviso':
        for k in range(10):
            if (k + f) % 3 != 2:
                L.px(cx + 6 + k, cy, alfa(PELIGRO, 200 - k * 12))
    if estado == 'atacar':
        g = 3 if f == 0 else 1
        for k in range(cx + 5, W):
            for j in range(-(g // 2), g // 2 + 1):
                L.px(k, cy + j, TINTA if j == 0 else ROJO[3])
        _chispa(L, cx + 5, cy, ROJO, grande=f == 0)
    return _final(L)


# ================================================================ DAEMON: diablillo-proceso que invoca
def daemon(estado, f, W=24):
    L = Lienzo(W, W)
    bob = [0, -1, -2, -1][f % 4] if estado == 'mover' else -1
    cx, cy = 11, 12 + bob
    brazos = estado != 'mover'
    # cola
    co = Lienzo(W, W)
    sw = [0, 1, 1, 0][f % 4]
    co.linea(cx - 4, cy + 4, cx - 7, cy + 6 + sw, G[1])
    co.mapa(["r.", "rr"], {'r': ROJO[2]}, cx - 9, cy + 5 + sw)
    co.contorno()
    L.pegar(co)
    c = Lienzo(W, W)
    # cuerpo en gota (sin piernas, flota)
    _poli(c, [(cx - 4, cy - 2), (cx + 4, cy - 2), (cx + 5, cy + 3), (cx + 2, cy + 7), (cx, cy + 9),
              (cx - 2, cy + 7), (cx - 5, cy + 3)], G, luz=1, sombra=1)
    # cabeza
    _bola(c, cx + 0.5, cy - 4, 4.5, 4, G, luz=1, sombra=1)
    # cuernos
    c.mapa(["h...", ".hH.", "..HH"], {'h': ROJO[2], 'H': G[3]}, cx - 5, cy - 10)
    c.mapa(["...h", ".Hh.", "HH.."], {'h': ROJO[2], 'H': G[2]}, cx + 2, cy - 10)
    # ojos rojos
    est = 'aviso' if estado != 'mover' else 'normal'
    col = NARANJA if est == 'aviso' else ROJO
    c.px(cx + 1, cy - 4, col[3]); c.px(cx + 3, cy - 4, col[3])
    c.px(cx + 1, cy - 3, col[1]); c.px(cx + 3, cy - 3, col[1])
    # boca (rendija)
    c.px(cx + 2, cy - 1, GO[0]); c.px(cx + 3, cy - 1, GO[0])
    # símbolo de proceso en el pecho: '&'
    c.mapa([".r.", "r.r", ".r.", "r.r"], {'r': ROJO[1] if estado == 'mover' else ROJO[2]}, cx - 1, cy + 1)
    c.contorno()
    L.pegar(c)
    # brazos
    b = Lienzo(W, W)
    if brazos:
        b.linea(cx - 4, cy, cx - 7, cy - 4, G[2]); b.linea(cx + 4, cy, cx + 7, cy - 4, G[2])
        b.px(cx - 7, cy - 5, G[3]); b.px(cx + 7, cy - 5, G[3])
    else:
        b.linea(cx - 4, cy, cx - 6, cy + 3, G[2]); b.linea(cx + 4, cy, cx + 6, cy + 3, G[2])
    b.contorno()
    L.pegar(b)
    if estado == 'aviso':       # anillo de invocación
        r = 4 + f
        for k in range(16):
            a = math.radians(k * 22.5)
            x, y = int(round(cx + math.cos(a) * r * 1.4)), int(round(cy - 12 + math.sin(a) * r * 0.5))
            if k % 2 == f:
                L.px(x, y + 10, NARANJA[3])
    if estado == 'atacar':
        _chispa(L, cx - 7, cy - 7, NARANJA, grande=True)
        _chispa(L, cx + 7, cy - 7, NARANJA, grande=f == 0)
        if f == 1:
            for k in range(-2, 3):
                L.px(cx + k * 3, cy - 10, ROJO[3])
    return _final(L)


# ================================================================ GUARDIA DEL KERNEL: martillo pesado (32×32)
def guardia_kernel(estado, f, W=32):
    L = Lienzo(W, W)
    paso = f % 4 if estado == 'mover' else 0
    bob = [0, 1, 0, 1][paso]
    cx = 13
    agacha = 0
    if estado == 'aviso':
        agacha = 1
    if estado == 'atacar':
        agacha = 2 if f == 0 else 1
    by = 11 + bob + agacha
    # piernas
    pi = Lienzo(W, W)
    pa = [(1, 0), (0, 0), (-1, 0), (0, 0)][paso]
    _rect(pi, cx - 5 + pa[0], by + 11, cx - 2 + pa[0], 29, GO, luz=1, sombra=1)
    _rect(pi, cx + 2 - pa[0], by + 11, cx + 5 - pa[0], 29, G, luz=1, sombra=1)
    pi.rect(cx - 6 + pa[0], 29, cx - 1 + pa[0], 30, GO[1])
    pi.rect(cx + 1 - pa[0], 29, cx + 6 - pa[0], 30, G[1])
    pi.contorno()
    L.pegar(pi)
    # brazo trasero
    bt = Lienzo(W, W)
    _rect(bt, cx - 9, by + 3, cx - 7, by + 9, GO, luz=1)
    bt.contorno()
    L.pegar(bt)
    # torso blindado
    c = Lienzo(W, W)
    _poli(c, [(cx - 7, by), (cx + 7, by), (cx + 8, by + 3), (cx + 6, by + 12), (cx - 6, by + 12), (cx - 8, by + 3)],
          G, luz=1, sombra=2)
    # núcleo-reactor y placas
    c.mapa([".rr.", "rRwr", "rRRr", ".rr."], {'r': ROJO[1], 'R': ROJO[2], 'w': ROJO[3] if estado != 'aviso' else TINTA},
           cx - 1, by + 4)
    for x in range(cx - 5, cx + 6):
        c.px(x, by + 9, G[0])
    c.px(cx - 5, by + 2, G[3]); c.px(cx + 5, by + 2, G[1])
    # cabeza pequeña con visor-rendija
    _rect(c, cx - 2, by - 5, cx + 4, by, G, luz=1, sombra=1)
    for x in range(cx, cx + 5):
        c.px(x, by - 3, ROJO[2] if estado == 'mover' else NARANJA[3])
    c.px(cx + 4, by - 3, ROJO[3])
    # hombreras
    _poli(c, [(cx - 10, by + 1), (cx - 7, by - 2), (cx - 4, by - 1), (cx - 4, by + 3), (cx - 10, by + 4)], G,
          luz=1, sombra=1)
    _poli(c, [(cx + 3, by - 1), (cx + 7, by - 2), (cx + 10, by + 1), (cx + 10, by + 4), (cx + 3, by + 3)], G,
          luz=1, sombra=1)
    c.px(cx - 8, by + 1, NARANJA[2]); c.px(cx + 8, by + 1, NARANJA[2])
    c.contorno()
    L.pegar(c)
    # brazo delantero + martillo
    m = Lienzo(W, W)
    sx, sy = cx + 6, by + 3
    if estado == 'aviso':           # martillo alzado sobre la cabeza
        hx, hy = cx + 7, by - 3
        m.linea(hx, hy, hx - 5, 4 + f, GO[3], 2)
        _rect(m, hx - 10, 1 + f, hx - 2, 6 + f, G, luz=1, sombra=1)
        m.rect(hx - 9, 3 + f, hx - 3, 3 + f, NARANJA[3] if f else NARANJA[2])
        m.linea(sx, sy, hx, hy, G[2], 2)
    elif estado == 'atacar':        # golpe al suelo
        hx, hy = cx + 10, by + 6
        m.linea(sx, sy, hx, hy, G[2], 2)
        m.linea(hx, hy, hx + 5, hy + 6, GO[3], 2)
        _rect(m, hx + 2, 24, hx + 9, 29, G, luz=1, sombra=1)
        m.rect(hx + 3, 26, hx + 8, 26, NARANJA[3])
    else:
        hx, hy = cx + 9, by + 8
        m.linea(sx, sy, hx, hy, G[2], 2)
        m.linea(hx, hy - 7, hx, hy + 6, GO[3], 2)
        _rect(m, hx - 2, hy - 13, hx + 4, hy - 8, G, luz=1, sombra=1)
        m.rect(hx - 1, hy - 11, hx + 3, hy - 11, NARANJA[2])
        m.px(hx - 1, hy - 12, G[3])
    m.px(hx, hy, G[3]); m.px(hx + 1, hy, G[2]); m.px(hx, hy + 1, G[2]); m.px(hx + 1, hy + 1, G[1])
    m.contorno()
    L.pegar(m)
    if estado == 'atacar':          # onda expansiva
        r = 4 + f * 4
        cxo, cyo = cx + 14, 28
        for k in range(24):
            a = math.radians(k * 15)
            x, y = int(round(cxo + math.cos(a) * r)), int(round(cyo + math.sin(a) * r * 0.35))
            L.px(x, y, NARANJA[3] if f == 0 else NARANJA[2])
        if f == 0:
            _chispa(L, cx + 15, 27, NARANJA, grande=True)
    return _final(L)


# ================================================================ GLITCH: cubo roto con núcleo inestable
def glitch(estado, f, W=24):
    L = Lienzo(W, W)
    salto = [(0, 0), (1, -2), (-1, -1), (0, -3)][f % 4] if estado == 'mover' else (0, 0)
    cx, cy = 11 + salto[0], 12 + salto[1]
    c = Lienzo(W, W)
    s = 5 if estado != 'aviso' else 6
    _rect(c, cx - s, cy - s, cx + s - 1, cy + s - 1, G, luz=1, sombra=1)
    # grietas con núcleo naranja/rojo
    crit = estado != 'mover'
    grietas = [(cx - 2, cy - s), (cx - 1, cy - 3), (cx - 2, cy - 1), (cx, cy), (cx + 2, cy + 1), (cx + 1, cy + 3),
               (cx + 2, cy + s - 1)]
    for (a, b) in zip(grietas, grietas[1:]):
        c.linea(a[0], a[1], b[0], b[1], NARANJA[3] if crit else NARANJA[2])
    c.linea(cx - s, cy + 1, cx - 2, cy - 1, ROJO[2])
    # núcleo
    c.mapa([".r.", "rwr", ".r."], {'r': ROJO[2] if not crit else NARANJA[3], 'w': TINTA if crit else ROJO[3]},
           cx - 1, cy - 1)
    c.px(cx - s + 1, cy - s + 1, BLANCO)
    c.contorno()
    # rebanadas desplazadas (cada fotograma distinto, patrón fijo)
    cortes = {
        ('mover', 0): [(cy - 3, cy - 2, 2), (cy + 3, cy + 4, -2)],
        ('mover', 1): [(cy - 5, cy - 4, -2), (cy + 1, cy + 1, 3)],
        ('mover', 2): [(cy - 1, cy, -3), (cy + 4, cy + 5, 1)],
        ('mover', 3): [(cy - 4, cy - 2, 1), (cy + 2, cy + 3, -1)],
        ('aviso', 0): [(cy - 6, cy - 5, -1), (cy + 4, cy + 5, 1)],
        ('aviso', 1): [(cy - 2, cy - 1, 2), (cy + 2, cy + 2, -2)],
    }.get((estado, f % 4), [])
    c = cortes_glitch(c, cortes)
    # canal desfasado (aberración): una franja cian/roja a los lados
    if estado == 'mover':
        y = cy - 4 + f * 2
        for k in range(3):
            L.px(cx - s - 2 - k, y, alfa(PELIGRO, 200 - 50 * k))
            L.px(cx + s + 1 + k, y + 3, alfa(JUGADOR, 160 - 40 * k))
    L.pegar(c)
    if estado == 'atacar':
        r = 6 + f * 3
        for k in range(16):
            a = math.radians(k * 22.5 + f * 11)
            x, y = int(round(cx + math.cos(a) * r)), int(round(cy + math.sin(a) * r))
            L.px(x, y, NARANJA[3] if k % 2 else ROJO[3])
        _chispa(L, cx, cy, NARANJA, grande=True)
        if f == 1:
            L = Lienzo(W, W)
            for k in range(16):
                a = math.radians(k * 22.5 + 11)
                for rr in (r - 1, r):
                    x, y = int(round(cx + math.cos(a) * rr)), int(round(cy + math.sin(a) * rr))
                    L.px(x, y, NARANJA[3] if k % 2 else ROJO[3])
            L.mapa(["..o..", ".oYo.", "oYwYo", ".oYo.", "..o.."], {'o': ROJO[2], 'Y': NARANJA[3], 'w': TINTA},
                   cx - 2, cy - 2)
            return L
    return _final(L)


# ================================================================ conjunto
ENEMIGOS = {
    'escaner': (escaner, 24), 'centinela': (centinela, 24), 'cuarentena': (cuarentena, 24),
    'gusano': (gusano, 24), 'gusanito': (gusanito, 16), 'cortafuegos': (cortafuegos, 24),
    'encriptador': (encriptador, 24), 'espejo': (espejo, 24), 'daemon': (daemon, 24),
    'guardia_kernel': (guardia_kernel, 32), 'glitch': (glitch, 24),
}
INFO = {'mover': (8, True), 'aviso': (8, True), 'atacar': (10, False), 'danado': (10, False), 'muerte': (12, False)}


def animaciones(eid):
    fn, W = ENEMIGOS[eid]
    an = {
        'mover': [fn('mover', i, W) for i in range(4)],
        'aviso': [fn('aviso', i, W) for i in range(2)],
        'atacar': [fn('atacar', i, W) for i in range(2)],
    }
    base = an['mover'][0]
    an['danado'] = [destello(base.desplazado(-1, 0), 0.6)]
    h = W // 2
    mu = [destello(base, 0.8, PELIGRO if eid != 'glitch' else AVISO),
          cortes_glitch(base, [(h - 5, h - 3, 2), (h + 1, h + 2, -2), (h + 5, h + 6, 1)])]
    for k in range(3):
        mu.append(disolver(base, k + 1, 5, AVISO if k < 1 else PELIGRO, bloque=2))
    an['muerte'] = mu
    return an
