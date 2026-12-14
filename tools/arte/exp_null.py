"""NULL con las armas nuevas (GDD §14.6) + FX de armas y habilidades nuevas.

Mismo cuerpo y animaciones que pers_null: se sustituyen solo las funciones de brazo/arma (sin editar pers_null:
se cambian en tiempo de ejecución y se restauran al terminar)."""
import math
from contextlib import contextmanager

from exp_base import *  # noqa: F401,F403
import pers_null as PN

W = H = 24
HIELO = PN.HIELO
GUANTE = PN.PIEL_GUANTE
MET = PN.METAL

# ---------------------------------------------------------------- piezas de arma

# Martillo: cabeza de bloque de hielo con banda metálica y runa (orientación 'arriba', mango hacia abajo).
MARTILLO = [
    ".IIIIi.",
    "IwIIiij",
    "MMMmMMm",
    "iiVViij",
    ".jjjjj.",
]
MARTILLO_ANCLA = (3, 4)


def _martillo(L, hx, hy, tx, ty, modo):
    for (x, y) in puntos_linea(hx, hy, tx, ty):
        L.px(x, y, GRIS[2])
    L.px(hx, hy, GRIS[1])
    filas, (ax, ay) = PN._girar(MARTILLO, MARTILLO_ANCLA, modo)
    ley = {'I': HIELO[3], 'i': HIELO[2], 'j': HIELO[1], 'w': TINTA, 'M': MET[3], 'm': MET[1], 'V': JUGADOR_BRILLO}
    L.mapa(filas, ley, tx - ax, ty - ay)


def _puno(L, x, y, g=HIELO, grande=True, oscuro_=False):
    """Guantelete de hielo grande: puño de 4×4 con nudillos en punta y puño metálico."""
    if oscuro_:
        g = [oscuro(c, 0.3) for c in g]
    filas = [".Ii.", "IwiI", "iiij", "Mmm."] if grande else ["Ii", "ij"]
    L.mapa(filas, {'I': g[3], 'i': g[2], 'j': g[1], 'w': TINTA if not oscuro_ else g[3],
                   'M': MET[3] if not oscuro_ else MET[2], 'm': MET[1]}, x - 1, y - 2)


def _escopeta(L, x, y, modo, bomba=0):
    """Emisor-escopeta: doble cañón grueso con corredera (bomba) debajo."""
    m = MET
    k = JUGADOR if modo != 'apagado' else oscuro(JUGADOR, 0.4)
    filas = [
        ".mmmmmmmb.",
        "mMMMMMMMbB",
        "mkmkmmmmbB",
        "mmmmmmmmb.",
    ]
    L.mapa(filas, {'m': m[2], 'M': m[3], 'k': k, 'b': m[1], 'B': JUGADOR if modo != 'apagado' else m[1]}, x, y)
    L.mapa(["ssss"], {'s': m[1]}, x + 4 - bomba, y + 4)          # corredera
    L.px(x + 4 - bomba, y + 4, m[3])
    bx, by = x + 9, y + 1
    if modo == 'carga':
        L.px(bx + 1, by, JUGADOR); L.px(bx + 1, by + 1, JUGADOR_BRILLO)
    elif modo == 'fuego':
        L.mapa([
            "..v.....",
            ".vVv..v.",
            "vVwVVv..",
            "vVwVVVv.",
            ".vVv..v.",
            "..v.....",
        ], {'v': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA}, bx + 1, by - 2)
        for (px_, py_) in ((bx + 9, by - 3), (bx + 10, by + 1), (bx + 9, by + 4), (bx + 11, by - 1), (bx + 11, by + 3)):
            L.px(px_, py_, JUGADOR_BRILLO)
    elif modo == 'humo':
        L.px(bx + 1, by - 1, alfa(GRIS[2], 170)); L.px(bx + 2, by - 2, alfa(GRIS[3], 120))
        L.px(bx + 1, by + 2, alfa(GRIS[2], 140))
        # cartucho expulsado
        L.px(x + 3, y - 2, GRIS[3]); L.px(x + 4, y - 2, JUGADOR); L.px(x + 2, y - 3, alfa(GRIS[3], 140))


def _laser(L, x, y, modo, f=0):
    """Emisor láser: cañón largo con bobinas y lente-prisma brillante en la punta."""
    m = MET
    k = JUGADOR if modo != 'apagado' else oscuro(JUGADOR, 0.4)
    filas = [
        ".mcmcmb..",
        "mMMMMMbLl",
        "mkkmmmbLl",
        ".mcmcmb..",
    ]
    lente = JUGADOR_BRILLO if modo in ('carga', 'fuego', 'sostener') else JUGADOR
    L.mapa(filas, {'m': m[2], 'M': m[3], 'k': k, 'b': m[1], 'c': oscuro(JUGADOR, 0.25) if modo != 'apagado' else m[1],
                   'L': lente, 'l': JUGADOR if modo != 'apagado' else oscuro(JUGADOR, 0.4)}, x, y)
    bx, by = x + 9, y + 1
    if modo == 'carga':
        for (px_, py_) in ((bx + 3, by - 2), (bx + 2, by + 3), (bx + 4, by + 1)):
            L.px(px_, py_, JUGADOR_BRILLO)
        L.px(bx, by, TINTA)
    elif modo in ('fuego', 'sostener'):
        grueso = modo == 'fuego'
        for xx in range(bx, W):
            L.px(xx, by, TINTA if grueso else JUGADOR_BRILLO)
            L.px(xx, by + 1, JUGADOR_BRILLO if grueso else JUGADOR)
            if grueso:
                L.px(xx, by - 1, JUGADOR if (xx + f) % 3 else JUGADOR_BRILLO)
                L.px(xx, by + 2, JUGADOR if (xx + f + 1) % 3 else oscuro(JUGADOR, 0.25))
        L.mapa([".v.", "vwv", "vwv", ".v."], {'v': JUGADOR_BRILLO, 'w': TINTA}, bx - 1, by - 1)


def chakram(L, cx, cy, fase, r=2, brillo=True):
    """Cuchilla circular: aro con 4 dientes curvos que giran (fase 0..3 = 22,5° cada una)."""
    pts = set()
    for a in range(0, 360, 8):
        ra = math.radians(a)
        pts.add((int(round(cx + math.cos(ra) * r)), int(round(cy + math.sin(ra) * r))))
    for (x, y) in pts:
        L.px(x, y, HIELO[2] if (x - cx) + (y - cy) < 0 else HIELO[1])
    for i in range(4):
        a = math.radians(i * 90 + fase * 22.5)
        for k, (d, c) in enumerate(((r + 1, HIELO[3]), (r + 2, TINTA if brillo else HIELO[3]))):
            ax = cx + math.cos(a + 0.45 * k) * d
            ay = cy + math.sin(a + 0.45 * k) * d
            L.px(int(round(ax)), int(round(ay)), c)
    L.px(cx, cy, INTERIOR if r <= 2 else FONDO)


INTERIOR = PN.INTERIOR


def _latigo_curva(L, pts, punta=True, brillo=JUGADOR_BRILLO):
    """Cable de datos segmentado: base cian con nodos cada 3 px; punta verde-veneno (aplica Corrupto)."""
    camino = []
    for i in range(len(pts) - 1):
        seg = puntos_linea(*pts[i], *pts[i + 1])
        camino += seg if not camino else seg[1:]
    for i, (x, y) in enumerate(camino):
        c = JUGADOR if i % 3 else brillo
        L.px(x, y, c)
    if punta and camino:
        x, y = camino[-1]
        L.px(x, y, VENENO); L.px(x + 1, y, claro(VENENO, 0.5))
    return camino


# ---------------------------------------------------------------- brazos por variante

def _del_martillo(L, brazo, sx, sy, p):
    r = GUANTE
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':          # alzado por detrás: anticipación
        hx, hy = sx - 2, sy - 6
        _martillo(L, hx, hy, hx - 4, hy - 2, 'atras')
        PN._brazo(L, sx, sy, hx, hy, r, mano=False); PN._guantelete(L, hx, hy, HIELO)
    elif brazo == 'atacar1':        # descarga: arco grande
        PN._arco(L, sx - 1, sy + 1, 11, 200, 330, [HIELO[2], JUGADOR_BRILLO], 2)
        hx, hy = sx + 4, sy
        PN._brazo(L, sx, sy, hx, hy, r, mano=False)
        _martillo(L, hx, hy, hx + 5, hy + 1, 'adelante')
        PN._guantelete(L, hx, hy, HIELO)
    elif brazo == 'atacar2':        # impacto contra el suelo: grietas y esquirlas
        hx, hy = sx + 3, sy + 2
        PN._brazo(L, sx, sy, hx, hy, r, mano=False)
        _martillo(L, hx, hy, hx + 3, hy + 6, 'abajo')
        PN._guantelete(L, hx, hy, HIELO)
        gy = PN.FY + 1
        for (x, y, c) in ((hx + 0, gy, HIELO[3]), (hx - 1, gy - 1, HIELO[2]), (hx + 8, gy, HIELO[3]),
                          (hx + 9, gy - 2, JUGADOR_BRILLO), (hx - 2, gy - 3, JUGADOR_BRILLO), (hx + 7, gy - 4, TINTA)):
            L.px(x, y, c)
    elif brazo == 'dash':           # arrastrado detrás
        hx, hy = sx + 1, sy + 3
        PN._brazo(L, sx, sy, hx, hy, r, mano=False)
        _martillo(L, hx, hy, hx - 6, hy + 1, 'atras')
        PN._guantelete(L, hx, hy, HIELO)
    elif brazo == 'danado':
        hx, hy = sx + 1, sy + 2
        PN._brazo(L, sx, sy, hx, hy, r, mano=False)
        _martillo(L, hx, hy, hx + 1, hy - 6, 'arriba')
        PN._guantelete(L, hx, hy, HIELO)
    else:                           # quieto / correr: apoyado en el hombro, cabeza arriba
        hx, hy = sx + 2 + sw, sy + 3
        PN._brazo(L, sx, sy, hx, hy, r, mano=False)
        _martillo(L, hx + 1, hy + 1, hx + 2, hy - 7, 'arriba')
        PN._guantelete(L, hx, hy, HIELO)


def _tras_martillo(L, brazo, bx, by, p):
    r = [oscuro(c, 0.3) for c in GUANTE]
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':
        PN._brazo(L, bx, by, bx - 1, by - 5, r); return
    if brazo == 'atacar1':
        PN._brazo(L, bx, by, bx + 3, by + 1, r); return
    hx, hy = bx - 1 - sw, by + 4
    if brazo == 'dash':
        hx, hy = bx - 3, by + 2
    if brazo == 'danado':
        hx, hy = bx - 3, by + 1
    PN._brazo(L, bx, by, hx, hy, r)


def _del_guantes(L, brazo, sx, sy, p):
    r = GUANTE
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':          # retrocede el puño (anticipación)
        hx, hy = sx - 1, sy + 2
    elif brazo == 'atacar1':        # directo
        hx, hy = sx + 6, sy
        for i, y in enumerate((sy - 2, sy, sy + 2)):
            for k in range(3 - abs(i - 1)):
                L.px(sx - 1 - k - (i % 2) * 2, y + 1, alfa(JUGADOR_BRILLO, 210 - k * 60))
        L.mapa(["..w..", ".wVw.", "wVTVw", ".wVw.", "..w.."],
               {'w': JUGADOR, 'V': JUGADOR_BRILLO, 'T': TINTA}, hx + 2, hy - 3)
    elif brazo == 'atacar2':        # gancho ascendente
        PN._arco(L, sx, sy + 2, 7, 330, 420, [HIELO[2], JUGADOR_BRILLO], 2)
        hx, hy = sx + 4, sy - 4
    elif brazo == 'dash':
        hx, hy = sx + 1, sy + 2
    elif brazo == 'danado':
        hx, hy = sx + 1, sy + 1
    else:                           # guardia: puño a la altura del pecho
        hx, hy = sx + 3, sy + 1 + (1 if sw < 0 else 0) + (-1 if sw > 0 else 0)
    PN._brazo(L, sx, sy, hx - 1, hy, r, mano=False)
    _puno(L, hx, hy)


def _tras_guantes(L, brazo, bx, by, p):
    r = [oscuro(c, 0.3) for c in GUANTE]
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':
        hx, hy = bx + 3, by
    elif brazo == 'atacar1':
        hx, hy = bx - 1, by + 2
    elif brazo == 'atacar2':
        hx, hy = bx + 1, by + 2
    elif brazo == 'dash':
        hx, hy = bx - 2, by + 2
    elif brazo == 'danado':
        hx, hy = bx - 2, by + 1
    else:
        hx, hy = bx + 2 - sw, by + 1
    PN._brazo(L, bx, by, hx, hy, r, mano=False)
    _puno(L, hx, hy, oscuro_=True)


def _del_escopeta(L, brazo, sx, sy, p):
    r = GUANTE
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':
        hx, hy, modo, bomba = sx + 3, sy + 1, 'carga', 0
    elif brazo == 'atacar1':
        hx, hy, modo, bomba = sx + 2, sy + 1, 'fuego', 0
    elif brazo == 'atacar2':
        hx, hy, modo, bomba = sx + 3, sy + 2, 'humo', 2
    elif brazo in ('dash', 'danado'):
        hx, hy, modo, bomba = sx + 1, sy + 3, 'apagado', 0
    else:
        hx, hy, modo, bomba = sx + 3 + sw, sy + 2, 'normal', 0
    PN._brazo(L, sx, sy, hx, hy, r, mano=False)
    _escopeta(L, hx - 4, hy - 1, modo, bomba)


def _del_laser(L, brazo, sx, sy, p):
    r = GUANTE
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':
        hx, hy, modo = sx + 3, sy + 1, 'carga'
    elif brazo == 'atacar1':
        hx, hy, modo = sx + 3, sy + 1, 'fuego'
    elif brazo == 'atacar2':
        hx, hy, modo = sx + 3, sy + 1, 'sostener'
    elif brazo in ('dash', 'danado'):
        hx, hy, modo = sx + 1, sy + 3, 'apagado'
    else:
        hx, hy, modo = sx + 3 + sw, sy + 2, 'normal' if p.get('scan', 0) != 1 else 'carga_suave'
    PN._brazo(L, sx, sy, hx, hy, r, mano=False)
    _laser(L, hx - 4, hy - 1, 'normal' if modo == 'carga_suave' else modo, p.get('scan', 0))


def _tras_sk(L, brazo, bx, by, p):
    """Script-kiddie con armas a dos manos: la mano trasera sujeta el arma por debajo."""
    r = [oscuro(c, 0.3) for c in GUANTE]
    sw = p.get('balanceo', 0)
    if brazo in ('atacar0', 'atacar1', 'atacar2'):
        PN._brazo(L, bx, by, bx + 4, by + 3, r); return
    hx, hy = bx - 1 - sw, by + 4
    if brazo == 'dash':
        hx, hy = bx - 3, by + 2
    if brazo == 'danado':
        hx, hy = bx - 3, by + 1
    PN._brazo(L, bx, by, hx, hy, r)


def _del_cuchillas(L, brazo, sx, sy, p):
    r = GUANTE
    sw = p.get('balanceo', 0)
    if brazo == 'atacar0':          # carga hacia atrás, la cuchilla ya gira
        hx, hy = sx - 2, sy - 2
        PN._brazo(L, sx, sy, hx, hy, r)
        chakram(L, hx - 2, hy - 2, 1)
    elif brazo == 'atacar1':        # lanzamiento: la cuchilla sale con estela
        hx, hy = sx + 5, sy
        PN._brazo(L, sx, sy, hx, hy, r)
        for k in range(5):
            L.px(hx + 2 + k, hy, alfa(JUGADOR_BRILLO, 70 + k * 30))
        chakram(L, hx + 9, hy - 1, 2)
    elif brazo == 'atacar2':        # mano abierta tras soltar; segunda cuchilla lista
        hx, hy = sx + 4, sy + 1
        PN._brazo(L, sx, sy, hx, hy, r)
        L.px(hx + 2, hy - 1, GUANTE[3]); L.px(hx + 2, hy + 1, GUANTE[2])
        PN._arco(L, sx + 1, sy, 8, 300, 380, [HIELO[1], HIELO[2]], 1)
    elif brazo == 'dash':
        hx, hy = sx + 1, sy + 3
        PN._brazo(L, sx, sy, hx, hy, r)
        chakram(L, hx - 1, hy + 1, 0, brillo=False)
    elif brazo == 'danado':
        hx, hy = sx + 1, sy + 2
        PN._brazo(L, sx, sy, hx, hy, r)
        chakram(L, hx + 1, hy - 2, 0, brillo=False)
    else:
        hx, hy = sx + 2 + sw, sy + 3
        PN._brazo(L, sx, sy, hx, hy, r)
        chakram(L, hx + 3, hy, p.get('scan', 0) % 4)


def _tras_cuchillas(L, brazo, bx, by, p):
    r = [oscuro(c, 0.3) for c in GUANTE]
    sw = p.get('balanceo', 0)
    hx, hy = bx - 1 - sw, by + 4
    if brazo == 'dash':
        hx, hy = bx - 3, by + 3
    if brazo in ('atacar0', 'atacar1', 'atacar2'):
        hx, hy = bx - 2, by + 2
    PN._brazo(L, bx, by, hx, hy, r)
    L.mapa([".j.", "j.j", ".j."], {'j': HIELO[1]}, hx - 3, hy)


def _del_latigo(L, brazo, sx, sy, p):
    r = GUANTE
    sw = p.get('balanceo', 0)
    fy = PN.FY
    if brazo == 'atacar0':          # látigo alzado atrás, en curva
        hx, hy = sx - 1, sy - 4
        _latigo_curva(L, [(hx, hy), (hx - 3, hy - 3), (hx - 7, hy - 2), (hx - 9, hy + 2), (hx - 10, hy + 6)])
        PN._brazo(L, sx, sy, hx, hy, r)
    elif brazo == 'atacar1':        # restallido al frente (llega al borde)
        hx, hy = sx + 4, sy
        PN._brazo(L, sx, sy, hx, hy, r)
        cam = _latigo_curva(L, [(hx + 1, hy), (hx + 4, hy - 1), (hx + 7, hy - 1), (W - 2, hy + 1)], punta=False)
        L.mapa([".v.", "vVv", ".v."], {'v': VENENO, 'V': TINTA}, W - 3, hy)
        for (x, y) in cam[1::2]:
            L.px(x, y - 1, alfa(JUGADOR_BRILLO, 90))
    elif brazo == 'atacar2':        # recogida: el cable cae ondulando
        hx, hy = sx + 3, sy + 2
        PN._brazo(L, sx, sy, hx, hy, r)
        _latigo_curva(L, [(hx + 1, hy), (hx + 4, hy + 3), (hx + 6, hy + 1), (hx + 8, hy + 4), (hx + 10, fy)])
    elif brazo == 'dash':
        hx, hy = sx + 1, sy + 3
        PN._brazo(L, sx, sy, hx, hy, r)
        _latigo_curva(L, [(hx, hy + 1), (hx - 4, hy + 2), (hx - 8, hy + 1), (hx - 12, hy + 3)])
    elif brazo == 'danado':
        hx, hy = sx + 1, sy + 2
        PN._brazo(L, sx, sy, hx, hy, r)
        _latigo_curva(L, [(hx + 1, hy), (hx + 2, hy + 3), (hx, fy - 1)], punta=False)
    else:                           # quieto: rollo colgando de la mano
        hx, hy = sx + 2 + sw, sy + 3
        PN._brazo(L, sx, sy, hx, hy, r)
        ox = hx + 1
        aro = [(ox, hy + 1), (ox + 2, hy + 2), (ox + 3, hy + 4), (ox + 2, hy + 6), (ox, hy + 6), (ox - 1, hy + 4), (ox, hy + 2)]
        for i in range(len(aro) - 1):
            for (x, y) in puntos_linea(*aro[i], *aro[i + 1]):
                L.px(x, y, JUGADOR if (x + y) % 3 else JUGADOR_BRILLO)
        L.px(ox + 1, hy + 7, VENENO)
        L.px(ox + 1 + (p.get('scan', 0) % 2), hy + 8, claro(VENENO, 0.5))


def _tras_latigo(L, brazo, bx, by, p):
    r = [oscuro(c, 0.3) for c in GUANTE]
    sw = p.get('balanceo', 0)
    hx, hy = bx - 1 - sw, by + 4
    if brazo == 'dash':
        hx, hy = bx - 3, by + 3
    if brazo in ('atacar0', 'atacar2'):
        hx, hy = bx - 2, by + 2
    if brazo == 'atacar1':
        hx, hy = bx - 3, by + 1
    PN._brazo(L, bx, by, hx, hy, r)


VARIANTES = {  # id -> (clase base, brazo delantero, brazo trasero)
    'null_rompehielos_martillo': ('rompehielos', _del_martillo, _tras_martillo),
    'null_rompehielos_guanteletes': ('rompehielos', _del_guantes, _tras_guantes),
    'null_script_kiddie_escopeta': ('script_kiddie', _del_escopeta, _tras_sk),
    'null_script_kiddie_laser': ('script_kiddie', _del_laser, _tras_sk),
    'null_rootkit_cuchillas': ('rootkit', _del_cuchillas, _tras_cuchillas),
    'null_rootkit_latigo': ('rootkit', _del_latigo, _tras_latigo),
}
INFO = PN.INFO


@contextmanager
def _armas(fd, ft):
    od, ot = PN.arma_delantera, PN.arma_trasera
    PN.arma_delantera = lambda clase, L, brazo, sx, sy, p: fd(L, brazo, sx, sy, p)
    PN.arma_trasera = lambda clase, L, brazo, bx, by, p: ft(L, brazo, bx, by, p)
    try:
        yield
    finally:
        PN.arma_delantera, PN.arma_trasera = od, ot


def animaciones(vid):
    clase, fd, ft = VARIANTES[vid]
    with _armas(fd, ft):
        an = PN.animaciones(clase)
        if vid == 'null_rompehielos_martillo':     # golpe más pesado: el cuerpo baja en el impacto
            an['atacar'][2] = PN.figura(clase, dict(bob=2, lean=1, brazo='atacar2', pd=(2, 0), pt=(-2, 0), scan=2,
                                                    plegado=1))
        if vid == 'null_rompehielos_guanteletes':
            an['atacar'][1] = PN.figura(clase, dict(bob=0, lean=2, brazo='atacar1', pd=(2, 0), pt=(-2, 0), visor='brillo'))
        if vid.startswith('null_script_kiddie'):
            an['atacar'][1] = PN.figura(clase, dict(bob=0, lean=-1 if 'escopeta' in vid else 0, brazo='atacar1',
                                                    pd=(1, 0), pt=(-1, 0), visor='brillo', scan=1))
    return an


def senuelo_base():
    """Fotograma quieto de NULL para el señuelo (silueta sin capa: se lee mejor como holograma)."""
    return PN.figura('script_kiddie', dict(bob=0, scan=2))


# ================================================================ FX

def _anillo_px(L, cx, cy, rx, ry, c, paso=4, a0=0, a1=360, salto=None):
    hechos = set()
    for a in range(a0, a1, paso):
        if salto and (a // salto) % 2:
            continue
        ra = math.radians(a)
        p = (int(round(cx + math.cos(ra) * rx)), int(round(cy + math.sin(ra) * ry)))
        if p not in hechos:
            hechos.add(p)
            L.px(p[0], p[1], c)
    return hechos


def onda_martillo(f):
    """Onda de choque del martillo (vista cenital en perspectiva): grietas + anillo de hielo + esquirlas. 48×32, 6f."""
    L = Lienzo(48, 32)
    cx, cy = 24, 16
    t = f / 5
    rx, ry = 4 + 19 * t ** 0.8, 2.5 + 11 * t ** 0.8
    # grietas en el suelo (se mantienen y se apagan)
    if f <= 4:
        cg = HIELO[2] if f < 2 else (HIELO[1] if f < 4 else oscuro(JUGADOR, 0.7))
        for ang, largo in ((200, 12), (330, 14), (20, 10), (150, 11), (95, 6), (265, 7)):
            ra = math.radians(ang)
            l = min(largo, 4 + f * 4)
            x1, y1 = cx + math.cos(ra) * l, cy + math.sin(ra) * l * 0.55
            mx, my = cx + math.cos(ra + 0.3) * l * 0.5, cy + math.sin(ra + 0.3) * l * 0.3
            for (x, y) in puntos_linea(cx, cy, mx, my) + puntos_linea(mx, my, x1, y1):
                L.px(x, y, cg)
    if f == 0:
        L.mapa(["..w..", ".wTw.", "wTTTw", ".wTw.", "..w.."], {'w': JUGADOR_BRILLO, 'T': TINTA}, cx - 2, cy - 2)
        return L
    # anillo grueso (borde exterior claro, interior cian), se adelgaza
    grosor = [0, 3, 3, 2, 2, 1][f]
    cols = [TINTA, JUGADOR_BRILLO, JUGADOR] if f < 4 else [JUGADOR_BRILLO, JUGADOR, HIELO[1]]
    for g in range(grosor):
        _anillo_px(L, cx, cy, rx - g, ry - g * 0.6, cols[min(g, 2)] if f < 5 else alfa(HIELO[1], 200), paso=2,
                   salto=None if f < 4 else 30)
    # esquirlas de hielo levantadas (pinchos) sobre el anillo
    for i, a in enumerate(range(15, 360, 45)):
        ra = math.radians(a + f * 4)
        x, y = int(round(cx + math.cos(ra) * rx)), int(round(cy + math.sin(ra) * ry))
        h = [0, 3, 4, 3, 2, 1][f] - (i % 2)
        for k in range(max(0, h)):
            L.px(x, y - k, HIELO[3] if k == h - 1 else HIELO[2])
        if h > 1:
            L.px(x + 1, y, HIELO[1])
    # polvo/chispas fuera
    if 2 <= f <= 4:
        for a in range(0, 360, 60):
            ra = math.radians(a + 30)
            L.px(cx + math.cos(ra) * (rx + 3), cy + math.sin(ra) * (ry + 2) - f, alfa(JUGADOR_BRILLO, 255 - f * 40))
    return L


def golpe_guantelete(f, fuerte=False):
    """Impacto de puño: estrella de 4 puntas + astillas de hielo. 16×16 4f (fuerte: 24×24 5f con onda)."""
    n = 24 if fuerte else 16
    L = Lienzo(n, n)
    c = n // 2
    if f == 0:
        L.mapa(["..w..", ".wTw.", "wTTTw", ".wTw.", "..w.."], {'w': JUGADOR_BRILLO, 'T': TINTA}, c - 2, c - 2)
        return L
    largo = [0, 5, 7, 6, 4][f] + (3 if fuerte else 0)
    ancho = [0, 2, 1, 1, 0][f]
    for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for k in range(largo):
            col = TINTA if k < 2 and f < 3 else (JUGADOR_BRILLO if k < largo - 2 else JUGADOR)
            L.px(c + dx * k, c + dy * k, col)
            if k < ancho + 1 and k > 0:
                L.px(c + dx * k + dy, c + dy * k + dx, JUGADOR_BRILLO)
                L.px(c + dx * k - dy, c + dy * k - dx, JUGADOR_BRILLO)
    if f >= 2:
        L.px(c, c, JUGADOR_BRILLO if f == 2 else FONDO if f == 4 else JUGADOR)
        if f >= 3:
            L.borrar(c, c)
            for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                L.borrar(c + dx, c + dy)
    # astillas diagonales
    d = [0, 3, 4, 6, 7][f] + (2 if fuerte else 0)
    for (sx, sy) in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        x, y = c + sx * d, c + sy * d
        L.px(x, y, HIELO[3] if f < 4 else HIELO[1])
        if f in (2, 3):
            L.px(x - sx, y - sy, HIELO[2])
    if fuerte and f >= 1:
        for i, ang in enumerate(range(22, 360, 45)):
            ra = math.radians(ang)
            d0 = 3 + f * 2 + (i % 2)
            for k in range(2 if f < 4 else 1):
                x = int(round(c + math.cos(ra) * (d0 + k)))
                y = int(round(c + math.sin(ra) * (d0 + k)))
                L.px(x, y, (HIELO[3] if k == 0 else HIELO[2]) if f < 4 else HIELO[1])
    return L


def perdigon(f):
    """Perdigón de la escopeta: 8×8, 2f (gira el brillo)."""
    L = Lienzo(8, 8)
    L.mapa(["..cc", ".cVc", "cVwc" if f == 0 else "cwVc", ".cc."], {'c': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA}, 3, 2)
    L.px(1, 4, alfa(JUGADOR, 140)); L.px(2, 4, alfa(JUGADOR_BRILLO, 200))
    if f == 1:
        L.px(0, 4, alfa(JUGADOR, 80))
    L.contorno()
    return L


def fogonazo_escopeta(f):
    """Abanico del disparo de escopeta en la boca del cañón: 24×16, 3f (origen a la izquierda, centro)."""
    L = Lienzo(24, 16)
    cy = 8
    if f == 0:
        L.mapa(["..vv....", ".vVVv...", "vVwwVvv.", "vVwwVVvv", "vVwwVvv.", ".vVVv...", "..vv...."],
               {'v': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA}, 0, cy - 3)
        return L
    for i, ang in enumerate((-24, -12, 0, 12, 24, -6)):
        ra = math.radians(ang)
        d0, d1 = (3, 12) if f == 1 else (10, 21)
        for k in range(d0, d1):
            x, y = int(round(math.cos(ra) * k)), int(round(cy + math.sin(ra) * k))
            col = JUGADOR_BRILLO if k > d1 - 3 else alfa(JUGADOR, 120 if f == 2 else 200)
            if f == 2 and (k + i) % 2:
                continue
            L.px(x, y, col)
    if f == 1:
        L.mapa([".v.", "vVv", ".v."], {'v': JUGADOR, 'V': TINTA}, 0, cy - 1)
    else:
        L.px(1, cy - 2, alfa(GRIS[3], 150)); L.px(3, cy - 3, alfa(GRIS[2], 120)); L.px(2, cy + 2, alfa(GRIS[2], 120))
    return L


def laser_segmento(f, nivel=0):
    """Tramo repetible del rayo (16×8). Se repite en X sin costuras. nivel 1 = rayo al máximo (más grueso, blanco)."""
    L = Lienzo(16, 8)
    cy = 3
    for x in range(16):
        ondula = int(round(math.sin((x + f * 5.33) * math.pi / 8)))  # periodo 16 -> costura perfecta
        if nivel == 0:
            L.px(x, cy, JUGADOR_BRILLO); L.px(x, cy + 1, TINTA if (x + f) % 4 else JUGADOR_BRILLO)
            L.px(x, cy - 1 + (1 if ondula > 0 else 0) - 1, alfa(JUGADOR, 150)) if ondula >= 0 else None
            L.px(x, cy - 1, JUGADOR)
            L.px(x, cy + 2, JUGADOR)
            if (x + f * 3) % 8 == 0:
                L.px(x, cy - 2 + ondula, alfa(JUGADOR_BRILLO, 180))
        else:
            L.px(x, cy - 2, JUGADOR); L.px(x, cy + 3, JUGADOR)
            L.px(x, cy - 1, JUGADOR_BRILLO); L.px(x, cy + 2, JUGADOR_BRILLO)
            L.px(x, cy, TINTA); L.px(x, cy + 1, TINTA)
            if (x + f * 3) % 6 == 0:
                L.px(x, cy - 3, alfa(JUGADOR_BRILLO, 200)); L.px((x + 3) % 16, 7, alfa(JUGADOR_BRILLO, 160))
    return L


def laser_punta(f, nivel=0):
    """Extremo del rayo donde impacta (16×8, el rayo entra por la izquierda): chispas que salpican."""
    L = Lienzo(16, 8)
    cy = 3
    largo = 8
    for x in range(largo):
        if nivel:
            L.px(x, cy - 2, JUGADOR); L.px(x, cy + 3, JUGADOR); L.px(x, cy - 1, JUGADOR_BRILLO); L.px(x, cy + 2, JUGADOR_BRILLO)
        else:
            L.px(x, cy - 1, JUGADOR); L.px(x, cy + 2, JUGADOR)
        L.px(x, cy, TINTA if nivel else JUGADOR_BRILLO); L.px(x, cy + 1, TINTA)
    L.mapa(["..vv..", ".vVVv.", "vVwwVv", "vVwwVv", ".vVVv.", "..vv.."],
           {'v': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA}, largo - 2, cy - 2)
    chispas = [((13, 0), (14, 6), (15, 2)), ((14, 1), (12, 7), (15, 4)), ((15, 0), (13, 6), (14, 3))][f]
    for (x, y) in chispas:
        L.px(x, y, JUGADOR_BRILLO)
    return L


def laser_origen(f):
    """Destello en la boca del emisor (8×8), va pegado al arma."""
    L = Lienzo(8, 8)
    r = [3, 2, 3][f]
    L.mapa([".v.", "vwv", ".v."] if r == 2 else ["..v..", ".vVv.", "vVwVv", ".vVv.", "..v.."],
           {'v': JUGADOR, 'V': JUGADOR_BRILLO, 'w': TINTA}, 4 - r // 2 - 1 if r == 3 else 2, 2 if r == 2 else 1)
    return L


def cuchilla_gira(f):
    """Cuchilla arrojadiza girando (12×12, 4f): aro de hielo con 4 dientes curvos + estela de giro."""
    L = Lienzo(12, 12)
    c = 6
    # estela de giro (arco tenue detrás de los dientes)
    for i in range(4):
        a0 = i * 90 + f * 22.5
        for k in range(1, 4):
            ra = math.radians(a0 - k * 12)
            L.px(int(round(c + math.cos(ra) * 4)), int(round(c + math.sin(ra) * 4)), alfa(JUGADOR, 200 - k * 50))
    t = Lienzo(12, 12)
    chakram(t, c, c, f, r=2)
    t.contorno()
    L.pegar(t)
    return L


def latigo_fx(f):
    """Barrido del látigo de datos (64×32, 5f). Origen = mano en (4, 16); restalla hacia la derecha."""
    L = Lienzo(64, 32)
    ox, oy = 4, 16
    # trayectorias: el látigo va de arriba-atrás a delante-abajo
    curvas = [
        [(ox, oy), (ox + 6, oy - 8), (ox + 14, oy - 12), (ox + 22, oy - 11)],
        [(ox, oy), (ox + 10, oy - 6), (ox + 24, oy - 8), (ox + 38, oy - 4), (ox + 46, oy - 6)],
        [(ox, oy), (ox + 14, oy - 2), (ox + 30, oy - 1), (ox + 46, oy + 1), (ox + 58, oy - 1)],
        [(ox, oy), (ox + 12, oy + 3), (ox + 26, oy + 7), (ox + 40, oy + 6), (ox + 50, oy + 11)],
        [(ox, oy), (ox + 8, oy + 6), (ox + 16, oy + 10), (ox + 22, oy + 14)],
    ]
    # estelas de los fotogramas anteriores (más tenues, tramadas)
    for k in range(max(0, f - 2), f):
        cam = []
        for i in range(len(curvas[k]) - 1):
            cam += puntos_linea(*curvas[k][i], *curvas[k][i + 1])
        for j, (x, y) in enumerate(cam):
            if (j + k) % 2 == 0:
                L.px(x, y, alfa(JUGADOR, 90 if k < f - 1 else 150))
    cam = _latigo_curva(L, curvas[f], punta=False)
    # grosor: duplicar el cable 1 px abajo con tono oscuro
    for (x, y) in cam:
        if not L.lleno(x, y + 1):
            L.px(x, y + 1, oscuro(JUGADOR, 0.35))
    x, y = cam[-1]
    if f == 2:      # restallido: chasquido verde veneno
        L.mapa(["..v...v..", "...vVv...", ".vVwwwVv.", "...vVv...", "..v...v.."],
               {'v': VENENO, 'V': claro(VENENO, 0.5), 'w': TINTA}, x - 4, y - 2)
    else:
        L.px(x, y, VENENO); L.px(x + 1, y, claro(VENENO, 0.5)); L.px(x, y - 1, VENENO)
    # bits corruptos que caen del cable
    if f >= 2:
        for j in range(0, len(cam), 9):
            xx, yy = cam[j]
            L.px(xx + 1, yy + 2 + (f - 2), alfa(VENENO, 200))
    return L


def muro_hielo(fase, f):
    """Muro de hielo 16×32. fase: 'aparecer' (3f), 'activo' (2f, brillo que recorre), 'romper' (4f)."""
    L = Lienzo(16, 32)
    base = 30
    alto = [8, 18, 28][f] if fase == 'aparecer' else 28
    top = base - alto
    m = m_poli(16, 32, [(2, base), (2, top + 6), (4, top + 2), (7, top), (9, top + 3), (11, top + 1), (13, top + 5),
                        (13, base)])
    cuerpo = Lienzo(16, 32)
    sombrear(cuerpo, m, [HIELO[0], HIELO[1], mezclar(HIELO[1], HIELO[2], 0.5), HIELO[3]], luz=1, sombra=2, fondo=1)
    # facetas internas (cristal)
    for (x0, y0, x1, y1) in ((5, top + 4, 8, base - 6), (9, top + 6, 11, base - 10), (4, base - 8, 7, base - 3)):
        for (x, y) in puntos_linea(x0, y0, x1, y1):
            if m[y, x]:
                cuerpo.px(x, y, HIELO[2])
    for (x, y) in puntos_linea(3, top + 7, 3, base - 4):
        if m[y, x]:
            cuerpo.px(x, y, JUGADOR_BRILLO)
    # runas del firewall de hielo
    for y in range(top + 8, base - 4, 6):
        cuerpo.px(8, y, TINTA if fase != 'romper' else HIELO[3]); cuerpo.px(7, y + 1, JUGADOR_BRILLO)
    if fase == 'activo':
        y = top + 4 + f * 10
        for x in range(2, 14):
            if m[min(31, y), x]:
                cuerpo.px(x, y, TINTA)
            if m[min(31, y + 1), x]:
                cuerpo.px(x, y + 1, JUGADOR_BRILLO)
    if fase == 'aparecer':
        for x in range(1, 15, 3):
            L.px(x, base + 1, JUGADOR_BRILLO)
        if f == 0:
            for x in (4, 9, 12):
                L.px(x, top - 2, HIELO[3])
    cuerpo.contorno()
    if fase == 'romper':
        if f == 0:      # grietas
            for (x0, y0, x1, y1) in ((7, top + 2, 5, top + 12), (5, top + 12, 10, top + 18), (10, top + 18, 7, base - 3),
                                     (11, top + 6, 13, top + 10)):
                for (x, y) in puntos_linea(x0, y0, x1, y1):
                    if cuerpo.lleno(x, y):
                        cuerpo.px(x, y, TINTA)
            L.pegar(cuerpo)
            return L
        # trozos que caen y se separan + onda de Lag (cristales cian en el suelo)
        n = Lienzo(16, 32)
        trozos = [(2, top, 7, top + 9), (8, top, 13, top + 11), (2, top + 10, 8, base - 9), (9, top + 12, 13, base - 6),
                  (2, base - 8, 13, base)]
        for i, (x0, y0, x1, y1) in enumerate(trozos):
            dx = (-1 if (x0 + x1) / 2 < 8 else 1) * f * (1 + i % 2)
            dy = f * f * (2 if i < 4 else 0) // 2
            if f == 3 and i < 4:
                continue
            sub = cuerpo.a[max(0, y0):y1 + 1, x0:x1 + 1]
            for yy in range(sub.shape[0]):
                for xx in range(sub.shape[1]):
                    if sub[yy, xx, 3]:
                        n.px(x0 + xx + dx, y0 + yy + dy, tuple(int(v) for v in sub[yy, xx]))
        if f == 3:     # solo queda la base desmoronada + polvo de hielo
            n = Lienzo(16, 32)
            m2 = m_poli(16, 32, [(1, base), (3, base - 3), (6, base - 4), (9, base - 2), (12, base - 4), (14, base)])
            sombrear(n, m2, HIELO, luz=1, sombra=1)
            n.contorno()
            for (x, y) in ((2, base - 8), (12, base - 10), (6, base - 12), (14, base - 6), (0, base - 3)):
                n.px(x, y, JUGADOR_BRILLO)
        else:
            for (x, y) in ((0, top + 6 + f * 3), (15, top + 9 + f * 2), (1, base - 2), (14, base - 1)):
                n.px(x, y, HIELO[3])
        L.pegar(n)
        return L
    L.pegar(cuerpo)
    return L


def grito(f):
    """Grito de guerra: ondas en forma de corchete que se expanden + destello (48×48, 5f). Centro (24,24)."""
    L = Lienzo(48, 48)
    c = 24
    for k in range(3):
        r = 4 + f * 4 + k * 6 - 6
        if r < 3 or r > 23:
            continue
        a = max(60, 255 - (f * 30 + k * 40))
        col = (TINTA if k == 0 and f < 2 else JUGADOR_BRILLO if k == 0 else JUGADOR if k == 1 else HIELO[1])
        # anillo en tramos (4 arcos) con muescas: lectura de 'sonido'
        for a0 in (12, 102, 192, 282):
            _anillo_px(L, c, c, r, r, alfa(col, a), paso=2, a0=a0, a1=a0 + 66)
            if k < 2:
                _anillo_px(L, c, c, r - 1, r - 1, alfa(oscuro(col, 0.3), a), paso=2, a0=a0 + 4, a1=a0 + 62)
        # flecos de lag (copitos) en el anillo exterior
        if k == 0 and f >= 2:
            for ang in (0, 90, 180, 270):
                ra = math.radians(ang)
                x, y = int(round(c + math.cos(ra) * r)), int(round(c + math.sin(ra) * r))
                L.mapa([".i.", "iwi", ".i."], {'i': BITS, 'w': TINTA}, x - 1, y - 1)
    if f == 0:
        L.mapa(["...w...", "..wVw..", ".wVTVw.", "wVTTTVw", ".wVTVw.", "..wVw..", "...w..."],
               {'w': JUGADOR, 'V': JUGADOR_BRILLO, 'T': TINTA}, c - 3, c - 3)
    elif f == 1:
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for k in range(2, 6):
                L.px(c + dx * k, c + dy * k, JUGADOR_BRILLO if k < 4 else JUGADOR)
    return L


def torreta(fase, f):
    """Torreta desplegable del Script-Kiddie (16×16). 'desplegar' 3f, 'activa' 2f (escanea y parpadea)."""
    L = Lienzo(16, 16)
    pie = Lienzo(16, 16)
    abre = 3 if fase == 'activa' else [0, 2, 3][f]
    # trípode
    for (dx, c) in ((-abre - 1, MET[1]), (abre + 1, MET[2])):
        for (x, y) in puntos_linea(8, 10, 8 + dx, 14):
            pie.px(x, y, c)
    pie.px(8, 14, MET[1]); pie.rect(7, 10, 9, 11, MET[2])
    pie.contorno()
    L.pegar(pie)
    if fase == 'desplegar' and f == 0:   # caja plegada
        c = Lienzo(16, 16)
        caja_sombreada(c, 4, 7, 11, 13, METAL)
        c.px(6, 9, JUGADOR); c.px(7, 9, oscuro(JUGADOR, 0.3)); c.rect(5, 11, 10, 11, METAL[1])
        c.contorno()
        L.pegar(c)
        return L
    alto = 0 if fase == 'activa' else [0, 1, 0][f]
    cab = Lienzo(16, 16)
    y0 = 4 + alto
    m = m_poli(16, 16, [(4, y0 + 1), (6, y0 - 1), (10, y0 - 1), (11, y0 + 1), (11, y0 + 5), (4, y0 + 5)])
    sombrear(cab, m, METAL, luz=1, sombra=1)
    # cañón
    if fase == 'activa' or f == 2:
        cab.rect(11, y0 + 2, 14, y0 + 3, METAL[1]); cab.rect(11, y0 + 2, 14, y0 + 2, METAL[3])
        cab.px(15, y0 + 2, JUGADOR if fase == 'activa' and f == 1 else METAL[2])
    # ojo-lente que escanea
    ex = 8 + (1 if fase == 'activa' and f == 1 else 0)
    cab.rect(6, y0 + 1, 9, y0 + 2, INTERIOR)
    cab.px(ex, y0 + 1, JUGADOR_BRILLO); cab.px(ex - 1, y0 + 1, JUGADOR); cab.px(ex, y0 + 2, oscuro(JUGADOR, 0.3))
    cab.px(5, y0 + 4, JUGADOR if (f % 2 == 0) else oscuro(JUGADOR, 0.4))
    # antena
    cab.px(6, y0 - 2, MET[2]); cab.px(6, y0 - 3, JUGADOR_BRILLO if f % 2 == 0 else JUGADOR)
    cab.contorno()
    L.pegar(cab)
    return L


def marca_ssh(f):
    """Marca de destino del ssh (16×16, 4f): esquinas que se cierran + prompt '>_' parpadeante."""
    L = Lienzo(16, 16)
    d = [7, 6, 5, 6][f]
    for (sx, sy) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        x0 = 8 + sx * d - (1 if sx > 0 else 0)
        y0 = 8 + sy * d - (1 if sy > 0 else 0)
        for k in range(3):
            L.px(x0 - sx * k, y0, JUGADOR if k else JUGADOR_BRILLO)
            L.px(x0, y0 - sy * k, JUGADOR if k else JUGADOR_BRILLO)
    L.mapa(["v..", ".v.", "v.."], {'v': JUGADOR_BRILLO}, 5, 6)
    if f % 2 == 0:
        L.rect(8, 8, 10, 8, TINTA)
    # rombo de suelo
    if f in (1, 2):
        _anillo_px(L, 7.5, 12.5, 4, 1.5, alfa(JUGADOR, 140), paso=20)
    return L


def bomba_logica(f):
    """Bomba lógica que deja el ssh (12×12, 2f): cubo de datos con llaves {} y mecha-bit que parpadea."""
    L = Lienzo(12, 12)
    c = Lienzo(12, 12)
    elipse_sombreada(c, 6, 7, 4.5, 4.5, METAL_OSC)
    k = JUGADOR_BRILLO if f == 0 else oscuro(JUGADOR, 0.2)
    c.mapa([".c..c.", "c....c", ".c..c."], {'c': k}, 3, 6)          # llaves { }
    c.px(6, 7, TINTA if f == 0 else JUGADOR)
    c.px(4, 4, METAL[3]); c.px(3, 5, METAL[2])
    c.contorno()
    L.pegar(c)
    L.px(7, 2, MET[2]); L.px(8, 1, MET[2])
    L.px(9, 0, TINTA if f == 0 else JUGADOR)
    if f == 0:
        L.px(10, 0, JUGADOR_BRILLO); L.px(9, 1, JUGADOR_BRILLO)
    return L


def senuelo(f):
    """Señuelo: copia holográfica de NULL, teñida de cian, con líneas de barrido y parpadeo (24×24, 2f)."""
    base = senuelo_base()
    t = tinte(base, JUGADOR, 0.5 if f == 0 else 0.7)
    L = Lienzo(24, 24)
    L.a[:] = t.a
    m = L.a[..., 3] > 0
    for y in range(24):
        if (y + f) % 3 == 0:
            L.a[y, :, 3][m[y]] = 110
        else:
            L.a[y, :, 3][m[y]] = 225
    borde = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
    L.a[borde] = alfa(JUGADOR_BRILLO if f == 0 else JUGADOR, 235)
    if f == 1:
        L = cortes_glitch(L, [(6, 8, 1), (15, 16, -2)])
    for x in (12, 13, 14):          # visor sólido: que se lea como NULL
        if L.lleno(x, 9):
            L.px(x, 9, TINTA if x == 14 or f == 0 else JUGADOR_BRILLO)
    # núcleo explosivo que late en el pecho
    L.px(10, 15, TINTA if f == 0 else JUGADOR_BRILLO)
    L.px(9, 15, JUGADOR_BRILLO if f == 0 else JUGADOR)
    return L


def mina_cadena(f):
    """Mina de la cadena de minas (12×12, 2f): disco bajo con 3 patas y ojo violeta-cian armado."""
    L = Lienzo(12, 12)
    c = Lienzo(12, 12)
    for (x, y) in ((1, 9), (10, 9), (6, 11)):
        c.px(x, y, MET[1])
    elipse_sombreada(c, 6, 8, 5, 3, METAL_OSC)
    elipse_sombreada(c, 6, 6.5, 3, 2.5, R(VIOLETA, 0.5, 0.4))
    c.px(6, 6, JUGADOR_BRILLO if f == 0 else JUGADOR)
    c.px(5, 6, JUGADOR if f == 0 else oscuro(JUGADOR, 0.3))
    c.contorno()
    L.pegar(c)
    if f == 0:
        L.px(6, 2, alfa(JUGADOR_BRILLO, 200)); L.px(6, 1, alfa(JUGADOR, 120))
    return L


def cadena_enlace(f):
    """Enlace eléctrico entre minas (16×8, 3f, repetible en X)."""
    L = Lienzo(16, 8)
    ys = [[3, 2, 2, 3, 4, 5, 4, 3, 3, 2, 3, 4, 4, 3, 3, 3], [3, 4, 5, 4, 3, 2, 2, 3, 4, 4, 3, 2, 3, 3, 4, 3],
          [3, 3, 2, 1, 2, 3, 4, 5, 4, 3, 2, 3, 4, 4, 3, 3]][f]
    for x in range(16):
        L.px(x, ys[x], JUGADOR_BRILLO if x % 4 else TINTA)
        L.px(x, ys[x] + 1, alfa(EPICO, 200))
    return L


def tirar_frames(fn, n, *a):
    return [fn(*a, i) if a else fn(i) for i in range(n)]


FX = [  # id, frames, fps, loop, origen, nota
    ('onda_martillo', [onda_martillo(i) for i in range(6)], 16, False, [24, 16], 'centro en el punto de impacto'),
    ('golpe_guantelete', [golpe_guantelete(i) for i in range(4)], 18, False, [8, 8], ''),
    ('golpe_guantelete_fuerte', [golpe_guantelete(i, True) for i in range(5)], 16, False, [12, 12], '4.º golpe ×2'),
    ('perdigon', [perdigon(i) for i in range(2)], 12, True, [5, 4], 'proyectil; rotar hacia la dirección'),
    ('fogonazo_escopeta', [fogonazo_escopeta(i) for i in range(3)], 18, False, [0, 8], 'en la boca del cañón'),
    ('laser_segmento', [laser_segmento(i) for i in range(3)], 14, True, [0, 4], 'repetir en X (region/tile)'),
    ('laser_segmento_max', [laser_segmento(i, 1) for i in range(3)], 18, True, [0, 4], 'rayo al máximo de daño'),
    ('laser_punta', [laser_punta(i) for i in range(3)], 14, True, [0, 4], 'final del rayo / impacto'),
    ('laser_punta_max', [laser_punta(i, 1) for i in range(3)], 18, True, [0, 4], ''),
    ('laser_origen', [laser_origen(i) for i in range(3)], 14, True, [4, 4], 'boca del emisor'),
    ('cuchilla', [cuchilla_gira(i) for i in range(4)], 16, True, [6, 6], 'proyectil que vuelve'),
    ('latigo', [latigo_fx(i) for i in range(5)], 18, False, [4, 16], 'origen = mano'),
    ('grito', [grito(i) for i in range(5)], 14, False, [24, 24], ''),
    ('marca_ssh', [marca_ssh(i) for i in range(4)], 8, True, [8, 12], 'en el cursor/destino'),
    ('bomba_logica', [bomba_logica(i) for i in range(2)], 4, True, [6, 11], 'explota con fx/explosion.png'),
    ('senuelo', [senuelo(i) for i in range(2)], 8, True, [12, 23], 'explota con fx/explosion.png'),
    ('mina_cadena', [mina_cadena(i) for i in range(2)], 4, True, [6, 10], ''),
    ('cadena_enlace', [cadena_enlace(i) for i in range(3)], 16, True, [0, 4], 'repetir/estirar entre minas'),
]
FX_MULTI = {  # id -> {anim: (frames, fps, loop)}
    'muro_hielo': {'aparecer': ([muro_hielo('aparecer', i) for i in range(3)], 14, False),
                   'activo': ([muro_hielo('activo', i) for i in range(2)], 4, True),
                   'romper': ([muro_hielo('romper', i) for i in range(4)], 14, False)},
    'torreta_desplegable': {'desplegar': ([torreta('desplegar', i) for i in range(3)], 10, False),
                            'activa': ([torreta('activa', i) for i in range(2)], 4, True)},
}
