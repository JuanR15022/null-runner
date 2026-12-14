"""Retratos de la historia v2.2, 100 % por código con la paleta de paleta.py y docs/ESTILO.md:
- gc: la presencia que recoge lo borrado. Sin rostro: un manto con capucha, el hueco negro y una sola rendija violeta;
  bandas desplazadas de glitch. Al hablar, la rendija se abre y el glitch cambia.
- TESELA: la red de arriba. Un busto hecho de teselas (mosaico de 6 px), sin cara; al hablar se encienden franjas de
  teselas (voz plural).

Uso:  python tools/arte/gen_historia.py [--hojas CARPETA]
  - Escribe los retratos en assets/retratos/ (96×96, con variante «habla») y su manifiesto en
    assets/sprites/manifiesto_historia.json (lo lee src/arte/arte.gd, DatosArte.MANIFIESTOS).
No modifica otros generadores ni manifiestos; solo importa sus utilidades (exp_base, pers_base, pers_retratos).
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from exp_base import *  # noqa: E402,F401,F403
from pers_base import cortes_glitch  # noqa: E402
from pers_retratos import montar, capa, poli, elip  # noqa: E402

MANIFIESTO_HISTORIA = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_historia.json')
S = 96
GC = hx('8a7dff')
GC_R = [oscuro(GC, 0.9), oscuro(GC, 0.8), oscuro(GC, 0.68), oscuro(GC, 0.5)]
TESELA_A = hx('2a1638')
TESELA_B = hx('731020')


class ManHistoria(Man):
    def __init__(s):
        super().__init__()
        s.d['generador'] = 'tools/arte/gen_historia.py'
        s.d['notas'] = 'Retratos de la historia v2.2 (gc y TESELA). Mismo formato que manifiesto_expansion.json.'

    def escribir(s):
        with open(MANIFIESTO_HISTORIA, 'w', encoding='utf-8') as fh:
            json.dump(s.d, fh, ensure_ascii=False, indent=1)


def _azar(i):
    """Valor estable 0..1 por índice (sin azar real: el mismo retrato cada vez)."""
    return ((i * 7919 + 13) * 2654435761 % 4294967296) / 4294967296.0


def _escaneo(L, paso=3, resta=10):
    for y in range(0, S, paso):
        for x in range(S):
            r, g, b, a = L.get(x, y)
            L.px(x, y, (max(0, r - resta), max(0, g - resta), max(0, b - resta + 2), a))


# ================================================================ gc
def r_gc(habla):
    manto = capa()
    m = poli([(48, 4), (66, 20), (76, 48), (82, 72), (92, 96), (4, 96), (14, 72), (20, 48), (30, 20)])
    sombrear_vol(manto, m, GC_R, foco=(-0.5, -0.7))
    for k in range(0, 96, 7):                       # pliegues
        manto.linea(48 + (k % 3) - 1, 60 + k // 4, 30 + k // 3, 96, GC_R[0])
    manto.contorno()
    hueco = capa()
    hueco.a[elip(48, 42, 15, 19)] = FONDO           # sin rostro: solo el vacío de la capucha
    hueco.a[elip(48, 44, 11, 14)] = hx('04040a')
    alto = 2 if habla else 1
    hueco.rect(37, 42 - alto, 59, 42 + alto - 1, claro(GC, 0.25))
    hueco.rect(42, 42 - alto, 54, 42 + alto - 1, claro(GC, 0.6))
    if habla:                                         # la rendija respira: brillo debajo
        for x in range(39, 58, 2):
            hueco.px(x, 46, GC)
    figura = capa()
    figura.pegar(manto)
    figura.pegar(hueco)
    # el glitch solo desplaza la figura (bandas cortas), no el fondo
    cortes = [(20, 22, -3), (58, 59, 4), (81, 82, -2)] if not habla else [(31, 33, 4), (41, 43, -3), (70, 72, 3)]
    figura = cortes_glitch(figura, cortes, color=oscuro(GC, 0.1))
    L = montar([figura])
    # polvo de datos que sube (lo que recoge)
    for i in range(40):
        x = int(_azar(i) * S)
        y = int(_azar(i + 99) * S)
        if L.get(x, y)[:3] == PARED_1[:3]:
            L.px(x, y, oscuro(GC, 0.35) if i % 3 else claro(GC, 0.3))
    _escaneo(L)
    return L


# ================================================================ TESELA
def r_tesela(habla):
    L = montar([])
    busto = elip(48, 40, 22, 25) | poli([(14, 96), (22, 70), (40, 62), (56, 62), (74, 70), (82, 96)])
    lado, hueco = 6, 1
    paso = lado + hueco
    origen = 3
    i = 0
    for ty in range(origen, S, paso):
        for tx in range(origen, S, paso):
            cx, cy = tx + lado // 2, ty + lado // 2
            if cx >= S or cy >= S or not busto[cy, cx]:
                continue
            i += 1
            r = _azar(i)
            color = TESELA_A if r < 0.72 else TESELA_B
            if r > 0.95:
                color = oscuro(JUGADOR, 0.45)
            fila = (ty - origen) // paso
            if habla and fila in (4, 5, 9) and r > 0.3:      # franjas que se encienden al hablar
                color = claro(TINTA, 0.0) if fila == 5 else mezclar(color, TINTA, 0.55)
            elif not habla and fila == 5 and 0.4 < r < 0.6:
                color = mezclar(color, TINTA, 0.25)
            L.rect(tx, ty, min(tx + lado - 1, S - 1), min(ty + lado - 1, S - 1), color)
            L.px(tx, ty, mezclar(color, TINTA, 0.2))           # luz arriba-izquierda de cada tesela
    _escaneo(L, paso=4, resta=6)
    return L


def generar(M):
    for nombre, funcion in (('gc', r_gc), ('tesela', r_tesela)):
        a, b = funcion(False), funcion(True)
        pa = os.path.join(DIR_RET, nombre + '.png')
        pb = os.path.join(DIR_RET, nombre + '_habla.png')
        guardar_png(a, pa)
        guardar_png(b, pb)
        M.d['retratos'][nombre] = {'normal': res(pa), 'habla': res(pb), 'ancho': S, 'alto': S}
        M.ver('retratos', nombre, [a, b])


def main():
    hojas = None
    if '--hojas' in sys.argv:
        hojas = sys.argv[sys.argv.index('--hojas') + 1]
    M = ManHistoria()
    generar(M)
    M.escribir()
    if hojas:
        M.hojas_contacto(hojas)
    print('retratos: %d -> %s' % (len(M.d['retratos']), MANIFIESTO_HISTORIA))


if __name__ == '__main__':
    main()
