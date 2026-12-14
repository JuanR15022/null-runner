"""Atlas extra del hub /dev/null ampliado (GDD §14.7), celdas de 16 px: alfombra/camino, decoraciones por zona
(taller, archivo, mirador), ventanal del mirador (final A / final B), arcos de entrada por zona y farolillos.
Misma paleta cálida que el atlas base del hub (mundo_tiles.pal('hub'))."""
import math

from exp_base import *  # noqa: F401,F403
import mundo_tiles as MT

P = MT.pal('hub')
MAD = MADERA
MT_ = [P['metal_osc'], mezclar(P['metal_osc'], P['metal'], 0.5), P['metal'], P['metal_luz']]
CALIDA = AMBAR


def _L(w, h):
    return Lienzo(w, h)


# ---------------------------------------------------------------- alfombra 3×3 + camino
ALF = [mezclar(PARED_1, AVISO, t) for t in (0.12, 0.22, 0.34, 0.5)]


def alfombra(ix, iy):
    """Pieza (ix, iy) de 0..2: esquinas, bordes y centro de una alfombra con greca de circuito."""
    L = _L(16, 16)
    L.rect(0, 0, 15, 15, ALF[1])
    for y in range(16):
        for x in range(16):
            if (x + y) % 4 == 0:
                L.px(x, y, ALF[0])
    for x in range(16):     # greca cuadrada (patrón de pistas)
        for y in range(16):
            if ((x // 4 + y // 4) % 2 == 0) and (x % 4 == 1 or y % 4 == 1) and 3 <= x <= 12 and 3 <= y <= 12 and ix == 1 and iy == 1:
                L.px(x, y, ALF[2])
    borde = ALF[3]
    if iy == 0:
        L.rect(0, 0, 15, 2, ALF[2]); L.rect(0, 1, 15, 1, borde); L.rect(0, 0, 15, 0, ALF[0])
    if iy == 2:
        L.rect(0, 13, 15, 15, ALF[2]); L.rect(0, 14, 15, 14, borde); L.rect(0, 15, 15, 15, ALF[0])
    if ix == 0:
        L.rect(0, 0, 2, 15, ALF[2]); L.rect(1, 0, 1, 15, borde); L.rect(0, 0, 0, 15, ALF[0])
    if ix == 2:
        L.rect(13, 0, 15, 15, ALF[2]); L.rect(14, 0, 14, 15, borde); L.rect(15, 0, 15, 15, ALF[0])
    if (ix, iy) != (1, 1):
        for k in range(2, 14, 4):
            if iy in (0, 2):
                L.px(k, 1 if iy == 0 else 14, CALIDA)
            if ix in (0, 2):
                L.px(1 if ix == 0 else 14, k, CALIDA)
    if iy == 2 and ix == 1:
        for x in range(0, 16, 2):
            L.px(x, 15, ALF[2])     # flecos
    return L


def camino(tipo):
    """Camino de baldosas con línea de luz central: h, v, cruce, fin_*."""
    L = _L(16, 16)
    base, luz, osc = mezclar(P['suelo'], PARED_2, 0.6), mezclar(P['suelo'], PARED_2, 0.9), P['suelo_osc']
    h = tipo in ('h', 'cruce', 'fin_der')
    v = tipo in ('v', 'cruce', 'fin_abajo')
    if h:
        L.rect(0, 3, 15, 12, base); L.rect(0, 3, 15, 3, luz); L.rect(0, 12, 15, 12, osc)
        for x in (0, 8):
            L.rect(x, 4, x, 11, osc)
    if v:
        L.rect(3, 0, 12, 15, base); L.rect(3, 0, 3, 15, luz); L.rect(12, 0, 12, 15, osc)
        for y in (0, 8):
            L.rect(4, y, 11, y, osc)
    if tipo == 'cruce':
        L.rect(4, 4, 11, 11, base)
        L.mapa([".aa.", "aAAa", "aAAa", ".aa."], {'a': oscuro(CALIDA, 0.4), 'A': CALIDA}, 6, 6)
    elif h:
        for x in range(1, 16, 4):
            L.px(x, 7, CALIDA); L.px(x + 1, 7, oscuro(CALIDA, 0.45))
    elif v:
        for y in range(1, 16, 4):
            L.px(7, y, CALIDA); L.px(7, y + 1, oscuro(CALIDA, 0.45))
    if tipo == 'fin_der':
        L.rect(12, 3, 15, 12, (0, 0, 0, 0)); L.rect(12, 4, 12, 11, osc)
    if tipo == 'fin_abajo':
        L.rect(3, 12, 12, 15, (0, 0, 0, 0)); L.rect(4, 12, 11, 12, osc)
    return L


# ---------------------------------------------------------------- TALLER (herramientas y cajas)
def panel_herramientas():
    L = _L(16, 32)
    c = _L(16, 32)
    caja_sombreada(c, 0, 1, 15, 22, MAD, fondo=1)
    c.rect(2, 3, 13, 20, mezclar(MAD[0], FONDO, 0.3))
    for y in range(4, 20, 3):                    # agujeros del panel perforado
        for x in range(3, 13, 3):
            c.px(x, y, MAD[1])
    # herramientas colgadas
    c.rect(4, 5, 4, 12, MT_[3]); c.rect(3, 5, 5, 6, MT_[2])                   # llave inglesa
    c.rect(8, 6, 8, 11, MAD[3]); c.rect(7, 4, 9, 6, MT_[2]); c.px(8, 4, MT_[3])  # martillo
    c.rect(11, 5, 11, 9, BITS); c.rect(11, 10, 11, 13, mezclar(PARED_2, PELIGRO, 0.55))  # destornillador
    for i in range(6):                             # rollo de cable
        a = math.radians(i * 60)
        c.px(int(round(5 + math.cos(a) * 2)), int(round(17 + math.sin(a) * 2)), CALIDA if i % 2 else oscuro(CALIDA, 0.4))
    c.rect(9, 15, 12, 18, MT_[1]); c.px(10, 16, RECOMPENSA)                   # multímetro
    # patas
    c.rect(1, 23, 2, 30, MAD[1]); c.rect(13, 23, 14, 30, MAD[0])
    c.contorno()
    L.pegar(c)
    return L


def banco_trabajo():
    L = _L(32, 16)
    c = _L(32, 16)
    caja_sombreada(c, 0, 4, 31, 7, MAD)
    c.rect(0, 4, 31, 4, MAD[3])
    for x in (1, 28):
        c.rect(x, 8, x + 2, 15, MAD[1]); c.rect(x, 8, x, 15, MAD[2])
    c.rect(3, 11, 28, 11, MAD[0])
    # tornillo de banco + placa con chips + soldador
    caja_sombreada(c, 2, 1, 6, 4, MT_)
    c.rect(10, 2, 17, 3, mezclar(PARED_2, RECOMPENSA, 0.35)); c.px(12, 2, CALIDA); c.px(15, 2, RECOMPENSA)
    c.linea(21, 3, 25, 1, MT_[3]); c.px(26, 1, AVISO); c.px(20, 3, MT_[1])
    c.contorno()
    L.pegar(c)
    L.px(27, 0, alfa(TINTA, 140))
    return L


def caja_herramientas():
    L = _L(16, 16)
    c = _L(16, 16)
    r = R(mezclar(PELIGRO, PARED_2, 0.45), 0.55, 0.35)
    caja_sombreada(c, 1, 7, 14, 14, r, fondo=1)
    poli_sombreado(c, [(1, 7), (3, 4), (12, 4), (14, 7)], r)
    c.rect(5, 1, 10, 1, MT_[2]); c.rect(5, 1, 5, 4, MT_[2]); c.rect(10, 1, 10, 4, MT_[1])
    c.rect(1, 9, 14, 9, r[0]); c.px(7, 10, MT_[3]); c.px(8, 10, MT_[2])
    c.contorno()
    L.pegar(c)
    return L


def bobina_cable():
    L = _L(16, 16)
    c = _L(16, 16)
    elipse_sombreada(c, 8, 9, 7, 6, MAD)
    c.a[m_elipse(16, 16, 8, 9, 5, 4)] = mezclar(PARED_2, BITS, 0.45)
    for y in range(6, 13, 2):
        for x in range(4, 13):
            if c.get(x, y)[:3] == mezclar(PARED_2, BITS, 0.45)[:3]:
                c.px(x, y, mezclar(PARED_2, BITS, 0.65))
    c.a[m_elipse(16, 16, 8, 9, 1.6, 1.4)] = MAD[0]
    c.linea(13, 11, 15, 15, mezclar(PARED_2, BITS, 0.55))
    c.contorno()
    L.pegar(c)
    return L


def cajas_taller():
    L = _L(16, 32)
    c = _L(16, 32)
    for (x0, y0, x1, y1, sello) in ((0, 18, 15, 30, AVISO), (2, 8, 13, 18, RECOMPENSA), (4, 1, 11, 8, BITS)):
        caja_sombreada(c, x0, y0, x1, y1, CARTON, fondo=1)
        c.rect(x0, y0, x1, y0, CARTON[3])
        c.rect((x0 + x1) // 2, y0, (x0 + x1) // 2, y1 - 1, mezclar(CARTON[3], TINTA, 0.3))
        c.px(x0 + 2, y1 - 2, sello); c.px(x0 + 3, y1 - 2, oscuro(sello, 0.4))
    c.contorno()
    L.pegar(c)
    return L


def soldador():
    L = _L(16, 16)
    c = _L(16, 16)
    caja_sombreada(c, 2, 10, 13, 14, MT_, fondo=1)
    c.px(4, 12, AVISO); c.px(6, 12, oscuro(AVISO, 0.4)); c.rect(9, 12, 12, 12, MT_[0])
    c.linea(7, 10, 11, 4, MT_[2]); c.linea(11, 4, 13, 2, MT_[3])
    c.px(3, 9, MT_[1]); c.linea(3, 9, 5, 5, MT_[1])
    c.contorno()
    L.pegar(c)
    L.px(14, 1, AVISO); L.px(14, 0, alfa(TINTA, 150))
    return L


# ---------------------------------------------------------------- ARCHIVO (cintas y vitrinas)
def estanteria_cintas():
    L = _L(16, 32)
    c = _L(16, 32)
    caja_sombreada(c, 0, 1, 15, 30, MAD, fondo=1)
    for y in (2, 11, 20):
        c.rect(2, y, 13, y + 7, mezclar(MAD[0], FONDO, 0.3))
        c.rect(1, y + 8, 14, y + 8, MAD[3])
        for i, x in enumerate((3, 6, 9)):            # carretes de cinta de perfil
            col = [MAGENTA, CALIDA, BITS][(i + y) % 3]
            m = m_elipse(16, 32, x + 1.5, y + 4.5, 1.6, 3)
            c.a[m] = mezclar(PARED_2, COMUN, 0.45)
            c.px(x + 1, y + 4, col)
        c.px(12, y + 6, MAGENTA); c.px(12, y + 5, oscuro(MAGENTA, 0.4))
    c.contorno()
    L.pegar(c)
    return L


def vitrina():
    L = _L(16, 32)
    c = _L(16, 32)
    caja_sombreada(c, 1, 22, 14, 30, MAD, fondo=1)
    c.rect(3, 25, 12, 25, MAD[0]); c.px(7, 27, CALIDA)
    # urna de cristal
    c.rect(1, 4, 14, 21, mezclar(PARED_1, MAGENTA, 0.12))
    c.rect(1, 3, 14, 3, MT_[3]); c.rect(1, 4, 1, 21, MT_[2]); c.rect(14, 4, 14, 21, MT_[1])
    c.linea(3, 6, 5, 4, alfa(TINTA, 200)); c.linea(3, 9, 8, 4, alfa(TINTA, 120))
    # reliquia: fragmento de memoria sobre cojín
    c.rect(5, 18, 10, 20, mezclar(PARED_2, EPICO, 0.5)); c.rect(5, 18, 10, 18, mezclar(PARED_2, EPICO, 0.7))
    c.mapa(["..m..", ".mMm.", "mMwMm", ".mMm.", "..m.."], {'m': MAGENTA, 'M': claro(MAGENTA, 0.4), 'w': TINTA}, 5, 11)
    c.contorno()
    L.pegar(c)
    return L


def fichero():
    L = _L(16, 16)
    c = _L(16, 16)
    caja_sombreada(c, 1, 5, 14, 14, MAD, fondo=1)
    for x0 in (2, 8):
        c.rect(x0, 6, x0 + 5, 9, MAD[3]); c.rect(x0, 10, x0 + 5, 13, MAD[2])
        c.px(x0 + 2, 8, CALIDA); c.px(x0 + 2, 12, CALIDA)
    # fichas asomando
    for x in range(3, 13, 2):
        c.px(x, 4, CREMA if x % 4 == 1 else mezclar(CREMA, PARED_2, 0.3))
    c.contorno()
    L.pegar(c)
    return L


def carrito_cintas():
    L = _L(16, 16)
    c = _L(16, 16)
    caja_sombreada(c, 1, 6, 14, 11, MT_)
    for x in (3, 7, 11):
        m = m_elipse(16, 16, x + 1, 5, 1.6, 2.4)
        c.a[m] = mezclar(PARED_2, COMUN, 0.45)
        c.px(x + 1, 4, [MAGENTA, BITS, CALIDA][x % 3])
    for x in (3, 12):
        c.a[m_elipse(16, 16, x, 13.5, 1.6, 1.6)] = MT_[0]
    c.linea(14, 6, 15, 2, MT_[3])
    c.contorno()
    L.pegar(c)
    return L


def expedientes():
    L = _L(16, 16)
    c = _L(16, 16)
    for i, (y, dx) in enumerate(((11, 0), (8, 1), (5, -1), (2, 1))):
        col = [mezclar(CREMA, PARED_2, 0.25), mezclar(MAGENTA, PARED_2, 0.45), mezclar(CREMA, PARED_2, 0.35), mezclar(BITS, PARED_2, 0.45)][i]
        caja_sombreada(c, 2 + dx, y, 13 + dx, y + 2, R(col, 0.5, 0.35))
    c.rect(9, 3, 10, 13, mezclar(PELIGRO, PARED_2, 0.4))
    c.contorno()
    L.pegar(c)
    return L


def lampara_lectura():
    L = _L(16, 32)
    c = _L(16, 32)
    caja_sombreada(c, 4, 28, 11, 30, MT_)
    c.rect(7, 12, 8, 28, MT_[1]); c.rect(7, 12, 7, 28, MT_[2])
    c.linea(8, 12, 12, 8, MT_[2])
    poli_sombreado(c, [(9, 9), (15, 4), (15, 8), (12, 11)], R(mezclar(MENTA, PARED_2, 0.4), 0.55, 0.4))
    c.contorno()
    L.pegar(c)
    L.px(13, 11, CALIDA); L.px(14, 10, claro(CALIDA, 0.5)); L.px(12, 12, alfa(CALIDA, 160))
    return L


# ---------------------------------------------------------------- MIRADOR
def barandilla(tipo):
    """tipo: h (tramo), fin (poste final)."""
    L = _L(16, 16)
    c = _L(16, 16)
    c.rect(0, 4, 15, 5, MT_[3]); c.rect(0, 6, 15, 6, MT_[1])
    for x in range(1, 16, 4):
        c.rect(x, 7, x, 14, MT_[2])
    c.rect(0, 14, 15, 15, MT_[1])
    if tipo == 'fin':
        c.rect(12, 2, 15, 15, MT_[2]); c.rect(12, 2, 15, 2, MT_[3]); c.px(13, 3, CALIDA)
    for x in range(2, 16, 8):
        c.px(x, 4, CALIDA)
    c.contorno()
    L.pegar(c)
    return L


def banco_mirador():
    L = _L(32, 16)
    c = _L(32, 16)
    caja_sombreada(c, 1, 6, 30, 8, MAD)
    caja_sombreada(c, 1, 1, 30, 3, MAD)
    for x in (3, 27):
        c.rect(x, 3, x + 1, 6, MT_[1]); c.rect(x, 9, x + 1, 14, MT_[1])
    c.contorno()
    L.pegar(c)
    return L


def prismaticos():
    L = _L(16, 32)
    c = _L(16, 32)
    caja_sombreada(c, 4, 28, 11, 30, MT_)
    c.rect(7, 14, 8, 28, MT_[1]); c.rect(7, 14, 7, 28, MT_[2])
    caja_sombreada(c, 2, 6, 13, 13, R(mezclar(AZUL, PARED_2, 0.5), 0.55, 0.4))
    for x in (2, 9):
        c.rect(x, 4, x + 4, 6, MT_[2]); c.px(x + 1, 5, JUGADOR); c.px(x + 2, 5, oscuro(JUGADOR, 0.3))
    c.rect(4, 10, 11, 10, MT_[3]); c.px(12, 12, CALIDA)
    c.contorno()
    L.pegar(c)
    return L


def maceta_mirador():
    L = _L(16, 16)
    c = _L(16, 16)
    poli_sombreado(c, [(4, 10), (12, 10), (11, 15), (5, 15)], CARTON)
    h = R(mezclar(MENTA, PARED_2, 0.3), 0.5, 0.4)
    for pts in ([(8, 10), (2, 4), (5, 3)], [(8, 10), (14, 3), (12, 7)], [(8, 10), (7, 0), (10, 2)], [(8, 10), (3, 8), (5, 7)]):
        c.a[m_poli(16, 16, pts)] = h[2]
    c.px(4, 4, h[3]); c.px(12, 4, h[3]); c.px(8, 2, h[3])
    c.contorno()
    L.pegar(c)
    return L


def ventanal(final):
    """Ventanal 48×32 a la Malla. final 'A' = luminoso (ciudad viva, cielo claro), 'B' = ámbar frío (vigilancia)."""
    L = _L(48, 32)
    if final == 'A':
        cielo = [mezclar(AZUL, JUGADOR, 0.3), mezclar(PARED_2, JUGADOR, 0.45), mezclar(PARED_2, JUGADOR, 0.25)]
        luz, luz2, edif = JUGADOR_BRILLO, RECOMPENSA, mezclar(PARED_2, AZUL, 0.35)
    else:
        cielo = [mezclar(PARED_1, AMBAR, 0.35), mezclar(PARED_1, AMBAR, 0.22), mezclar(PARED_1, AMBAR, 0.1)]
        luz, luz2, edif = AMBAR, CREMA, mezclar(PARED_1, FONDO, 0.25)
    # cielo en bandas (sin degradado)
    for y in range(2, 30):
        L.rect(2, y, 45, y, cielo[0] if y < 10 else cielo[1] if y < 18 else cielo[2])
    if final == 'A':
        L.a[m_elipse(48, 32, 34, 9, 4, 4)] = claro(JUGADOR_BRILLO, 0.5)     # 'sol' de la Malla
        L.a[m_elipse(48, 32, 34, 9, 2.4, 2.4)] = TINTA
        for (x, y) in ((8, 4), (16, 7), (42, 5), (24, 3)):
            L.px(x, y, TINTA)
    else:
        L.a[m_elipse(48, 32, 34, 9, 4, 4)] = oscuro(AMBAR, 0.3)            # ojo de vigilancia
        L.a[m_elipse(48, 32, 34, 9, 1.6, 2.4)] = PELIGRO
        L.px(33, 8, TINTA)
        for x in range(4, 44, 6):
            L.px(x, 13, oscuro(AMBAR, 0.2))                                 # líneas de escaneo
    # skyline de la Malla (rascacielos-servidor)
    edificios = [(2, 18), (6, 12), (11, 16), (15, 9), (20, 14), (25, 11), (30, 17), (34, 13), (39, 10), (43, 15)]
    for i, (x, top) in enumerate(edificios):
        w = 4 if i % 2 else 3
        L.rect(x, top, x + w, 29, edif)
        L.rect(x, top, x, 29, claro(edif, 0.2))
        for yy in range(top + 2, 28, 3):
            for xx in range(x + 1, x + w, 2):
                if (xx * 7 + yy * 3 + i) % 5 < (3 if final == 'A' else 2):
                    L.px(xx, yy, luz if (xx + yy) % 3 else luz2)
        if i % 3 == 0:
            L.px(x + 1, top - 1, luz2 if final == 'A' else PELIGRO)
    # marco del ventanal con parteluces y reflejo
    marco = MT_
    L.rect(0, 0, 47, 1, marco[3]); L.rect(0, 30, 47, 31, marco[1])
    L.rect(0, 0, 1, 31, marco[2]); L.rect(46, 0, 47, 31, marco[1])
    for x in (16, 31):
        L.rect(x, 2, x, 29, marco[2])
    L.rect(2, 15, 45, 15, marco[2])
    for k in range(5):
        L.px(4 + k, 6 - k, alfa(TINTA, 120)); L.px(20 + k, 13 - k, alfa(TINTA, 90))
    L.contorno()
    return L


# ---------------------------------------------------------------- arcos de entrada 32×32 y farolillos
ZONAS_HUB = {  # zona: (acento, símbolo 5×5)
    'plaza': (JUGADOR, [".v.v.", "vvvvv", ".v.v.", "vvvvv", ".v.v."]),
    'taller': (PERSONAJE['parche'], ["vv...", "vvv..", ".vvv.", "..vvv", "...vv"]),
    'archivo': (MAGENTA, ["vvvvv", "v...v", "vvvvv", "v...v", "vvvvv"]),
    'rincon_bit': (RECOMPENSA, [".vvv.", "vv.vv", "vvvvv", "v.v.v", "vvvvv"]),
    'espejos': (COMUN, ["..v..", ".v.v.", "v...v", ".v.v.", "..v.."]),
    'contratos': (AZUL, ["vvvvv", "v.v.v", "vvvvv", "v...v", "vvvvv"]),
    'buzon': (BITS, ["vvvvv", "vv.vv", "v.v.v", "v...v", "vvvvv"]),
    'abuela': (EPICO, [".v.v.", "v.v.v", ".v.v.", "v.v.v", ".v.v."]),
    'mirador': (CREMA, ["..v..", ".vvv.", "vvvvv", "..v..", "..v.."]),
}


def arco(zona):
    acento, simbolo = ZONAS_HUB[zona]
    L = _L(32, 32)
    c = _L(32, 32)
    piedra = MT_
    m = m_rect(32, 32, 0, 3, 31, 31) & ~(m_rect(32, 32, 5, 12, 26, 31) | m_elipse(32, 32, 16, 13, 11, 9))
    sombrear(c, m, piedra, luz=1, sombra=1, fondo=1)
    # dovelas
    for a in range(200, 341, 20):
        ra = math.radians(a)
        c.px(int(round(15.5 + math.cos(ra) * 12)), int(round(12.5 + math.sin(ra) * 10)), piedra[0])
    # neón del arco (color de la zona)
    for a in range(180, 361, 3):
        ra = math.radians(a)
        c.px(int(round(15.5 + math.cos(ra) * 11.5)), int(round(12.5 + math.sin(ra) * 9.5)), acento)
    for y in range(13, 31):
        c.px(5, y, acento if y % 4 else claro(acento, 0.5)); c.px(26, y, oscuro(acento, 0.35))
    # placa con el símbolo de la zona
    caja_sombreada(c, 11, 0, 20, 6, MT_)
    c.mapa(simbolo, {'v': acento}, 13, 1)
    c.contorno()
    L.pegar(c)
    return L


def farolillo(tipo, encendido=True):
    """tipo 'pie' (16×32) o 'colgante' (16×16)."""
    h = 32 if tipo == 'pie' else 16
    L = _L(16, h)
    c = _L(16, h)
    y0 = 2 if tipo == 'colgante' else 3
    if tipo == 'colgante':
        c.rect(7, 0, 8, 2, MT_[1])
    else:
        caja_sombreada(c, 5, 28, 10, 30, MT_)
        c.rect(7, 13, 8, 28, MT_[1]); c.rect(7, 13, 7, 28, MT_[2])
    luz = CALIDA if encendido else oscuro(CALIDA, 0.65)
    c.rect(4, y0, 11, y0 + 1, MT_[3])
    c.rect(5, y0 + 2, 10, y0 + 8, luz)
    c.rect(5, y0 + 2, 5, y0 + 8, claro(luz, 0.4) if encendido else luz)
    c.rect(10, y0 + 2, 10, y0 + 8, oscuro(luz, 0.3))
    c.rect(7, y0 + 2, 8, y0 + 8, MT_[1] if not encendido else claro(luz, 0.5))
    c.rect(4, y0 + 9, 11, y0 + 9, MT_[2])
    if encendido:
        c.px(7, y0 + 4, TINTA)
    c.contorno()
    L.pegar(c)
    return L


# ---------------------------------------------------------------- empaquetado del atlas
def piezas():
    p = []
    for iy in range(3):
        for ix in range(3):
            p.append(('alfombra_%d_%d' % (ix, iy), alfombra(ix, iy)))
    for t in ('h', 'v', 'cruce', 'fin_der', 'fin_abajo'):
        p.append(('camino_' + t, camino(t)))
    p += [('taller_panel_herramientas', panel_herramientas()), ('taller_banco', banco_trabajo()),
          ('taller_caja_herramientas', caja_herramientas()), ('taller_bobina', bobina_cable()),
          ('taller_cajas', cajas_taller()), ('taller_soldador', soldador()),
          ('archivo_estanteria_cintas', estanteria_cintas()), ('archivo_vitrina', vitrina()), ('archivo_fichero', fichero()),
          ('archivo_carrito_cintas', carrito_cintas()), ('archivo_expedientes', expedientes()),
          ('archivo_lampara', lampara_lectura()),
          ('mirador_barandilla', barandilla('h')), ('mirador_barandilla_fin', barandilla('fin')),
          ('mirador_banco', banco_mirador()), ('mirador_prismaticos', prismaticos()), ('mirador_maceta', maceta_mirador()),
          ('mirador_ventanal_a', ventanal('A')), ('mirador_ventanal_b', ventanal('B'))]
    for z in ZONAS_HUB:
        p.append(('arco_' + z, arco(z)))
    p += [('farolillo_pie', farolillo('pie')), ('farolillo_pie_apagado', farolillo('pie', False)),
          ('farolillo_colgante', farolillo('colgante')), ('farolillo_colgante_apagado', farolillo('colgante', False))]
    return p


def empaquetar(lista, ancho=256):
    """Estanterías por filas de celdas de 16: cada pieza ocupa ceil(w/16)×ceil(h/16) celdas."""
    cols = ancho // 16
    ocup = {}
    pos = {}

    def libre(cx, cy, cw, ch):
        return cx + cw <= cols and all((x, y) not in ocup for x in range(cx, cx + cw) for y in range(cy, cy + ch))

    for nombre, t in lista:
        cw, ch = -(-t.w // 16), -(-t.h // 16)
        cy = 0
        while True:
            hecho = False
            for cx in range(cols):
                if libre(cx, cy, cw, ch):
                    for x in range(cx, cx + cw):
                        for y in range(cy, cy + ch):
                            ocup[(x, y)] = nombre
                    pos[nombre] = (cx * 16, cy * 16, t.w, t.h)
                    hecho = True
                    break
            if hecho:
                break
            cy += 1
    alto = (max(y for (_, y) in ocup) + 1) * 16
    A = Lienzo(ancho, alto)
    for nombre, t in lista:
        x, y, w, h = pos[nombre]
        A.pegar(t, x, y)
    return A, {k: list(v) for k, v in pos.items()}


def generar(M):
    lista = piezas()
    A, pos = empaquetar(lista)
    ruta = os.path.join(DIR_EXP, 'atlas_hub_extra.png')
    guardar_png(A, ruta)
    M.d['atlas']['hub_extra'] = {
        'ruta': res(ruta), 'celda': 16, 'piezas': pos,
        'notas': ('Piezas sueltas (no autotile) para el hub ampliado. alfombra_<x>_<y> = 9-slice 3×3 (0..2). '
                  'Las de 16×32 / 32×16 / 32×32 / 48×32 ocupan varias celdas; [x, y, ancho, alto] en píxeles. '
                  'mirador_ventanal_a = final A (luminoso), _b = final B (ámbar frío). arco_<zona> = entrada a cada zona.')}
    M.hojas.setdefault('hub', []).append(('atlas_hub_extra', [A]))
    M.hojas.setdefault('hub_piezas', []).extend([(n, [t]) for n, t in lista if t.w <= 16 and t.h <= 16])
    M.hojas.setdefault('hub_grandes', []).extend([(n, [t]) for n, t in lista if t.w > 16 or t.h > 16])
