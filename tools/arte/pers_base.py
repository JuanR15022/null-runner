"""Utilidades de dibujo píxel a píxel para los generadores de personajes de NULL//RUNNER.

Todo se dibuja por código sobre arrays RGBA (numpy). Sin anti-alias ni degradados:
- Lienzo: px/rect/linea/mapa (mapas de píxeles escritos a mano, una letra por color).
- Máscaras (elipse, polígono, rect) + `sombrear`: relleno de 4 tonos con luz desde arriba-izquierda.
- `contorno`: contorno oscuro de 1 px alrededor de lo dibujado.
- Efectos de animación reutilizables (destello de daño, muerte por disolución ordenada, estela).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paleta import *  # noqa: E402,F401,F403

# ---------------------------------------------------------------- colores derivados


def rampa(base, sombra=0.62, luz=0.42):
    """4 tonos de un material: [sombra profunda, sombra, base, luz]."""
    return [oscuro(base, sombra), oscuro(base, sombra * 0.5), base, claro(base, luz)]


def alfa(c, a):
    return (c[0], c[1], c[2], int(a))


# Gris azulado de "software" (cuerpos de enemigos): entre PARED_2 y el gris de rareza común.
_G0, _G1 = PARED_2, RAREZA['comun']
GRIS = [mezclar(_G0, _G1, t) for t in (0.12, 0.34, 0.58, 0.86)]
GRIS_OSC = [mezclar(_G0, _G1, t) for t in (0.0, 0.14, 0.30, 0.50)]
BLANCO = TINTA

# ---------------------------------------------------------------- lienzo


class Lienzo:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.a = np.zeros((h, w, 4), np.uint8)

    # --- primitivas
    def px(s, x, y, c):
        if c is None:
            return
        x, y = int(x), int(y)
        if 0 <= x < s.w and 0 <= y < s.h:
            s.a[y, x] = c

    def get(s, x, y):
        if 0 <= x < s.w and 0 <= y < s.h:
            return tuple(int(v) for v in s.a[y, x])
        return (0, 0, 0, 0)

    def lleno(s, x, y):
        return 0 <= x < s.w and 0 <= y < s.h and s.a[y, x, 3] > 0

    def borrar(s, x, y):
        if 0 <= x < s.w and 0 <= y < s.h:
            s.a[y, x] = 0

    def rect(s, x0, y0, x1, y1, c):
        x0, x1 = sorted((int(x0), int(x1)))
        y0, y1 = sorted((int(y0), int(y1)))
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                s.px(x, y, c)

    def linea(s, x0, y0, x1, y1, c, grosor=1):
        for (x, y) in puntos_linea(x0, y0, x1, y1):
            s.px(x, y, c)
            if grosor >= 2:
                s.px(x + 1, y, c)
            if grosor >= 3:
                s.px(x, y + 1, c)

    def mapa(s, filas, ley, x=0, y=0, espejo=False):
        """Pinta un mapa de píxeles (lista de cadenas). '.' o ' ' = nada; ley[letra] = color
        (None en la ley = borrar ese píxel)."""
        ancho = max(len(f) for f in filas)
        for j, fila in enumerate(filas):
            for i, ch in enumerate(fila):
                if ch in '. ':
                    continue
                xi = x + (ancho - 1 - i if espejo else i)
                c = ley[ch]
                if c is None:
                    s.borrar(xi, y + j)
                else:
                    s.px(xi, y + j, c)

    def pintar_mascara(s, m, c):
        s.a[m] = c

    # --- composición
    def mascara(s):
        return s.a[..., 3] > 0

    def pegar(s, o, dx=0, dy=0):
        """Pega otro lienzo encima (lo opaco reemplaza; lo semitransparente se mezcla)."""
        for y in range(o.h):
            ty = y + dy
            if not 0 <= ty < s.h:
                continue
            for x in range(o.w):
                tx = x + dx
                if not 0 <= tx < s.w:
                    continue
                a = int(o.a[y, x, 3])
                if a == 0:
                    continue
                if a == 255 or s.a[ty, tx, 3] == 0:
                    s.a[ty, tx] = o.a[y, x]
                else:
                    t = a / 255.0
                    s.a[ty, tx, :3] = (o.a[y, x, :3] * t + s.a[ty, tx, :3] * (1 - t)).astype(np.uint8)

    def copia(s):
        n = Lienzo(s.w, s.h)
        n.a = s.a.copy()
        return n

    def desplazado(s, dx, dy):
        n = Lienzo(s.w, s.h)
        n.pegar(s, dx, dy)
        return n

    def contorno(s, c=CONTORNO, esquinas=False):
        m = s.mascara()
        d = dilatar(m, esquinas)
        s.a[d & ~m] = c
        return s

    def img(s):
        return Image.fromarray(s.a, 'RGBA')


def puntos_linea(x0, y0, x1, y1):
    x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    pts = []
    while True:
        pts.append((x0, y0))
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy
    return pts


def dilatar(m, esquinas=False):
    d = m.copy()
    d[1:, :] |= m[:-1, :]
    d[:-1, :] |= m[1:, :]
    d[:, 1:] |= m[:, :-1]
    d[:, :-1] |= m[:, 1:]
    if esquinas:
        d[1:, 1:] |= m[:-1, :-1]
        d[:-1, :-1] |= m[1:, 1:]
        d[1:, :-1] |= m[:-1, 1:]
        d[:-1, 1:] |= m[1:, :-1]
    return d


# ---------------------------------------------------------------- máscaras


def m_vacia(w, h):
    return np.zeros((h, w), bool)


def m_elipse(w, h, cx, cy, rx, ry):
    """Elipse con centro en coordenadas de borde de píxel (cx=10 -> entre px 9 y 10)."""
    ys, xs = np.mgrid[0:h, 0:w]
    return ((xs + 0.5 - cx) / rx) ** 2 + ((ys + 0.5 - cy) / ry) ** 2 <= 1.0


def m_poli(w, h, pts):
    im = Image.new('L', (w, h), 0)
    ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=1, outline=1)
    return np.array(im, bool)


def m_rect(w, h, x0, y0, x1, y1):
    m = m_vacia(w, h)
    x0, x1 = sorted((int(x0), int(x1)))
    y0, y1 = sorted((int(y0), int(y1)))
    m[max(0, y0):max(0, y1 + 1), max(0, x0):max(0, x1 + 1)] = True
    return m


def m_linea(w, h, x0, y0, x1, y1, grosor=1):
    m = m_vacia(w, h)
    for x, y in puntos_linea(x0, y0, x1, y1):
        for gy in range(grosor):
            for gx in range(grosor):
                if 0 <= x + gx < w and 0 <= y + gy < h:
                    m[y + gy, x + gx] = True
    return m


def m_mapa(w, h, filas, x=0, y=0, letras=None):
    m = m_vacia(w, h)
    for j, f in enumerate(filas):
        for i, ch in enumerate(f):
            if ch not in '. ' and (letras is None or ch in letras):
                if 0 <= x + i < w and 0 <= y + j < h:
                    m[y + j, x + i] = True
    return m


def _corridas(m):
    """Distancia (en píxeles de la máscara) hasta el borde en cada dirección."""
    h, w = m.shape
    arriba = np.zeros((h, w), int)
    izq = np.zeros((h, w), int)
    abajo = np.zeros((h, w), int)
    der = np.zeros((h, w), int)
    for y in range(1, h):
        arriba[y] = np.where(m[y] & m[y - 1], arriba[y - 1] + 1, 0)
    for y in range(h - 2, -1, -1):
        abajo[y] = np.where(m[y] & m[y + 1], abajo[y + 1] + 1, 0)
    for x in range(1, w):
        izq[:, x] = np.where(m[:, x] & m[:, x - 1], izq[:, x - 1] + 1, 0)
    for x in range(w - 2, -1, -1):
        der[:, x] = np.where(m[:, x] & m[:, x + 1], der[:, x + 1] + 1, 0)
    return arriba, izq, abajo, der


def sombrear(L, m, r, luz=1, sombra=1, fondo=0, luz_izq=True, brillo=None):
    """Rellena la máscara con 4 tonos (r = [profunda, sombra, base, luz]) con luz desde arriba-izquierda.
    luz: grosor del borde iluminado (arriba e izquierda), sombra: grosor del borde en sombra (abajo y derecha),
    fondo: grosor de sombra profunda en el borde inferior. brillo: lista de (x, y) con píxel de brillo (r[3] más claro)."""
    ar, iz, ab, de = _corridas(m)
    ys, xs = np.nonzero(m)
    for y, x in zip(ys, xs):
        top = ar[y, x] < luz
        left = luz_izq and iz[y, x] < luz
        bot = ab[y, x] < sombra
        right = de[y, x] < sombra
        if top and not bot:
            t = 3
        elif bot:
            t = 1
        elif left:
            t = 2 if right else 3
        elif right:
            t = 1
        else:
            t = 2
        if ab[y, x] < fondo:
            t = 0
        L.a[y, x] = r[t]
    if brillo:
        for (x, y) in brillo:
            L.px(x, y, claro(r[3], 0.5))


def sombrear_vol(L, m, r, umbrales=(0.78, 0.5, 0.22), foco=(-0.38, -0.42), borde=True):
    """Sombreado volumétrico por bandas (sin degradado): distancia a un punto de luz arriba-izquierda,
    cuantizada en 4 tonos. borde=True añade 1 px de sombra en el borde inferior-derecho."""
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        return
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    rx, ry = max(1, (x1 - x0) / 2), max(1, (y1 - y0) / 2)
    hx, hy = cx + foco[0] * rx, cy + foco[1] * ry
    d = np.sqrt(((xs - hx) / rx) ** 2 + ((ys - hy) / ry) ** 2)
    dmax = d.max() or 1
    v = 1 - d / dmax
    for x, y, vv in zip(xs, ys, v):
        t = 3 if vv > umbrales[0] else 2 if vv > umbrales[1] else 1 if vv > umbrales[2] else 0
        L.a[y, x] = r[t]
    if borde:
        _, _, ab, de = _corridas(m)
        for x, y in zip(xs, ys):
            if ab[y, x] == 0 or de[y, x] == 0:
                L.a[y, x] = r[0]


def borde_luz(L, m, c, lado='izq'):
    """Píxeles del borde de la máscara en un lado (luz de recorte)."""
    ar, iz, ab, de = _corridas(m)
    sel = {'izq': iz, 'der': de, 'arriba': ar, 'abajo': ab}[lado]
    L.a[m & (sel == 0)] = c


# ---------------------------------------------------------------- efectos de animación

BAYER4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])


def destello(L, t=0.55, color=None):
    """Versión 'golpeada': todo lo no-contorno se aclara hacia blanco (o hacia `color`)."""
    n = L.copia()
    c = color or TINTA
    for y in range(n.h):
        for x in range(n.w):
            p = [int(v) for v in n.a[y, x]]
            if p[3] == 0 or tuple(p[:3]) == CONTORNO[:3]:
                continue
            n.a[y, x, :3] = [int(p[i] + (c[i] - p[i]) * t) for i in range(3)]
    return n


def cortes_glitch(L, cortes, color=None):
    """Desplaza bandas horizontales: cortes = [(y0, y1, dx)]. Opcional: tiñe las bandas movidas."""
    n = L.copia()
    for (y0, y1, dx) in cortes:
        banda = L.a[y0:y1 + 1].copy()
        n.a[y0:y1 + 1] = 0
        for y in range(y0, min(y1 + 1, L.h)):
            for x in range(L.w):
                if banda[y - y0, x, 3] and 0 <= x + dx < L.w:
                    n.a[y, x + dx] = banda[y - y0, x]
                    if color is not None and tuple(banda[y - y0, x, :3]) != CONTORNO[:3]:
                        n.a[y, x + dx, :3] = color[:3]
    return n


def disolver(L, paso, total, color, subir=True, bloque=2, cx=None, cy=None):
    """Muerte 'de software': el sprite se rompe en bloques que se dispersan desde el centro
    y desaparecen en orden de Bayer (sin ruido aleatorio). paso 0..total-1."""
    n = Lienzo(L.w, L.h)
    m = L.mascara()
    if not m.any():
        return n
    ys, xs = np.nonzero(m)
    cx = xs.mean() if cx is None else cx
    cy = ys.mean() if cy is None else cy
    f = paso / max(1, total - 1)          # 0..1
    umbral = int(16 * f * 1.05)
    for y, x in zip(ys, xs):
        bx, by = x // bloque, y // bloque
        orden = BAYER4[by % 4, bx % 4]
        if orden < umbral:
            continue
        # empuje radial por bloque
        dx = (bx * bloque + bloque / 2 - cx)
        dy = (by * bloque + bloque / 2 - cy)
        k = f * 0.9
        nx = int(round(x + dx * k))
        ny = int(round(y + dy * k - (f * f * 6 if subir else 0)))
        c = L.a[y, x]
        if tuple(c[:3]) == CONTORNO[:3]:
            if f > 0.15:
                continue
            col = c
        else:
            if f < 0.3:
                col = c
            elif f < 0.6:   # bordes del bloque encendidos con el color de acento, interior original
                col = np.array(color, np.uint8) if (x % bloque == 0 or y % bloque == 0) else c
            else:
                col = np.array(color if orden % 3 else claro(color, 0.5), np.uint8)
        n.px(nx, ny, tuple(int(v) for v in col))
    return n


def fantasma(L, color, a, tramado=False):
    """Silueta plana semitransparente (para estelas de dash / hologramas).
    tramado=True: solo en casillas de tablero + borde completo (transparencia de pixel art)."""
    n = Lienzo(L.w, L.h)
    m = L.mascara()
    if tramado:
        ys, xs = np.mgrid[0:L.h, 0:L.w]
        borde = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
        m = m & (((xs + ys) % 2 == 0) | borde)
    n.a[m] = alfa(color, a)
    return n


# ---------------------------------------------------------------- salida


def guardar_tira(frames, ruta):
    w, h = frames[0].w, frames[0].h
    im = Image.new('RGBA', (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        im.paste(f.img(), (i * w, 0))
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    im.save(ruta)
    return im


def hoja_contacto(filas, ruta, escala=6, fondo=FONDO, max_ancho=None):
    """filas: lista de (nombre, [Lienzo...]). Cada fila a escala ×N sobre el fondo del juego."""
    from PIL import ImageFont
    fuente = ImageFont.load_default()
    sep = 4
    eti = 70
    anchos = [sum(f.w * escala + sep for f in fr) for _, fr in filas]
    W = eti + max(anchos) + sep
    H = sum(max(f.h for f in fr) * escala + sep for _, fr in filas) + sep
    im = Image.new('RGBA', (W, H), fondo)
    d = ImageDraw.Draw(im)
    y = sep
    for nombre, fr in filas:
        d.text((2, y + 2), nombre[:11], fill=(120, 140, 180, 255), font=fuente)
        x = eti
        hmax = max(f.h for f in fr)
        for f in fr:
            d.rectangle([x - 1, y - 1, x + f.w * escala, y + f.h * escala], outline=(26, 35, 71, 255))
            big = f.img().resize((f.w * escala, f.h * escala), Image.NEAREST)
            im.alpha_composite(big, (x, y))
            x += f.w * escala + sep
        y += hmax * escala + sep
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    im.save(ruta)
    return im
