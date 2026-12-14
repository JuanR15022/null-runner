"""Base de dibujo píxel a píxel para el arte del mundo de NULL//RUNNER (parte B).

Todo se rasteriza muestreando el centro de cada píxel (sin anti-alias). Los colores salen de paleta.py.
"""
import os, sys, math, json
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paleta import *  # noqa: F401,F403

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
PANEL = hx('0e1430')  # fondo de paneles de UI (docs/ESTILO.md)


def ruta(*partes):
    p = os.path.join(RAIZ, *partes)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def rel(p):
    return 'res://' + os.path.relpath(p, RAIZ).replace('\\', '/')


class L:
    """Lienzo RGBA de píxeles (None = transparente)."""

    def __init__(s, w, h):
        s.w, s.h = w, h
        s.p = [[None] * w for _ in range(h)]

    # --- básico -----------------------------------------------------------
    def dentro(s, x, y):
        return 0 <= x < s.w and 0 <= y < s.h

    def set(s, x, y, c):
        x, y = int(x), int(y)
        if c is not None and 0 <= x < s.w and 0 <= y < s.h:
            s.p[y][x] = tuple(c[:3]) + (c[3] if len(c) > 3 else 255,)

    def borrar(s, x, y):
        x, y = int(x), int(y)
        if s.dentro(x, y):
            s.p[y][x] = None

    def get(s, x, y):
        return s.p[y][x] if 0 <= x < s.w and 0 <= y < s.h else None

    def copia(s):
        n = L(s.w, s.h)
        n.p = [r[:] for r in s.p]
        return n

    def rect(s, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                s.set(x, y, c)

    def marco(s, x0, y0, x1, y1, c):
        for x in range(x0, x1 + 1):
            s.set(x, y0, c); s.set(x, y1, c)
        for y in range(y0, y1 + 1):
            s.set(x0, y, c); s.set(x1, y, c)

    def linea(s, x0, y0, x1, y1, c):
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            s.set(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy; x0 += sx
            if e2 <= dx:
                err += dx; y0 += sy

    def forma(s, fn, c):
        for y in range(s.h):
            for x in range(s.w):
                if fn(x + 0.5, y + 0.5):
                    s.set(x, y, c)

    def circ(s, cx, cy, r, c):
        s.forma(lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= r * r, c)

    def elipse(s, cx, cy, rx, ry, c):
        s.forma(lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0, c)

    def anillo(s, cx, cy, r0, r1, c, a0=None, a1=None):
        def f(x, y):
            d = (x - cx) ** 2 + (y - cy) ** 2
            if not (r0 * r0 <= d <= r1 * r1):
                return False
            if a0 is None:
                return True
            a = math.degrees(math.atan2(y - cy, x - cx)) % 360
            lo, hi = a0 % 360, a1 % 360
            return lo <= a <= hi if lo <= hi else (a >= lo or a <= hi)
        s.forma(f, c)

    def poli(s, pts, c):
        s.forma(lambda x, y: dentro_poli(x, y, pts), c)

    def seg(s, x0, y0, x1, y1, t, c):
        r = t / 2.0
        s.forma(lambda x, y: dist_seg(x, y, x0, y0, x1, y1) <= r, c)

    def mapa(s, x, y, filas, cm):
        """Pinta un mapa de caracteres; '.' y ' ' son transparentes."""
        for j, fila in enumerate(filas):
            for i, ch in enumerate(fila):
                if ch in '. ':
                    continue
                s.set(x + i, y + j, cm[ch])

    def pegar(s, o, x=0, y=0):
        for j in range(o.h):
            for i in range(o.w):
                c = o.p[j][i]
                if c is not None:
                    s.set(x + i, y + j, c)

    def reemplazar(s, a, b):
        a = tuple(a[:3])
        for j in range(s.h):
            for i in range(s.w):
                c = s.p[j][i]
                if c is not None and c[:3] == a:
                    s.p[j][i] = b

    def espejo(s):
        n = L(s.w, s.h)
        n.p = [r[::-1] for r in s.p]
        return n

    def desplazar(s, dx, dy):
        n = L(s.w, s.h)
        n.pegar(s, dx, dy)
        return n

    def lleno(s, x, y):
        return s.get(x, y) is not None

    # --- sombreado y contorno ---------------------------------------------
    def bisel(s, luz, sombra, solo=None, ancho=1):
        """Luz arriba-izquierda / sombra abajo-derecha en el borde de la forma."""
        src = s.copia()
        for y in range(s.h):
            for x in range(s.w):
                c = src.p[y][x]
                if c is None or (solo is not None and c[:3] != tuple(solo[:3])):
                    continue
                vac = lambda dx, dy: any(src.get(x + dx * k, y + dy * k) is None for k in range(1, ancho + 1))
                if vac(0, 1) or vac(1, 0):
                    s.p[y][x] = sombra
                elif vac(0, -1) or vac(-1, 0):
                    s.p[y][x] = luz
        return s

    def contorno(s, c=CONTORNO, diag=False):
        src = s.copia()
        vec = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diag:
            vec += [(1, 1), (-1, 1), (1, -1), (-1, -1)]
        for y in range(s.h):
            for x in range(s.w):
                if src.p[y][x] is None and any(src.get(x + dx, y + dy) is not None for dx, dy in vec):
                    s.p[y][x] = c
        return s

    def img(s):
        im = Image.new('RGBA', (s.w, s.h), (0, 0, 0, 0))
        px = im.load()
        for y in range(s.h):
            for x in range(s.w):
                if s.p[y][x] is not None:
                    px[x, y] = s.p[y][x]
        return im


def dentro_poli(x, y, pts):
    n, ins = len(pts), False
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]; xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            ins = not ins
        j = i
    return ins


def dist_seg(px, py, x0, y0, x1, y1):
    dx, dy = x1 - x0, y1 - y0
    l2 = dx * dx + dy * dy
    t = 0 if l2 == 0 else max(0, min(1, ((px - x0) * dx + (py - y0) * dy) / l2))
    return math.hypot(px - (x0 + t * dx), py - (y0 + t * dy))


def material(w, h, dibujar, base, luz=None, sombra=None):
    """Dibuja una forma de un solo color y le aplica bisel (3 tonos)."""
    m = L(w, h)
    dibujar(m, base)
    m.bisel(luz or claro(base, 0.4), sombra or oscuro(base, 0.4))
    return m


def a_lienzo(im):
    l = L(im.width, im.height)
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            c = px[x, y]
            if c[3] > 0:
                l.p[y][x] = c
    return l


# --- guardado ------------------------------------------------------------
def tira(frames):
    fw, fh = frames[0].w, frames[0].h
    im = Image.new('RGBA', (fw * len(frames), fh), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        im.paste(f.img(), (i * fw, 0))
    return im


def guardar(im, *partes):
    p = ruta(*partes)
    if isinstance(im, L):
        im = im.img()
    import time
    for intento in range(6):  # Godot puede tener el archivo abierto un instante mientras importa
        try:
            im.save(p)
            break
        except PermissionError:
            if intento == 5:
                raise
            time.sleep(0.5)
    return p


class Manifiesto:
    def __init__(s):
        s.d = {'version': 1, 'escala_motor': 3, 'filtro': 'nearest',
               'nota': 'Generado por tools/arte/gen_mundo.py. Personajes y FX miran a la derecha. Tiras horizontales.',
               'sprites': {}, 'atlas': {}, 'iconos': {}, 'ui': {}}

    def tira(s, sid, p, frames, fps=8, loop=True, extra=None):
        e = {'ruta': rel(p), 'ancho': frames[0].w, 'alto': frames[0].h,
             'animaciones': {'default': {'archivo': rel(p), 'fila': 0, 'frames': len(frames), 'fps': fps, 'loop': loop}}}
        if extra:
            e.update(extra)
        s.d['sprites'][sid] = e

    def anim(s, sid, nombre, p, frames, fps=8, loop=True):
        e = s.d['sprites'].setdefault(sid, {'ruta': rel(p), 'ancho': frames[0].w, 'alto': frames[0].h, 'animaciones': {}})
        e['animaciones'][nombre] = {'archivo': rel(p), 'fila': 0, 'frames': len(frames), 'fps': fps, 'loop': loop}

    def escribir(s, p):
        with open(p, 'w', encoding='utf-8') as f:
            json.dump(s.d, f, ensure_ascii=False, indent=1)


# --- hoja de contacto -------------------------------------------------------
def hoja(items, p, escala=6, max_ancho=1900, sep=6):
    """items: lista de (nombre, PIL.Image). Composición ampliada sobre FONDO con etiquetas."""
    fila, filas, ancho = [], [], 0
    for nom, im in items:
        w = im.width * escala + sep
        if fila and ancho + w > max_ancho:
            filas.append(fila); fila, ancho = [], 0
        fila.append((nom, im)); ancho += w
    if fila:
        filas.append(fila)
    alto = sum(max(im.height * escala for _, im in f) + 14 + sep for f in filas) + sep
    W = max(sum(im.width * escala + sep for _, im in f) for f in filas) + sep
    out = Image.new('RGBA', (W, alto), FONDO)
    d = ImageDraw.Draw(out)
    y = sep
    for f in filas:
        x = sep
        h = max(im.height * escala for _, im in f)
        for nom, im in f:
            big = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
            out.alpha_composite(big, (x, y + 12))
            d.text((x, y), nom[:max(4, im.width * escala // 6)], fill=(120, 140, 180, 255))
            x += im.width * escala + sep
        y += h + 14 + sep
    out.save(p)
    return p


# --- fuente de píxeles 5x7 (MAYÚSCULAS, dígitos y algunos símbolos) -------------
F57 = {
    'A': ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    'B': ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    'E': ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    'L': ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    'N': ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    'R': ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    'S': ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    'T': ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    'U': ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    'X': ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    'Y': ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    '/': ["00001", "00010", "00010", "00100", "01000", "01000", "10000"],
}
# 3x5 para iconos de botones
F35 = {
    'A': ["010", "101", "111", "101", "101"], 'B': ["110", "101", "110", "101", "110"],
    'X': ["101", "101", "010", "101", "101"], 'Y': ["101", "101", "010", "010", "010"],
    'L': ["100", "100", "100", "100", "111"], 'R': ["110", "101", "110", "101", "101"],
    'T': ["111", "010", "010", "010", "010"], 'S': ["011", "100", "010", "001", "110"],
    '9': ["111", "101", "111", "001", "111"], '0': ["111", "101", "101", "101", "111"],
    '1': ["010", "110", "010", "010", "111"], '+': ["000", "010", "111", "010", "000"],
    '$': ["011", "110", "010", "011", "110"], 'B2': ["110", "101", "110", "101", "110"],
}


def texto(l, x, y, txt, c, fuente=F35, esp=1, escala=1):
    for ch in txt:
        g = fuente.get(ch)
        if g is None:
            x += 3 * escala + esp
            continue
        for j, fila in enumerate(g):
            for i, b in enumerate(fila):
                if b == '1':
                    l.rect(x + i * escala, y + j * escala, x + i * escala + escala - 1, y + j * escala + escala - 1, c)
        x += len(g[0]) * escala + esp
    return x
