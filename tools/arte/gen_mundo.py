"""Genera el arte del mundo de NULL//RUNNER (parte B): tiles, puertas, objetos, FX, iconos y UI.

Uso:  python tools/arte/gen_mundo.py [--hojas DIR]
  --hojas DIR  además escribe hojas de contacto ×6 en DIR (para revisión visual).
Todo se dibuja píxel a píxel con la paleta de tools/arte/paleta.py. Escribe assets/sprites/manifiesto_mundo.json.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mundo_base import *
import mundo_tiles as MT

MAN = Manifiesto()
HOJAS = {}  # categoría -> [(nombre, PIL.Image)]


def ver(cat, nombre, im):
    HOJAS.setdefault(cat, []).append((nombre, im if not isinstance(im, L) else im.img()))


def gen_tiles():
    orden = {'mascara': 'arriba=1, derecha=2, abajo=4, izquierda=8 (bit activo = el vecino también es pared/hueco)',
             'pieza': 'pared_<mascara> y hueco_<mascara>, mascara 0..15',
             'pared': 'si no hay pared abajo, la pieza muestra tapa (6 px) + cara frontal con neón; si la hay, solo tapa'}
    for z in MT.AMBIENTES:
        A, piezas, P = MT.atlas(z)
        p = guardar(A, 'assets', 'sprites', 'tiles', 'atlas_%s.png' % z)
        MAN.d['atlas'][z] = {'ruta': rel(p), 'celda': 16, 'piezas': piezas, 'autotile': orden,
                             'peligro': ({'frames': ['peligro_%d' % i for i in range(4)], 'fps': 6, 'loop': True,
                                          'tipo': {'zona1': 'emisor_laser', 'zona2': 'baldosa_lag', 'zona3': 'zona_borrado'}[z]}
                                         if z != 'hub' else None)}
        ver('tiles', z, A)
        if z != 'hub':
            fr = [MT.peligro(P, f) for f in range(4)]
            p = guardar(tira(fr), 'assets', 'sprites', 'tiles', 'peligro_%s.png' % z)
            MAN.tira('peligro_' + z, p, fr, fps=6, loop=True)
        # puertas por ambiente
        cerr = MT.puerta(P, 0)
        p = guardar(cerr, 'assets', 'sprites', 'objetos', 'puerta_%s_cerrada.png' % z)
        MAN.tira('puerta_' + z, p, [cerr], fps=1, loop=False)
        MAN.anim('puerta_' + z, 'cerrada', p, [cerr], 1, False)
        fr = [MT.puerta(P, i) for i in range(1, 5)]
        p = guardar(tira(fr), 'assets', 'sprites', 'objetos', 'puerta_%s_abriendo.png' % z)
        MAN.anim('puerta_' + z, 'abriendo', p, fr, 12, False)
        ab = MT.puerta(P, 5)
        p = guardar(ab, 'assets', 'sprites', 'objetos', 'puerta_%s_abierta.png' % z)
        MAN.anim('puerta_' + z, 'abierta', p, [ab], 1, False)
        del MAN.d['sprites']['puerta_' + z]['animaciones']['default']
        ver('puertas', z, tira([cerr] + fr + [ab]))
    fr = [MT.portal(f) for f in range(6)]
    p = guardar(tira(fr), 'assets', 'sprites', 'objetos', 'portal_hub.png')
    MAN.tira('portal_hub', p, fr, fps=10, loop=True)
    ver('puertas', 'portal', tira(fr))


SALA = ["WWWWWWDDWWWWWW",
        "WWWWWWDDWWWWWW",
        "W............W",
        "W.s..t.......W",
        "W.......HHH..W",
        "W..p....HHH..W",
        "W..WW.....z..W",
        "W..WW........W",
        "W....c.......W",
        "WWWWWWWWWWWWWW"]


def sala_prueba(z):
    """Composición de una sala con el autotile (solo para revisión visual)."""
    A, piezas, P = MT.atlas(z)
    ai = A.img()
    H, W = len(SALA), len(SALA[0])
    im = Image.new('RGBA', (W * 16, H * 16), FONDO)
    es = lambda x, y, ch: 0 <= y < H and 0 <= x < W and (SALA[y][x] in ch)
    def pieza(n, x, y):
        r = piezas[n]
        im.alpha_composite(ai.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), (x, y))
    for y in range(H):
        for x in range(W):
            ch = SALA[y][x]
            if ch in 'WD':
                m = (es(x, y - 1, 'WD') or y == 0) * 1 + (es(x + 1, y, 'WD') or x == W - 1) * 2 + \
                    (es(x, y + 1, 'WD') or y == H - 1) * 4 + (es(x - 1, y, 'WD') or x == 0) * 8
                pieza('pared_%d' % m, x * 16, y * 16)
            elif ch == 'H':
                m = es(x, y - 1, 'H') * 1 + es(x + 1, y, 'H') * 2 + es(x, y + 1, 'H') * 4 + es(x - 1, y, 'H') * 8
                pieza('hueco_%d' % m, x * 16, y * 16)
            else:
                v = [0, 0, 1, 0, 4, 2, 0, 3, 0, 5, 1, 0][(x * 7 + y * 13) % 12]
                pieza('suelo_%d' % v, x * 16, y * 16)
    decos = [n for n in piezas if n.startswith('deco_')]
    for ch, (x, y) in (('s', (2, 3)), ('t', (5, 3)), ('c', (5, 8)), ('p', (3, 5))):
        n = decos[{'s': 0, 't': 1, 'c': 5, 'p': 7}[ch]]
        r = piezas[n]
        pieza(n, x * 16, y * 16 + 16 - r[3])
    if z != 'hub':
        pieza('peligro_2', 10 * 16, 6 * 16)
    im.alpha_composite(MT.puerta(P, 0).img(), (6 * 16, 0))
    for i in range(4):
        im.alpha_composite(MT.portal(1).img() if z == 'hub' else Image.new('RGBA', (1, 1)), (11 * 16, 2 * 16))
    return im


def main():
    hojas = None
    if '--hojas' in sys.argv:
        hojas = sys.argv[sys.argv.index('--hojas') + 1]
        os.makedirs(hojas, exist_ok=True)
    gen_tiles()
    for mod in ('mundo_objetos', 'mundo_iconos', 'mundo_ui'):
        try:
            m = __import__(mod)
        except ImportError:
            continue
        m.generar(MAN, ver)
    MAN.escribir(ruta('assets', 'sprites', 'manifiesto_mundo.json'))
    if hojas:
        hoja([(z, sala_prueba(z)) for z in MT.AMBIENTES], os.path.join(hojas, 'hoja_salas.png'), escala=3, max_ancho=1400)
        for cat, items in HOJAS.items():
            esc = 6
            if cat in ('portada', 'logo'):
                esc = 2
            hoja(items, os.path.join(hojas, 'hoja_%s.png' % cat), escala=esc)
    print('ok:', ', '.join('%s=%d' % (k, len(v)) for k, v in HOJAS.items()))


if __name__ == '__main__':
    main()
