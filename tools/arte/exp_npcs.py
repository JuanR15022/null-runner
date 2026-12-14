"""NPCs escondidos (GDD §14.4): El Cartero, Abuela COBOL, 404 y Kernel Pánico (24×32, quieto 4f, miran a la derecha),
sus retratos 96×96 (+ _habla) y el gato de píxeles del hub (16×16)."""
import math

from exp_base import *  # noqa: F401,F403
from pers_enemigos import _poli, _rect, _bola
from pers_retratos import montar, capa, poli, elip, _ondas

S = 96
AZ = R(BITS, 0.62, 0.5)            # azul correo (gorra del cartero)
BSOD = R(AZUL, 0.6, 0.45)          # pantalla azul de Kernel Pánico
LANA = R(EPICO, 0.62, 0.45)        # chal de la abuela
BEIGE = [mezclar(PARED_2, CREMA, t) for t in (0.22, 0.42, 0.62, 0.84)]
ORO = R(DATOS, 0.6, 0.55)
G = GRIS
GO = GRIS_OSC
ACENTO = {'cartero': BITS, 'abuela_cobol': EPICO, 'cuatro_cero_cuatro': COMUN, 'kernel_panico': AZUL}


# ================================================================ EL CARTERO: paquete con patas y gorra
def cartero(f):
    L = Lienzo(24, 32)
    bob = [0, 0, -1, -1][f]
    cx = 11
    pi = Lienzo(24, 32)                      # patitas finas con zapatones
    paso = [0, 1, 0, -1][f]
    for x0, r in ((cx - 3, GO), (cx + 3, G)):
        pi.rect(x0, 25, x0, 29, r[1]); pi.px(x0, 25, r[2])
        pi.rect(x0 - 1, 30, x0 + 2, 30, r[1]); pi.px(x0 + 2, 30, r[2]); pi.px(x0 - 1, 30, r[0])
    pi.contorno()
    L.pegar(pi)
    c = Lienzo(24, 32)
    y0 = 12 + bob
    # caja: tapa (vista desde arriba) + cara frontal + cara lateral derecha en sombra
    _poli(c, [(cx - 7, y0 + 2), (cx - 4, y0), (cx + 8, y0), (cx + 6, y0 + 2)], [CARTON[1], CARTON[2], CARTON[3], claro(CARTON[3], 0.3)])
    _rect(c, cx - 7, y0 + 3, cx + 5, y0 + 13, CARTON, luz=1, sombra=0)
    _poli(c, [(cx + 6, y0 + 3), (cx + 8, y0 + 1), (cx + 8, y0 + 11), (cx + 6, y0 + 13)], [CARTON[0], CARTON[0], CARTON[1], CARTON[1]])
    c.rect(cx - 7, y0 + 2, cx + 6, y0 + 2, CARTON[0])
    # solapa que se levanta un poco (respiración)
    if f in (2, 3):
        c.rect(cx - 5, y0 - 1, cx + 2, y0 - 1, CARTON[3]); c.px(cx + 3, y0 - 1, CARTON[2])
    # cinta de embalar vertical
    for y in range(y0, y0 + 14):
        if c.lleno(cx - 1, y):
            c.px(cx - 1, y, mezclar(CARTON[3], TINTA, 0.35)); c.px(cx, y, mezclar(CARTON[2], TINTA, 0.25))
    # etiqueta de envío con código de barras
    c.rect(cx - 6, y0 + 8, cx - 2, y0 + 12, TINTA)
    c.rect(cx - 6, y0 + 8, cx - 2, y0 + 8, AZ[2])
    for x in range(cx - 6, cx - 1):
        if x % 2 == 0 or x == cx - 3:
            c.px(x, y0 + 11, FONDO)
    c.px(cx - 5, y0 + 10, AZ[1]); c.px(cx - 4, y0 + 10, AZ[1])
    # ojos (en la cara frontal) y boquita
    parp = f == 3
    for ex in (cx + 1, cx + 4):
        if parp:
            c.px(ex, y0 + 6, CARTON[0]); c.px(ex - 1, y0 + 6, CARTON[0])
        else:
            c.px(ex - 1, y0 + 5, FONDO); c.px(ex, y0 + 5, TINTA); c.px(ex - 1, y0 + 6, FONDO); c.px(ex, y0 + 6, FONDO)
    c.px(cx + 2, y0 + 8, CARTON[0]); c.px(cx + 3, y0 + 8, CARTON[0])
    c.contorno()
    L.pegar(c)
    # gorra de correos (azul) con visera hacia la derecha e insignia de sobre
    g = Lienzo(24, 32)
    gy = y0 - 5
    g.mapa([
        "..aaaaa....",
        ".aAAAAaa...",
        "aAAwAAAaa..",
        "aaaaaaaaabb",
    ], {'a': AZ[1], 'A': AZ[2], 'w': TINTA, 'b': AZ[3]}, cx - 4, gy)
    g.px(cx - 1, gy + 2, DATOS); g.px(cx, gy + 2, DATOS)
    g.contorno()
    L.pegar(g)
    # bracito con un sobre (se mueve)
    b = Lienzo(24, 32)
    ay = y0 + 7 + [0, 0, 1, 0][f]
    b.linea(cx + 7, y0 + 6, cx + 9, ay, CARTON[1])
    b.mapa(["eeee", "eDEe", "eeee"], {'e': TINTA, 'E': GO[2], 'D': DATOS}, cx + 9, ay - 1)
    b.contorno()
    L.pegar(b)
    return L


# ================================================================ ABUELA COBOL: mainframe bajito y ancho con chal y gafas
def _carrete(L, cx, cy, r, fase, rr=BEIGE):
    m = m_elipse(L.w, L.h, cx, cy, r, r)
    sombrear(L, m, [GO[0], GO[1], GO[2], GO[3]])
    L.a[m_elipse(L.w, L.h, cx, cy, r - 1, r - 1)] = mezclar(PARED_2, AMBAR, 0.35)   # cinta enrollada
    for i in range(3):
        a = math.radians(i * 120 + fase * 30)
        L.px(int(round(cx - 0.5 + math.cos(a) * (r - 1.5))), int(round(cy - 0.5 + math.sin(a) * (r - 1.5))), rr[3])
    L.px(int(cx - 0.5), int(cy - 0.5), TINTA)


def abuela_cobol(f):
    L = Lienzo(24, 32)
    resp = [0, 0, 1, 1][f]
    cx = 11
    c = Lienzo(24, 32)
    # ruedecitas
    for x in (cx - 7, cx + 6):
        c.rect(x, 29, x + 1, 30, GO[1]); c.px(x, 29, GO[2])
    # armario ancho
    y0 = 13 + resp
    _rect(c, cx - 9, y0, cx + 9, 28, BEIGE, luz=1, sombra=1, fondo=1)
    c.rect(cx - 8, 27, cx + 8, 27, BEIGE[0])
    # dos carretes de cinta magnética que giran
    c.rect(cx - 8, y0 + 5, cx + 8, y0 + 13, mezclar(PARED_1, BEIGE[0], 0.5))          # ventana de cintas
    _carrete(c, cx - 4, y0 + 9, 3.1, f)
    _carrete(c, cx + 5, y0 + 9, 3.1, f + 1)
    c.rect(cx - 8, y0 + 5, cx + 8, y0 + 5, BEIGE[0])   # cinta entre carretes
    # panel de lucecitas abajo
    for i, x in enumerate(range(cx - 7, cx + 8, 2)):
        col = [AMBAR, RECOMPENSA, AMBAR, oscuro(AMBAR, 0.5)][(i + f) % 4]
        c.px(x, y0 + 14, col)
    # cabeza: módulo superior más estrecho con cara
    hy = y0 - 8
    _rect(c, cx - 6, hy, cx + 6, y0 - 1, BEIGE, luz=1, sombra=1)
    c.rect(cx - 5, hy + 2, cx + 5, y0 - 2, mezclar(BEIGE[2], BEIGE[1], 0.5))
    # gafas redondas grandes (montura oscura, cristal con brillo)
    for gx in (cx - 1, cx + 3):
        c.mapa([".mm.", "mlLm", "mllm", ".mm."], {'m': GO[0], 'l': mezclar(BEIGE[1], LANA[3], 0.3), 'L': TINTA}, gx - 1, hy + 2)
        if f != 3:
            c.px(gx + 1, hy + 4, FONDO)
        else:
            c.px(gx, hy + 4, GO[0]); c.px(gx + 1, hy + 4, GO[0])
    c.px(cx + 2, hy + 3, GO[0])
    c.px(cx + 1, hy + 7, BEIGE[0]); c.px(cx + 2, hy + 7, BEIGE[0]); c.px(cx + 3, hy + 7, BEIGE[0])   # sonrisa
    # moño de cable gris en la cabeza
    c.mapa([".ggg.", "gGGgg", ".ggg."], {'g': G[2], 'G': G[3]}, cx - 3, hy - 3)
    c.px(cx - 1, hy - 1, G[1])
    c.contorno()
    L.pegar(c)
    # chal de punto sobre los hombros (violeta) con flecos
    ch = Lienzo(24, 32)
    m = m_poli(24, 32, [(cx - 10, y0 + 2), (cx - 8, y0 - 1), (cx + 8, y0 - 1), (cx + 10, y0 + 2), (cx + 4, y0 + 3),
                        (cx, y0 + 5), (cx - 4, y0 + 3)])
    sombrear(ch, m, LANA, luz=1, sombra=1)
    for x in range(cx - 9, cx + 10):
        y = y0 + 1
        if m[y, x] and (x + y) % 3 == 0:
            ch.px(x, y, LANA[3])
        if m[y + 2, x] and (x + y) % 3 == 1:
            ch.px(x, y + 2, LANA[1])
    for (x, y) in ((cx - 9, y0 + 3), (cx - 7, y0 + 4), (cx + 7, y0 + 4), (cx + 9, y0 + 3), (cx, y0 + 6)):
        ch.px(x, y + (1 if f % 2 and x < cx else 0), LANA[2])
    ch.px(cx, y0 + 3, DATOS)     # broche
    ch.contorno()
    L.pegar(ch)
    return L


# ================================================================ 404: silueta a medio dibujar con huecos y '?'
def cuatro_cero_cuatro(f):
    L = Lienzo(24, 32)
    bob = [0, -1, -1, 0][f]
    cx = 11
    # silueta: capucha + cuerpo largo (como un 'personaje por defecto' sin terminar)
    m = (m_elipse(24, 32, cx + 0.5, 9 + bob, 5, 5) |
         m_poli(24, 32, [(cx - 4, 13 + bob), (cx + 5, 13 + bob), (cx + 6, 27), (cx - 5, 27)]))
    # cuadros de transparencia (tablero) dentro
    for y in range(32):
        for x in range(24):
            if m[y, x]:
                c = mezclar(PARED_2, COMUN, 0.22) if ((x // 2 + y // 2) % 2) else mezclar(PARED_2, COMUN, 0.08)
                L.px(x, y, alfa(c, 230))
    # partes "sin dibujar": huecos que cambian por fotograma
    huecos = [[(cx + 1, 17, 3, 3), (cx - 4, 22, 2, 2)], [(cx + 2, 18, 3, 2), (cx - 3, 23, 3, 2)],
              [(cx + 1, 17, 2, 3), (cx - 4, 21, 2, 3)], [(cx + 2, 16, 2, 4), (cx - 3, 22, 2, 2)]][f]
    for (x0, y0, w, h) in huecos:
        L.rect(x0, y0 + bob, x0 + w - 1, y0 + h - 1 + bob, (0, 0, 0, 0))
    # la parte de abajo se deshace en píxeles sueltos
    for y in range(24, 28):
        for x in range(24):
            if L.lleno(x, y) and (x * 3 + y * 5 + f) % (30 - y) < (y - 22):
                L.borrar(x, y)
    for (x, y) in ((cx - 4, 29), (cx + 2, 30), (cx + 5, 28), (cx - 1, 31)):
        L.px(x, y - (f % 2), alfa(COMUN, 200))
    # contorno a trazos (como selección de editor), borde iluminado arriba-izq
    d = dilatar(m) & ~m
    ys, xs = np.nonzero(d)
    for y, x in zip(ys, xs):
        if (x + y + f) % 4 < 3:
            L.px(x, y + (bob if y < 14 else 0), COMUN if (x < cx or y < 12) else oscuro(COMUN, 0.35))
    # cara: un '?' blanco grande
    L.mapa([".ww.", "w..w", "...w", "..w.", "..w.", "....", "..w."], {'w': TINTA}, cx, 6 + bob)
    if f in (1, 2):
        L.px(cx + 4, 7 + bob, alfa(TINTA, 120))
    return L


# ================================================================ KERNEL PÁNICO: capitán con bicornio de pantalla azul
def kernel_panico(f):
    L = Lienzo(24, 32)
    bob = [0, 0, 1, 1][f]
    cx = 11
    # capa ondeando detrás
    cp = Lienzo(24, 32)
    ond = [0, 1, 2, 1][f]
    _poli(cp, [(cx - 4, 14 + bob), (cx + 2, 14 + bob), (cx, 28), (cx - 5 - ond, 29), (cx - 7 - ond, 26)],
          R(mezclar(AZUL, PARED_1, 0.5), 0.6, 0.35))
    cp.contorno()
    L.pegar(cp)
    c = Lienzo(24, 32)
    # piernas con botas altas
    for x0, r in ((cx - 2, GO), (cx + 2, G)):
        c.rect(x0, 25, x0 + 1, 29, r[1]); c.px(x0, 25, r[2])
        c.rect(x0, 30, x0 + 2, 30, r[0])
    # casaca de capitán
    _poli(c, [(cx - 4, 14 + bob), (cx + 4, 14 + bob), (cx + 5, 25), (cx - 4, 25)], R(mezclar(AZUL, PARED_2, 0.55), 0.55, 0.35),
          luz=1, sombra=1)
    for y in (17, 19, 21, 23):                                  # botones dorados
        c.px(cx + 2, y + (bob if y < 20 else 0), ORO[2])
    c.rect(cx - 4, 22, cx + 4, 22, ORO[1])                       # fajín
    # charreteras doradas
    c.mapa(["ooo", "OoO"], {'o': ORO[2], 'O': ORO[1]}, cx - 5, 14 + bob)
    c.mapa(["ooo", "OoO"], {'o': ORO[3], 'O': ORO[2]}, cx + 3, 14 + bob)
    # cabeza: pantallita oscura con ojos dramáticos y bigote rizado
    hy = 8 + bob
    _rect(c, cx - 3, hy, cx + 4, hy + 5, G, luz=1, sombra=1)
    c.rect(cx - 2, hy + 1, cx + 3, hy + 4, INT := mezclar(PARED_1, FONDO, 0.3))
    c.px(cx + 1, hy + 2, TINTA); c.px(cx + 3, hy + 2, TINTA)        # ojos
    c.px(cx, hy + 1, TINTA); c.px(cx + 4, hy + 1, G[2])             # ceja levantada (dramático)
    c.mapa(["w.ww.w", ".ww.ww"], {'w': TINTA}, cx - 1, hy + 3)       # bigote
    c.contorno()
    L.pegar(c)
    # brazo alzado: señala al frente con un sable-cursor
    b = Lienzo(24, 32)
    ay = 13 + bob - [0, 1, 1, 0][f]
    b.linea(cx + 4, 16 + bob, cx + 7, ay, mezclar(AZUL, PARED_2, 0.55))
    b.px(cx + 8, ay, G[3])
    b.linea(cx + 9, ay - 1, cx + 12, ay - 4, TINTA)                  # sable
    b.px(cx + 8, ay - 1, ORO[2]); b.px(cx + 9, ay, ORO[2])
    b.contorno()
    L.pegar(b)
    # bicornio hecho de pantalla azul (BSOD) con ':(' y líneas de texto
    h = Lienzo(24, 32)
    ty = hy - 5
    h.mapa([
        ".....bbbbb.....",
        "...bbBBBBBbb...",
        "..bBBBBBBBBBb..",
        ".bBBBBBBBBBBBb.",
        "bBBddddddddBBb.",
        "bd..........db.",
    ], {'b': BSOD[1], 'B': BSOD[2], 'd': BSOD[0]}, cx - 6, ty - 1)
    h.px(cx - 4, ty + 1, BSOD[3]); h.px(cx - 3, ty, BSOD[3]); h.px(cx - 1, ty - 1, BSOD[3])
    h.mapa(["w.", "..", "w."], {'w': TINTA}, cx, ty + 1)            # ':('
    h.mapa([".w", "w.", ".w"], {'w': TINTA}, cx + 1, ty + 1) if False else h.mapa(["w", ".", "w"], {'w': TINTA}, cx - 1, ty + 1)
    h.px(cx + 1, ty + 1, TINTA); h.px(cx + 2, ty + 2, TINTA); h.px(cx + 2, ty + 3, TINTA)
    for x in range(cx + 3 + (f % 2), cx + 7, 2):
        h.px(x, ty + 3, claro(BSOD[2], 0.5))
    h.px(cx + 7, ty + 3, ORO[2])                                     # escarapela
    h.contorno()
    L.pegar(h)
    return L


# ================================================================ GATO de píxeles (16×16)
GATO_LEY = {'b': mezclar(PARED_2, COMUN, 0.25), 'l': mezclar(PARED_2, COMUN, 0.5), 'd': PARED_2,
            'e': DATOS, 'n': ROSA, 'c': JUGADOR, 'w': TINTA, 'k': mezclar(PARED_1, FONDO, 0.3),
            't': mezclar(PARED_2, COMUN, 0.25)}

GATO_SENTADO = [
    "................",
    "................",
    "..........l..l..",
    "..........ll.ll.",
    ".........llllll.",
    ".........lebbeb.",
    ".........bbbnbb.",
    "..........bbbb..",
    "........ccbcbb..",
    "...t...lbbbbb...",
    "..t...lbbbbbbd..",
    "..t..lbbbbbbbd..",
    "..t.lbbbbbbbbd..",
    "...tbbbdbbbdbd..",
    "....tbbdbbbddd..",
    "................",
]


def gato(anim, f):
    L = Lienzo(16, 16)
    if anim == 'sentado':
        filas = list(GATO_SENTADO)
        if f == 1:      # parpadeo + cola que se mueve
            filas[5] = ".........lkbbkb."
            filas[9] = "........lbbbbb.."
            filas[9] = "..t....lbbbbb..."
            filas[10] = ".t....lbbbbbbd.."
            filas[11] = ".t...lbbbbbbbd.."
            filas[12] = "..t.lbbbbbbbbd.."
        L.mapa(filas, GATO_LEY)
        L.contorno()
        return L
    if anim == 'caminar':
        cab = [
            "...........l..l.",
            "...........ll.ll",
            "...........lllll",
            "...........lebeb",
            "...........bbbnb",
            "...lllllllcbbbb.",
            "..lbbbbbbbbcbb..",
            "..bbbbbbbbbbbb..",
            "..dbbbbbbbbbbd..",
        ]
        bob = [0, 1, 0, 1][f]
        L.mapa(cab, GATO_LEY, 0, 4 + bob)
        cola = [["t.", ".t", ".t"], [".t", "t.", "t."], ["t.", "t.", ".t"], [".t", ".t", "t."]][f]
        L.mapa(cola, {'t': GATO_LEY['b']}, 0, 6 + bob)
        L.px(1, 9 + bob, GATO_LEY['b'])
        patas = [((3, 2), (5, 0), (10, 0), (12, 2)), ((3, 1), (5, 1), (10, 1), (12, 1)),
                 ((3, 0), (5, 2), (10, 2), (12, 0)), ((3, 1), (5, 1), (10, 1), (12, 1))][f]
        for (x, dx) in patas:
            for k in range(2):
                L.px(x + (dx - 1) * (k), 13 + k + bob - (1 if bob else 0), GATO_LEY['d'] if x in (3, 10) else GATO_LEY['b'])
        L.contorno()
        return L
    # dormido: hogaza enroscada con la cola alrededor; 'Z' sube
    resp = f
    filas = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "........l..l....",
        "........ll.ll...",
        "......lllllll...",
        "....llbbbbbbbl..",
        "...lbbbbbbbbkkd.",
        "..lbbbbbbbbbbbbd",
        "..tttttttbbbbbd.",
        "...ddddddddddd..",
        "................",
    ]
    if resp:
        filas[10] = "....lllbbbbbbl.."
        filas[9] = "......llllllll.."
    L.mapa(filas, GATO_LEY)
    L.contorno()
    z = [(3, 5), (5, 2)][f]
    L.mapa(["www", ".w.", "www"] if f else ["ww", "ww"], {'w': alfa(TINTA, 220)}, *z)
    return L


# ================================================================ RETRATOS 96×96

def _ojo_grande(L, cx, cy, r, mirar=(1, 0), parp=False, iris=None):
    m = m_elipse(S, S, cx, cy, r, r * 1.15)
    L.a[m] = TINTA
    borde_luz(L, m, mezclar(TINTA, COMUN, 0.5), 'abajo')
    if parp:
        L.a[m] = PARED_1
        L.rect(int(cx - r), int(cy), int(cx + r - 1), int(cy), FONDO)
        return
    pm = m_elipse(S, S, cx + mirar[0] * r * 0.35, cy + mirar[1] * r * 0.3, r * 0.55, r * 0.62)
    L.a[pm & m] = iris or FONDO
    L.px(int(cx + mirar[0] * r * 0.35 - r * 0.2), int(cy - r * 0.25), TINTA)
    L.px(int(cx + mirar[0] * r * 0.35 - r * 0.2) + 1, int(cy - r * 0.25), TINTA)


def r_cartero(habla):
    caja = capa()
    # cuerpo-caja visto de 3/4: cara frontal + lateral + tapa
    frente = poli([(12, 40), (66, 40), (66, 96), (12, 96)])
    sombrear_vol(caja, frente, CARTON, foco=(-0.6, -0.7))
    lado = poli([(66, 40), (84, 30), (84, 92), (66, 96)])
    caja.a[lado] = CARTON[1]
    borde_luz(caja, lado, CARTON[0], 'der')
    tapa = poli([(12, 40), (30, 30), (84, 30), (66, 40)])
    caja.a[tapa] = CARTON[3]
    caja.a[poli([(30, 30), (84, 30), (78, 33), (34, 33)])] = claro(CARTON[3], 0.25)
    # cinta de embalar
    caja.a[poli([(36, 40), (44, 40), (44, 96), (36, 96)])] = mezclar(CARTON[3], TINTA, 0.3)
    caja.a[poli([(37, 40), (39, 40), (39, 96), (37, 96)])] = mezclar(CARTON[3], TINTA, 0.5)
    caja.a[poli([(44, 30), (52, 30), (44, 40), (36, 40)])] = mezclar(CARTON[3], TINTA, 0.45)
    # pliegues/arrugas de cartón
    for (x0, y0, x1, y1) in ((14, 60, 22, 64), (58, 84, 64, 80), (70, 50, 80, 46)):
        caja.linea(x0, y0, x1, y1, CARTON[1])
    # etiqueta de envío (abajo-izquierda) con código de barras y flechas 'este lado arriba'
    caja.rect(15, 72, 34, 88, TINTA)
    caja.rect(15, 72, 34, 74, AZ[2])
    for x in range(16, 34):
        if (x * 7) % 5 < 3:
            caja.rect(x, 82, x, 87, FONDO)
    texto35(caja, 16, 76, 'NULL', AZ[1])
    for ax in (70, 76):
        caja.linea(ax, 62, ax, 70, CARTON[0]); caja.px(ax - 1, 63, CARTON[0]); caja.px(ax + 1, 63, CARTON[0])
    # cara: ojos grandes y boca
    _ojo_grande(caja, 46, 56, 6.5)
    _ojo_grande(caja, 60, 56, 6)
    caja.linea(40, 46, 50, 47, CARTON[0]); caja.linea(56, 47, 64, 46, CARTON[0])   # cejas
    if habla:
        caja.a[elip(53, 70, 5, 4)] = FONDO
        caja.a[elip(53, 72, 3, 1.6)] = ROSA
    else:
        caja.linea(49, 69, 52, 71, CARTON[0]); caja.linea(52, 71, 57, 69, CARTON[0])
    caja.contorno()
    # gorra de correos
    gorra = capa()
    copa = poli([(18, 32), (22, 14), (40, 6), (62, 8), (74, 18), (76, 32)])
    sombrear_vol(gorra, copa, AZ, foco=(-0.5, -0.6))
    banda = poli([(18, 30), (76, 30), (76, 35), (18, 35)])
    gorra.a[banda] = AZ[0]
    visera = poli([(56, 33), (92, 34), (88, 40), (56, 38)])
    gorra.a[visera] = AZ[1]
    borde_luz(gorra, visera, AZ[3], 'arriba')
    # insignia: sobre dorado
    gorra.rect(40, 16, 52, 24, ORO[2]); gorra.rect(40, 16, 52, 16, ORO[3])
    gorra.linea(40, 16, 46, 21, ORO[0]); gorra.linea(52, 16, 46, 21, ORO[0])
    gorra.contorno()
    return montar([caja, gorra])


def r_abuela(habla):
    cuerpo = capa()
    arm = poli([(4, 96), (8, 66), (88, 66), (92, 96)])
    sombrear_vol(cuerpo, arm, BEIGE, foco=(-0.6, -0.8))
    # carretes en el pecho
    for cxr in (20, 76):
        cuerpo.a[elip(cxr, 88, 12, 12)] = GO[1]
        cuerpo.a[elip(cxr, 88, 10, 10)] = mezclar(PARED_1, AMBAR, 0.25)
        cuerpo.a[elip(cxr, 88, 4, 4)] = BEIGE[1]
        cuerpo.a[elip(cxr, 88, 1.6, 1.6)] = TINTA
        for i in range(3):
            a = math.radians(i * 120 + 20)
            cuerpo.a[elip(cxr + math.cos(a) * 7, 88 + math.sin(a) * 7, 1.6, 1.6)] = BEIGE[3]
        borde_luz(cuerpo, elip(cxr, 88, 12, 12), GO[3], 'arriba')
    cuerpo.contorno()
    # cabeza: módulo con cara
    cab = capa()
    m = poli([(20, 22), (24, 18), (72, 18), (76, 22), (76, 64), (20, 64)])
    sombrear_vol(cab, m, BEIGE, foco=(-0.5, -0.6))
    cab.a[poli([(26, 26), (70, 26), (70, 60), (26, 60)])] = mezclar(BEIGE[2], BEIGE[1], 0.5)
    # rejilla de ventilación en la frente
    for x in range(30, 66, 3):
        cab.rect(x, 21, x + 1, 23, BEIGE[0])
    # gafas redondas
    for gx in (39, 59):
        cab.a[elip(gx, 40, 9, 8)] = GO[0]
        cab.a[elip(gx, 40, 7, 6)] = mezclar(BEIGE[1], LANA[3], 0.35)
        cab.a[elip(gx - 3, 37, 2, 1.5)] = TINTA
        if not habla:
            cab.a[elip(gx + 1, 41, 2.2, 2.4)] = FONDO
            cab.px(gx, 40, TINTA)
        else:
            cab.linea(gx - 2, 41, gx + 3, 40, FONDO)            # ojos sonrientes cerrados
            cab.px(gx - 3, 42, FONDO); cab.px(gx + 4, 41, FONDO)
    cab.rect(48, 38, 50, 39, GO[0])
    cab.linea(28, 38, 22, 36, GO[0]); cab.linea(68, 38, 74, 36, GO[0])
    # mejillas y boca
    cab.a[elip(32, 52, 3, 2)] = mezclar(BEIGE[2], ROSA, 0.35)
    cab.a[elip(64, 52, 3, 2)] = mezclar(BEIGE[2], ROSA, 0.35)
    if habla:
        cab.a[elip(49, 54, 5, 3.4)] = FONDO
        cab.rect(46, 52, 52, 52, BEIGE[3])
    else:
        cab.linea(43, 53, 46, 55, BEIGE[0]); cab.linea(46, 55, 52, 55, BEIGE[0]); cab.linea(52, 55, 55, 53, BEIGE[0])
    # lucecitas de estado
    for i, x in enumerate(range(30, 68, 5)):
        cab.px(x, 62, [AMBAR, RECOMPENSA, AMBAR][i % 3])
    cab.contorno()
    # moño de cable gris con agujas de tejer
    pelo = capa()
    mo = elip(48, 12, 13, 9)
    sombrear_vol(pelo, mo, [G[0], G[1], G[2], G[3]], foco=(-0.4, -0.5))
    for (x0, y0, x1, y1) in ((38, 10, 56, 8), (40, 14, 58, 13), (42, 18, 54, 17)):
        pelo.linea(x0, y0, x1, y1, G[1])
    pelo.linea(56, 2, 66, 16, ORO[2]); pelo.px(56, 2, ORO[3])
    pelo.contorno()
    # chal de punto violeta sobre los hombros con flecos
    chal = capa()
    mc = poli([(0, 70), (14, 60), (82, 60), (96, 70), (96, 80), (70, 76), (48, 92), (26, 76), (0, 80)])
    sombrear_vol(chal, mc, LANA, foco=(-0.5, -0.7))
    ys, xs = np.nonzero(mc)
    for y, x in zip(ys, xs):                       # punto en zigzag
        if (y % 6 == 2 and x % 4 < 2) or (y % 6 == 3 and x % 4 >= 2):
            chal.px(x, y, LANA[3] if y < 70 else LANA[1])
    for x in range(2, 94, 4):                      # flecos
        yb = 80 if x < 26 or x > 70 else int(76 + (48 - abs(x - 48)) * 16 / 22)
        chal.linea(x, yb, x, yb + 3, LANA[2])
    chal.a[elip(48, 78, 3, 3)] = ORO[2]            # broche
    chal.px(47, 77, ORO[3])
    chal.contorno()
    return montar([cuerpo, chal, cab, pelo])


def r_404(habla):
    fig = capa()
    m = (poli([(14, 96), (20, 76), (32, 68), (64, 68), (76, 76), (82, 96)]) | elip(48, 40, 22, 26))
    ys, xs = np.nonzero(m)
    for y, x in zip(ys, xs):
        a = (x // 4 + y // 4) % 2
        fig.px(x, y, mezclar(PARED_2, COMUN, 0.24 if a else 0.08))
    # mitad derecha 'sin dibujar': huecos rectangulares y píxeles sueltos
    for (x0, y0, x1, y1) in ((58, 24, 70, 34), (62, 50, 74, 58), (24, 80, 34, 92), (66, 78, 82, 88)):
        fig.rect(x0, y0, x1, y1, (0, 0, 0, 0))
    for i in range(0, 60, 7):
        fig.px(70 + (i * 3) % 18, 20 + i, (0, 0, 0, 0))
    # contorno a trazos de selección
    d = dilatar(m) & ~m
    ys, xs = np.nonzero(d)
    for y, x in zip(ys, xs):
        if (x + y) % 6 < 4:
            fig.px(x, y, COMUN if x < 48 else oscuro(COMUN, 0.3))
    # trazos a lápiz de boceto en el hombro
    for k in range(3):
        fig.linea(22 + k * 4, 84, 30 + k * 4, 74, mezclar(PARED_2, COMUN, 0.45))
    # nodos de edición (cuadraditos en los vértices)
    for (x, y) in ((26, 40), (70, 40), (48, 14), (20, 76), (76, 76)):
        fig.rect(x - 1, y - 1, x + 1, y + 1, TINTA)
        fig.px(x, y, PARED_1)
    # cara: '?' grande
    q = ["..wwww..", ".ww..ww.", ".ww..ww.", ".....ww.", "....ww..", "...ww...", "...ww...", "........", "...ww...",
         "...ww..."]
    dy = -1 if habla else 0
    for j, f_ in enumerate(q):
        for i, ch in enumerate(f_):
            if ch == 'w':
                fig.rect(36 + i * 3, 24 + j * 3 + dy, 38 + i * 3, 26 + j * 3 + dy, TINTA)
    if habla:      # el '?' se duplica desplazado (glitch) + puntos suspensivos
        for j, f_ in enumerate(q[:5]):
            for i, ch in enumerate(f_):
                if ch == 'w':
                    fig.px(36 + i * 3 + 4, 24 + j * 3 + 2, alfa(COMUN, 200))
        for k in range(3):
            fig.rect(40 + k * 6, 60, 41 + k * 6, 61, COMUN)
    texto35(fig, 6, 6, '404', oscuro(COMUN, 0.2))
    return montar([fig])


def r_kernel(habla):
    tron = capa()
    casaca = poli([(8, 96), (14, 76), (32, 68), (64, 68), (82, 76), (88, 96)])
    azul_osc = R(mezclar(AZUL, PARED_2, 0.55), 0.55, 0.35)
    sombrear_vol(tron, casaca, azul_osc, foco=(-0.5, -0.8))
    tron.a[poli([(40, 68), (56, 68), (52, 96), (44, 96)])] = PARED_1
    for y in (76, 84, 92):
        tron.a[elip(50, y, 2, 2)] = ORO[2]; tron.px(49, y - 1, ORO[3])
    # charreteras con flecos dorados
    for (x0, sgn) in ((12, 1), (84, -1)):
        tron.a[elip(x0 + sgn * 8, 74, 10, 4)] = ORO[2]
        borde_luz(tron, elip(x0 + sgn * 8, 74, 10, 4), ORO[3], 'arriba')
        for k in range(-8, 9, 2):
            tron.linea(x0 + sgn * 8 + k, 77, x0 + sgn * 8 + k, 81, ORO[1])
    tron.contorno()
    # cabeza-pantalla
    cab = capa()
    m = poli([(28, 34), (68, 34), (70, 38), (70, 66), (26, 66), (26, 38)])
    sombrear_vol(cab, m, G, foco=(-0.5, -0.6))
    pant = poli([(31, 38), (65, 38), (65, 62), (31, 62)])
    cab.a[pant] = mezclar(PARED_1, FONDO, 0.3)
    for y in range(39, 62, 3):
        for x in range(32, 65):
            if pant[y, x]:
                cab.px(x, y, mezclar(PARED_1, AZUL, 0.12))
    # ojos dramáticos (uno con ceja muy alzada)
    cab.rect(38, 45, 42, 48, TINTA); cab.rect(53, 45, 57, 48, TINTA)
    cab.rect(40, 46, 41, 47, FONDO); cab.rect(55, 46, 56, 47, FONDO)
    cab.linea(36, 42, 43, 43, TINTA); cab.linea(52, 41, 59, 38, TINTA)
    # bigote rizado
    for sgn in (-1, 1):
        cx0 = 48 + sgn * 6
        cab.linea(48, 53, cx0, 52, TINTA); cab.linea(cx0, 52, cx0 + sgn * 4, 54, TINTA)
        cab.px(cx0 + sgn * 5, 53, TINTA); cab.px(cx0 + sgn * 5, 52, TINTA)
        cab.linea(48, 54, cx0, 53, TINTA)
    if habla:
        cab.a[elip(48, 58, 4, 2.5)] = TINTA
        cab.a[elip(48, 58.5, 2.5, 1.2)] = FONDO
    else:
        cab.linea(45, 58, 51, 58, COMUN)
    cab.contorno()
    # bicornio BSOD
    hat = capa()
    ys_, xs_ = np.mgrid[0:S, 0:S]
    hm = (elip(48, 38, 36, 32) & (ys_ <= 36)) | poli([(2, 44), (12, 28), (24, 36)]) | poli([(94, 44), (84, 28), (72, 36)])
    sombrear_vol(hat, hm, BSOD, foco=(-0.5, -0.6))
    hat.a[(elip(48, 38, 36, 32) & (ys_ > 32) & (ys_ <= 36))] = BSOD[0]
    hat.a[poli([(2, 44), (8, 38), (10, 40)]) | poli([(94, 44), (88, 38), (86, 40)])] = BSOD[1]
    # texto de pantalla azul
    texto35(hat, 36, 12, ':(', TINTA)
    for (x0, y0, w) in ((26, 20, 34), (20, 24, 50), (18, 28, 24), (48, 28, 26)):
        for x in range(x0, x0 + w):
            if hm[y0, x] and (x // 4) % 3 != 2:
                hat.px(x, y0, claro(BSOD[2], 0.55))
    # escarapela dorada y pluma
    hat.a[elip(70, 22, 4, 4)] = ORO[2]
    hat.a[elip(70, 22, 2, 2)] = ORO[0]
    hat.px(69, 20, ORO[3])
    hat.contorno()
    return montar([tron, cab, hat])


RETRATOS = {'cartero': r_cartero, 'abuela_cobol': r_abuela, 'cuatro_cero_cuatro': r_404, 'kernel_panico': r_kernel}
NPCS = {'cartero': cartero, 'abuela_cobol': abuela_cobol, 'cuatro_cero_cuatro': cuatro_cero_cuatro,
        'kernel_panico': kernel_panico}


def generar(M):
    for nid, fn in NPCS.items():
        M.anim(nid, 'quieto', [fn(i) for i in range(4)], 5, True, 'npcs/' + nid, tipo='npc', archivo='quieto.png',
               cat='npcs')
        M.d['sprites'][nid]['sombra'] = 'res://assets/sprites/personajes/sombra_%d.png' % (24 if nid == 'abuela_cobol' else 16)
        M.d['sprites'][nid]['acento'] = '#%02x%02x%02x' % ACENTO[nid][:3]
    for anim, n, fps in (('sentado', 2, 2), ('caminar', 4, 8), ('dormido', 2, 1)):
        M.anim('gato', anim, [gato(anim, i) for i in range(n)], fps, True, 'npcs/gato', tipo='npc', archivo=anim + '.png',
               cat='npcs')
    rets = []
    for rid, fn in RETRATOS.items():
        a, b = fn(False), fn(True)
        pa, pb = os.path.join(DIR_RET, rid + '.png'), os.path.join(DIR_RET, rid + '_habla.png')
        guardar_png(a, pa); guardar_png(b, pb)
        M.d['retratos'][rid] = {'normal': res(pa), 'habla': res(pb), 'ancho': 96, 'alto': 96}
        M.ver('retratos', rid, [a, b])
