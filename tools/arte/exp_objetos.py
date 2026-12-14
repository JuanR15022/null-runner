"""Objetos y elementos de sala de la expansión (GDD §14.2, §14.4, §14.7): paredes agrietadas, terminales, llaves,
cofres, bóveda, altar corrupto, fragmentos de memoria, piezas del hub (tablón, buzón, jardín, telescopio...)."""
import math

from exp_base import *  # noqa: F401,F403
import mundo_tiles as MT

SERIES = {'diario': MENTA, 'actas': AMBAR, 'recuerdos': ROSA, 'registros': JUGADOR}


def _L(w, h):
    return Lienzo(w, h)


# ================================================================ pared agrietada (overlay sobre la cara de la pared)
GRIETA = [(10, 5), (9, 7), (11, 8), (10, 10), (8, 11), (9, 13), (7, 15)]
RAMAS = [[(11, 8), (13, 9)], [(8, 11), (6, 12), (5, 14)]]


def _camino(pts):
    out = []
    for i in range(len(pts) - 1):
        seg = puntos_linea(*pts[i], *pts[i + 1])
        out += seg if not out else seg[1:]
    return out


def pared_grieta(z, f, rompiendo=None):
    """Overlay 16×16. f: 0 normal, 1 parpadeo (la grieta deja escapar luz). rompiendo: 0..3 animación de romperse."""
    P = MT.pal(z)
    acento = P['a'] if z != 'hub' else AMBAR
    L = _L(16, 16)
    luz = P['tapa_luz']
    principal = _camino(GRIETA)
    ramas = [_camino(r) for r in RAMAS]
    if rompiendo is None:
        for (x, y) in principal:
            L.px(x, y, CONTORNO)
            L.px(x - 1, y, luz if (x + y) % 2 else P['cara_luz'])     # labio iluminado
        for r in ramas:
            for (x, y) in r[1:]:
                L.px(x, y, mezclar(CONTORNO, P['cara'], 0.3))
        # brillo sutil dentro de la grieta (la sala oculta "respira")
        for (x, y) in principal[2:-1:3]:
            L.px(x, y, oscuro(acento, 0.55) if f == 0 else acento)
        if f == 1:
            for (x, y) in principal[1::2]:
                L.px(x, y, oscuro(acento, 0.2))
            L.px(principal[4][0], principal[4][1], claro(acento, 0.5))
        # desconchones
        for (x, y) in ((10, 11), (3, 9)):
            L.px(x, y, P['cara_osc'])
        return L
    k = rompiendo
    if k == 0:   # la grieta se abre y brilla
        for r in [principal] + ramas:
            for (x, y) in r:
                L.px(x, y, acento if (x + y) % 2 else claro(acento, 0.4))
                L.px(x + 1, y, CONTORNO)
        return L
    # bloques que saltan + agujero oscuro que crece
    hueco = m_elipse(16, 16, 7.5, 10.5, 3 + k * 1.6, 3 + k * 1.8)
    hueco &= m_rect(16, 16, 0, 5 if k < 3 else 6, 15, 15)
    L.a[hueco] = FONDO
    borde = dilatar(hueco) & ~hueco
    ys, xs = np.nonzero(borde)
    for y, x in zip(ys, xs):
        L.px(x, y, P['cara_osc'] if y > 7 else P['tapa_osc'])
    if k < 3:
        for (x, y) in _camino(GRIETA)[::3]:
            if hueco[y, x]:
                L.px(x, y, oscuro(acento, 0.5))
    # cascotes
    trozos = {1: [(3, 4), (12, 5), (2, 13), (13, 12)], 2: [(1, 2), (14, 3), (0, 14), (15, 13), (8, 1)],
              3: [(2, 15), (13, 15), (6, 15), (10, 14)]}[k]
    for i, (x, y) in enumerate(trozos):
        c = P['tapa'] if i % 2 else P['cara_luz']
        L.px(x, y, c); L.px(x + 1, y, P['cara_osc'])
        if k < 3:
            L.px(x, y - 1, luz)
    if k <= 2:
        for (x, y) in ((7, 9), (9, 11), (5, 12)):
            L.px(x, y, acento if k == 1 else oscuro(acento, 0.4))
    return L


# ================================================================ terminal de hackeo 16×24
def terminal(estado, f=0):
    L = _L(16, 24)
    c = _L(16, 24)
    # pie y base
    caja_sombreada(c, 4, 19, 11, 22, METAL)
    c.rect(6, 15, 9, 18, METAL[1]); c.rect(6, 15, 6, 18, METAL[2])
    # cuerpo inclinado (consola) con pantalla
    poli_sombreado(c, [(1, 4), (14, 4), (14, 15), (1, 15)], METAL)
    c.rect(1, 13, 14, 15, METAL[1]); c.rect(1, 13, 14, 13, METAL[3])
    for x in range(3, 13, 2):                 # teclas
        c.px(x, 14, METAL[0] if estado != 'activa' else (JUGADOR if (x + f) % 4 == 1 else METAL[0]))
    pant = m_rect(16, 24, 3, 6, 12, 11)
    if estado == 'apagada':
        c.a[pant] = mezclar(PARED_1, FONDO, 0.3)
        c.px(4, 7, PARED_2); c.px(5, 7, PARED_2)
        c.px(12, 3, oscuro(PELIGRO, 0.5))
    elif estado == 'usada':
        c.a[pant] = oscuro(RECOMPENSA, 0.82)
        c.mapa(["......r", ".....r.", "r...r..", ".r.r...", "..r...."], {'r': RECOMPENSA}, 4, 6)
        c.px(12, 3, RECOMPENSA)
    else:
        c.a[pant] = oscuro(JUGADOR, 0.82)
        # líneas de código que suben + cursor
        for i in range(3):
            y = 7 + ((i * 2 - f) % 5)
            w = [6, 4, 7, 5][(i + f) % 4]
            c.rect(4, y, 3 + w, y, JUGADOR if i != 1 else JUGADOR_BRILLO)
        c.px(4, 11, TINTA if f % 2 == 0 else oscuro(JUGADOR, 0.5))
        c.px(12, 3, JUGADOR_BRILLO if f % 2 == 0 else JUGADOR)
    # antena
    c.px(12, 2, METAL[2]); c.px(12, 1, METAL[2])
    c.contorno()
    L.pegar(c)
    if estado == 'activa':        # glifo flotante '>_'
        y = 0 + (f // 2)
        L.px(2, y, JUGADOR_BRILLO); L.px(3, y + 1, JUGADOR_BRILLO); L.px(2, y + 2, JUGADOR_BRILLO)
    return L


# ================================================================ llave de acceso 10×10 (gira) + icono HUD
LIMA = R(RECOMPENSA, 0.6, 0.5)


def llave(f):
    L = _L(10, 10)
    c = _L(10, 10)
    bob = [0, -1, 0, 1][f]
    if f in (0, 2):      # de frente (2: reverso más oscuro)
        r = LIMA if f == 0 else [LIMA[0], LIMA[1], LIMA[1], LIMA[2]]
        c.mapa([
            ".rrr.....",
            "rR.Rr....",
            "rr.rrrrrr",
            ".rrr..r.r",
        ], {'r': r[2], 'R': r[3]}, 0, 3 + bob)
        c.px(1, 3 + bob, r[3]); c.px(6, 5 + bob, r[3] if f == 0 else r[2])
        c.px(2, 4 + bob, CONTORNO)
    elif f == 1:         # 3/4
        c.mapa([
            ".rr.....",
            "rRrr....",
            "rrrrrrr.",
            ".rr..r.r",
        ], {'r': LIMA[2], 'R': LIMA[3]}, 1, 3 + bob)
    else:                # de canto
        c.mapa([
            ".r.....",
            "rRrrrrr",
            ".r...r.",
        ], {'r': LIMA[1], 'R': LIMA[3]}, 1, 4 + bob)
    c.contorno()
    L.pegar(c)
    if f == 0:
        L.px(8, 1 + bob, TINTA)
    return L


def llave_hud(lleno):
    L = _L(12, 12)
    c = _L(12, 12)
    r = LIMA if lleno else [PARED_1, PARED_2, mezclar(PARED_2, COMUN, 0.3), mezclar(PARED_2, COMUN, 0.5)]
    c.mapa([
        ".rrrr.......",
        "rRRrrr......",
        "rR..rrrrrrr.",
        "rr..rrrrrrrr",
        ".rrrr..r.r.r",
        "............",
    ], {'r': r[2], 'R': r[3]}, 0, 3)
    c.rect(1, 7, 4, 7, r[1])
    c.contorno()
    L.pegar(c)
    if lleno:
        L.px(1, 4, TINTA)
    return L


# ================================================================ cofres 16×16
def _cofre(tipo, ap):
    """tipo: normal | cerradura | trampa. ap: 0 cerrado .. 3 abierto (trampa: 4/5 = mordiscos)."""
    L = _L(16, 16)
    c = _L(16, 16)
    cuerpo = METAL if tipo != 'cerradura' else [mezclar(PARED_2, DATOS, t) for t in (0.08, 0.2, 0.36, 0.56)]
    acento = RECOMPENSA if tipo != 'cerradura' else DATOS
    # caja inferior
    caja_sombreada(c, 1, 8, 14, 14, cuerpo, fondo=1)
    c.rect(2, 10, 13, 10, cuerpo[1])
    for x in (1, 14):
        c.px(x, 9, cuerpo[3]); c.px(x, 13, cuerpo[3])
    # franja de datos luminosa
    c.rect(4, 12, 11, 12, oscuro(acento, 0.5))
    for x in range(4, 12, 2):
        c.px(x, 12, acento if ap > 0 else oscuro(acento, 0.2))
    # interior + tapa
    if ap == 0:
        poli_sombreado(c, [(1, 7), (2, 3), (13, 3), (14, 7)], cuerpo)
        c.rect(1, 7, 14, 7, cuerpo[0])
        c.rect(2, 4, 13, 4, cuerpo[3])
    else:
        alto = {1: 2, 2: 5, 3: 6}.get(ap, 6)
        y_top = 7 - alto
        poli_sombreado(c, [(1, 7), (2, y_top), (13, y_top), (14, 7)], [cuerpo[0], cuerpo[0], cuerpo[1], cuerpo[2]])
        c.rect(2, y_top, 13, y_top, cuerpo[3])
        c.rect(3, y_top + 1, 12, 6, mezclar(cuerpo[0], FONDO, 0.4))
        c.rect(2, 7, 13, 8, FONDO)
        # brillo del contenido
        if tipo != 'trampa':
            c.rect(3, 7, 12, 7, acento if ap >= 2 else oscuro(acento, 0.4))
            if ap >= 2:
                c.rect(5, 6, 10, 6, claro(acento, 0.5))
    if tipo == 'cerradura':
        c.mapa([".dd.", "dkkd", "dkkd", ".dd."], {'d': DATOS, 'k': FONDO}, 6, 8)
        c.px(7, 9, claro(DATOS, 0.5) if ap == 0 else DATOS)
    elif tipo == 'normal':
        c.mapa(["mm", "MM"], {'m': cuerpo[3], 'M': cuerpo[1]}, 7, 7 if ap == 0 else 9)
    if tipo == 'trampa' and ap >= 4:
        # dientes y lengua roja: es un Glitch élite
        abre = 3 if ap == 4 else 1
        c.rect(2, 8 - abre, 13, 8, FONDO)
        for x in range(2, 14, 2):
            c.px(x, 8 - abre, TINTA); c.px(x + 1, 8, TINTA)
        c.px(7, 8 - abre + 1, PELIGRO); c.px(8, 8 - abre + 1, PELIGRO)
        # ojo-lente bajo la tapa
        c.px(5, 8 - abre - 2, PELIGRO); c.px(10, 8 - abre - 2, PELIGRO)
    c.contorno()
    L.pegar(c)
    if ap >= 2 and tipo != 'trampa':
        for (x, y) in ((4, 2), (11, 1), (8, 0)):
            L.px(x, y - (ap - 2), claro(acento, 0.4))
    if tipo == 'trampa' and ap >= 4:
        L.px(0, 2, AVISO); L.px(15, 3, AVISO)
        L.px(1, 1 if ap == 4 else 3, ELITE); L.px(14, 1 if ap == 5 else 2, ELITE)
    return L


# ================================================================ bóveda sellada 32×32
def boveda(ap):
    """ap: 0 cerrada, 1..4 abriéndose, 5 abierta."""
    L = _L(32, 32)
    c = _L(32, 32)
    marco = [mezclar(PARED_2, COMUN, t) for t in (0.05, 0.18, 0.34, 0.6)]
    caja_sombreada(c, 0, 2, 31, 31, marco, fondo=1)
    c.rect(2, 4, 29, 4, marco[3])
    # remaches
    for (x, y) in ((2, 6), (29, 6), (2, 28), (29, 28), (16, 3)):
        c.px(x, y, marco[3]); c.px(x + 1, y + 1, marco[0])
    # hueco detrás (oscuro con tesoro brillando)
    c.a[m_elipse(32, 32, 16, 17, 12, 12)] = FONDO
    if ap >= 1:
        brillo = min(1.0, ap / 4)
        c.a[m_elipse(32, 32, 16, 19, 5, 3)] = mezclar(FONDO, DATOS, 0.35 * brillo)
        for (x, y, col) in ((13, 18, RAREZA['epico']), (16, 17, DATOS), (19, 18, RAREZA['raro'])):
            c.px(x, y, mezclar(FONDO, col, brillo)); c.px(x, y - 1, mezclar(FONDO, claro(col, 0.4), brillo))
    c.contorno()
    L.pegar(c)
    # puerta circular: se desplaza a la derecha al abrir (rueda girando)
    if ap < 5:
        p = _L(32, 32)
        dx = [0, 0, 3, 8, 14][ap]
        puerta = [mezclar(PARED_2, DATOS, t) for t in (0.06, 0.16, 0.30, 0.50)]
        m = m_elipse(32, 32, 16 + dx, 17, 11, 11)
        sombrear_vol(p, m, puerta)
        p.a[m_elipse(32, 32, 16 + dx, 17, 8, 8) & ~m_elipse(32, 32, 16 + dx, 17, 7, 7)] = puerta[0]
        # rueda de cierre de 3 radios que gira
        ang = [0, 40, 80, 120, 160][ap]
        for i in range(3):
            a = math.radians(ang + i * 120)
            for k in range(1, 6):
                p.px(int(round(15.5 + dx + math.cos(a) * k)), int(round(16.5 + math.sin(a) * k)), puerta[3])
            p.px(int(round(15.5 + dx + math.cos(a) * 6)), int(round(16.5 + math.sin(a) * 6)), TINTA)
        p.rect(15 + dx, 16, 16 + dx, 17, puerta[3])
        # piloto de cerradura: rojo cerrado / lima abriendo
        led = PELIGRO if ap == 0 else RECOMPENSA
        p.px(16 + dx, 9, led); p.px(16 + dx, 8, claro(led, 0.4) if ap else led)
        # pestillos laterales
        if ap == 0:
            for y in (13, 21):
                p.rect(3, y, 6, y, puerta[2]); p.rect(26, y, 29, y, puerta[2])
        p.contorno()
        L.pegar(p)
    else:
        for (x, y) in ((10, 8), (22, 9), (16, 6)):
            L.px(x, y, claro(DATOS, 0.5))
    # cerradura de llave encima (ranura) visible cuando está cerrada
    if ap == 0:
        L.mapa(["kkk", "kLk", "kkk"], {'k': CONTORNO, 'L': RECOMPENSA}, 15, 0)
    return L


# ================================================================ altar corrupto 24×32
def altar_corrupto(f):
    L = _L(24, 32)
    c = _L(24, 32)
    piedra = [mezclar(PARED_1, VIOLETA, t) for t in (0.08, 0.18, 0.32, 0.5)]
    # pedestal escalonado
    caja_sombreada(c, 2, 26, 21, 30, piedra, fondo=1)
    caja_sombreada(c, 5, 16, 18, 26, piedra)
    poli_sombreado(c, [(3, 16), (20, 16), (18, 13), (5, 13)], piedra)
    # grietas corruptas que brillan
    for (x0, y0, x1, y1) in ((8, 17, 10, 21), (10, 21, 9, 25), (15, 18, 16, 23), (6, 27, 9, 29), (16, 27, 19, 28)):
        for (x, y) in puntos_linea(x0, y0, x1, y1):
            c.px(x, y, MAGENTA if (x + y + f) % 3 else claro(MAGENTA, 0.4))
    # runa de pacto (ojo) en el frontal
    c.mapa([".rr.", "rPPr", ".rr."], {'r': oscuro(PELIGRO, 0.3), 'P': PELIGRO if f % 2 == 0 else AVISO}, 10, 22)
    c.contorno()
    L.pegar(c)
    # orbe corrupto flotante con anillos que giran
    oy = 7 + [0, -1, -1, 0][f]
    o = _L(24, 32)
    m = m_elipse(24, 32, 12, oy, 4, 4)
    sombrear_vol(o, m, R(MAGENTA, 0.55, 0.4))
    o.px(10, oy - 2, TINTA)
    o.mapa(["pp", "pp"], {'p': PELIGRO}, 11, oy - 1)
    o.px(12, oy - 1, claro(PELIGRO, 0.5))
    o.contorno()
    L.pegar(o)
    for i in range(6):
        a = math.radians(i * 60 + f * 15)
        x, y = 12 + math.cos(a) * 7, oy + math.sin(a) * 2.5
        L.px(int(round(x - 0.5)), int(round(y)), VIOLETA if math.sin(a) < 0 else MAGENTA)
    # píxeles corruptos que suben
    for k in range(3):
        y = 12 - ((f * 2 + k * 3) % 9)
        L.px(6 + k * 6, y + 2, alfa(MAGENTA, 220 - ((f * 2 + k * 3) % 9) * 20))
    return L


# ================================================================ fragmento de memoria 12×12 (4 series)
def fragmento(serie, f):
    col = SERIES[serie]
    r = R(col, 0.6, 0.5)
    L = _L(12, 12)
    bob = [0, -1, -1, 0][f]
    c = _L(12, 12)
    # cristal de datos facetado (rombo alargado) que gira: ancho varía
    ancho = [3, 2, 1, 2][f]
    cx, cy = 6, 5 + bob
    pts = [(cx, cy - 5), (cx + ancho + 0.9, cy), (cx, cy + 5), (cx - ancho - 0.1, cy)]
    m = m_poli(12, 12, pts)
    c.a[m] = r[2]
    ys, xs = np.nonzero(m)
    for y, x in zip(ys, xs):
        if x < cx:
            c.px(x, y, r[3] if y < cy else r[2])
        elif x > cx:
            c.px(x, y, r[1] if y < cy else r[0])
    for y in range(cy - 3, cy + 3, 2):          # líneas de datos grabadas
        if c.lleno(cx, y):
            c.px(cx, y, claro(col, 0.7))
    c.contorno()
    L.pegar(c)
    L.px(cx - 1 if f != 2 else cx, cy - 3, TINTA)
    # destellos alrededor
    sp = [((1, 2), (10, 8)), ((10, 1), (2, 9)), ((0, 6), (11, 4)), ((9, 10), (2, 1))][f]
    for (x, y) in sp:
        L.px(x, y, claro(col, 0.4))
    L.px(cx, 11, alfa(col, 120))
    return L


# ================================================================ pedestal de lore 16×24
def pedestal_lore(f):
    L = _L(16, 24)
    c = _L(16, 24)
    caja_sombreada(c, 2, 19, 13, 22, METAL, fondo=1)
    caja_sombreada(c, 5, 11, 10, 19, METAL)
    caja_sombreada(c, 3, 9, 12, 11, METAL)
    c.px(7, 15, MAGENTA); c.px(8, 15, oscuro(MAGENTA, 0.4))
    c.contorno()
    L.pegar(c)
    # libro holográfico abierto flotando
    by = 2 + [0, 0, -1, -1][f]
    hol = _L(16, 24)
    hol.mapa([
        "TTTT.TTTT",
        "ttTTpTttt",
        "TTTTpTTTT",
        "tttTpTTtt",
        "TTTTpTTTT",
        ".ppppppp.",
    ], {'p': alfa(MAGENTA, 220), 'T': alfa(claro(MAGENTA, 0.55), 235), 't': alfa(MAGENTA, 200)}, 3, by)
    hol.px(3, by, alfa(TINTA, 230)); hol.px(4, by, alfa(TINTA, 200))
    L.pegar(hol)
    for x in range(5, 11):     # haz de proyección
        if (x + f) % 2 == 0:
            L.px(x, 8, alfa(MAGENTA, 120))
    return L


# ================================================================ maniquí de entrenamiento 16×24
def maniqui(golpe=0):
    """golpe 0 = quieto; 1..3 = golpeado (se tambalea hacia atrás y vuelve)."""
    L = _L(16, 24)
    inc = [0, -2, 1, 0][golpe]
    c = _L(16, 24)
    # base con muelle
    caja_sombreada(c, 3, 20, 12, 22, METAL_OSC, fondo=1)
    for y in range(16, 20):
        c.px(7 + (y % 2), y, METAL[3]); c.px(8 - (y % 2), y, METAL[1])
    # cuerpo: saco con blanco de diana cian (aliado) y cara de enemigo genérica
    top = 5
    pts = [(4 + inc, top), (11 + inc, top), (12 + inc // 2, 16), (3 + inc // 2, 16)]
    poli_sombreado(c, pts, CARTON)
    for x in range(3, 13):
        if c.lleno(x, 10):
            c.px(x, 10, CARTON[0])
    c.mapa([".aa.", "a..a", "a..a", ".aa."], {'a': AVISO}, 6 + inc, 11)
    c.px(7 + inc, 12, PELIGRO); c.px(8 + inc, 13, PELIGRO)
    # cabeza-cubo con ojo-lente
    caja_sombreada(c, 5 + inc, 0, 10 + inc, 4, GRIS)
    c.px(8 + inc, 2, PELIGRO if golpe == 0 else TINTA); c.px(9 + inc, 2, oscuro(PELIGRO, 0.4))
    # cinta con remiendo
    c.rect(4 + inc, 7, 6 + inc, 7, CARTON[3])
    c.contorno()
    L.pegar(c if golpe == 0 else destello(c, 0.4) if golpe == 1 else c)
    if golpe == 1:
        L.mapa(["w.w", ".w.", "w.w"], {'w': TINTA}, 12, 3)
        L.px(1, 6, JUGADOR_BRILLO); L.px(0, 9, JUGADOR)
    if golpe == 2:
        L.px(13, 2, alfa(TINTA, 160)); L.px(14, 5, alfa(TINTA, 120))
    return L


# ================================================================ tablón de contratos 32×32
def tablon(f):
    L = _L(32, 32)
    c = _L(32, 32)
    mad = MADERA
    # patas
    caja_sombreada(c, 3, 22, 5, 31, mad); caja_sombreada(c, 26, 22, 28, 31, mad)
    # tablero
    caja_sombreada(c, 0, 2, 31, 24, mad, fondo=1)
    c.rect(2, 4, 29, 22, mezclar(PARED_1, AZUL, 0.18))
    # título en pantalla azul (Kernel Pánico)
    c.rect(8, 0, 23, 4, BSOD_C := mezclar(AZUL, PARED_2, 0.2))
    c.rect(8, 0, 23, 0, claro(BSOD_C, 0.3))
    c.mapa(["w..w", "....", ".ww.", "w..w"], {'w': TINTA}, 10, 0)
    for x in range(16, 23, 2):
        c.px(x, 2, claro(BSOD_C, 0.5))
    # contratos clavados (papelitos con icono y sello)
    hojas = [(3, 6, 8, 13, PELIGRO), (11, 5, 17, 12, AVISO), (20, 7, 27, 14, DATOS), (5, 15, 11, 21, AVISO),
             (14, 14, 20, 21, PELIGRO), (22, 16, 28, 21, RECOMPENSA)]
    for i, (x0, y0, x1, y1, col) in enumerate(hojas):
        c.rect(x0, y0, x1, y1, mezclar(CREMA, PARED_2, 0.25))
        c.rect(x0, y0, x1, y0, CREMA)
        c.rect(x1, y0 + 1, x1, y1, mezclar(CREMA, PARED_2, 0.5))
        for y in range(y0 + 2, y1 - 1, 2):
            c.rect(x0 + 1, y, x1 - 2 - (y % 3), y, mezclar(CREMA, PARED_2, 0.6))
        c.px(x0 + 1, y1 - 1, col); c.px(x0 + 2, y1 - 1, oscuro(col, 0.3))
        c.px((x0 + x1) // 2, y0, PELIGRO if i % 2 else BITS)          # chincheta
    c.contorno()
    L.pegar(c)
    # un contrato nuevo parpadea
    if f == 1:
        L.rect(21, 16, 28, 16, AVISO)
        L.px(29, 15, AVISO)
    return L


# ================================================================ buzón 16×24
def buzon(estado):
    """estado: vacio | carta (bandera levantada + sobre asomando)."""
    L = _L(16, 24)
    c = _L(16, 24)
    c.rect(7, 13, 8, 22, MADERA[1]); c.rect(7, 13, 7, 22, MADERA[2])
    c.rect(4, 22, 11, 22, MADERA[0])
    # caja redondeada azul correo
    m = m_rect(16, 24, 2, 6, 13, 13) | m_elipse(16, 24, 8, 6.5, 6, 3)
    sombrear(c, m, AZ := R(BITS, 0.62, 0.5), luz=1, sombra=1, fondo=1)
    c.rect(3, 9, 12, 9, AZ[1])
    c.rect(4, 11, 7, 11, FONDO)                      # ranura
    # bandera lateral
    if estado == 'carta':
        c.rect(13, 3, 13, 9, METAL[2]); c.rect(14, 3, 15, 5, AVISO); c.px(14, 3, claro(AVISO, 0.4))
        c.mapa(["eeee", "eDee"], {'e': TINTA, 'D': DATOS}, 4, 9)
    else:
        c.rect(13, 8, 13, 10, METAL[2]); c.rect(14, 10, 15, 10, oscuro(AVISO, 0.4))
    c.contorno()
    L.pegar(c)
    return L


# ================================================================ altar/consola de la abuela 24×32
def altar_abuela(f):
    L = _L(24, 32)
    c = _L(24, 32)
    BE = [mezclar(PARED_2, CREMA, t) for t in (0.22, 0.42, 0.62, 0.84)]
    LANA = R(EPICO, 0.62, 0.45)
    # mesa-consola con patas torneadas
    caja_sombreada(c, 1, 14, 22, 18, BE)
    for x in (3, 19):
        caja_sombreada(c, x, 19, x + 1, 30, MADERA)
    c.rect(2, 30, 21, 30, MADERA[0])
    # tapete de ganchillo violeta colgando
    for x in range(2, 22):
        if x % 3 != 1:
            c.px(x, 19, LANA[2])
        if x % 3 == 0:
            c.px(x, 20, LANA[1])
    # monitor fósforo ámbar con texto COBOL
    caja_sombreada(c, 4, 3, 17, 13, BE)
    c.rect(6, 5, 15, 11, oscuro(AMBAR, 0.82))
    for i, y in enumerate((6, 8, 10)):
        w = [7, 5, 8][(i + f) % 3]
        c.rect(7, y, 6 + w, y, AMBAR if i != 1 else claro(AMBAR, 0.3))
    c.px(15, 10, AMBAR if f % 2 == 0 else oscuro(AMBAR, 0.5))
    # carrete de cinta a la derecha
    m = m_elipse(24, 32, 20, 10, 3, 3)
    sombrear(c, m, METAL)
    c.px(19, 9, TINTA); c.px(20, 10, FONDO)
    # taza humeante y ovillo
    caja_sombreada(c, 1, 11, 3, 13, R(ROSA, 0.6, 0.4))
    elipse_sombreada(c, 20, 13.5, 2, 1.5, LANA)
    c.contorno()
    L.pegar(c)
    L.px(2, 9 - (f % 2), alfa(TINTA, 150)); L.px(1 + (f % 2), 7, alfa(TINTA, 100))
    L.px(22, 15, LANA[2]); L.px(23, 17, LANA[2])          # hilo del ovillo
    return L


# ================================================================ jardín de píxeles 48×32 (5 etapas)
def jardin(etapa):
    L = _L(48, 32)
    c = _L(48, 32)
    # jardinera de madera con tierra de datos
    caja_sombreada(c, 1, 22, 46, 30, MADERA, fondo=1)
    c.rect(3, 22, 44, 24, mezclar(PARED_1, RECOMPENSA, 0.12))
    for x in range(4, 44, 3):
        c.px(x, 23, mezclar(PARED_1, RECOMPENSA, 0.3))
    for x in (2, 45):
        c.px(x, 26, MADERA[3])
    c.contorno()
    L.pegar(c)
    p = _L(48, 32)
    hoja = R(RECOMPENSA, 0.62, 0.45)
    tallo = oscuro(RECOMPENSA, 0.45)
    xs = [8, 17, 25, 33, 41]
    for i, x in enumerate(xs):
        h = max(0, min(etapa * 4 - (i % 3), 4 + etapa * 3)) if etapa else 0
        if etapa == 0:
            p.px(x, 21, hoja[1])       # semillas
            continue
        h = [0, 3, 7, 11, 15][etapa] - (i % 2) * 2
        for y in range(21 - h, 22):
            p.px(x, y, tallo)
        # hojas cuadradas (píxeles) alternas
        for k, y in enumerate(range(20, 21 - h, -3)):
            lado = -1 if (k + i) % 2 else 1
            p.mapa(["ll", "lL"] if lado > 0 else ["ll", "Ll"], {'l': hoja[2], 'L': hoja[3]}, x + (1 if lado > 0 else -2), y - 1)
        # flor/bit en la punta (etapas 3-4)
        if etapa >= 3:
            col = [JUGADOR, DATOS, MENTA, ROSA, BITS][i]
            p.mapa([".c.", "cwc", ".c."], {'c': col, 'w': TINTA}, x - 1, 21 - h - 2)
        if etapa == 4 and i % 2 == 0:
            p.mapa([".c.", "ccc", ".c."], {'c': claro(RECOMPENSA, 0.3)}, x + 2, 21 - h + 3)
    p.contorno()
    L.pegar(p)
    if etapa == 4:     # luciérnagas de datos
        for (x, y) in ((4, 4), (21, 2), (37, 5), (45, 10)):
            L.px(x, y, RECOMPENSA)
    return L


# ================================================================ telescopio / mirador 24×32
def telescopio(f):
    L = _L(24, 32)
    c = _L(24, 32)
    # trípode
    for (x1, col) in ((5, METAL[1]), (19, METAL[2]), (12, METAL[3])):
        for (x, y) in puntos_linea(12, 18, x1, 30):
            c.px(x, y, col)
    c.rect(10, 16, 13, 19, METAL[2]); c.rect(10, 16, 13, 16, METAL[3])
    # tubo inclinado con anillos dorados
    tubo = m_poli(24, 32, [(3, 12), (19, 3), (21, 7), (5, 16)])
    sombrear(c, tubo, [mezclar(PARED_2, AZUL, t) for t in (0.1, 0.25, 0.42, 0.62)], luz=1, sombra=1)
    for (x0, y0) in ((7, 11), (14, 7)):
        for (x, y) in puntos_linea(x0, y0, x0 + 2, y0 + 4):
            if tubo[y, x]:
                c.px(x, y, ORO_ := R(DATOS, 0.6, 0.55)[2])
    # lente
    c.rect(20, 3, 22, 7, METAL[1]); c.px(22, 4, JUGADOR_BRILLO if f == 0 else JUGADOR); c.px(22, 5, JUGADOR)
    # ocular
    c.rect(1, 13, 3, 15, METAL[1])
    c.contorno()
    L.pegar(c)
    if f == 0:
        L.px(23, 1, JUGADOR_BRILLO)
    return L


# ================================================================ cartel NUEVO 24×12 (2f)
def cartel_nuevo(f):
    L = _L(24, 12)
    c = _L(24, 12)
    col = RECOMPENSA
    poli_sombreado(c, [(2, 1), (21, 1), (23, 5), (21, 9), (2, 9), (0, 5)], [oscuro(col, 0.7), oscuro(col, 0.55), oscuro(col, 0.45), oscuro(col, 0.3)])
    texto35(c, 3, 3, 'NUEVO', col if f == 0 else TINTA)
    c.contorno(oscuro(col, 0.85))
    L.pegar(c)
    c2 = _L(24, 12)
    c2.a[:] = L.a
    if f == 0:
        for (x, y) in ((1, 0), (22, 10)):
            c2.px(x, y, claro(col, 0.5))
    else:
        for (x, y) in ((23, 0), (0, 10)):
            c2.px(x, y, claro(col, 0.5))
    c2.px(11, 11, oscuro(col, 0.5)); c2.px(12, 11, oscuro(col, 0.5))
    return c2


# ================================================================ baldosas del huevo de pascua 16×16
def baldosa_huevo(encendida, n=0):
    L = _L(16, 16)
    base = mezclar(SUELO, PARED_2, 0.5)
    L.rect(0, 0, 15, 15, base)
    L.rect(1, 1, 14, 14, mezclar(base, REJILLA, 0.6))
    L.rect(0, 0, 15, 0, REJILLA); L.rect(0, 0, 0, 15, REJILLA)
    L.rect(15, 1, 15, 15, FONDO); L.rect(1, 15, 15, 15, FONDO)
    col = [JUGADOR, MAGENTA, AMBAR, RECOMPENSA, DATOS][n % 5]
    # huevo de píxeles grabado en el centro
    huevo = ["..oo..", ".oooo.", "oowooo", "oooooo", "oooooo", ".oooo."]
    if encendida:
        L.rect(2, 2, 13, 13, oscuro(col, 0.7))
        L.mapa(huevo, {'o': col, 'w': TINTA}, 5, 5)
        L.rect(1, 1, 14, 1, col); L.rect(1, 1, 1, 14, col)
        L.rect(14, 2, 14, 14, oscuro(col, 0.4)); L.rect(2, 14, 14, 14, oscuro(col, 0.4))
    else:
        L.mapa(huevo, {'o': mezclar(REJILLA, col, 0.18), 'w': mezclar(REJILLA, col, 0.4)}, 5, 5)
    return L


# ================================================================ nodo a proteger 24×24 (4f)
def nodo_proteger(f, danado=False):
    L = _L(24, 24)
    c = _L(24, 24)
    caja_sombreada(c, 3, 17, 20, 21, METAL, fondo=1)
    c.rect(5, 19, 18, 19, oscuro(JUGADOR, 0.5))
    for x in range(5, 19, 3):
        c.px(x + (f % 3), 19, JUGADOR)
    # núcleo cristalino aliado (cian) que late
    cy = 10 + [0, -1, -1, 0][f]
    m = m_poli(24, 24, [(12, cy - 7), (17, cy), (12, cy + 7), (7, cy)])
    sombrear_vol(c, m, CIAN if not danado else R(AVISO, 0.6, 0.4))
    c.px(10, cy - 3, TINTA); c.px(11, cy - 4, TINTA)
    c.contorno()
    L.pegar(c)
    # anillo de escudo orbitando
    for i in range(10):
        a = math.radians(i * 36 + f * 9)
        x, y = 11.5 + math.cos(a) * 10, cy + math.sin(a) * 3.5
        if math.sin(a) > -0.2 or True:
            L.px(int(round(x)), int(round(y)), JUGADOR_BRILLO if i % 3 == 0 else alfa(JUGADOR, 200))
    return L


# ================================================================ registro
def generar(M):
    for z in ('zona1', 'zona2', 'zona3', 'hub'):
        sid = 'pared_grieta_' + z
        M.anim(sid, 'quieto', [pared_grieta(z, 0), pared_grieta(z, 0), pared_grieta(z, 0), pared_grieta(z, 1)], 3, True,
               'objetos', extra={'nota': 'overlay sobre la pieza de pared con cara (pared_0..7 del atlas); el 4.º '
                                        'fotograma es el parpadeo ocasional'}, cat='objetos')
        M.anim(sid, 'romper', [pared_grieta(z, 0, k) for k in range(4)], 12, False, 'objetos', cat='objetos')
        # vista previa (solo hoja): overlay sobre la pared real
        A, piezas, P = MT.atlas(z)
        ai = A.img()
        r = piezas['pared_5'] if 'pared_5' in piezas else piezas['pared_0']
        base = ai.crop((r[0], r[1], r[0] + 16, r[1] + 16))
        prev = []
        for fr in [pared_grieta(z, 0), pared_grieta(z, 1)] + [pared_grieta(z, 0, k) for k in range(4)]:
            im = base.copy(); im.alpha_composite(fr.img()); prev.append(im)
        M.ver('objetos', 'prev_' + z, prev)
    M.anim('terminal_hackeo', 'apagada', [terminal('apagada')], 1, False, 'objetos', cat='objetos')
    M.anim('terminal_hackeo', 'activa', [terminal('activa', i) for i in range(4)], 8, True, 'objetos', cat='objetos')
    M.anim('terminal_hackeo', 'usada', [terminal('usada')], 1, False, 'objetos', cat='objetos')
    M.anim('llave', 'default', [llave(i) for i in range(4)], 8, True, 'objetos', cat='objetos')
    M.anim('llave_hud', 'llena', [llave_hud(True)], 1, False, 'ui', tipo='ui', cat='objetos')
    M.anim('llave_hud', 'vacia', [llave_hud(False)], 1, False, 'ui', tipo='ui', cat='objetos')
    for tipo in ('normal', 'cerradura'):
        sid = 'cofre' if tipo == 'normal' else 'cofre_cerradura'
        M.anim(sid, 'cerrado', [_cofre(tipo, 0)], 1, False, 'objetos', cat='objetos')
        M.anim(sid, 'abriendo', [_cofre(tipo, k) for k in (1, 2, 3)], 10, False, 'objetos', cat='objetos')
        M.anim(sid, 'abierto', [_cofre(tipo, 3)], 1, False, 'objetos', cat='objetos')
    M.anim('cofre_trampa', 'cerrado', [_cofre('trampa', 0)], 1, False, 'objetos', cat='objetos')
    M.anim('cofre_trampa', 'dientes', [_cofre('trampa', 4), _cofre('trampa', 5)], 8, True, 'objetos',
           extra={'nota': 'cerrado = idéntico a cofre normal; al acercarse pasa a "dientes" y se convierte en Glitch élite'},
           cat='objetos')
    M.anim('boveda', 'cerrada', [boveda(0)], 1, False, 'objetos', cat='objetos')
    M.anim('boveda', 'abriendo', [boveda(k) for k in (1, 2, 3, 4)], 8, False, 'objetos', cat='objetos')
    M.anim('boveda', 'abierta', [boveda(5)], 1, False, 'objetos', cat='objetos')
    M.anim('altar_corrupto', 'default', [altar_corrupto(i) for i in range(4)], 6, True, 'objetos', cat='objetos')
    for s in SERIES:
        M.anim('fragmento_' + s, 'default', [fragmento(s, i) for i in range(4)], 6, True, 'objetos', cat='objetos')
    M.anim('pedestal_lore', 'default', [pedestal_lore(i) for i in range(4)], 4, True, 'objetos', cat='objetos')
    M.anim('maniqui', 'quieto', [maniqui(0)], 1, False, 'objetos', cat='objetos')
    M.anim('maniqui', 'golpeado', [maniqui(k) for k in (1, 2, 3)], 14, False, 'objetos', cat='objetos')
    M.anim('tablon_contratos', 'default', [tablon(0), tablon(0), tablon(1)], 3, True, 'objetos', cat='objetos')
    M.anim('buzon', 'vacio', [buzon('vacio')], 1, False, 'objetos', cat='objetos')
    M.anim('buzon', 'carta', [buzon('carta')], 1, False, 'objetos', cat='objetos')
    M.anim('altar_abuela', 'default', [altar_abuela(i) for i in range(2)], 2, True, 'objetos', cat='objetos')
    M.anim('jardin', 'etapas', [jardin(e) for e in range(5)], 1, False, 'objetos',
           extra={'nota': 'un fotograma por etapa (0 = semillas ... 4 = florecido); elegir con frame'}, cat='objetos_grandes')
    M.anim('telescopio', 'default', [telescopio(0), telescopio(1)], 2, True, 'objetos', cat='objetos')
    M.anim('cartel_nuevo', 'default', [cartel_nuevo(0), cartel_nuevo(1)], 3, True, 'objetos', cat='objetos')
    M.anim('baldosa_huevo', 'apagada', [baldosa_huevo(False, n) for n in range(5)], 1, False, 'objetos',
           extra={'nota': '5 variantes de color (frame = orden de la secuencia 0..4)'}, cat='objetos')
    M.anim('baldosa_huevo', 'encendida', [baldosa_huevo(True, n) for n in range(5)], 1, False, 'objetos', cat='objetos')
    M.anim('nodo_proteger', 'default', [nodo_proteger(i) for i in range(4)], 6, True, 'objetos', cat='objetos')
    M.anim('nodo_proteger', 'danado', [nodo_proteger(i, True) for i in range(4)], 10, True, 'objetos', cat='objetos')
