"""NULL, el jugador: figura pequeña con capucha y visor cian. 3 clases (24×24, mira a la derecha)."""
import numpy as np

from pers_base import *  # noqa: F401,F403

W = H = 24
FX, FY = 11, 22            # centro de los pies / suelo

CAPA = [mezclar(mezclar(PARED_2, RAREZA['comun'], t), JUGADOR, 0.06) for t in (0.0, 0.22, 0.42, 0.66)]
CAPA_RK = [mezclar(PARED_1, ZONA[2][1], t) for t in (0.0, 0.12, 0.24, 0.40)]   # rootkit: capa oscura violácea
INTERIOR = PARED_1
HIELO = [oscuro(JUGADOR, 0.55), oscuro(JUGADOR, 0.22), JUGADOR, JUGADOR_BRILLO]
METAL = GRIS_OSC
PIEL_GUANTE = [GRIS_OSC[0], GRIS_OSC[1], GRIS_OSC[2], GRIS_OSC[3]]

# Capucha mirando a la derecha. a/b/c/d = capa (luz, base, sombra, profunda), k = interior,
# v/V/w = visor (cian, brillo, blanco), t = ribete cian oscuro.
CABEZA = [
    "...ab.....",
    "..aabbb...",
    ".aabbbbbb.",
    ".abbbbkkkb",
    "abbbbkvvVk",
    "abbbbkvvvk",
    "cbbbbbkkkc",
    ".cbbbbbcc.",
    "..ccccc...",
]
# auriculares del script-kiddie (sobre la capucha)
AURIC = [
    ".gm.",
    "gggm",
    "gjjm",
    "gjjm",
    ".mm.",
]

# hoja del hacha de hielo, orientación 'arriba' (mango vertical en la columna 1, hoja a la derecha)
HACHA = [
    ".hIw..",
    "jhiIw.",
    "jhiiIw",
    ".hiiiI",
    ".hiij.",
    ".hj...",
]
HACHA_ANCLA = (1, 0)      # punta del mango


def _girar(filas, ancla, modo):
    a = np.array([list(f) for f in filas])
    ax, ay = ancla
    h, w = a.shape
    if modo == 'arriba':
        return [''.join(r) for r in a], (ax, ay)
    if modo == 'adelante':     # horario: el mango apunta a la derecha, hoja abajo
        b = np.rot90(a, -1)
        return [''.join(r) for r in b], (h - 1 - ay, ax)
    if modo == 'atras':        # antihorario: el mango apunta a la izquierda, hoja arriba
        b = np.rot90(a, 1)
        return [''.join(r) for r in b], (ay, w - 1 - ax)
    if modo == 'abajo':        # mango hacia abajo, hoja a la derecha
        b = a[::-1]
        return [''.join(r) for r in b], (ax, h - 1 - ay)
    raise ValueError(modo)


def _pierna(L, x, ytop, ybot, r, bota):
    for y in range(ytop, ybot + 1):
        L.px(x, y, r[3] if y == ytop else r[2])
        L.px(x + 1, y, r[1])
    L.px(x, ybot, bota[2])
    L.px(x + 1, ybot, bota[1])
    L.px(x + 2, ybot, bota[1])


def _brazo(L, x0, y0, x1, y1, r, mano=True):
    pts = puntos_linea(x0, y0, x1, y1)
    for (x, y) in pts:
        L.px(x, y, r[2])
        L.px(x, y + 1, r[1])
    if mano:
        L.px(x1, y1, r[3])
        L.px(x1 + 1, y1, r[2])
        L.px(x1, y1 + 1, r[2])
        L.px(x1 + 1, y1 + 1, r[1])


def _hacha(L, hx, hy, tx, ty, modo):
    for (x, y) in puntos_linea(hx, hy, tx, ty):
        L.px(x, y, GRIS[2])
    filas, (ax, ay) = _girar(HACHA, HACHA_ANCLA, modo)
    ley = {'h': GRIS[3], 'i': HIELO[2], 'I': HIELO[3], 'w': TINTA, 'j': HIELO[1]}
    L.mapa(filas, ley, tx - ax, ty - ay)


def _daga(L, hx, hy, modo, largo=4):
    """modo: 'adelante', 'abajo', 'arriba', 'diag' (arriba-adelante), 'diag_abajo'."""
    d = {'adelante': (1, 0), 'abajo': (0, 1), 'arriba': (0, -1), 'diag': (1, -1), 'diag_abajo': (1, 1),
         'atras': (-1, 0)}[modo]
    # empuñadura + guarda
    L.px(hx, hy, METAL[1])
    gx, gy = hx + d[0], hy + d[1]
    L.px(gx, gy, METAL[3])
    if d[0] == 0:
        L.px(gx - 1, gy, METAL[2]); L.px(gx + 1, gy, METAL[2])
    elif d[1] == 0:
        L.px(gx, gy - 1, METAL[2]); L.px(gx, gy + 1, METAL[2])
    else:
        L.px(gx - d[0], gy, METAL[2]); L.px(gx, gy - d[1], METAL[2])
    for i in range(1, largo + 1):
        c = HIELO[3] if i < largo else TINTA
        if i == 1:
            c = HIELO[2]
        L.px(gx + d[0] * i, gy + d[1] * i, c)


def _arco(L, cx, cy, r, a0, a1, colores, grosor=2):
    """Estela de golpe: arco de 'grosor' px; colores de fuera hacia dentro. Ángulos en grados (pantalla)."""
    import math
    hechos = set()
    for g in range(grosor):
        rr = r - g
        c = colores[min(g, len(colores) - 1)]
        pasos = max(8, int(abs(a1 - a0) / 4))
        for i in range(pasos + 1):
            a = math.radians(a0 + (a1 - a0) * i / pasos)
            x = int(round(cx + math.cos(a) * rr))
            y = int(round(cy + math.sin(a) * rr))
            if (x, y) not in hechos:
                L.px(x, y, c)
                hechos.add((x, y))


# ---------------------------------------------------------------- figura

def figura(clase, p):
    """Dibuja NULL. p: dict de pose (bob, lean, pd/pt = (dx,dy) de pies, brazo, visor, scan, capa)."""
    L = Lienzo(W, H)
    bob, lean = p.get('bob', 0), p.get('lean', 0)
    capa = CAPA_RK if clase == 'rootkit' else CAPA
    piernas_r = [GRIS[0], GRIS[0], GRIS[1], GRIS[2]]
    bota = [GRIS_OSC[0], GRIS_OSC[0], GRIS_OSC[1], GRIS_OSC[2]]
    sx, sy = FX + 1 + lean, FY - 8 + bob          # hombro delantero
    bx, by = FX - 3 + lean, FY - 8 + bob          # hombro trasero
    detras = Lienzo(W, H)
    delante = Lienzo(W, H)

    # --- brazo trasero y arma trasera (más oscuros, detrás del cuerpo)
    brazo = p.get('brazo', 'quieto')
    arma_trasera(clase, detras, brazo, bx, by, p)

    # --- piernas
    pdx, pdy = p.get('pd', (0, 0))
    ptx, pty = p.get('pt', (0, 0))
    plegado = p.get('plegado', 0)
    _pierna(L, FX - 3 + ptx, FY - 3 + pty + plegado, FY + pty, [oscuro(c, 0.25) for c in piernas_r], bota)

    # --- capa larga trasera del rootkit
    if clase == 'rootkit':
        ondea = p.get('capa', 0)
        top = FY - 9 + bob
        pts = [(FX - 3 + lean, top), (FX + 2 + lean, top), (FX + 3, FY - 2 + plegado),
               (FX - 1, FY - 1), (FX - 3 - ondea, FY - 1 + (1 if ondea else 0)), (FX - 4 - ondea, FY - 2),
               (FX - 6 - ondea, FY - 1 - ondea), (FX - 5 - ondea, FY - 4)]
        m = m_poli(W, H, pts)
        sombrear(detras, m, capa, luz=1, sombra=1)
        # dientes de la capa (bajo irregular)
        detras.px(FX - 2 - ondea, FY - 1, capa[1])
    detras.contorno()
    L.pegar(detras)

    _pierna(L, FX + pdx, FY - 3 + pdy + plegado, FY + pdy, piernas_r, bota)

    # --- torso / abrigo
    top = FY - 9 + bob
    base = FY - 3 + bob + (1 if clase == 'rootkit' else 0)
    if clase == 'rompehielos':
        pts = [(FX - 5 + lean, top), (FX + 3 + lean, top), (FX + 4, base), (FX - 5, base)]
    elif clase == 'script_kiddie':
        pts = [(FX - 3 + lean, top), (FX + 2 + lean, top), (FX + 3, base), (FX - 3, base)]
    else:
        pts = [(FX - 3 + lean, top), (FX + 2 + lean, top), (FX + 3, base), (FX - 3, base)]
    m = m_poli(W, H, pts)
    cuerpo = Lienzo(W, H)
    sombrear(cuerpo, m, capa, luz=1, sombra=1)
    # cinturón y cremallera-circuito cian
    yc = base - 1
    for x in range(W):
        if m[yc, x]:
            cuerpo.px(x, yc, capa[0])
    xs = [x for x in range(W) if m[top + 2, x]]
    if xs:
        zx = xs[-1] - 1
        for y in range(top + 1, yc):
            cuerpo.px(zx, y, oscuro(JUGADOR, 0.35) if y != top + 2 else JUGADOR)
        cuerpo.px(zx, yc, JUGADOR_BRILLO if clase != 'rootkit' else JUGADOR)
    if clase == 'rompehielos':
        # hombrera de hielo
        hx0 = sx - 3
        peto = m_rect(W, H, FX - 4 + lean, top + 1, FX + 1 + lean, top + 3)
        sombrear(cuerpo, peto, GRIS, luz=1, sombra=1)
        cuerpo.px(FX - 2 + lean, top + 2, JUGADOR)
        hombrera = ["IIIi.", "iiiij", ".jjj."]
        cuerpo.mapa(hombrera, {'I': HIELO[3], 'i': HIELO[2], 'j': HIELO[1]}, hx0, top - 1)
    if clase == 'rootkit':
        # bufanda/cuello de la capa
        for x in range(FX - 3 + lean, FX + 2 + lean):
            cuerpo.px(x, top, capa[3] if x < FX + lean else capa[2])
    L.pegar(cuerpo)

    # --- cabeza
    hx, hy = FX - 5 + lean, FY - 17 + bob + p.get('cab', 0)
    ley = {'a': capa[3], 'b': capa[2], 'c': capa[1], 'd': capa[0], 'k': INTERIOR,
           'v': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA, 't': oscuro(JUGADOR, 0.3)}
    visor = p.get('visor', 'normal')
    filas = list(CABEZA)
    L.mapa(filas, ley, hx, hy)
    _visor(L, hx, hy, visor, p.get('scan', 2))
    if clase == 'script_kiddie':
        L.mapa(AURIC, {'m': CONTORNO, 'g': GRIS[3], 'j': JUGADOR}, hx + 2, hy + 3)
        L.px(hx + 3, hy + 2, METAL[2])            # diadema
        L.px(hx + 4, hy + 1, METAL[2])
    if clase == 'rompehielos':
        # cuernos/púas de hielo en la capucha (silueta más brava)
        L.px(hx + 2, hy - 1 + 0, HIELO[2])
        L.px(hx + 1, hy + 0, HIELO[3])
    if clase == 'rootkit':
        # punta de la capucha más larga, caída hacia atrás
        L.px(hx + 2, hy, capa[2]); L.px(hx + 1, hy + 1, capa[3]); L.px(hx, hy + 2, capa[2])
        L.px(hx - 1, hy + 3, capa[1])

    # --- brazo delantero + arma
    arma_delantera(clase, delante, brazo, sx, sy, p)
    delante.contorno()
    L.pegar(delante)

    # estela / efectos
    for fx in p.get('fx', []):
        fx(L)
    L.contorno()
    return L


def _visor(L, hx, hy, modo, scan):
    vx, vy = hx + 6, hy + 4
    if modo == 'normal':
        for i in range(3):
            L.px(vx + i, vy, JUGADOR)
            L.px(vx + i, vy + 1, oscuro(JUGADOR, 0.25))
        L.px(vx + min(scan, 2), vy, JUGADOR_BRILLO)
        if scan == 2:
            L.px(vx + 2, vy, TINTA)
    elif modo == 'brillo':
        for i in range(3):
            L.px(vx + i, vy, JUGADOR_BRILLO)
            L.px(vx + i, vy + 1, JUGADOR)
        L.px(vx + 2, vy, TINTA)
    elif modo == 'cerrado':
        for i in range(3):
            L.px(vx + i, vy, INTERIOR)
            L.px(vx + i, vy + 1, JUGADOR)
    elif modo == 'dolor':
        L.px(vx, vy, PELIGRO); L.px(vx + 2, vy, PELIGRO)
        L.px(vx + 1, vy + 1, PELIGRO); L.px(vx, vy + 1, INTERIOR); L.px(vx + 2, vy + 1, INTERIOR)
        L.px(vx + 1, vy, INTERIOR)
    elif modo == 'roto':
        L.px(vx, vy, JUGADOR); L.px(vx + 1, vy + 1, oscuro(JUGADOR, 0.3)); L.px(vx + 2, vy, INTERIOR)
        L.px(vx + 1, vy, INTERIOR); L.px(vx, vy + 1, INTERIOR); L.px(vx + 2, vy + 1, INTERIOR)


# ---------------------------------------------------------------- brazos y armas por clase

def arma_trasera(clase, L, brazo, bx, by, p):
    r = [oscuro(c, 0.3) for c in PIEL_GUANTE]
    sw = p.get('balanceo', 0)
    if clase == 'rootkit':
        if brazo in ('atacar1',):
            # tajo con la daga trasera cruzando por delante: se dibuja en el brazo delantero
            return
        hx, hy = bx - 1 - sw, by + 4
        if brazo == 'dash':
            hx, hy = bx - 3, by + 3
        if brazo in ('atacar0', 'atacar2'):
            hx, hy = bx - 2, by + 2
        _brazo(L, bx, by, hx, hy, r)
        _daga(L, hx - 1, hy, 'atras', 2)
        return
    if clase == 'rompehielos' and brazo in ('atacar0',):
        _brazo(L, bx, by, bx - 1, by - 4, r)       # ambos brazos arriba
        return
    hx, hy = bx - 1 - sw, by + 4
    if brazo == 'dash':
        hx, hy = bx - 3, by + 2
    if brazo == 'danado':
        hx, hy = bx - 3, by + 1
    _brazo(L, bx, by, hx, hy, r)


def arma_delantera(clase, L, brazo, sx, sy, p):
    r = PIEL_GUANTE
    sw = p.get('balanceo', 0)
    if clase == 'rompehielos':
        guante = HIELO
        if brazo == 'atacar0':      # anticipación: hacha alzada por detrás de la cabeza
            hx, hy = sx - 2, sy - 6
            _hacha(L, hx, hy, hx - 5, hy, 'atras')
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _guantelete(L, hx, hy, guante)
        elif brazo == 'atacar1':    # golpe: hacha delante con estela
            _arco(L, sx - 1, sy + 1, 10, 215, 345, [HIELO[2], JUGADOR_BRILLO], 2)
            hx, hy = sx + 4, sy + 1
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _hacha(L, hx, hy, hx + 5, hy, 'adelante')
            _guantelete(L, hx, hy, guante)
        elif brazo == 'atacar2':    # remate: hacha abajo
            hx, hy = sx + 3, sy + 3
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _hacha(L, hx, hy, hx + 1, hy + 4, 'abajo')
            _guantelete(L, hx, hy, guante)
        elif brazo == 'dash':
            hx, hy = sx + 1, sy + 3
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _hacha(L, hx, hy, hx - 5, hy, 'atras')
            _guantelete(L, hx, hy, guante)
        elif brazo == 'danado':
            hx, hy = sx + 1, sy + 2
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _hacha(L, hx, hy, hx + 1, hy - 6, 'arriba')
            _guantelete(L, hx, hy, guante)
        else:                       # quieto / correr: hacha en alto, apoyada
            hx, hy = sx + 2 + sw, sy + 3
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _hacha(L, hx + 1, hy, hx + 2, hy - 9, 'arriba')
            _guantelete(L, hx, hy, guante)
    elif clase == 'script_kiddie':
        if brazo == 'atacar0':
            hx, hy = sx + 4, sy + 1
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _emisor(L, hx - 3, hy - 1, 'carga')
        elif brazo == 'atacar1':
            hx, hy = sx + 3, sy + 1
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _emisor(L, hx - 3, hy - 1, 'fuego')
        elif brazo == 'atacar2':
            hx, hy = sx + 3, sy + 2
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _emisor(L, hx - 3, hy - 1, 'humo')
        elif brazo == 'dash':
            hx, hy = sx + 1, sy + 3
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _emisor(L, hx - 3, hy - 1, 'apagado')
        elif brazo == 'danado':
            hx, hy = sx + 1, sy + 3
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _emisor(L, hx - 3, hy - 1, 'apagado')
        else:
            hx, hy = sx + 3 + sw, sy + 2
            _brazo(L, sx, sy, hx, hy, r, mano=False)
            _emisor(L, hx - 3, hy - 1, 'normal' if p.get('scan', 0) != 1 else 'tecla')
    else:  # rootkit
        if brazo == 'atacar0':      # estocada al frente
            hx, hy = sx + 4, sy + 1
            _brazo(L, sx, sy, hx, hy, r)
            _daga(L, hx + 1, hy, 'adelante', 4)
            for i in range(3):
                L.px(hx + 7 + i, hy, alfa(JUGADOR_BRILLO, 200 - i * 60))
        elif brazo == 'atacar1':    # tajo cruzado con la daga trasera
            _arco(L, sx, sy + 1, 7, 250, 400, [HIELO[2], JUGADOR_BRILLO], 2)
            hx, hy = sx + 3, sy + 3
            _brazo(L, sx - 2, sy, hx, hy, [oscuro(c, 0.15) for c in r])
            _daga(L, hx + 1, hy, 'diag_abajo', 3)
            hx2, hy2 = sx + 2, sy - 1
            _brazo(L, sx, sy, hx2, hy2, r)
            _daga(L, hx2 + 1, hy2, 'diag', 3)
        elif brazo == 'atacar2':    # remate: las dos dagas en X
            _arco(L, sx - 1, sy, 8, 200, 330, [HIELO[2], JUGADOR_BRILLO], 2)
            hx, hy = sx + 3, sy - 2
            _brazo(L, sx, sy, hx, hy, r)
            _daga(L, hx + 1, hy, 'diag', 4)
        elif brazo == 'dash':
            hx, hy = sx + 1, sy + 3
            _brazo(L, sx, sy, hx, hy, r)
            _daga(L, hx - 1, hy, 'atras', 3)
        elif brazo == 'danado':
            hx, hy = sx + 1, sy + 2
            _brazo(L, sx, sy, hx, hy, r)
            _daga(L, hx + 1, hy - 1, 'arriba', 3)
        else:
            hx, hy = sx + 2 + sw, sy + 3
            _brazo(L, sx, sy, hx, hy, r)
            _daga(L, hx + 1, hy, 'adelante', 3)


def _guantelete(L, x, y, g):
    L.mapa(["iI.", "iiI", "jij"], {'i': g[2], 'I': g[3], 'j': g[1]}, x - 1, y - 1)


def _emisor(L, x, y, modo):
    """Antebrazo emisor (teclado-pistola): caja gris con teclas cian y boca de fuego a la derecha."""
    m = METAL
    filas = [
        "mmmmmb.",
        "MkMkMbB",
        "mmmmmb.",
    ]
    L.mapa(filas, {'m': m[2], 'M': m[3], 'k': JUGADOR if modo != 'apagado' else oscuro(JUGADOR, 0.4),
                   'b': m[1], 'B': JUGADOR}, x, y)
    bx, by = x + 6, y + 1
    if modo == 'tecla':
        L.px(x + 3, y + 1, JUGADOR_BRILLO)
    if modo == 'carga':
        L.px(bx, by, JUGADOR_BRILLO); L.px(bx + 1, by, JUGADOR)
    elif modo == 'fuego':
        L.mapa(["..v..", ".vVv.", "vVwVV", ".vVv.", "..v.."],
               {'v': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA}, bx, by - 2)
        L.px(bx + 5, by, JUGADOR_BRILLO); L.px(bx + 6, by, JUGADOR)
    elif modo == 'humo':
        L.px(bx, by, JUGADOR)
        L.px(bx + 1, by - 2, alfa(GRIS[2], 170)); L.px(bx + 2, by - 3, alfa(GRIS[3], 120))
    elif modo == 'apagado':
        L.px(bx, by, oscuro(JUGADOR, 0.3))


# ---------------------------------------------------------------- animaciones

CORRER_PD = [(3, 0), (1, 0), (0, -2), (-3, 0), (-1, 0), (0, -1)]
CORRER_BOB = [0, 1, -1, 0, 1, -1]


def animaciones(clase):
    an = {}
    q = []
    for i in range(4):
        q.append(figura(clase, dict(bob=[0, 0, 1, 1][i], cab=[0, 0, 0, 0][i], scan=[0, 1, 2, 1][i],
                                    balanceo=[0, 0, 0, 0][i], capa=[0, 1, 1, 0][i] if clase == 'rootkit' else 0,
                                    visor='normal' if i != 3 else 'normal')))
    an['quieto'] = q
    c = []
    for i in range(6):
        pd = CORRER_PD[i]
        pt = CORRER_PD[(i + 3) % 6]
        c.append(figura(clase, dict(bob=CORRER_BOB[i], lean=1, pd=pd, pt=pt, scan=2,
                                    balanceo=[1, 0, -1, -1, 0, 1][i], capa=[2, 2, 1, 1, 2, 2][i])))
    an['correr'] = c
    a = [figura(clase, dict(bob=1, lean=-1, brazo='atacar0', pd=(1, 0), pt=(-1, 0), visor='brillo', capa=1)),
         figura(clase, dict(bob=0, lean=1, brazo='atacar1', pd=(2, 0), pt=(-2, 0), visor='brillo', capa=2)),
         figura(clase, dict(bob=1, lean=1, brazo='atacar2', pd=(2, 0), pt=(-2, 0), scan=2, capa=1))]
    if clase == 'script_kiddie':
        a = [figura(clase, dict(bob=0, lean=0, brazo='atacar0', pd=(1, 0), pt=(-1, 0), visor='brillo')),
             figura(clase, dict(bob=0, lean=-1, brazo='atacar1', pd=(1, 0), pt=(-1, 0), visor='brillo')),
             figura(clase, dict(bob=1, lean=0, brazo='atacar2', pd=(1, 0), pt=(-1, 0), scan=2))]
    an['atacar'] = a
    d = []
    for i in range(2):
        base = figura(clase, dict(bob=1, lean=2, brazo='dash', pd=(1, -1), pt=(-3, -1), visor='brillo', capa=3))
        L = Lienzo(W, H)
        sep = [4, 6][i]
        L.pegar(fantasma(base, JUGADOR, 150, tramado=True), -sep, 0)
        # líneas de velocidad
        m = base.mascara()
        for y in (9 + i, 14, 18 - i):
            xs = np.nonzero(m[y])[0]
            if len(xs):
                x0 = xs[0] - 1
                largo = [4, 7][i]
                for k in range(largo):
                    L.px(x0 - k - 2, y, alfa(JUGADOR_BRILLO, 220 - k * 25))
        L.pegar(base)
        d.append(L)
    an['dash'] = d
    h = figura(clase, dict(bob=0, lean=-2, brazo='danado', pd=(-1, 0), pt=(-2, 0), visor='dolor', cab=0, capa=2))
    an['danado'] = [destello(h, 0.35)]
    mu = []
    golpe = figura(clase, dict(bob=0, lean=-2, brazo='danado', pd=(-1, 0), pt=(-2, 0), visor='dolor'))
    rod = figura(clase, dict(bob=2, lean=0, brazo='danado', pd=(0, 0), pt=(-1, 0), visor='roto', plegado=2))
    mu.append(destello(golpe, 0.65))
    mu.append(cortes_glitch(golpe, [(6, 8, 2), (12, 13, -2), (17, 18, 1)], color=None))
    mu.append(cortes_glitch(rod, [(9, 10, -1), (15, 16, 2)], color=JUGADOR))
    for k in range(3):
        mu.append(disolver(rod, k + 1, 5, JUGADOR, bloque=2))
    an['muerte'] = mu
    return an


INFO = {  # fps, loop
    'quieto': (6, True), 'correr': (12, True), 'atacar': (14, False), 'dash': (16, False),
    'danado': (10, False), 'muerte': (10, False),
}
CLASES = ['rompehielos', 'script_kiddie', 'rootkit']
