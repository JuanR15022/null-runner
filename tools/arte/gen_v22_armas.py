"""V2.2 (pedido 8 de Juan): iconos 16/32 de las armas de botín (lanzagranadas, lanzadrones y cañón de riel), 100 % por
código con la paleta de paleta.py y el mismo dibujo por capas que exp_iconos / gen_v24 (bisel arriba-izquierda y contorno).

Uso:  python tools/arte/gen_v22_armas.py
  - Escribe assets/sprites/v22armas/iconos/{16,32}/armas/*.png y assets/sprites/manifiesto_v22armas.json (solo "iconos",
    categoría "armas"; lo lee src/arte/arte.gd por DatosArte.MANIFIESTOS).
Nada descargado; no modifica los generadores base.
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

import exp_base as EB  # noqa: E402
from exp_base import *  # noqa: E402,F401,F403
import exp_iconos as EI  # noqa: E402
from mundo_iconos import Ico  # noqa: E402

EB.DIR_EXP = os.path.join(RAIZ, 'assets', 'sprites', 'v22armas')
EB.MANIFIESTO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_v22armas.json')

NAR = AVISO                                  # naranja de explosión
VERDE = hx('7dffb0')                         # dron (el mismo tinte que el comerciante)


def w_lanzagranadas(I):
    # Tubo grueso con empuñadura y una granada saliendo por la boca.
    I.capa(EI.MET, lambda u: (u.rect(1, 6, 11, 10.5), u.rect(4, 10, 6.5, 14)), luz=TINTA)
    I.det(mezclar(FONDO, NAR, 0.3), lambda u: u.rect(2, 7, 10, 9.5))
    I.capa(NAR, lambda u: u.circ(12.6, 6.0, 2.6), sep=True)
    I.det(TINTA, lambda u: u.rect(12, 3.2, 13.2, 4.2))


def w_lanzadrones(I):
    # Mando con antena y dos drones pequeños volando.
    I.capa(EI.G, lambda u: (u.rect(2, 8, 9, 14), u.rect(5, 4, 6, 8)), luz=TINTA)
    I.det(VERDE, lambda u: (u.rect(3.5, 10, 5, 11.5), u.rect(6, 10, 7.5, 11.5)))
    for (cx, cy) in ((11.5, 4.5), (13.0, 10.0)):
        I.capa(VERDE, lambda u, cx=cx, cy=cy: u.poli([(cx, cy - 2.2), (cx + 2.2, cy), (cx, cy + 2.2), (cx - 2.2, cy)]), sep=True)
        I.det(FONDO, lambda u, cx=cx, cy=cy: u.px(cx, cy))


def w_riel(I):
    # Cañón largo de dos raíles con bobinas y la carga en la punta.
    I.capa(EI.MET, lambda u: (u.rect(1, 5, 14, 6.6), u.rect(1, 9.4, 14, 11), u.rect(2, 6.6, 5, 9.4), u.rect(3, 11, 5, 14)), luz=TINTA)
    I.det(JUGADOR, lambda u: [u.rect(6 + i * 2.4, 6.6, 7 + i * 2.4, 9.4) for i in range(3)])
    I.capa(JUGADOR, lambda u: u.circ(14.2, 8.0, 1.6), sep=True)


ICONOS = {
    'armas': [('lanzagranadas', w_lanzagranadas), ('lanzadrones', w_lanzadrones), ('riel', w_riel)],
}


def generar():
    M = Man()
    M.d['generador'] = 'tools/arte/gen_v22_armas.py'
    M.d['notas'] = 'V2.2: iconos de las armas de botín. ' + M.d['notas']
    base = os.path.join(EB.DIR_EXP, 'iconos')
    for grupo, lista in ICONOS.items():
        for nombre, fn in lista:
            e = {}
            for k in (1, 2):
                I = Ico(k)
                fn(I)
                im = I.fin()
                p = os.path.join(base, str(16 * k), grupo, nombre + '.png')
                guardar_png(im, p)
                e[str(16 * k)] = res(p)
            M.d['iconos'].setdefault(grupo, {})[nombre] = e
    return M


def main():
    M = generar()
    M.escribir()
    print('iconos: %d -> %s' % (sum(len(g) for g in M.d['iconos'].values()), EB.MANIFIESTO))


if __name__ == '__main__':
    main()
