"""UI de NULL//RUNNER: paneles 9-patch, botones, tarjetas, barras, retícula, iconos de mando/teclas, logo, icono y portada."""
import math
from PIL import Image
from mundo_base import *

AMBAR = ZONA[3][0]
CREMA = ZONA[3][1]
MAGENTA = ZONA[2][0]
VIOLETA = ZONA[2][1]
AZUL = ZONA[1][1]
LUCI = PERSONAJE['luci']


def h(x, y, s=0):
    """Hash determinista 0..1 (para patrones fijos, no ruido aleatorio)."""
    n = (x * 374761393 + y * 668265263 + s * 1442695041) & 0xFFFFFFFF
    n = (n ^ (n >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def corte(w, hh, c):
    """Polígono de rectángulo con esquinas cortadas a 45° (c píxeles)."""
    def f(x, y):
        x, y = int(round(x)), int(round(y))
        X, Y = w - 1 - x, hh - 1 - y
        return 0 <= x < w and 0 <= y < hh and x + y >= c and X + y >= c and x + Y >= c and X + Y >= c
    return f


def marco_cortado(w, hh, c, fondo, borde, grosor=1, brillo=None):
    t = L(w, hh)
    f = corte(w, hh, c)
    t.forma(lambda x, y: f(x - 0.5, y - 0.5), borde)
    t.forma(lambda x, y: f(x - 0.5, y - 0.5) and all(f(x - 0.5 + dx, y - 0.5 + dy) for dx in range(-grosor, grosor + 1)
                                                     for dy in range(-grosor, grosor + 1)), fondo)
    if brillo:
        # brillo en el corte superior izquierdo
        for i in range(c + 1):
            if t.get(i, c - i) == borde or t.get(i, c - i) is not None:
                t.set(i, c - i, brillo)
    return t


# ------------------------------------------------------------------ paneles y botones
def panel(tipo):
    acento = {'normal': AZUL, 'destacado': JUGADOR, 'peligro': PELIGRO}[tipo]
    g = 2 if tipo != 'normal' else 1
    t = marco_cortado(24, 24, 5, PANEL, acento, g, brillo=claro(acento, 0.5))
    # línea interior tenue y marcas de esquina
    inner = mezclar(PANEL, acento, 0.22)
    for x in range(7, 17):
        t.set(x, g + 1, inner)
    t.set(23 - g - 1, 23 - g - 3, claro(acento, 0.3)) if tipo != 'normal' else None
    t.set(g + 1, 23 - 6, inner); t.set(23 - g - 1, 6, inner)
    return t


def boton(estado):
    w, hh = 24, 16
    if estado == 'normal':
        t = marco_cortado(w, hh, 3, mezclar(PANEL, JUGADOR, 0.06), oscuro(JUGADOR, 0.45))
        for x in range(4, 20):
            t.set(x, 1, mezclar(PANEL, JUGADOR, 0.18))
    elif estado == 'foco':
        t = marco_cortado(w, hh, 3, mezclar(PANEL, JUGADOR, 0.16), JUGADOR, brillo=JUGADOR_BRILLO)
        for x in range(4, 20):
            t.set(x, 1, mezclar(PANEL, JUGADOR, 0.35))
        for x in range(5, 19):
            t.set(x, 14, mezclar(PANEL, JUGADOR, 0.3))
    else:  # pulsado
        t = marco_cortado(w, hh, 3, mezclar(PANEL, FONDO, 0.3), JUGADOR)
        for x in range(3, 21):
            t.set(x, 1, FONDO)
        for x in range(4, 20):
            t.set(x, 2, mezclar(FONDO, PANEL, 0.5))
    return t


def tarjeta(rareza):
    w, hh = 64, 88
    c = RAREZA[rareza]
    g = {'comun': 1, 'raro': 2, 'epico': 2}[rareza]
    t = marco_cortado(w, hh, 7, PANEL, c, g, brillo=claro(c, 0.55))
    # cabecera con hueco para icono 32x32
    for y in range(g + 1, 42):
        for x in range(w):
            if t.get(x, y) == PANEL:
                t.set(x, y, mezclar(PANEL, c, 0.10))
    for x in range(w):
        if t.get(x, 42) == PANEL:
            t.set(x, 42, mezclar(PANEL, c, 0.45))
    t.marco(15, 5, 48, 38, mezclar(PANEL, c, 0.35))
    t.rect(16, 6, 47, 37, mezclar(PANEL, FONDO, 0.35))
    for x, y in ((15, 5), (48, 5), (15, 38), (48, 38)):
        t.set(x, y, c)
    # gemas de rareza en la base (1/2/3)
    n = {'comun': 1, 'raro': 2, 'epico': 3}[rareza]
    x0 = 32 - (n * 6 - 2) // 2
    for i in range(n):
        x = x0 + i * 6
        t.rect(x, 81, x + 3, 84, oscuro(c, 0.3)); t.rect(x, 81, x + 2, 83, c); t.set(x, 81, claro(c, 0.6))
    # líneas de texto guía (muy tenues, el motor pone el texto encima)
    if rareza == 'epico':
        for y in (2, hh - 3):
            for x in range(20, 44, 2):
                t.set(x, y, claro(c, 0.3))
        for (x, y) in ((4, 44), (59, 44)):
            t.rect(x, y - 2, x, y + 2, c); t.rect(x - 1, y, x + 1, y, c)
    if rareza == 'raro':
        t.set(3, 44, c); t.set(60, 44, c)
    return t


# ------------------------------------------------------------------ barras
def barra_marco(w, hh, acento):
    t = marco_cortado(w, hh, 2, FONDO, mezclar(PARED_2, acento, 0.35))
    for x in range(3, w - 3):
        t.set(x, 0, claro(mezclar(PARED_2, acento, 0.35), 0.25))
    return t


def barra_relleno(w, hh, c):
    t = L(w, hh)
    t.rect(0, 0, w - 1, hh - 1, c)
    t.rect(0, 0, w - 1, 0, claro(c, 0.5))
    t.rect(0, hh - 1, w - 1, hh - 1, oscuro(c, 0.35))
    for x in range(3, w, 6):
        t.set(x, hh - 1, oscuro(c, 0.55))
    return t


def barra_jefe_marco():
    w, hh = 168, 14
    t = L(w, hh)
    base = mezclar(PARED_2, PELIGRO, 0.3)
    t.pegar(marco_cortado(w - 12, 10, 2, FONDO, base), 12, 2)
    # remate con calavera a la izquierda
    t.poli([(0, 7), (7, 0), (14, 7), (7, 14)], base)
    t.poli([(2, 7), (7, 2), (12, 7), (7, 12)], mezclar(PARED_2, PELIGRO, 0.55))
    t.rect(5, 5, 9, 8, mezclar(TINTA, PELIGRO, 0.2)); t.rect(6, 9, 8, 9, mezclar(TINTA, PELIGRO, 0.2))
    t.set(6, 6, PELIGRO); t.set(8, 6, PELIGRO)
    # marcas de fase (66 % y 33 %)
    for f in (0.34, 0.67):
        x = 14 + int((w - 16) * f)
        t.rect(x, 1, x, 12, claro(base, 0.4))
    t.rect(w - 2, 4, w - 1, 9, base)
    t.contorno()
    return t


# ------------------------------------------------------------------ retícula y mandos
def reticula():
    t = L(16, 16)
    c, cb = JUGADOR, JUGADOR_BRILLO
    for x0, y0, x1, y1 in ((7, 1, 8, 4), (7, 11, 8, 14), (1, 7, 4, 8), (11, 7, 14, 8)):
        t.rect(x0, y0, x1, y1, c)
    t.set(7, 1, cb); t.set(1, 7, cb)
    for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)):
        t.set(x, y, oscuro(c, 0.3))
    t.rect(7, 7, 8, 8, cb)
    t.contorno()
    return t


def boton_mando(letra):
    t = L(16, 16)
    col = {'A': RECOMPENSA, 'B': LUCI, 'X': BITS, 'Y': DATOS}.get(letra)
    if col:
        t.circ(8, 8, 7, mezclar(PARED_2, col, 0.25))
        t.circ(8, 8, 6, mezclar(PANEL, col, 0.12))
        t.anillo(8, 8, 5.4, 7, mezclar(PARED_2, col, 0.35), 180, 270)
        texto(t, 6, 5, letra, oscuro(col, 0.55), fuente=F57)
        texto(t, 5, 4, letra, col, fuente=F57)
    elif letra in ('LT', 'RT'):
        base = mezclar(PARED_2, TINTA, 0.2)
        if letra == 'LT':
            t.poli([(1, 15), (1, 5), (5, 1), (15, 1), (15, 15)], base)
        else:
            t.poli([(15, 15), (15, 5), (11, 1), (1, 1), (1, 15)], base)
        t.bisel(claro(base, 0.35), oscuro(base, 0.4))
        texto(t, 5, 6, letra, TINTA)
    elif letra == 'START':
        base = mezclar(PARED_2, TINTA, 0.2)
        t.rect(1, 4, 14, 11, base); t.circ(3, 7.5, 3.5, base); t.circ(13, 7.5, 3.5, base)
        t.bisel(claro(base, 0.35), oscuro(base, 0.4))
        for y in (5, 7, 9):
            t.rect(5, y, 10, y, TINTA)
    t.contorno()
    return t


def tecla():
    t = L(16, 16)
    base = mezclar(PARED_2, TINTA, 0.22)
    t.rect(1, 1, 14, 14, oscuro(base, 0.4))
    t.rect(1, 1, 14, 11, base)
    t.rect(2, 1, 13, 1, claro(base, 0.45)); t.rect(1, 2, 1, 10, claro(base, 0.3))
    t.rect(3, 3, 12, 9, mezclar(base, claro(base, 0.3), 0.5))
    t.contorno()
    for x, y in ((0, 0), (15, 0), (0, 15), (15, 15)):
        t.borrar(x, y)
    return t


def raton(lado):
    t = L(16, 16)
    base = mezclar(PARED_2, TINTA, 0.25)
    t.elipse(8, 9, 5.5, 6.5, base)
    t.bisel(claro(base, 0.4), oscuro(base, 0.4))
    t.forma(lambda x, y: ((x - 8) / 5.5) ** 2 + ((y - 9) / 6.5) ** 2 <= 1 and y < 8.5 and
            ((x < 8) if lado == 'izq' else (x > 8)), JUGADOR)
    t.forma(lambda x, y: ((x - 8) / 5.5) ** 2 + ((y - 9) / 6.5) ** 2 <= 1 and y < 4.5 and
            ((x < 6.5) if lado == 'izq' else (x > 9.5)), JUGADOR_BRILLO)
    t.rect(8, 3, 8, 8, CONTORNO)
    t.rect(3, 8, 13, 8, oscuro(base, 0.4))
    t.contorno()
    return t


# ------------------------------------------------------------------ logo
GLIFOS_LOGO = dict(F57)
GLIFOS_LOGO['/'] = ["00011", "00011", "00110", "00110", "01100", "01100", "11000"]


def logo(escala=4, ancho=320, alto=64, glitch=True):
    txt = 'NULL//RUNNER'
    paso = 5 * escala + escala
    total = len(txt) * paso - escala
    ox, oy = (ancho - total) // 2, (alto - 7 * escala) // 2 - (escala // 2)
    capa_ext = L(ancho, alto)
    capa = L(ancho, alto)
    for i, ch in enumerate(txt):
        es_barra = ch == '/'
        base = JUGADOR if es_barra else mezclar(TINTA, BITS, 0.12)
        luz = JUGADOR_BRILLO if es_barra else TINTA
        som = oscuro(JUGADOR, 0.35) if es_barra else mezclar(TINTA, AZUL, 0.45)
        g = GLIFOS_LOGO[ch]
        x0 = ox + i * paso
        for j, fila in enumerate(g):
            for k, b in enumerate(fila):
                if b != '1':
                    continue
                X, Y = x0 + k * escala, oy + j * escala
                capa.rect(X, Y, X + escala - 1, Y + escala - 1, base)
                prof = max(1, escala // 2 + 1)
                capa_ext.rect(X + 1, Y + 1, X + escala - 1 + prof, Y + escala - 1 + prof,
                              oscuro(JUGADOR, 0.55) if es_barra else mezclar(PARED_2, AZUL, 0.35))
        # sombreado por letra: fila superior de cada bloque más clara, inferior más oscura
    src = capa.copia()
    for y in range(alto):
        for x in range(ancho):
            c = src.get(x, y)
            if c is None:
                continue
            barra = c[:3] == JUGADOR[:3]
            if src.get(x, y - 1) is None and escala > 1:
                capa.set(x, y, JUGADOR_BRILLO if barra else TINTA)
            elif src.get(x, y + 1) is None and escala > 1:
                capa.set(x, y, oscuro(JUGADOR, 0.3) if barra else mezclar(TINTA, AZUL, 0.4))
    out = L(ancho, alto)
    out.pegar(capa_ext)
    out.pegar(capa)
    out.contorno()
    if glitch and escala >= 3:
        # un corte horizontal fino desplazado en RUNNER con fantasma magenta, y señales sueltas
        y0 = oy + 4 * escala
        xr = ox + 6 * paso - 2
        for y in range(y0, y0 + 2):
            fila = [out.get(x, y) for x in range(ancho)]
            for x in range(xr, ancho):
                out.p[y][x] = None
            for x in range(xr, ancho):
                c = fila[x]
                if c is not None:
                    out.set(x + 3, y, c)
            for x in range(xr, xr + 3):
                if fila[x] is not None:
                    out.set(x, y, MAGENTA)
        for x, y, w in ((ox - 10, oy + 2 * escala, 6), (ox + total + 4, oy + 5 * escala, 6), (ox + 2 * paso, oy - 6, 8)):
            out.rect(x, y, x + w - 1, y, MAGENTA)
            out.rect(x + 3, y + 2, x + w + 2, y + 2, oscuro(JUGADOR, 0.2))
    return out


# ------------------------------------------------------------------ NULL (icono de la app)
def null_cabeza(n):
    """Cabeza encapuchada de NULL con visor cian en un lienzo n x n (n = 16, 32 o 64), mirando al frente."""
    t = L(n, n)
    s = n / 64.0
    capa_c = mezclar(PARED_2, AZUL, 0.25)
    capa_l = mezclar(capa_c, JUGADOR, 0.35)
    capa_o = mezclar(PARED_2, FONDO, 0.35)
    # fondo: placa con esquinas cortadas
    f = corte(n, n, max(2, int(10 * s)))
    t.forma(lambda x, y: f(x - 0.5, y - 0.5), PANEL)
    t.forma(lambda x, y: f(x - 0.5, y - 0.5) and not all(f(x - 0.5 + dx, y - 0.5 + dy) for dx in (-1, 1) for dy in (-1, 1)),
            oscuro(JUGADOR, 0.25))
    if n >= 32:
        for k in range(int(8 * s), n, max(4, int(8 * s))):
            for x in range(2, n - 2):
                if t.get(x, k) == PANEL:
                    t.set(x, k, mezclar(PANEL, AZUL, 0.12))
    # capucha
    S = lambda pts: [(x * s, y * s) for x, y in pts]
    hood = S([(32, 6), (46, 12), (54, 26), (56, 44), (60, 60), (4, 60), (8, 44), (10, 26), (18, 12)])
    cara = S([(32, 18), (42, 23), (46, 34), (44, 46), (32, 52), (20, 46), (18, 34), (22, 23)])
    t.poli(hood, capa_c)
    # luz desde arriba-izquierda en el borde de la capucha
    hl = L(n, n); hl.poli(hood, capa_c); hl.bisel(capa_l, capa_o, ancho=max(1, int(2 * s)))
    t.pegar(hl)
    # pliegues
    if n >= 32:
        t.linea(int(14 * s), int(40 * s), int(10 * s), int(58 * s), capa_o)
        t.linea(int(50 * s), int(40 * s), int(54 * s), int(58 * s), capa_o)
        t.linea(int(22 * s), int(14 * s), int(14 * s), int(28 * s), capa_l)
    t.poli(cara, FONDO)
    # visor
    vy0, vy1 = 31 * s, 38 * s
    t.poli(S([(19, 31), (45, 31), (44, 38), (20, 38)]), JUGADOR)
    t.forma(lambda x, y: dentro_poli(x, y, S([(19, 31), (45, 31), (44, 38), (20, 38)])) and y < vy0 + max(1, 2 * s), JUGADOR_BRILLO)
    t.forma(lambda x, y: dentro_poli(x, y, S([(19, 31), (45, 31), (44, 38), (20, 38)])) and y > vy1 - max(1, 1.5 * s),
            oscuro(JUGADOR, 0.3))
    # brillo del visor
    t.rect(int(23 * s), int(32 * s), int(23 * s) + max(0, int(4 * s) - 1), int(32 * s) + max(0, int(2 * s) - 1), TINTA)
    # cuello / cuerpo
    t.poli(S([(22, 52), (42, 52), (50, 60), (14, 60)]), capa_o)
    t.rect(int(30 * s), int(54 * s), int(33 * s), int(59 * s), JUGADOR) if n >= 32 else t.set(int(31 * s), int(57 * s), JUGADOR)
    sil = L(n, n); sil.poli(hood, capa_c)
    # contorno de la capucha sobre la placa
    for y in range(n):
        for x in range(n):
            if sil.get(x, y) is None and any(sil.get(x + dx, y + dy) is not None for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) \
                    and t.get(x, y) is not None:
                t.set(x, y, CONTORNO)
    return t


# ------------------------------------------------------------------ portada 640x360
def portada():
    W, H, HZ = 640, 360, 206
    t = L(W, H)
    # cielo en bandas con tramado ordenado entre bandas (sin degradado suave)
    bandas = [FONDO, mezclar(FONDO, VIOLETA, 0.10), mezclar(FONDO, VIOLETA, 0.2), mezclar(FONDO, MAGENTA, 0.24),
              mezclar(FONDO, MAGENTA, 0.36)]
    lims = [0, 80, 130, 168, 192, HZ]
    for b in range(5):
        for y in range(lims[b], lims[b + 1]):
            for x in range(W):
                c = bandas[b]
                d = y - lims[b]
                if b > 0 and d < 6:
                    # tramado ordenado 4x4 que va de la banda anterior a esta
                    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]][y % 4][x % 4]
                    if bayer >= (d + 1) * 16 / 7.0:
                        c = bandas[b - 1]
                t.p[y][x] = c
    # estrellas / paquetes de datos
    for i in range(140):
        x, y = int(h(i, 1) * W), int(h(i, 2) * 150)
        c = [mezclar(FONDO, TINTA, 0.35), mezclar(FONDO, JUGADOR, 0.5), mezclar(FONDO, MAGENTA, 0.5)][i % 3]
        t.set(x, y, c)
        if i % 17 == 0:
            t.set(x + 1, y, c); t.set(x - 1, y, c); t.set(x, y + 1, c); t.set(x, y - 1, c); t.set(x, y, TINTA)
    # obelisco (torre del Núcleo) al fondo
    cx = 320
    halo = mezclar(FONDO, AMBAR, 0.25)
    for r, a in ((70, 0.18), (50, 0.26)):
        t.anillo(cx, 70, r - 1, r, mezclar(bandas[1], AMBAR, a))
    t.elipse(cx, 40, 40, 6, None) if False else None
    for y in range(18, HZ):
        u = (y - 18) / (HZ - 18)
        w = int(4 + u * 16)
        for x in range(cx - w, cx + w + 1):
            if x < cx - w + 2:
                c = mezclar(PARED_2, CREMA, 0.25)
            elif x > cx + w - 3:
                c = PARED_1
            else:
                c = mezclar(PARED_2, FONDO, 0.25) if x > cx else PARED_2
            t.set(x, y, c)
        if y % 14 == 0:
            for x in range(cx - w + 2, cx + w - 1):
                t.set(x, y, mezclar(PARED_2, AMBAR, 0.45))
    # costura de luz central y punta
    for y in range(26, HZ):
        t.set(cx, y, AMBAR if (y // 6) % 3 else CREMA)
    t.poli([(cx - 4, 18), (cx, 4), (cx + 4, 18)], mezclar(PARED_2, CREMA, 0.3))
    t.rect(cx - 1, 6, cx, 14, CREMA); t.set(cx - 1, 8, TINTA)
    for x, y in ((cx - 6, 10), (cx + 6, 10), (cx, 0)):
        t.set(x, y, AMBAR)
    t.anillo(cx, 70, 60, 61, halo, 200, 340)
    # skyline: tres capas de servidores-edificio
    def edificios(semilla, base_y, alto_min, alto_max, col, col_l, luces, densidad, margen_centro):
        x = 0
        i = 0
        while x < W:
            w = 10 + int(h(i, semilla) * 22)
            hh = alto_min + int(h(i, semilla + 1) * (alto_max - alto_min))
            dc = abs(x + w / 2 - cx)
            if dc < margen_centro:
                hh = int(hh * (0.35 + 0.65 * dc / margen_centro))
            top = base_y - hh
            t.rect(x, top, x + w - 1, base_y, col)
            t.rect(x, top, x + w - 1, top, col_l)
            t.rect(x, top, x, base_y, col_l)
            if h(i, semilla + 2) > 0.6 and hh > 20:
                ax = x + w // 2
                t.rect(ax, top - 6, ax, top - 1, col_l)
                t.set(ax, top - 7, luces[0] if h(i, semilla + 5) > 0.5 else PELIGRO)
            for wy in range(top + 3, base_y - 1, 3):
                for wx in range(x + 2, x + w - 2, 3):
                    if h(wx, wy, semilla) < densidad:
                        t.set(wx, wy, luces[int(h(wx, wy, semilla + 9) * len(luces)) % len(luces)])
            x += w + int(h(i, semilla + 3) * 4)
            i += 1
    edificios(11, HZ, 14, 46, mezclar(PARED_1, VIOLETA, 0.25), mezclar(PARED_2, VIOLETA, 0.35),
              [mezclar(FONDO, MAGENTA, 0.6), mezclar(FONDO, JUGADOR, 0.5)], 0.18, 120)
    edificios(23, HZ, 10, 30, PARED_1, mezclar(PARED_2, AZUL, 0.3), [JUGADOR, mezclar(JUGADOR, FONDO, 0.4), MAGENTA], 0.22, 150)
    # horizonte de neón
    t.rect(0, HZ, W - 1, HZ, MAGENTA)
    t.rect(0, HZ + 1, W - 1, HZ + 1, claro(MAGENTA, 0.4))
    t.rect(0, HZ - 1, W - 1, HZ - 1, mezclar(MAGENTA, FONDO, 0.4))
    # suelo con rejilla en perspectiva
    for y in range(HZ + 2, H):
        for x in range(W):
            t.p[y][x] = FONDO if y > HZ + 10 else mezclar(FONDO, MAGENTA, 0.12)
    for k in range(3, 30):
        y = HZ + 2 + int(k * k * 0.42)
        if y >= H:
            break
        c = mezclar(FONDO, JUGADOR, max(0.18, min(0.55, 0.12 + k * 0.035)))
        t.rect(0, y, W - 1, y, c)
    for k in range(-24, 25):
        x1 = cx + k * 46
        yi = HZ + (16 if k % 2 == 0 else 34)
        xi = cx + (x1 - cx) * (yi - HZ) / (H - HZ)
        t.linea(int(xi), yi, x1, H - 1, mezclar(FONDO, JUGADOR, 0.32))
    # servidores en primer plano a los lados (bloques en perspectiva)
    for lado in (-1, 1):
        for n in range(5):
            prof = n / 4.0
            ww = int(70 - prof * 48)
            hh = int(120 - prof * 82)
            bx = cx + lado * int(150 + (1 - prof) * 160)
            by = HZ + 6 + int((1 - prof) ** 2 * 140)
            x0, x1 = (bx - ww, bx) if lado < 0 else (bx, bx + ww)
            top = by - hh
            frente = mezclar(PARED_1, AZUL, 0.12 + 0.1 * (1 - prof))
            t.rect(x0, top, x1, by, frente)
            t.rect(x0, top, x1, top + 2, mezclar(PARED_2, JUGADOR, 0.25))
            t.rect(x0, top, x1, top, CONTORNO); t.rect(x0, by, x1, by, CONTORNO)
            t.rect(x0, top, x0, by, CONTORNO); t.rect(x1, top, x1, by, CONTORNO)
            # bahías con leds
            paso = max(3, int(7 - prof * 4))
            for yy in range(top + 5, by - 2, paso):
                t.rect(x0 + 3, yy, x1 - 3, yy, mezclar(frente, FONDO, 0.5))
                led = [JUGADOR, MAGENTA, RECOMPENSA, JUGADOR][(yy + n) % 4]
                lx = x0 + 4 if lado > 0 else x1 - 4
                if h(yy, n, lado + 3) > 0.35:
                    t.set(lx, yy + 1, led)
                    if ww > 40:
                        t.set(lx + 2 * lado, yy + 1, oscuro(led, 0.3))
            # cables al suelo
            t.linea(x0 + ww // 2, by, x0 + ww // 2 - lado * 12, min(H - 1, by + 10), mezclar(PARED_2, MAGENTA, 0.3))
    # corrientes de datos verticales
    for i in range(14):
        x = int(h(i, 77) * W)
        if abs(x - cx) < 40:
            continue
        y0 = int(h(i, 78) * 120)
        for k in range(0, 60, 4):
            t.set(x, y0 + k, mezclar(FONDO, JUGADOR, 0.55 - k / 140))
    # plataforma y NULL de espaldas
    px, py = cx, 334
    t.poli([(px - 46, py), (px + 46, py), (px + 58, py + 10), (px - 58, py + 10)], mezclar(PARED_2, AZUL, 0.15))
    t.rect(px - 46, py, px + 46, py, mezclar(PARED_2, JUGADOR, 0.4))
    t.rect(px - 58, py + 10, px + 58, py + 11, CONTORNO)
    t.rect(px - 52, py + 5, px + 52, py + 5, oscuro(JUGADOR, 0.55))
    null = null_espalda()
    t.pegar(null, px - null.w // 2, py - null.h + 1)
    return t


def null_espalda():
    """NULL pequeño de espaldas (24x30) mirando hacia la torre."""
    t = L(24, 30)
    c = mezclar(PARED_2, AZUL, 0.25)
    cl = mezclar(c, JUGADOR, 0.45)
    co = mezclar(PARED_2, FONDO, 0.35)
    t.mapa(0, 0, [
        "..........oo............",
        "........occco...........",
        ".......occcccco.........",
        "......occcccccco........",
        "......occcccccco........",
        ".....occcccccccco.......",
        ".....occcccccccco.......",
        ".....occcccccccco.......",
        "......occcccccco........",
        ".....occcccccccco.......",
        "....occcccccccccco......",
        "...occcccccccccccco.....",
        "...occcccccccccccco.....",
        "..occccccccccccccco.....",
        "..occcccccccccccccco....",
        "..occcccccccccccccco....",
        "..occcccccccccccccco....",
        "..occcccccccccccccco....",
        "...occcccccccccccco.....",
        "...occcccccccccccco.....",
        "...occcccccccccccco.....",
        "....occcccccccccco......",
        "....occcccccccccco......",
        "....occcccccccccco......",
        ".....occcco.occco.......",
        ".....occcco.occco.......",
        ".....occcco.occco.......",
        ".....oooooo.ooooo.......",
    ], {'o': CONTORNO, 'c': c})
    # luz cian de borde (la torre ilumina desde delante; el visor brilla a los lados)
    src = t.copia()
    for y in range(30):
        for x in range(24):
            if src.get(x, y) == c:
                if src.get(x - 1, y) == CONTORNO:
                    t.set(x, y, cl)
                elif src.get(x + 1, y) == CONTORNO:
                    t.set(x, y, co)
    # costura de la capucha y brillo del visor asomando
    t.linea(9, 2, 9, 8, co)
    t.set(6, 6, JUGADOR); t.set(15, 6, JUGADOR); t.set(5, 6, JUGADOR_BRILLO)
    # cinturón / línea de circuito en la capa
    t.rect(5, 20, 15, 20, oscuro(JUGADOR, 0.45))
    t.set(10, 20, JUGADOR)
    t.linea(10, 21, 10, 23, oscuro(JUGADOR, 0.55))
    # cola de la capa
    t.set(4, 17, co); t.set(16, 17, co)
    return t


# ------------------------------------------------------------------ generar
def generar(MAN, ver):
    ui = MAN.d['ui']

    def g(nombre, l, cat='ui', **meta):
        p = guardar(l, 'assets', 'ui', nombre + '.png')
        ui[nombre] = dict(ruta=rel(p), ancho=l.w, alto=l.h, **meta)
        ver(cat, nombre, l)
        return p

    for tipo in ('normal', 'destacado', 'peligro'):
        g('panel_' + tipo, panel(tipo), nine_patch=[8, 8, 8, 8])
    for est in ('normal', 'foco', 'pulsado'):
        g('boton_' + est, boton(est), nine_patch=[5, 5, 5, 5])
    for r in ('comun', 'raro', 'epico'):
        g('tarjeta_' + r, tarjeta(r), nine_patch=[10, 44, 10, 12], hueco_icono=[16, 6, 32, 32],
          nota='icono 32x32 en (16,6); texto bajo y=44')
    g('barra_vida_marco', barra_marco(64, 8, JUGADOR), nine_patch=[3, 3, 3, 3], interior=[2, 2, 60, 4])
    g('barra_vida_relleno', barra_relleno(60, 4, JUGADOR), estirar='horizontal')
    g('barra_escudo_relleno', barra_relleno(60, 4, BITS), estirar='horizontal')
    g('barra_jefe_marco', barra_jefe_marco(), interior=[15, 4, 150, 6], nota='marcas de fase al 34 % y 67 %')
    g('barra_jefe_relleno', barra_relleno(150, 6, PELIGRO), estirar='horizontal')
    g('barra_xp_marco', barra_marco(128, 6, RECOMPENSA), nine_patch=[3, 2, 3, 2], interior=[2, 2, 124, 2])
    g('barra_xp_relleno', barra_relleno(124, 2, RECOMPENSA), estirar='horizontal')
    g('reticula', reticula())
    for b in ('A', 'B', 'X', 'Y', 'LT', 'RT', 'START'):
        g('mando_' + b.lower(), boton_mando(b), cat='mandos')
    g('tecla_vacia', tecla(), cat='mandos', nota='poner la letra encima centrada en (3..12, 3..9)')
    g('raton_izq', raton('izq'), cat='mandos')
    g('raton_der', raton('der'), cat='mandos')
    g('logo', logo(4, 320, 64), cat='logo')
    g('logo_pequeno', logo(1, 80, 16, glitch=False), cat='logo')
    # icono de la app
    base64 = null_cabeza(64)
    big = base64.img().resize((256, 256), Image.NEAREST)
    p = ruta('assets', 'ui', 'icono.png')
    big.save(p)
    ui['icono'] = dict(ruta=rel(p), ancho=256, alto=256)
    ver('logo', 'icono64', base64)
    i32, i16 = null_cabeza(32), null_cabeza(16)
    ver('logo', 'icono32', i32); ver('logo', 'icono16', i16)
    tam = {16: i16.img(), 32: i32.img(), 48: base64.img().resize((48, 48), Image.NEAREST),
           64: base64.img(), 128: base64.img().resize((128, 128), Image.NEAREST), 256: big}
    pico = ruta('assets', 'ui', 'icono.ico')
    big.save(pico, format='ICO', sizes=[(s, s) for s in sorted(tam)], append_images=[tam[s] for s in sorted(tam) if s != 256])
    ui['icono_ico'] = dict(ruta=rel(pico), tamanos=sorted(tam))
    for s in (16, 32):
        pp = ruta('assets', 'ui', 'icono_%d.png' % s)
        tam[s].save(pp)
    g('portada', portada(), cat='portada')
