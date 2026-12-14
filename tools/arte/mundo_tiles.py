"""Tiles 16x16 por ambiente (zona1, zona2, zona3, hub), puertas 32x32 y portal del hub."""
import math
from mundo_base import *

AMBAR = ZONA[3][0]
CREMA = ZONA[3][1]
AMBIENTES = ['zona1', 'zona2', 'zona3', 'hub']


def pal(z):
    tinte_pared = None
    if z == 'hub':
        a, b, tinte, t = AMBAR, AVISO, AVISO, 0.08
    else:
        n = int(z[-1])
        a, b = ZONA[n]
        tinte, t = (a if n == 3 else b), 0.06
        if n == 3:
            tinte_pared = CREMA
    P = dict(a=a, b=b, z=z)
    tp = tinte_pared or tinte
    P['suelo'] = mezclar(SUELO, tinte, t)
    P['suelo_osc'] = mezclar(mezclar(SUELO, FONDO, 0.5), tinte, t * 0.6)
    P['rej'] = mezclar(REJILLA, tinte, t * 1.5)
    P['rej_luz'] = mezclar(P['rej'], a, 0.14)
    P['circ'] = mezclar(P['suelo'], a, 0.12)
    P['circ_nodo'] = mezclar(P['suelo'], a, 0.28)
    P['luz_suelo'] = mezclar(P['suelo'], a, 0.6)
    P['tapa'] = mezclar(PARED_2, tp, 0.24 if z == 'hub' else 0.20)
    P['tapa_luz'] = mezclar(P['tapa'], a, 0.38)
    P['tapa_med'] = mezclar(P['tapa'], P['tapa_luz'], 0.35)
    P['tapa_osc'] = mezclar(P['tapa'], FONDO, 0.35)
    P['cara'] = mezclar(mezclar(PARED_1, PARED_2, 0.5), tp, 0.14)
    P['cara_luz'] = mezclar(P['cara'], P['tapa'], 0.7)
    P['cara_osc'] = mezclar(PARED_1, FONDO, 0.4)
    P['neon'] = a
    P['neon_b'] = claro(a, 0.55)
    P['neon_osc'] = oscuro(a, 0.45)
    P['neon2'] = b
    P['metal'] = mezclar(mezclar(PARED_2, TINTA, 0.16), tp, 0.08)
    P['metal_luz'] = mezclar(P['metal'], TINTA, 0.25)
    P['metal_osc'] = mezclar(PARED_2, FONDO, 0.25)
    P['negro'] = CONTORNO
    if z == 'hub':  # luces cálidas tenues
        P['neon'] = mezclar(AMBAR, FONDO, 0.15)
        P['neon_osc'] = oscuro(AMBAR, 0.6)
    return P


# ----------------------------------------------------------------------------- suelo
def _juntas(t, P):
    t.rect(0, 0, 15, 15, P['suelo'])
    t.rect(0, 0, 15, 0, P['rej'])
    t.rect(0, 0, 0, 15, P['rej'])
    t.set(0, 0, P['rej_luz'])


def suelo(P, v):
    t = L(16, 16)
    _juntas(t, P)
    if v == 0:  # rejilla sutil con marca central
        for i in (7, 8):
            t.set(i, 8, P['rej']); t.set(8, i, P['rej'])
        t.set(4, 4, P['suelo_osc']); t.set(12, 12, P['suelo_osc'])
    elif v == 1:  # placa con remaches
        t.rect(2, 2, 13, 13, P['suelo'])
        t.rect(2, 2, 13, 2, P['rej']); t.rect(2, 2, 2, 13, P['rej'])
        t.rect(3, 13, 13, 13, P['suelo_osc']); t.rect(13, 3, 13, 13, P['suelo_osc'])
        for x, y in ((4, 4), (11, 4), (4, 11), (11, 11)):
            t.set(x, y, P['rej_luz']); t.set(x + 1, y + 1, P['suelo_osc'])
    elif v == 2:  # circuito
        c, n = P['circ'], P['circ_nodo']
        t.linea(1, 5, 5, 5, c); t.linea(5, 5, 9, 9, c); t.linea(9, 9, 9, 15, c)
        t.linea(12, 1, 12, 6, c); t.linea(12, 6, 14, 8, c); t.linea(14, 8, 15, 8, c)
        t.rect(3, 11, 5, 13, c); t.set(4, 12, P['suelo_osc'])
        t.linea(5, 11, 9, 11, c)
        t.set(5, 5, n); t.set(12, 1, n); t.set(9, 9, n)
    elif v == 3:  # rejilla de ventilación
        t.rect(3, 4, 12, 11, P['suelo_osc'])
        t.rect(3, 4, 12, 4, P['rej']); t.rect(3, 4, 3, 11, P['rej'])
        for y in (6, 8, 10):
            t.rect(5, y, 11, y, P['rej'])
        t.rect(4, 12, 12, 12, P['rej'])
    elif v == 4:  # placa gastada con tornillos y arañazos
        for x, y in ((2, 2), (13, 2), (2, 13), (13, 13)):
            t.set(x, y, P['rej'])
        t.linea(5, 9, 7, 11, P['rej']); t.linea(9, 4, 10, 5, P['rej'])
        t.set(11, 9, P['suelo_osc']); t.set(12, 9, P['suelo_osc'])
    elif v == 5:  # circuito con nodo encendido
        c = P['circ']
        t.linea(0, 11, 6, 11, c); t.linea(6, 11, 6, 4, c); t.linea(6, 4, 15, 4, c)
        t.linea(10, 4, 10, 1, c)
        t.rect(5, 10, 7, 12, P['circ_nodo'])
        t.set(6, 11, P['luz_suelo'])
        t.set(13, 4, P['circ_nodo'])
    return t


# ----------------------------------------------------------------------------- paredes
N_, E_, S_, W_ = 1, 2, 4, 8
TAPA_H = 6  # filas de tapa cuando la pared muestra cara frontal


def pared(P, m):
    """m = máscara de vecinos que también son pared: arriba=1, der=2, abajo=4, izq=8."""
    t = L(16, 16)
    cara = not (m & S_)
    yt = TAPA_H if cara else 16
    # tapa superior
    t.rect(0, 0, 15, yt - 1, P['tapa'])
    # textura de tapa: placas grandes con junta sutil
    if not cara:
        t.rect(0, 8, 15, 8, P['tapa_med'])
    for y in range(0, yt):
        if y % 8 == 3:
            t.set(7, y, P['tapa_osc'])
    if not (m & N_):
        t.rect(0, 0, 15, 0, CONTORNO); t.rect(0, 1, 15, 1, P['tapa_luz'])
    if not (m & W_):
        t.rect(0, 0, 0, yt - 1, CONTORNO); t.rect(1, 1 if not (m & N_) else 0, 1, yt - 1, P['tapa_luz'])
    if not (m & E_):
        t.rect(15, 0, 15, yt - 1, CONTORNO); t.rect(14, 1 if not (m & N_) else 0, 14, yt - 1, P['tapa_osc'])
    if not (m & N_) and not (m & W_):
        t.set(1, 1, P['neon_b'])  # brillo de esquina
    if cara:
        # labio frontal iluminado
        t.rect(0, yt - 1, 15, yt - 1, P['tapa_luz'])
        # cara frontal
        t.rect(0, yt, 15, 15, P['cara'])
        t.rect(0, yt, 15, yt, CONTORNO)
        t.rect(0, yt + 1, 15, yt + 1, P['cara_luz'])
        # paneles: costura vertical y rejillas
        t.rect(8, yt + 2, 8, 15, P['cara_osc'])
        for x in range(2, 6):
            t.set(x, yt + 3, P['cara_osc']); t.set(x, yt + 5, P['cara_osc'])
        t.set(11, yt + 3, P['neon_osc'])
        t.set(12, yt + 3, P['cara_osc'])
        if P['z'] == 'hub':
            # zócalo de madera/metal y un aplique de luz cálida por tile
            t.rect(0, 12, 15, 14, P['cara_osc'])
            t.rect(0, 12, 15, 12, P['cara_luz'])
            for x in range(1, 16, 5):
                t.set(x, 13, P['cara'])
            t.rect(11, yt + 2, 13, yt + 3, P['neon_osc'])
            t.rect(11, yt + 2, 13, yt + 2, P['neon'])
            t.set(12, yt + 4, P['neon_osc'])
            t.rect(0, 15, 15, 15, CONTORNO)
            if not (m & W_):
                t.rect(0, yt, 0, 15, CONTORNO); t.rect(1, yt + 1, 1, 14, P['cara_luz'])
            if not (m & E_):
                t.rect(15, yt, 15, 15, CONTORNO); t.rect(14, yt + 1, 14, 14, P['cara_osc'])
            return t
        # tira de neón
        t.rect(0, 13, 15, 13, P['neon'])
        t.rect(0, 12, 15, 12, P['cara_osc'])
        t.rect(0, 14, 15, 14, P['neon_osc'])
        t.rect(0, 15, 15, 15, CONTORNO)
        for x in (4, 12):
            t.set(x, 13, P['neon_b'])
        if not (m & W_):
            t.rect(0, yt, 0, 15, CONTORNO); t.rect(1, yt + 1, 1, 14, P['cara_luz'])
            t.set(1, 13, P['neon'])
        if not (m & E_):
            t.rect(15, yt, 15, 15, CONTORNO); t.rect(14, yt + 1, 14, 14, P['cara_osc'])
    return t


# ----------------------------------------------------------------------------- hueco / vacío
def hueco(P, m):
    t = L(16, 16)
    t.rect(0, 0, 15, 15, FONDO)
    # bits cayendo en la oscuridad (patrón fijo, muy tenue)
    tenue = mezclar(FONDO, P['a'], 0.18)
    for x, y in ((3, 9), (11, 5), (7, 13), (13, 12)):
        t.set(x, y, tenue)
    borde = mezclar(P['suelo'], P['a'], 0.35)
    if not (m & N_):
        # canto del suelo visto de frente (grosor de la losa)
        t.rect(0, 0, 15, 0, P['rej_luz'])
        t.rect(0, 1, 15, 3, P['cara_osc'])
        for x in range(1, 16, 4):
            t.set(x, 2, P['suelo'])
        t.rect(0, 4, 15, 4, mezclar(FONDO, P['a'], 0.25))
    if not (m & W_):
        t.rect(0, 0, 0, 15, borde)
    if not (m & E_):
        t.rect(15, 0, 15, 15, borde)
    if not (m & S_):
        t.rect(0, 15, 15, 15, borde)
    return t


# ----------------------------------------------------------------------------- peligros (4 fotogramas)
def peligro(P, f):
    z = P['z']
    t = suelo(P, 0)
    if z == 'zona1':  # emisor láser
        rojo, nar = PELIGRO, AVISO
        for x0 in (0, 13):
            t.rect(x0, 5, x0 + 2, 10, P['metal_osc'])
            t.marco(x0, 5, x0 + 2, 10, CONTORNO)
            t.set(x0 + 1, 6, P['metal'])
        lente = [oscuro(rojo, 0.5), nar, rojo, claro(rojo, 0.5)][f]
        for x in (2, 13):
            t.rect(x, 7, x, 8, lente)
        if f == 1:
            for x in range(4, 12, 2):
                t.set(x, 7, oscuro(rojo, 0.3)); t.set(x + 1, 8, oscuro(rojo, 0.3))
        if f >= 2:
            t.rect(3, 7, 12, 8, rojo)
            t.rect(3, 6, 12, 6, oscuro(rojo, 0.55)); t.rect(3, 9, 12, 9, oscuro(rojo, 0.55))
            core = claro(rojo, 0.6) if f == 2 else TINTA
            t.rect(3, 7 if f == 2 else 7, 12, 7, core)
            if f == 3:
                t.rect(3, 6, 12, 6, rojo); t.rect(3, 9, 12, 9, rojo)
    elif z == 'zona2':  # baldosa de lag: reloj de carga girando
        base = mezclar(P['suelo'], P['b'], 0.18)
        t.rect(1, 1, 14, 14, base)
        t.marco(1, 1, 14, 14, oscuro(AVISO, 0.3))
        for x, y in ((1, 1), (14, 1), (1, 14), (14, 14)):
            t.set(x, y, AVISO)
        pts = [(8, 4), (11, 5), (12, 8), (11, 11), (8, 12), (5, 11), (4, 8), (5, 5)]
        for i, (x, y) in enumerate(pts):
            k = (i - f * 2) % 8
            col = [claro(AVISO, 0.5), AVISO, oscuro(AVISO, 0.25), oscuro(AVISO, 0.5)][min(k, 3)] if k < 4 else mezclar(base, P['b'], 0.4)
            t.set(x - 1, y - 1, col); t.set(x, y - 1, col)
            t.set(x - 1, y, col); t.set(x, y, col)
        # fila desplazada (glitch) que cambia por fotograma
        gy = [3, 9, 6, 12][f]
        fila = [t.get(x, gy) for x in range(16)]
        for x in range(2, 14):
            t.set(x, gy, fila[(x - 2) % 16])
    else:  # zona3 (y hub) zona de borrado
        hueco_c = FONDO
        t.rect(1, 1, 14, 14, mezclar(P['suelo'], PELIGRO, 0.12))
        for y in range(1, 15):
            for x in range(1, 15):
                if ((x + y + f * 4) // 4) % 2 == 0:
                    t.set(x, y, mezclar(P['suelo'], PELIGRO, 0.35))
        # píxeles borrados que cambian
        rnd = [(3, 4), (10, 3), (6, 10), (12, 11), (4, 13), (9, 7), (13, 6), (2, 8)]
        for i, (x, y) in enumerate(rnd):
            if (i + f) % 3 == 0:
                t.set(x, y, hueco_c); t.set(x + 1, y, hueco_c)
            elif (i + f) % 3 == 1:
                t.set(x, y, claro(PELIGRO, 0.4))
        # borde punteado que corre
        borde = [(x, 0) for x in range(16)] + [(15, y) for y in range(16)] + \
                [(x, 15) for x in range(15, -1, -1)] + [(0, y) for y in range(15, -1, -1)]
        for i, (x, y) in enumerate(borde):
            t.set(x, y, PELIGRO if (i + f * 2) % 4 < 2 else oscuro(PELIGRO, 0.5))
    return t


# ----------------------------------------------------------------------------- decoraciones
def _leds(t, x, y, cols):
    for i, c in enumerate(cols):
        t.set(x + i * 2, y, c)


def servidor(P, var=0):
    t = L(16, 32)
    m, ml, mo = P['metal'], P['metal_luz'], P['metal_osc']
    # cuerpo
    t.rect(1, 4, 14, 30, m)
    t.rect(1, 1, 14, 4, ml)  # tapa vista desde arriba
    t.rect(2, 2, 13, 3, mezclar(ml, m, 0.4))
    t.rect(1, 5, 1, 30, ml)
    t.rect(14, 5, 14, 30, mo)
    # panel frontal oscuro con bahías
    t.rect(3, 6, 12, 28, P['cara_osc'])
    colores = [P['neon'], P['neon2'], RECOMPENSA, P['neon'], P['neon_osc'], P['neon']]
    for i, y in enumerate(range(7, 28, 3)):
        t.rect(4, y, 11, y + 1, mo)
        t.rect(4, y, 11, y, mezclar(mo, m, 0.5))
        c = colores[(i + var) % len(colores)]
        t.set(4, y + 1, c)
        if (i + var) % 2 == 0:
            t.set(6, y + 1, oscuro(c, 0.3))
        for x in range(8, 12, 2):
            t.set(x, y + 1, P['cara_osc'])
    t.rect(3, 29, 12, 29, mo)
    t.set(2, 31, CONTORNO); t.set(13, 31, CONTORNO)
    t.contorno()
    return t


def servidor_bajo(P):
    t = L(16, 16)
    m, ml, mo = P['metal'], P['metal_luz'], P['metal_osc']
    t.rect(1, 3, 14, 14, m)
    t.rect(1, 1, 14, 3, ml)
    t.rect(1, 4, 1, 14, ml); t.rect(14, 4, 14, 14, mo)
    t.rect(3, 6, 12, 12, P['cara_osc'])
    for y in (7, 9, 11):
        t.rect(4, y, 9, y, mo)
    t.set(11, 7, P['neon']); t.set(11, 9, P['neon2']); t.set(11, 11, RECOMPENSA)
    t.contorno()
    return t


def cables(P):
    """Caja de conexiones en el suelo con tres cables gruesos que salen en curva."""
    t = L(16, 16)
    cols = [(mezclar(PARED_1, P['b'], 0.40), mezclar(PARED_1, P['b'], 0.70)),
            (mezclar(PARED_1, P['a'], 0.30), mezclar(PARED_1, P['a'], 0.60)),
            (P['metal_osc'], P['metal'])]
    # curvas como arcos de anillo
    t.anillo(1, 15, 6.0, 8.2, cols[0][0], 270, 360)
    t.anillo(1, 15, 6.0, 7.0, cols[0][1], 270, 360)
    t.anillo(15, 16, 5.0, 7.2, cols[1][0], 180, 270)
    t.anillo(15, 16, 5.0, 6.0, cols[1][1], 180, 270)
    t.rect(6, 0, 7, 6, cols[2][0]); t.rect(6, 0, 6, 6, cols[2][1])
    # caja de conexiones
    t.rect(4, 5, 11, 10, P['metal'])
    t.rect(4, 5, 11, 6, P['metal_luz'])
    t.rect(11, 6, 11, 10, P['metal_osc']); t.rect(4, 10, 11, 10, P['metal_osc'])
    t.set(6, 8, P['neon']); t.set(8, 8, P['neon2']); t.set(9, 8, P['metal_osc'])
    t.contorno()
    return t


def terminal(P):
    t = L(16, 32)
    m, ml, mo = P['metal'], P['metal_luz'], P['metal_osc']
    # pie
    t.rect(6, 20, 9, 29, mo); t.rect(6, 20, 6, 29, m)
    t.rect(3, 28, 12, 30, m); t.rect(3, 28, 12, 28, ml)
    # monitor
    t.rect(1, 4, 14, 17, m)
    t.rect(1, 3, 14, 4, ml); t.rect(1, 4, 1, 17, ml); t.rect(14, 4, 14, 17, mo)
    t.rect(1, 17, 14, 17, mo)
    t.rect(3, 6, 12, 15, oscuro(P['a'], 0.85))
    for i, (y, w) in enumerate(((7, 6), (9, 8), (11, 4), (13, 7))):
        t.rect(4, y, 3 + w, y, P['neon'] if i != 2 else P['neon2'])
    t.set(4 + 7, 13, P['neon_b'])  # cursor
    t.set(3, 6, P['neon_osc'])
    # teclado
    t.rect(2, 19, 13, 21, mo); t.rect(2, 19, 13, 19, m)
    for x in range(3, 13, 2):
        t.set(x, 20, ml)
    t.contorno()
    return t


def caja(P, sello=0):
    t = L(16, 16)
    b = mezclar(PARED_2, P['b'], 0.35)
    bl, bo = mezclar(b, TINTA, 0.25), mezclar(b, FONDO, 0.4)
    t.rect(1, 2, 14, 14, b)
    t.rect(1, 2, 14, 5, bl)  # tapa
    t.rect(1, 5, 14, 5, bo)
    t.rect(1, 6, 1, 14, bl); t.rect(14, 6, 14, 14, bo)
    t.rect(2, 3, 13, 3, mezclar(bl, TINTA, 0.2))
    # franja y etiqueta
    t.rect(2, 9, 13, 10, P['neon_osc'])
    t.rect(2, 9, 13, 9, P['neon'])
    t.rect(5, 11, 10, 13, mezclar(b, TINTA, 0.4))
    t.rect(6, 12, 8 + sello, 12, bo)
    # esquinas metálicas
    for x, y in ((1, 6), (14, 6), (1, 14), (14, 14)):
        t.set(x, y, P['metal_luz'])
    t.contorno()
    return t


def pila_cajas(P):
    t = L(16, 32)
    a = caja(P, 1)
    b = caja(P, 0)
    t.pegar(b, 0, 16)
    sub = L(16, 16)
    sub.pegar(a, 0, 0)
    t.pegar(sub, 1, 3)
    return t


def antena(P):
    t = L(16, 32)
    m, ml, mo = P['metal'], P['metal_luz'], P['metal_osc']
    # base
    t.rect(3, 25, 12, 30, m); t.rect(3, 25, 12, 26, ml); t.rect(12, 26, 12, 30, mo)
    t.set(5, 28, P['neon']); t.set(7, 28, P['neon_osc'])
    # mástil en celosía
    t.rect(7, 6, 8, 25, mo); t.rect(7, 6, 7, 25, ml)
    for y in range(9, 25, 4):
        t.set(6, y, m); t.set(9, y + 2, m)
    # parabólica
    t.seg(2.5, 7.5, 8, 12, 2, m)
    t.seg(2.5, 7.5, 6, 4, 2, ml)
    t.set(8, 7, P['metal_luz'])
    # luz en la punta
    t.rect(7, 2, 8, 3, P['neon']); t.set(7, 2, P['neon_b'])
    t.contorno()
    return t


def barril(P):
    t = L(16, 16)
    c = mezclar(PARED_2, P['a'], 0.30)
    cl, co = mezclar(c, TINTA, 0.25), mezclar(c, FONDO, 0.45)
    t.rect(3, 3, 12, 14, c)
    t.rect(3, 3, 4, 14, cl); t.rect(11, 3, 12, 14, co)
    t.elipse(8, 3.5, 5, 2, cl)
    t.elipse(8, 3.5, 3, 1, co)
    t.rect(3, 7, 12, 7, co); t.rect(3, 11, 12, 11, co)
    t.rect(6, 8, 9, 10, P['neon_osc']); t.set(7, 9, P['neon']); t.set(8, 9, P['neon_b'])
    t.contorno()
    return t


def archivador(P):
    t = L(16, 32)
    m = mezclar(PARED_2, P['b'], 0.30)
    ml, mo = mezclar(m, TINTA, 0.25), mezclar(m, FONDO, 0.45)
    t.rect(1, 3, 14, 30, m)
    t.rect(1, 1, 14, 3, ml)
    t.rect(1, 4, 1, 30, ml); t.rect(14, 4, 14, 30, mo)
    for y in (5, 13, 21):
        t.rect(3, y, 12, y + 6, mezclar(m, ml, 0.35))
        t.rect(3, y + 6, 12, y + 6, mo)
        t.rect(3, y, 12, y, ml)
        t.rect(6, y + 2, 9, y + 3, P['neon'] if y != 13 else P['neon2'])
        t.rect(6, y + 3, 9, y + 3, P['neon_osc'] if y != 13 else oscuro(P['neon2'], 0.4))
        t.set(7, y + 5, mo); t.set(8, y + 5, mo)
    t.set(2, 31, CONTORNO); t.set(13, 31, CONTORNO)
    t.contorno()
    return t


def cristal(P):
    t = L(16, 16)
    a, b = P['a'], P['b']
    # base
    t.rect(4, 12, 11, 14, P['metal']); t.rect(4, 12, 11, 12, P['metal_luz'])
    # cristal facetado
    t.poli([(8, 1), (12, 6), (10, 12), (6, 12), (4, 6)], b)
    t.poli([(8, 1), (8, 12), (6, 12), (4, 6)], a)
    t.linea(8, 2, 8, 11, claro(a, 0.4))
    t.set(6, 5, claro(a, 0.7)); t.set(6, 6, claro(a, 0.4))
    t.contorno()
    return t


def pilon(P):
    t = L(16, 32)
    m, ml, mo = P['metal'], P['metal_luz'], P['metal_osc']
    a, w = P['a'], P['b']
    t.rect(2, 26, 13, 30, m); t.rect(2, 26, 13, 26, ml); t.rect(13, 27, 13, 30, mo)
    t.rect(2, 1, 13, 4, m); t.rect(2, 1, 13, 1, ml); t.rect(13, 2, 13, 4, mo)
    # columnas laterales
    t.rect(3, 5, 4, 25, mo); t.rect(11, 5, 12, 25, mo); t.rect(3, 5, 3, 25, m)
    # núcleo de energía
    t.rect(6, 5, 9, 25, oscuro(a, 0.3))
    t.rect(7, 5, 8, 25, a)
    for y in range(6, 25, 5):
        t.rect(7, y, 8, y + 1, w)
    t.set(7, 15, TINTA)
    for y in (8, 16, 22):
        t.set(5, y, oscuro(a, 0.2)); t.set(10, y, oscuro(a, 0.2))
    t.contorno()
    return t


def condensador(P):
    t = L(16, 16)
    a, w = P['a'], P['b']
    t.rect(3, 11, 12, 14, P['metal']); t.rect(3, 11, 12, 11, P['metal_luz']); t.rect(12, 12, 12, 14, P['metal_osc'])
    t.circ(8, 7, 4.6, oscuro(a, 0.25))
    t.circ(8, 7, 3.4, a)
    t.circ(7, 6, 1.6, w)
    t.set(6, 5, TINTA)
    t.set(3, 7, P['metal']); t.set(12, 7, P['metal'])
    t.contorno()
    return t


# --- hub: cachivaches cálidos --------------------------------------------------------
def estanteria(P):
    t = L(16, 32)
    mad = mezclar(PARED_2, AMBAR, 0.35)
    ml, mo = mezclar(mad, TINTA, 0.2), mezclar(mad, FONDO, 0.45)
    t.rect(1, 2, 14, 30, mo)
    t.rect(1, 2, 2, 30, mad); t.rect(13, 2, 14, 30, mad)
    t.rect(1, 1, 14, 2, ml)
    for y in (10, 19, 28):
        t.rect(1, y, 14, y + 1, mad); t.rect(1, y, 14, y, ml)
    # cachivaches
    t.rect(3, 6, 5, 9, P['metal']); t.set(4, 7, AMBAR)  # caja con luz
    t.rect(7, 4, 8, 9, mezclar(PARED_2, PERSONAJE['eco'], 0.4))  # libro
    t.rect(9, 5, 10, 9, mezclar(PARED_2, AVISO, 0.45))
    t.rect(11, 7, 12, 9, P['metal_luz'])
    t.rect(3, 15, 7, 18, P['metal']); t.rect(4, 16, 6, 17, oscuro(AMBAR, 0.6)); t.set(5, 16, AMBAR)  # mini CRT
    t.seg(9.5, 18.5, 12.5, 14.5, 1.5, mezclar(PARED_2, BITS, 0.4))  # destornillador
    t.rect(3, 24, 6, 27, mezclar(PARED_2, AMBAR, 0.5)); t.rect(3, 24, 6, 24, ml)
    t.circ(10, 25.5, 2.2, P['metal']); t.set(10, 25, mezclar(PARED_2, PELIGRO, 0.5))
    t.contorno()
    return t


def crt(P):
    t = L(16, 16)
    c = mezclar(PARED_2, CREMA, 0.30)
    cl, co = mezclar(c, TINTA, 0.25), mezclar(c, FONDO, 0.45)
    t.rect(1, 2, 14, 13, c)
    t.rect(1, 2, 14, 2, cl); t.rect(1, 3, 1, 13, cl); t.rect(14, 3, 14, 13, co); t.rect(2, 13, 14, 13, co)
    t.rect(3, 4, 11, 11, oscuro(AMBAR, 0.82))
    for y in (5, 7, 9):
        t.rect(4, y, 4 + (y % 4) + 3, y, AMBAR)
    t.set(4, 4, claro(AMBAR, 0.3))
    t.set(13, 5, AVISO); t.set(13, 7, co); t.set(13, 8, co)
    t.rect(4, 14, 11, 14, co)
    t.contorno()
    return t


def lampara(P):
    t = L(16, 32)
    m, ml, mo = P['metal'], P['metal_luz'], P['metal_osc']
    t.rect(4, 28, 11, 30, m); t.rect(4, 28, 11, 28, ml)
    t.rect(7, 9, 8, 28, mo); t.rect(7, 9, 7, 28, m)
    t.poli([(3, 9), (12, 9), (10, 3), (5, 3)], mezclar(PARED_2, AMBAR, 0.45))
    t.rect(5, 3, 10, 3, mezclar(PARED_2, AMBAR, 0.65))
    t.rect(4, 9, 11, 9, AMBAR)
    t.rect(6, 10, 9, 10, claro(AMBAR, 0.5))
    t.contorno()
    return t


def planta(P):
    t = L(16, 16)
    mac = mezclar(PARED_2, AVISO, 0.40)
    t.poli([(4, 10), (12, 10), (11, 15), (5, 15)], mac)
    t.rect(4, 10, 12, 10, mezclar(mac, TINTA, 0.3))
    t.rect(10, 11, 11, 15, mezclar(mac, FONDO, 0.4))
    hoja_c = mezclar(PARED_2, PERSONAJE['eco'], 0.55)
    hl = mezclar(hoja_c, TINTA, 0.25)
    for pts in ([(8, 9), (3, 4), (5, 3)], [(8, 9), (13, 3), (11, 6)], [(8, 9), (7, 1), (10, 2)]):
        t.poli(pts, hoja_c)
    t.set(5, 4, hl); t.set(12, 4, hl); t.set(8, 2, hl)
    # cable que sale de la maceta con un led
    t.linea(12, 13, 15, 13, P['metal'])
    t.set(13, 12, AMBAR)
    t.contorno()
    return t


def caja_carton(P):
    t = L(16, 16)
    c = mezclar(PARED_2, AMBAR, 0.38)
    cl, co = mezclar(c, TINTA, 0.22), mezclar(c, FONDO, 0.45)
    t.rect(1, 4, 14, 14, c)
    t.poli([(1, 4), (4, 1), (11, 1), (14, 4)], cl)
    t.rect(1, 5, 14, 5, co); t.rect(14, 5, 14, 14, co); t.rect(1, 5, 1, 14, cl)
    t.rect(7, 4, 8, 9, mezclar(c, TINTA, 0.45))  # cinta
    t.rect(3, 10, 6, 12, co); t.set(4, 11, AMBAR)  # etiqueta
    t.contorno()
    return t


def decoraciones(P):
    z = P['z']
    if z == 'hub':
        return [('estanteria', estanteria(P)), ('lampara', lampara(P)), ('pila_cajas', _pila_carton(P)),
                ('servidor', servidor(P, 2)), ('crt', crt(P)), ('cables', cables(P)), ('caja_carton', caja_carton(P)),
                ('planta', planta(P))]
    base = [('servidor', servidor(P, 0)), ('terminal', terminal(P)), ('pila_cajas', pila_cajas(P))]
    if z == 'zona1':
        base += [('antena', antena(P)), ('servidor_bajo', servidor_bajo(P)), ('cables', cables(P)),
                 ('caja_datos', caja(P)), ('barril', barril(P))]
    elif z == 'zona2':
        base += [('archivador', archivador(P)), ('servidor_bajo', servidor_bajo(P)), ('cables', cables(P)),
                 ('caja_datos', caja(P)), ('cristal', cristal(P))]
    else:
        base += [('pilon', pilon(P)), ('servidor_bajo', servidor_bajo(P)), ('cables', cables(P)),
                 ('caja_datos', caja(P)), ('condensador', condensador(P))]
    return base


def _pila_carton(P):
    t = L(16, 32)
    t.pegar(caja_carton(P), 0, 16)
    t.pegar(caja_carton(P).espejo(), 1, 5)
    return t


# ----------------------------------------------------------------------------- atlas
def atlas(z):
    """Atlas 128x128 (8x8 celdas de 16). Devuelve (L, piezas{nombre: [x,y,w,h]})."""
    P = pal(z)
    A = L(128, 128)
    piezas = {}

    def poner(nombre, t, cx, cy):
        A.pegar(t, cx * 16, cy * 16)
        piezas[nombre] = [cx * 16, cy * 16, t.w, t.h]

    for v in range(6):
        poner('suelo_%d' % v, suelo(P, v), v, 0)
    for m in range(16):
        poner('pared_%d' % m, pared(P, m), m % 8, 1 + m // 8)
    for m in range(16):
        poner('hueco_%d' % m, hueco(P, m), m % 8, 3 + m // 8)
    if z != 'hub':
        for f in range(4):
            poner('peligro_%d' % f, peligro(P, f), f, 5)
    # decoraciones: fila 6-7; las de 16x32 ocupan 2 celdas
    for i, (nom, t) in enumerate(decoraciones(P)):
        poner('deco_' + nom, t, i, 6)
    return A, piezas, P


# ----------------------------------------------------------------------------- puertas 32x32
def puerta(P, apertura):
    """apertura: 0 = cerrada, 1..4 abriéndose, 5 = abierta."""
    t = L(32, 32)
    tapa, tl, to = P['tapa'], P['tapa_luz'], P['tapa_osc']
    # hueco interior (oscuro, con suelo que se ve al fondo)
    t.rect(5, 9, 26, 31, FONDO)
    t.rect(5, 26, 26, 31, P['suelo_osc'])
    for x in range(6, 26, 4):
        t.set(x, 28, P['suelo'])
    # hojas deslizantes
    d = [0, 2, 5, 8, 10, 11][apertura]
    hoja = mezclar(P['cara'], P['tapa'], 0.5)
    hl, ho = mezclar(hoja, TINTA, 0.2), mezclar(hoja, FONDO, 0.45)
    if d < 11:
        for lado in (0, 1):
            if lado == 0:
                x0, x1 = 5, 15 - d
            else:
                x0, x1 = 16 + d, 26
            if x1 < x0:
                continue
            t.rect(x0, 9, x1, 31, hoja)
            t.rect(x0, 9, x1, 9, hl)
            t.rect(x0, 9, x0, 31, hl)
            t.rect(x1, 10, x1, 31, ho)
            # chevrones hacia el centro
            for k, y in enumerate((14, 20)):
                for j in range(4):
                    xx = (x1 - 2 - j) if lado == 0 else (x0 + 2 + j)
                    if x0 <= xx <= x1:
                        t.set(xx, y + j, P['neon_osc']); t.set(xx, y + 6 - j, P['neon_osc'])
            # remaches
            for y in (11, 29):
                xr = x0 + 1 if lado == 0 else x1 - 1
                if x0 <= xr <= x1:
                    t.set(xr, y, hl)
        # junta central
        if d == 0:
            t.rect(15, 9, 16, 31, ho)
            t.rect(15, 12, 16, 27, P['neon'])
            t.rect(15, 18, 16, 21, P['neon_b'])
    # marco
    t.rect(0, 0, 31, 8, tapa)
    t.rect(0, 0, 4, 31, tapa); t.rect(27, 0, 31, 31, tapa)
    t.rect(0, 0, 31, 0, tl); t.rect(0, 0, 0, 31, tl)
    t.rect(31, 1, 31, 31, to); t.rect(1, 8, 30, 8, to)
    t.rect(4, 9, 4, 31, to); t.rect(27, 9, 27, 31, mezclar(tapa, tl, 0.5))
    # dintel con indicador
    t.rect(10, 2, 21, 6, P['cara_osc'])
    t.rect(10, 2, 21, 2, CONTORNO)
    if apertura == 0:
        ind, ind_b = PELIGRO, claro(PELIGRO, 0.5)
    else:
        ind, ind_b = RECOMPENSA, claro(RECOMPENSA, 0.5)
    t.rect(12, 4, 19, 4, ind)
    t.set(12 + (apertura * 2) % 8, 4, ind_b)
    # luces laterales del marco
    for y in (12, 18, 24):
        t.set(2, y, P['neon']); t.set(29, y, P['neon'])
        t.set(2, y + 1, P['neon_osc']); t.set(29, y + 1, P['neon_osc'])
    t.marco(0, 0, 31, 31, CONTORNO)
    for x, y in ((0, 0), (31, 0)):
        t.borrar(x, y)
    return t


def portal(f):
    """Portal del hub (6 fotogramas): anillo en el suelo visto en 3/4 con energía girando."""
    t = L(32, 32)
    cx, cy = 16, 20
    base = mezclar(PARED_2, AMBAR, 0.25)
    t.elipse(cx, cy, 15, 9, CONTORNO)
    t.elipse(cx, cy, 14, 8, base)
    t.elipse(cx, cy, 14, 8, base)
    t.elipse(cx, cy + 1, 11, 6, mezclar(base, FONDO, 0.5))
    t.elipse(cx, cy, 10, 5.5, oscuro(JUGADOR, 0.75))
    t.elipse(cx, cy, 7, 3.6, oscuro(JUGADOR, 0.55))
    t.elipse(cx, cy, 3.5, 1.8, JUGADOR)
    t.set(cx - 1, cy, JUGADOR_BRILLO); t.set(cx, cy, TINTA)
    # remolino: 8 segmentos que giran
    for i in range(8):
        ang = math.radians(i * 45 + f * 15)
        for k, r in enumerate((9.0, 6.0)):
            a2 = ang + (0.6 if k else 0)
            x = cx + math.cos(a2) * r
            y = cy + math.sin(a2) * r * 0.55
            c = JUGADOR_BRILLO if (i + f) % 4 == 0 else (JUGADOR if i % 2 == 0 else oscuro(JUGADOR, 0.3))
            t.set(x, y, c)
            if k == 0:
                t.set(x + (1 if math.sin(a2) < 0 else -1), y, oscuro(c, 0.3))
    # runas ámbar en el borde
    for i in range(6):
        ang = math.radians(i * 60 - f * 10)
        x = cx + math.cos(ang) * 12.6
        y = cy + math.sin(ang) * 7
        t.set(x, y, AMBAR if (i + f) % 3 else claro(AMBAR, 0.5))
    # columna de partículas subiendo
    for i in range(5):
        x = cx - 6 + i * 3
        y = cy - 4 - ((f * 3 + i * 5) % 16)
        c = JUGADOR if i % 2 else JUGADOR_BRILLO
        t.set(x, y, c)
        if (f + i) % 2 == 0:
            t.set(x, y + 1, oscuro(JUGADOR, 0.4))
    return t
