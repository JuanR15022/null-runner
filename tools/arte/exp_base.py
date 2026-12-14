"""Base común del arte de la EXPANSIÓN (GDD §14). Reutiliza pers_base (lienzo numpy, sombreado, contorno)
y mundo_base (lienzo de listas, iconos), sin modificarlos. Todo píxel a píxel con la paleta de paleta.py."""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from pers_base import *  # noqa: E402,F401,F403
import mundo_base as MB  # noqa: E402

RAIZ = os.path.normpath(os.path.join(AQUI, '..', '..'))
DIR_EXP = os.path.join(RAIZ, 'assets', 'sprites', 'expansion')
DIR_RET = os.path.join(RAIZ, 'assets', 'retratos')
MANIFIESTO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_expansion.json')

# colores derivados de la paleta (solo mezclas de colores de paleta.py)
AMBAR = ZONA[3][0]
CREMA = ZONA[3][1]
MAGENTA = ZONA[2][0]
VIOLETA = ZONA[2][1]
AZUL = ZONA[1][1]
EPICO = RAREZA['epico']
RARO = RAREZA['raro']
COMUN = RAREZA['comun']
MENTA = PERSONAJE['eco']
ROSA = PERSONAJE['luci']
VENENO = mezclar(MENTA, RECOMPENSA, 0.25)
PANEL = hx('0e1430')


def R(c, s=0.6, l=0.5):
    """Rampa de 4 tonos [profunda, sombra, base, luz]."""
    return [oscuro(c, s), oscuro(c, s * 0.48), c, claro(c, l)]


CIAN = R(JUGADOR, 0.6, 0.55)
CIAN[3] = JUGADOR_BRILLO
CARTON = [mezclar(PARED_2, AMBAR, t) for t in (0.12, 0.28, 0.44, 0.62)]
METAL = [mezclar(PARED_2, COMUN, t) for t in (0.0, 0.22, 0.48, 0.80)]
METAL_OSC = [mezclar(PARED_1, PARED_2, 0.3), PARED_2, mezclar(PARED_2, COMUN, 0.22), mezclar(PARED_2, COMUN, 0.45)]
MADERA = [mezclar(PARED_1, AMBAR, t) for t in (0.10, 0.22, 0.36, 0.52)]


def res(ruta):
    return 'res://' + os.path.relpath(ruta, RAIZ).replace('\\', '/')


def pil(x):
    """Lienzo (numpy) o L (listas) o PIL -> PIL.Image RGBA."""
    if hasattr(x, 'img'):
        return x.img()
    return x


def a_lienzo(x):
    """Cualquier lienzo -> Lienzo numpy."""
    im = pil(x)
    n = Lienzo(im.width, im.height)
    n.a = np.array(im.convert('RGBA'), np.uint8)
    return n


def tira_pil(frames):
    ims = [pil(f) for f in frames]
    w, h = ims[0].width, ims[0].height
    assert all(i.width == w and i.height == h for i in ims), 'fotogramas de distinto tamaño'
    out = Image.new('RGBA', (w * len(ims), h), (0, 0, 0, 0))
    for i, im in enumerate(ims):
        out.paste(im, (i * w, 0))
    return out


def guardar_png(im, ruta):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    import time
    for intento in range(6):  # Godot puede tener el archivo abierto un instante mientras importa
        try:
            pil(im).save(ruta)
            return ruta
        except PermissionError:
            if intento == 5:
                raise
            time.sleep(0.5)


def pivote(fr):
    a = np.array(pil(fr))[..., 3] > 0
    ys, xs = np.nonzero(a)
    if not len(xs):
        return [0, 0]
    return [int(round((xs.min() + xs.max()) / 2)), int(ys.max())]


class Man:
    """Manifiesto de la expansión + colección para hojas de contacto."""

    def __init__(s):
        s.d = {'version': 1, 'generador': 'tools/arte/gen_expansion.py', 'escala_motor': 3, 'filtro': 'nearest',
               'notas': ('Arte de la expansión (GDD §14). Tiras horizontales RGBA, fotogramas del mismo tamaño, fondo '
                         'transparente; personajes y FX miran a la DERECHA (flip_h). "fotogramas" y "frames" son lo mismo '
                         '(compatibilidad con los dos manifiestos base). "pivote" = centro inferior de lo opaco en el '
                         'primer fotograma. "origen" (FX) = punto que va en la mano/arma/centro del efecto.'),
               'sprites': {}, 'retratos': {}, 'iconos': {}, 'atlas': {}, 'ui': {}}
        s.hojas = {}

    def ver(s, cat, nombre, frames):
        s.hojas.setdefault(cat, []).append((nombre, [a_lienzo(f) for f in frames]))

    def anim(s, sid, nombre, frames, fps, loop, carpeta, tipo='objeto', archivo=None, extra=None, cat=None):
        archivo = archivo or ('%s_%s.png' % (sid, nombre) if nombre != 'default' else sid + '.png')
        ruta = os.path.join(DIR_EXP, carpeta, archivo)
        guardar_png(tira_pil(frames), ruta)
        w, h = pil(frames[0]).width, pil(frames[0]).height
        e = s.d['sprites'].setdefault(sid, {'tipo': tipo, 'ruta': res(os.path.join(DIR_EXP, carpeta)) + '/',
                                             'ancho': w, 'alto': h, 'pivote': pivote(frames[0]), 'animaciones': {}})
        assert (e['ancho'], e['alto']) == (w, h), (sid, nombre, w, h)
        e['animaciones'][nombre] = {'archivo': res(ruta), 'fila': 0, 'fotogramas': len(frames), 'frames': len(frames),
                                    'fps': fps, 'loop': loop}
        if extra:
            e.update(extra)
        s.ver(cat or carpeta, sid + ':' + nombre, frames)
        return ruta

    def escribir(s):
        with open(MANIFIESTO, 'w', encoding='utf-8') as fh:
            json.dump(s.d, fh, ensure_ascii=False, indent=1)

    def hojas_contacto(s, carpeta, escala=6):
        os.makedirs(carpeta, exist_ok=True)
        for cat, filas in s.hojas.items():
            esc = escala
            mx = max(f.w for _, fr in filas for f in fr)
            if mx > 48:
                esc = 3
            elif mx > 32:
                esc = 4
            _hoja(filas, os.path.join(carpeta, 'exp_%s.png' % cat.replace('/', '_')), esc)


def _hoja(filas, ruta, escala, max_ancho=1900):
    """Hoja de contacto ×N (nearest) sobre FONDO: cada fila = un sprite/animación, con envoltura."""
    from PIL import ImageFont
    fuente = ImageFont.load_default()
    sep, eti = 4, 120
    bloques = []  # (nombre, [frames]) troceado para no pasar de max_ancho
    for nombre, fr in filas:
        actual, ancho = [], eti
        for f in fr:
            w = f.w * escala + sep
            if actual and ancho + w > max_ancho:
                bloques.append((nombre, actual)); actual, ancho, nombre = [], eti, ''
            actual.append(f); ancho += w
        bloques.append((nombre, actual))
    # empaquetar varios bloques cortos en la misma fila visual
    lineas, linea, ancho = [], [], 0
    for b in bloques:
        w = eti + sum(f.w * escala + sep for f in b[1])
        if linea and ancho + w > max_ancho:
            lineas.append(linea); linea, ancho = [], 0
        linea.append(b); ancho += w
    if linea:
        lineas.append(linea)
    W = max(sum(eti + sum(f.w * escala + sep for f in b[1]) for b in ln) for ln in lineas) + sep
    H = sum(max(f.h for b in ln for f in b[1]) * escala + 14 + sep for ln in lineas) + sep
    im = Image.new('RGBA', (W, H), FONDO)
    d = ImageDraw.Draw(im)
    y = sep
    for ln in lineas:
        x = sep
        hmax = max(f.h for b in ln for f in b[1]) * escala
        for nombre, fr in ln:
            d.text((x, y), nombre[:20], fill=(120, 140, 180, 255), font=fuente)
            x += eti
            for f in fr:
                d.rectangle([x - 1, y + 11, x + f.w * escala, y + 12 + f.h * escala], outline=(26, 35, 71, 255))
                im.alpha_composite(f.img().resize((f.w * escala, f.h * escala), Image.NEAREST), (x, y + 12))
                x += f.w * escala + sep
        y += hmax + 14 + sep
    im.save(ruta)


# ---------------------------------------------------------------- utilidades de dibujo extra

def caja_sombreada(L, x0, y0, x1, y1, r, luz=1, sombra=1, fondo=0):
    sombrear(L, m_rect(L.w, L.h, x0, y0, x1, y1), r, luz=luz, sombra=sombra, fondo=fondo)


def poli_sombreado(L, pts, r, luz=1, sombra=1, fondo=0):
    sombrear(L, m_poli(L.w, L.h, pts), r, luz=luz, sombra=sombra, fondo=fondo)


def elipse_sombreada(L, cx, cy, rx, ry, r, vol=True):
    m = m_elipse(L.w, L.h, cx, cy, rx, ry)
    if vol:
        sombrear_vol(L, m, r)
    else:
        sombrear(L, m, r)


def tinte(L, color, t):
    """Mezcla todo lo no-contorno hacia `color`."""
    n = L.copia()
    m = (n.a[..., 3] > 0) & ~np.all(n.a[..., :3] == CONTORNO[:3], axis=-1)
    for i in range(3):
        n.a[..., i][m] = (n.a[..., i][m] * (1 - t) + color[i] * t).astype(np.uint8)
    return n


def con_alfa(L, a):
    n = L.copia()
    m = n.a[..., 3] > 0
    n.a[..., 3][m] = np.minimum(n.a[..., 3][m], a)
    return n


def texto35(L, x, y, txt, c):
    """Fuente 3×5 de mundo_base + glifos extra."""
    for ch in txt:
        g = F35X.get(ch)
        if g is None:
            x += 4
            continue
        for j, f in enumerate(g):
            for i, b in enumerate(f):
                if b == '1':
                    L.px(x + i, y + j, c)
        x += len(g[0]) + 1
    return x


F35X = dict(MB.F35)
F35X.update({
    'C': ["011", "100", "100", "100", "011"], 'D': ["110", "101", "101", "101", "110"],
    'E': ["111", "100", "110", "100", "111"], 'M': ["10001", "11011", "10101", "10001", "10001"],
    'N': ["1001", "1101", "1011", "1001", "1001"], 'O': ["010", "101", "101", "101", "010"],
    'P': ["110", "101", "110", "100", "100"], 'U': ["101", "101", "101", "101", "111"],
    'V': ["101", "101", "101", "101", "010"], 'W': ["101", "101", "111", "111", "101"],
    'I': ["111", "010", "010", "010", "111"], 'K': ["101", "110", "100", "110", "101"],
    'G': ["011", "100", "101", "101", "011"], 'H': ["101", "101", "111", "101", "101"],
    'F': ["111", "100", "110", "100", "100"], 'Q': ["010", "101", "101", "110", "011"],
    '4': ["101", "101", "111", "001", "001"], '?': ["110", "001", "010", "000", "010"],
    '!': ["1", "1", "1", "0", "1"], ':': ["0", "1", "0", "1", "0"], '(': ["01", "10", "10", "10", "01"],
    '>': ["100", "010", "001", "010", "100"], '_': ["000", "000", "000", "000", "111"],
    '-': ["000", "000", "111", "000", "000"], '.': ["0", "0", "0", "0", "1"],
    '2': ["110", "001", "010", "100", "111"], '3': ["110", "001", "010", "001", "110"],
    '5': ["111", "100", "110", "001", "110"], '6': ["011", "100", "111", "101", "111"],
    '7': ["111", "001", "010", "010", "010"], '8': ["111", "101", "111", "101", "111"],
})
