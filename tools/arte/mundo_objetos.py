"""Objetos recogibles/interactivos y efectos (FX) del mundo de NULL//RUNNER."""
import math
from mundo_base import *

LIMA = RECOMPENSA
VENENO = mezclar(PERSONAJE['eco'], RECOMPENSA, 0.25)
VIOLETA = ZONA[2][1]
BLANCO = TINTA
GRIS = mezclar(TINTA, FONDO, 0.35)
GRIS_OSC = mezclar(TINTA, FONDO, 0.65)


def tonos(c):
    """4 tonos de un material: sombra, base, luz, brillo."""
    return oscuro(c, 0.45), c, claro(c, 0.4), claro(c, 0.8)


# =============================================================================== OBJETOS
def xp(f):
    o, d, g, l = CONTORNO, oscuro(LIMA, 0.4), LIMA, claro(LIMA, 0.5)
    w = claro(LIMA, 0.85)
    t = L(8, 8)
    t.mapa(0, 0, ["..oooo..",
                  ".oggggo.",
                  "oggggggo",
                  "oggggggo",
                  "oggggggo",
                  "oggggddo",
                  ".oddddo.",
                  "..oooo.."], {'o': o, 'g': g, 'd': d})
    # núcleo que late y brillo que gira
    if f in (1, 2):
        t.rect(3, 3, 4, 4, l)
    if f == 2:
        t.set(3, 3, w)
    gl = [(2, 2), (3, 1), (2, 2), (1, 3)][f]
    t.set(gl[0], gl[1], w)
    t.set(gl[0] + 1, gl[1], l) if f != 1 else t.set(gl[0], gl[1] + 1, l)
    return t


def bits(f):
    """Bit: moneda-chip cuadrada que gira (ancho 6, 4, 2, 4)."""
    o, d, b, l = CONTORNO, oscuro(BITS, 0.45), BITS, claro(BITS, 0.55)
    t = L(8, 8)
    w = [6, 4, 2, 4][f]
    x0 = 4 - w // 2
    t.rect(x0, 1, x0 + w - 1, 6, b)
    if w >= 4:
        t.rect(x0, 1, x0 + w - 1, 1, l); t.rect(x0, 1, x0, 6, l)
        t.rect(x0 + w - 1, 2, x0 + w - 1, 6, d); t.rect(x0 + 1, 6, x0 + w - 1, 6, d)
        if w == 6:  # "1" grabado
            t.rect(4, 2, 4, 5, d); t.set(3, 3, d)
        else:
            t.rect(x0 + 1 if f == 1 else x0 + 2, 3, x0 + 1 if f == 1 else x0 + 2, 4, d)
    else:
        t.rect(x0, 1, x0, 6, l)
        t.rect(x0 + 1, 1, x0 + 1, 6, d)
    t.contorno()
    return t


def datos(f):
    """Datos: cristal hexagonal dorado que gira."""
    o, d, g, l = oscuro(DATOS, 0.5), DATOS, claro(DATOS, 0.35), claro(DATOS, 0.75)
    t = L(10, 10)
    w = [7, 5, 3, 5][f]
    cx = 5
    x0, x1 = cx - w / 2.0, cx + w / 2.0
    t.poli([(x0, 3), (cx, 1), (x1, 3), (x1, 7), (cx, 9), (x0, 7)], d)
    # cara iluminada (izquierda) y sombra (derecha)
    t.poli([(x0, 3), (cx, 1), (cx, 9), (x0, 7)], g)
    t.poli([(cx, 5), (x1, 3), (x1, 7), (cx, 9)], o)
    t.linea(int(cx - 1), 2, int(cx - 1), 2, l)
    if f == 0:
        t.set(3, 4, l); t.set(3, 5, l)
    elif f == 2:
        t.set(4, 3, l)
    t.contorno()
    return t


def vida(f):
    """Batería con cruz lima; la carga sube por fotograma."""
    t = L(12, 12)
    m, ml, mo = mezclar(PARED_2, TINTA, 0.3), mezclar(PARED_2, TINTA, 0.55), PARED_2
    t.rect(4, 0, 7, 1, ml)                      # borne
    t.rect(2, 1, 9, 11, m)
    t.rect(2, 1, 9, 1, ml); t.rect(2, 2, 2, 10, ml); t.rect(9, 2, 9, 11, mo); t.rect(3, 11, 9, 11, mo)
    t.rect(3, 2, 8, 10, oscuro(LIMA, 0.75))
    n = [2, 3, 4, 3][f]  # celdas encendidas (de abajo arriba)
    for k in range(4):
        y = 9 - k * 2
        t.rect(3, y, 8, y, oscuro(LIMA, 0.3) if k < n else oscuro(LIMA, 0.7))
    # cruz
    cruz = claro(LIMA, 0.6) if f == 2 else LIMA
    t.rect(5, 3, 6, 9, cruz); t.rect(3, 5, 8, 6, cruz)
    t.set(5, 3, claro(LIMA, 0.8)); t.set(3, 5, claro(LIMA, 0.8))
    t.contorno()
    t2 = L(12, 12)
    t2.pegar(t, 0, 0)
    return t2


def pedestal(f):
    t = L(16, 24)
    m, ml, mo = mezclar(PARED_2, TINTA, 0.22), mezclar(PARED_2, TINTA, 0.45), mezclar(PARED_2, FONDO, 0.2)
    # base escalonada
    t.rect(1, 20, 14, 23, mo); t.rect(1, 20, 14, 20, m); t.rect(1, 21, 1, 23, m)
    t.rect(3, 17, 12, 19, m); t.rect(3, 17, 12, 17, ml)
    # columna
    t.rect(5, 10, 10, 16, m); t.rect(5, 10, 5, 16, ml); t.rect(10, 10, 10, 16, mo)
    t.rect(7, 12, 8, 15, oscuro(RAREZA['epico'], 0.5)); t.set(7, 13, RAREZA['epico'])
    # placa emisora
    t.rect(2, 7, 13, 9, m); t.rect(2, 7, 13, 7, ml); t.rect(2, 9, 13, 9, mo)
    t.rect(5, 8, 10, 8, JUGADOR if f != 2 else JUGADOR_BRILLO)
    # anillo holográfico y haz
    hz = [2, 3, 4, 3][f]
    for y in range(7 - hz, 7):
        t.set(4, y, oscuro(JUGADOR, 0.55)); t.set(11, y, oscuro(JUGADOR, 0.55))
    t.rect(4, 6 - hz, 11, 6 - hz, oscuro(JUGADOR, 0.35))
    for i, x in enumerate(range(4, 12)):
        if (i + f) % 3 == 0:
            t.set(x, 6 - hz, JUGADOR)
    t.contorno()
    return t


def tienda(f):
    """Terminal de tienda 24x24 con pantalla de bits."""
    t = L(24, 24)
    m = mezclar(PARED_2, AMBAR := ZONA[3][0], 0.22)
    ml, mo = mezclar(m, TINTA, 0.28), mezclar(m, FONDO, 0.45)
    # cuerpo del quiosco
    t.rect(3, 6, 20, 22, m)
    t.rect(3, 6, 3, 22, ml); t.rect(20, 6, 20, 22, mo); t.rect(3, 22, 20, 22, mo)
    # toldo a rayas
    for x in range(1, 23):
        c = AVISO if (x // 3) % 2 == 0 else mezclar(PARED_2, TINTA, 0.55)
        t.rect(x, 2, x, 4, c)
        t.set(x, 5, oscuro(c, 0.4))
    t.rect(1, 1, 22, 1, mezclar(PARED_2, TINTA, 0.7))
    # pantalla
    t.rect(5, 8, 18, 15, oscuro(BITS, 0.85))
    t.rect(5, 8, 18, 8, oscuro(BITS, 0.6))
    # símbolo de bit (moneda) y precio
    t.rect(7, 10, 9, 13, BITS); t.rect(7, 10, 9, 10, claro(BITS, 0.5)); t.rect(8, 11, 8, 12, oscuro(BITS, 0.4))
    for x in range(11, 17, 2):
        t.rect(x, 11, x, 12, BITS if (x + f) % 4 != 1 else claro(BITS, 0.6))
    if f == 1:
        t.rect(16, 14, 17, 14, claro(BITS, 0.5))
    # ranura y teclado
    t.rect(6, 17, 17, 18, mo); t.rect(6, 17, 17, 17, CONTORNO)
    for x in range(7, 17, 3):
        t.rect(x, 19, x + 1, 20, ml)
    t.set(19, 9, RECOMPENSA if f == 0 else oscuro(RECOMPENSA, 0.5))
    t.contorno()
    return t


def mina(f):
    t = L(10, 10)
    m, ml, mo = mezclar(PARED_2, TINTA, 0.25), mezclar(PARED_2, TINTA, 0.5), PARED_2
    t.elipse(5, 6, 4.6, 3.2, mo)
    t.elipse(5, 5.4, 4.2, 2.8, m)
    t.elipse(4.4, 4.6, 2.2, 1.2, ml)
    for x in (1, 8):
        t.set(x, 6, oscuro(JUGADOR, 0.5))
    luz = JUGADOR_BRILLO if f == 0 else oscuro(JUGADOR, 0.4)
    t.rect(4, 4, 5, 5, luz)
    if f == 0:
        t.set(4, 4, TINTA)
    t.contorno()
    return t


def dron(f):
    t = L(12, 12)
    m, ml, mo = mezclar(PARED_2, TINTA, 0.35), mezclar(PARED_2, TINTA, 0.62), mezclar(PARED_2, TINTA, 0.12)
    by = 6 + [0, -1, -1, 0][f]  # vuela con rebote
    # brazos y rotores
    t.rect(2, by - 2, 9, by - 2, mo)
    largo = [3, 1, 3, 1][f]
    for cx in (2, 9):
        t.rect(cx - largo // 2 - (1 if largo == 3 else 0), by - 3, cx + largo // 2, by - 3, ml if largo == 3 else oscuro(JUGADOR, 0.3))
    # cuerpo
    t.circ(6, by + 1, 3.2, m)
    t.forma(lambda x, y: (x - 6) ** 2 + (y - by - 1) ** 2 <= 3.2 ** 2 and (x > 7.5 or y > by + 3), mo)
    t.set(4, by - 1, ml); t.set(5, by - 1, ml)
    # ojo-lente mirando a la derecha
    t.rect(6, by, 8, by + 1, JUGADOR)
    t.set(8, by, JUGADOR_BRILLO)
    t.set(6, by + 3, oscuro(JUGADOR, 0.3))
    t.contorno()
    # propulsor
    if f % 2 == 0:
        t.set(6, by + 5, oscuro(JUGADOR, 0.3))
    return t


def torreta(f):
    t = L(16, 16)
    m, ml, mo = mezclar(PARED_2, TINTA, 0.3), mezclar(PARED_2, TINTA, 0.55), mezclar(PARED_2, TINTA, 0.08)
    # trípode
    t.linea(4, 15, 7, 11, mo); t.linea(11, 15, 8, 11, mo); t.rect(7, 11, 8, 15, m)
    # cabeza
    rx = -1 if f == 1 else 0
    t.rect(3 + rx, 5, 10 + rx, 10, m)
    t.rect(3 + rx, 5, 10 + rx, 5, ml); t.rect(3 + rx, 6, 3 + rx, 10, ml); t.rect(4 + rx, 10, 10 + rx, 10, mo)
    t.rect(10 + rx, 6, 10 + rx, 9, mo)
    # cañón
    t.rect(11 + rx, 7, 14 + rx, 8, mo); t.rect(11 + rx, 7, 14 + rx, 7, m)
    # visor
    t.rect(5 + rx, 7, 8 + rx, 7, JUGADOR); t.set(8 + rx, 7, JUGADOR_BRILLO)
    t.set(5 + rx, 9, oscuro(JUGADOR, 0.3))
    t.contorno()
    if f == 1:  # fogonazo
        t.set(15, 7, JUGADOR_BRILLO); t.set(15, 8, JUGADOR)
        t.set(14, 6, JUGADOR); t.set(14, 9, oscuro(JUGADOR, 0.3))
    return t


def cartel(f):
    t = L(32, 16)
    m, mo = mezclar(PARED_2, TINTA, 0.25), PARED_2
    t.rect(14, 12, 17, 15, mo); t.rect(14, 12, 14, 15, m)
    t.rect(1, 1, 30, 11, PANEL)
    t.marco(1, 1, 30, 11, JUGADOR if f == 0 else oscuro(JUGADOR, 0.15))
    for x, y in ((1, 1), (30, 1), (1, 11), (30, 11)):
        t.borrar(x, y)
    t.set(2, 2, JUGADOR_BRILLO)
    for y in range(3, 11, 2):
        t.rect(2, y, 29, y, mezclar(PANEL, JUGADOR, 0.08))
    # icono de info
    t.rect(4, 4, 6, 8, oscuro(JUGADOR, 0.35)); t.set(5, 5, JUGADOR_BRILLO); t.rect(5, 6, 5, 8, JUGADOR)
    t.contorno()
    return t


# =============================================================================== FX
def bala_jugador(f):
    t = L(8, 8)
    c, cb = JUGADOR, JUGADOR_BRILLO
    if f == 0:
        t.rect(1, 3, 5, 4, oscuro(c, 0.3)); t.rect(3, 3, 6, 4, c); t.rect(5, 3, 6, 4, cb)
        t.set(7, 3, cb); t.set(7, 4, c); t.set(0, 3, oscuro(c, 0.6))
        t.set(5, 2, c); t.set(5, 5, c)
    else:
        t.rect(0, 3, 4, 4, oscuro(c, 0.45)); t.rect(2, 3, 6, 4, c); t.rect(4, 3, 7, 4, cb)
        t.set(6, 2, c); t.set(6, 5, c); t.set(7, 3, TINTA)
    return t


def bala_enemiga(f):
    t = L(8, 8)
    r = PELIGRO
    rad = 3.0 if f == 0 else 3.4
    t.circ(4, 4, rad, oscuro(r, 0.35))
    t.circ(4, 4, rad - 0.9, r)
    t.circ(3.6, 3.6, 1.2, claro(r, 0.6))
    t.set(3, 3, TINTA)
    return t


def bala_jefe(f):
    t = L(12, 12)
    r, n = PELIGRO, AVISO
    t.circ(6, 6, 5.6 if f == 0 else 5.2, oscuro(r, 0.4))
    t.circ(6, 6, 4.4, r)
    t.anillo(6, 6, 2.0, 3.2, n)
    t.circ(6, 6, 2.0, claro(n, 0.6))
    t.rect(5, 5, 6, 6, TINTA)
    # púas que giran
    for i in range(4):
        a = math.radians(i * 90 + f * 45)
        t.set(6 + math.cos(a) * 5.4, 6 + math.sin(a) * 5.4, claro(r, 0.3))
    return t


def tajo(f):
    """Tajo en arco 110° hacia la derecha. 5 fotogramas: anticipación, barrido, pleno, desvanecer x2."""
    t = L(48, 48)
    cx, cy = 18, 24
    c0, c1, c2 = oscuro(JUGADOR, 0.35), JUGADOR, JUGADOR_BRILLO
    cfg = [(-62, -35, 14, 19, 0), (-60, 15, 9, 22, 1), (-57, 57, 6, 22, 2), (-15, 60, 10, 22, 3), (25, 62, 15, 22, 4)][f]
    a0, a1, r0, r1, k = cfg
    # cuerpo del arco: más grueso en el centro del barrido
    def fn(x, y):
        a = math.degrees(math.atan2(y - cy, x - cx))
        if not (a0 <= a <= a1):
            return False
        u = (a - a0) / max(1, (a1 - a0))
        grosor = (r1 - r0) * (0.25 + 0.75 * math.sin(math.pi * min(1, u * 1.15)))
        d = math.hypot(x - cx, y - cy)
        return r1 - grosor <= d <= r1
    if k <= 2:
        t.forma(fn, c0)
        def borde(x, y):
            a = math.degrees(math.atan2(y - cy, x - cx))
            d = math.hypot(x - cx, y - cy)
            return a0 + 6 <= a <= a1 and r1 - 3 <= d <= r1
        t.forma(lambda x, y: fn(x, y) and borde(x, y), c1)
        t.forma(lambda x, y: fn(x, y) and math.hypot(x - cx, y - cy) > r1 - 1.3 and
                math.degrees(math.atan2(y - cy, x - cx)) > (a0 + a1) / 2 - 15, c2)
        if k == 2:
            t.forma(lambda x, y: fn(x, y) and math.hypot(x - cx, y - cy) > r1 - 1.3, TINTA)
            t.forma(lambda x, y: fn(x, y) and math.hypot(x - cx, y - cy) <= r1 - 1.3 and
                    math.hypot(x - cx, y - cy) > r1 - 3.5, c2)
    else:
        # se rompe en fragmentos
        for y in range(48):
            for x in range(48):
                if fn(x + 0.5, y + 0.5) and ((x * 3 + y * 5 + f) % (3 if k == 3 else 5) == 0):
                    d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                    t.set(x, y, c1 if d > r1 - 2 else c0)
    return t


def dagas(f):
    t = L(32, 32)
    c0, c1, c2 = oscuro(JUGADOR, 0.35), JUGADOR, JUGADOR_BRILLO
    tajos = [((8, 8), (26, 18)), ((8, 24), (26, 12)), ((6, 16), (28, 16))]
    for i, ((x0, y0), (x1, y1)) in enumerate(tajos):
        if i > f:
            continue
        edad = f - i  # 0 nuevo, 1 viejo, 2 muy viejo
        if edad == 0:
            t.seg(x0, y0, x1, y1, 3.2, c1)
            t.seg(x0 + (x1 - x0) * 0.35, y0 + (y1 - y0) * 0.35, x1, y1, 1.6, c2)
            t.set(x1, y1, TINTA)
        elif edad == 1:
            t.seg(x0 + (x1 - x0) * 0.3, y0 + (y1 - y0) * 0.3, x1, y1, 1.6, c0)
        else:
            for k in range(4):
                u = 0.55 + k * 0.12
                t.set(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, c0)
    return t


def impacto(f):
    t = L(16, 16)
    c, cb = TINTA, GRIS
    r = [2.5, 4.5, 6.5, 7.5][f]
    if f == 0:
        t.circ(8, 8, 3, TINTA)
    elif f == 1:
        t.circ(8, 8, 2.2, TINTA)
    for i in range(8):
        a = math.radians(i * 45 + (22 if i % 2 else 0))
        largo = (r if i % 2 == 0 else r * 0.65)
        x1, y1 = 8 + math.cos(a) * largo, 8 + math.sin(a) * largo
        x0, y0 = 8 + math.cos(a) * max(0, largo - 3 + f * 0.3), 8 + math.sin(a) * max(0, largo - 3 + f * 0.3)
        if f < 3:
            t.linea(x0, y0, x1, y1, c if i % 2 == 0 else cb)
        else:
            t.set(x1, y1, cb)
    return t


def explosion(f):
    t = L(48, 48)
    cx = cy = 24
    am, nar, roj = DATOS, AVISO, PELIGRO
    humo, humo2 = mezclar(PARED_2, TINTA, 0.25), PARED_2
    if f == 0:
        t.circ(cx, cy, 6, TINTA); t.circ(cx, cy, 4, TINTA)
        for i in range(4):
            a = math.radians(i * 90 + 45)
            t.seg(cx, cy, cx + math.cos(a) * 11, cy + math.sin(a) * 11, 1.5, claro(am, 0.6))
        return t
    r = [0, 11, 15, 17, 18, 19, 20][f]
    # bola de fuego: bandas
    def bolita(x, y):
        # borde irregular por ángulo (lóbulos fijos)
        a = math.atan2(y - cy, x - cx)
        rr = r * (1 + 0.12 * math.sin(a * 5 + f) + 0.06 * math.sin(a * 9))
        return math.hypot(x - cx, y - cy) <= rr, math.hypot(x - cx, y - cy) / rr
    for y in range(48):
        for x in range(48):
            ok, u = bolita(x + 0.5, y + 0.5)
            if not ok:
                continue
            if f <= 2:
                c = TINTA if u < 0.35 else claro(am, 0.4) if u < 0.55 else am if u < 0.72 else nar if u < 0.88 else roj
            elif f <= 4:
                c = None if u < 0.45 - (f - 3) * 0.1 else (am if u < 0.6 else nar if u < 0.75 else roj if u < 0.88 else humo)
                if f == 4 and u < 0.62:
                    c = None if u < 0.5 else nar
            else:
                c = None if u < 0.7 + (f - 5) * 0.1 else (humo if u < 0.9 else humo2)
            if c:
                t.set(x, y, c)
    # chispas que salen volando
    for i in range(10):
        a = math.radians(i * 36 + 10)
        d = r + 2 + (i % 3) * 2
        if f >= 2:
            t.set(cx + math.cos(a) * d, cy + math.sin(a) * d, am if f < 5 else nar)
            if f < 5:
                t.set(cx + math.cos(a) * (d - 1), cy + math.sin(a) * (d - 1), nar)
    return t


def muerte(f):
    """Píxeles que se disuelven (tonos neutros: el motor los tiñe con modulate del color del enemigo)."""
    t = L(32, 32)
    cols = [TINTA, claro(GRIS, 0.3), GRIS, GRIS_OSC]
    pts = []
    for i in range(36):
        a = (i * 137.5) % 360
        d = 2 + (i * 7) % 9
        pts.append((math.radians(a), d, i))
    for a, d, i in pts:
        dist = d + f * (2.2 + (i % 4) * 0.6)
        x = 16 + math.cos(a) * dist
        y = 16 + math.sin(a) * dist - f * (i % 3) * 0.7
        tam = 2 if (f < 3 and i % 3 == 0) else 1
        if f >= 4 and i % (f - 2) != 0:
            continue
        c = cols[min(3, f // 2 + (i % 2))]
        t.rect(x, y, x + tam - 1, y + tam - 1, c)
    if f == 0:
        t.rect(12, 12, 19, 19, TINTA)
        t.rect(13, 13, 18, 18, claro(GRIS, 0.4))
    elif f == 1:
        for (x, y) in ((13, 13), (17, 14), (14, 17), (18, 18)):
            t.rect(x, y, x + 1, y + 1, TINTA)
    return t


def aviso(f):
    """Aviso de aparición: círculo rojo que se cierra con marcas."""
    t = L(24, 24)
    r = [11, 9.5, 8, 6.5, 5, 3.5][f]
    c = AVISO if f < 4 else PELIGRO
    t.anillo(12, 12, r - 1.1, r, c)
    for i in range(4):
        a = math.radians(i * 90 + 45 + f * 8)
        x, y = 12 + math.cos(a) * (r + 1.2), 12 + math.sin(a) * (r + 1.2)
        t.set(x, y, claro(c, 0.4))
    t.circ(12, 12, 1.6 if f < 5 else 2.5, PELIGRO if f >= 3 else oscuro(PELIGRO, 0.4))
    if f == 5:
        t.set(12, 12, TINTA); t.set(11, 11, TINTA)
    # cruz central
    for d in (3, 4):
        if f >= 2:
            t.set(12 + d, 12, oscuro(c, 0.3)); t.set(12 - d - 1, 12, oscuro(c, 0.3))
    return t


def rayo(f):
    t = L(16, 64)
    am = DATOS
    rnd = [[8, 6, 10, 7, 11, 8, 5, 9, 7, 10, 8, 6, 9, 8],
           [8, 10, 6, 9, 5, 7, 10, 8, 11, 7, 9, 6, 8, 8],
           [8, 7, 9, 5, 8, 11, 8, 6, 9, 7, 10, 8, 7, 8]][f]
    pts = [(rnd[i], i * 64 / 13.0) for i in range(14)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        t.seg(x0, y0, x1, y1, 4.0 if f != 2 else 3.0, oscuro(am, 0.35))
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        t.seg(x0, y0, x1, y1, 2.0, am)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        t.linea(x0, y0, x1, y1, TINTA if f == 0 else claro(am, 0.6))
    # ramitas
    for i in (3, 7, 10):
        x, y = pts[i]
        dx = 4 if (i + f) % 2 else -4
        t.linea(x, y, x + dx, y + 4, am)
        t.set(x + dx, y + 4, claro(am, 0.5))
    # impacto abajo
    t.rect(4, 61, 11, 63, oscuro(am, 0.35)); t.rect(6, 62, 9, 63, am); t.set(7, 63, TINTA)
    return t


def fuego(f):
    t = L(16, 16)
    am, nar, roj = DATOS, AVISO, PELIGRO
    # llamas: tres lenguas con alturas que oscilan
    alturas = [(11, 14, 9), (13, 10, 12), (10, 13, 11), (12, 11, 14)][f]
    for i, (cx, h) in enumerate(zip((4, 8, 12), alturas)):
        base = 15
        tope = base - h
        def lengua(x, y, cx=cx, tope=tope, ancho=3.4 if i == 1 else 2.6):
            if y < tope or y > base:
                return False
            u = (y - tope) / (base - tope)
            w = ancho * (u ** 0.6)
            sway = math.sin((y + f * 3) * 0.6) * (1 - u) * 1.2
            return abs(x - cx - sway) <= w
        t.forma(lengua, roj)
        t.forma(lambda x, y, l=lengua, tope=tope: l(x, y) and y > tope + 2 and l(x - 1, y) and l(x + 1, y), nar)
        t.forma(lambda x, y, l=lengua, tope=tope: l(x, y) and y > tope + 5 and l(x - 1.6, y) and l(x + 1.6, y), am)
    for x, y in [((3, 3), (12, 2)), ((7, 1), (13, 5)), ((4, 2), (10, 4)), ((11, 1), (6, 3))][f]:
        t.set(x, y, nar)
    t.rect(5, 14, 10, 15, claro(am, 0.5))
    return t


def hielo(f):
    t = L(16, 16)
    b, bl, bo = BITS, claro(BITS, 0.55), oscuro(BITS, 0.45)
    cristales = [((8, 15), (8, 1), 3.4), ((4, 15), (1, 5), 2.6), ((12, 15), (15, 6), 2.6), ((6, 15), (4, 9), 2.0), ((11, 15), (11, 9), 2.0)]
    crec = [0.55, 0.85, 1.0, 1.0][f]
    for (x0, y0), (x1, y1), w in cristales:
        x1 = x0 + (x1 - x0) * crec; y1 = y0 + (y1 - y0) * crec
        t.poli([(x0 - w, y0), (x1, y1), (x0 + w, y0)], bo)
        t.poli([(x0 - w + 0.6, y0), (x1, y1 + 1), (x0, y0)], b)
        t.linea(x0 - 1, y0 - 1, x1, y1 + 1, bl)
    t.contorno()
    for x, y in [(), ((8, 2),), ((3, 6), (13, 4)), ((9, 1), (2, 9), (14, 7))][f]:
        t.set(x, y, TINTA)
    return t


def corrupcion(f):
    t = L(16, 16)
    v, vo, m = VENENO, oscuro(VENENO, 0.5), VIOLETA
    blobs = [(4, 9, 3), (10, 6, 3), (8, 12, 2), (12, 11, 2)]
    for i, (x, y, r) in enumerate(blobs):
        dy = -((f + i) % 4)
        t.rect(x - r + 1, y - r + 1 + dy, x + r - 1, y + r - 1 + dy, vo)
        t.rect(x - r + 1, y - r + 1 + dy, x + r - 2, y + r - 2 + dy, v)
        t.set(x - r + 1, y - r + 1 + dy, claro(v, 0.5))
    # franjas de glitch
    for i, y in enumerate([(3, 10), (6, 13), (2, 8), (5, 11)][f]):
        x0 = [1, 6, 3, 8][(f + i) % 4]
        t.rect(x0, y, x0 + 5, y, m)
        t.set(x0 + 6, y, claro(m, 0.4))
    return t


def onda(f):
    t = L(64, 64)
    r = [8, 14, 20, 25, 29, 31][f]
    g = [4.0, 3.5, 3.0, 2.2, 1.5, 1.0][f]
    t.anillo(32, 32, r - g, r, GRIS if f < 4 else GRIS_OSC)
    t.anillo(32, 32, r - min(1.2, g), r, TINTA if f < 3 else GRIS)
    if f < 2:
        t.anillo(32, 32, max(0, r - g - 2), r - g, GRIS_OSC)
    return t


def teleport(f):
    t = L(32, 32)
    w = [6, 3, 1, 3, 7][f]
    c, cb = GRIS, TINTA
    if f != 2:
        t.rect(16 - w, 0, 15 + w, 31, GRIS_OSC)
        t.rect(16 - max(1, w - 2), 0, 15 + max(1, w - 2), 31, c)
        t.rect(15, 0, 16, 31, cb)
    else:
        t.rect(15, 0, 16, 31, cb)
        t.rect(10, 15, 21, 16, cb)
    for i in range(8):
        y = (i * 9 + f * 5) % 32
        x = 16 + (((i * 5) % 9) - 4) * (2 if f in (0, 4) else 1)
        t.set(x, y, cb if i % 2 else c)
    t.elipse(16, 29, 9 if f in (0, 4) else 6, 2.2, GRIS_OSC)
    t.elipse(16, 29, 5 if f in (0, 4) else 3, 1.2, c)
    return t


def particulas():
    sq, ch, bt = L(4, 4), L(4, 4), L(4, 4)
    sq.rect(0, 0, 3, 3, GRIS); sq.rect(0, 0, 2, 2, TINTA)
    ch.set(1, 0, GRIS); ch.set(1, 2, GRIS); ch.set(0, 1, GRIS); ch.set(2, 1, GRIS); ch.set(1, 1, TINTA)
    ch.set(3, 3, GRIS_OSC)
    bt.rect(1, 0, 2, 3, TINTA); bt.set(0, 1, TINTA); bt.rect(0, 3, 3, 3, GRIS)
    return [sq, ch, bt]


# =============================================================================== registro
OBJETOS = [  # id, función, frames, fps, loop
    ('xp', xp, 4, 8, True), ('bits', bits, 4, 10, True), ('datos', datos, 4, 8, True), ('vida', vida, 4, 6, True),
    ('pedestal', pedestal, 4, 6, True), ('tienda', tienda, 2, 2, True), ('mina', mina, 2, 4, True),
    ('dron', dron, 4, 12, True), ('torreta', torreta, 2, 10, True), ('cartel', cartel, 2, 2, True),
]
FX = [
    ('bala_jugador', bala_jugador, 2, 16, True), ('bala_enemiga', bala_enemiga, 2, 10, True),
    ('bala_jefe', bala_jefe, 2, 10, True), ('tajo', tajo, 5, 24, False), ('dagas', dagas, 3, 20, False),
    ('impacto', impacto, 4, 20, False), ('explosion', explosion, 7, 16, False), ('muerte', muerte, 6, 14, False),
    ('aviso', aviso, 6, 10, False), ('rayo', rayo, 3, 20, True), ('fuego', fuego, 4, 10, True),
    ('hielo', hielo, 4, 8, False), ('corrupcion', corrupcion, 4, 8, True), ('onda', onda, 6, 20, False),
    ('teleport', teleport, 5, 18, False),
]
NEUTROS = {'impacto', 'muerte', 'onda', 'teleport', 'particulas'}


def generar(MAN, ver):
    for cat, lista, carpeta in (('objetos', OBJETOS, 'objetos'), ('fx', FX, 'fx')):
        for sid, fn, n, fps, loop in lista:
            fr = [fn(i) for i in range(n)]
            p = guardar(tira(fr), 'assets', 'sprites', carpeta, sid + '.png')
            MAN.tira(sid, p, fr, fps=fps, loop=loop, extra={'neutro_para_modulate': True} if sid in NEUTROS else None)
            ver(cat, sid, tira(fr))
    fr = particulas()
    p = guardar(tira(fr), 'assets', 'sprites', 'fx', 'particulas.png')
    MAN.tira('particulas', p, fr, fps=1, loop=False,
             extra={'neutro_para_modulate': True, 'nota': 'frames: 0 cuadrado, 1 chispa, 2 bit (usar como texturas sueltas)'})
    ver('fx', 'particulas', tira(fr))
