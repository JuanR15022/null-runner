"""V2-4: arte de las clases nuevas (Daemonista y Phreaker) 100 % por código, píxel a píxel con la paleta de paleta.py.

Uso:  python tools/arte/gen_v24.py [--hojas CARPETA]
  - Escribe en assets/sprites/v24/ (tiras PNG), assets/retratos/ (null_daemonista y null_phreaker, con «habla») y
    assets/sprites/manifiesto_v24.json (mismo formato que manifiesto_expansion.json; lo lee src/arte/arte.gd).
  - --hojas: además guarda hojas de contacto ampliadas para revisión, fuera de assets.
Contenido: NULL de cada clase (reposo, correr, atacar, dash, golpe, muerte) con su arma de base y con la segunda
(null_daemonista_enjambre, null_phreaker_diapason), procesos (dron y kamikaze), balas (orden, proceso, diapasón), FX
(onda del módem, tono 2600, anillo del diapasón, explosión de proceso, marca, sierra), iconos 16/32 de armas,
habilidades y exploits exclusivos, y retratos 96×96.
No modifica los generadores base: importa sus funciones (pers_null, pers_retratos, exp_iconos) y cambia por un momento
el dibujo del brazo delantero y el color de la capa (como exp_null con sus variantes).
"""
import math
import os
import sys
from contextlib import contextmanager

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

import exp_base as EB  # noqa: E402
from exp_base import *  # noqa: E402,F401,F403
import pers_null as PN  # noqa: E402
import pers_retratos as PR  # noqa: E402
import exp_iconos as EI  # noqa: E402
from mundo_iconos import Ico, flecha  # noqa: E402

EB.DIR_EXP = os.path.join(RAIZ, 'assets', 'sprites', 'v24')
EB.MANIFIESTO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_v24.json')

MAG = ZONA[2][0]                      # magenta de la Daemonista
MAG_R = [oscuro(MAG, 0.6), oscuro(MAG, 0.3), MAG, claro(MAG, 0.5)]
AMB = ZONA[3][0]                      # ámbar del Phreaker
AMB_R = [oscuro(AMB, 0.6), oscuro(AMB, 0.3), AMB, claro(AMB, 0.5)]
CAPA_DM = [mezclar(PARED_1, EPICO, t) for t in (0.10, 0.26, 0.44, 0.64)]
CAPA_PH = [mezclar(PARED_1, AMBAR, t) for t in (0.10, 0.24, 0.40, 0.60)]
MET = PN.METAL
W = H = 24


# ================================================================ NULL de cada clase

def _cabeza(sx, sy, p):
    """Esquina de la cabeza a partir del hombro delantero (mismas cuentas que pers_null.figura)."""
    lean = sx - PN.FX - 1
    bob = sy - (PN.FY - 8)
    return PN.FX - 5 + lean, PN.FY - 17 + bob + p.get('cab', 0)


def _cuernos(L, sx, sy, p):
    hx, hy = _cabeza(sx, sy, p)
    L.px(hx + 2, hy, MAG_R[2]); L.px(hx + 1, hy - 1, MAG_R[3])
    L.px(hx + 6, hy + 1, MAG_R[2]); L.px(hx + 7, hy, MAG_R[2]); L.px(hx + 8, hy - 1, MAG_R[3])


def _antena(L, sx, sy, p):
    hx, hy = _cabeza(sx, sy, p)
    for k in range(3):
        L.px(hx + 4, hy - 1 - k, MET[2])
    L.px(hx + 4, hy - 4, AMB_R[3])
    # auricular grande con piloto ámbar
    L.mapa([".mm.", "mggm", "mgam", ".mm."], {'m': CONTORNO, 'g': GRIS[2], 'a': AMB}, hx + 2, hy + 3)


def _consola(L, x, y, modo):
    """Terminal flotante de la Daemonista (5×4) con pantalla magenta."""
    pantalla = {'normal': MAG_R[1], 'carga': MAG_R[2], 'fuego': MAG_R[3], 'apagado': oscuro(MAG, 0.7)}[modo]
    L.rect(x, y, x + 4, y + 3, MET[1])
    L.rect(x + 1, y + 1, x + 3, y + 2, pantalla)
    L.px(x + 1, y + 1, MAG_R[3] if modo != 'apagado' else pantalla)
    L.px(x + 2, y + 4, MET[2])
    if modo == 'fuego':
        for k in range(4):
            L.px(x + 5 + k, y + 1 + (k % 2), alfa(MAG_R[3], 255 - k * 50))


def _procesos_mini(L, cx, cy, fase, radio=8):
    """Dos o cuatro puntos que giran (procesos en el sprite del enjambre)."""
    for i in range(4):
        a = fase + i * math.pi * 0.5
        x, y = int(round(cx + math.cos(a) * radio)), int(round(cy + math.sin(a) * radio * 0.6))
        L.px(x, y, MAG_R[3])
        L.px(x - 1, y, MAG_R[1])


def _modem(L, x, y, modo):
    """Auricular de teléfono (acoplador acústico) del Phreaker."""
    L.mapa(["aa...aa", "abbbbba", ".b...b."], {'a': GRIS[2], 'b': GRIS[1]}, x, y)
    L.px(x + 3, y + 1, AMB if modo != 'apagado' else oscuro(AMB, 0.5))
    if modo == 'fuego':
        for k, dx in enumerate((8, 10, 12)):
            for dy in (-1, 0, 1, 2):
                if abs(dy - 0.5) <= 1.5 - k * 0.3:
                    L.px(x + dx, y + dy, alfa(AMB_R[3] if k == 0 else AMB, 255 - k * 60))


def _diapason(L, x, y, modo):
    """Diapasón: mango y dos púas de metal claro; vibra al atacar."""
    L.px(x, y + 4, MET[1]); L.px(x, y + 3, MET[2])
    for k in range(4):
        L.px(x - 1, y - k + 2, MET[3]); L.px(x + 1, y - k + 2, MET[3])
    L.px(x, y + 2, MET[2])
    if modo in ('fuego', 'carga'):
        for k in range(3):
            L.px(x - 3, y - k + 1, alfa(AMB, 200)); L.px(x + 3, y - k + 1, alfa(AMB, 200))
    if modo == 'fuego':
        L.px(x + 5, y, AMB_R[3]); L.px(x + 6, y - 1, alfa(AMB, 160))


VARIANTE = {'daemonista': 'consola', 'phreaker': 'modem'}


def _del_nueva(clase, L, brazo, sx, sy, p):
    r = PN.PIEL_GUANTE
    sw = p.get('balanceo', 0)
    arma = VARIANTE[clase]
    poses = {'atacar0': (4, 1, 'carga'), 'atacar1': (3, 1, 'fuego'), 'atacar2': (3, 2, 'normal'),
             'dash': (1, 3, 'apagado'), 'danado': (1, 3, 'apagado')}
    dx, dy, modo = poses.get(brazo, (3 + sw, 2, 'normal'))
    hx, hy = sx + dx, sy + dy
    PN._brazo(L, sx, sy, hx, hy, r, mano=arma != 'consola')
    if arma == 'consola':
        _consola(L, hx - 1, hy - 4, modo)
    elif arma == 'enjambre':
        if brazo.startswith('atacar'):
            _procesos_mini(L, PN.FX, PN.FY - 9, {'atacar0': 0.3, 'atacar1': 1.1, 'atacar2': 1.9}[brazo], 9)
        else:
            L.px(hx + 2, hy - 3, MAG_R[3]); L.px(hx + 1, hy - 3, MAG_R[1])
    elif arma == 'modem':
        _modem(L, hx - 2, hy - 2, modo)
    else:
        _diapason(L, hx + 1, hy - 4, modo)
    (_cuernos if clase == 'daemonista' else _antena)(L, sx, sy, p)


@contextmanager
def _clase(clase, arma):
    od, oc = PN.arma_delantera, PN.CAPA
    PN.arma_delantera = lambda c, L, brazo, sx, sy, p: (_del_nueva(c, L, brazo, sx, sy, p) if c in VARIANTE
                                                        else od(c, L, brazo, sx, sy, p))
    PN.CAPA = CAPA_DM if clase == 'daemonista' else CAPA_PH
    VARIANTE[clase] = arma
    try:
        yield
    finally:
        PN.arma_delantera, PN.CAPA = od, oc
        VARIANTE[clase] = 'consola' if clase == 'daemonista' else 'modem'


JUGADORES = {  # id -> (clase, arma)
    'null_daemonista': ('daemonista', 'consola'),
    'null_daemonista_enjambre': ('daemonista', 'enjambre'),
    'null_phreaker': ('phreaker', 'modem'),
    'null_phreaker_diapason': ('phreaker', 'diapason'),
}


def animaciones(vid):
    clase, arma = JUGADORES[vid]
    with _clase(clase, arma):
        return PN.animaciones(clase)


# ================================================================ procesos y balas

def proceso(f, kamikaze=False):
    """Proceso (dron) de 10×10: rombo de metal con núcleo magenta que late; el kamikaze, rojo y con estela."""
    L = Lienzo(10, 10)
    cy = 4 + (1 if f in (1, 2) else 0)
    nucleo = (PELIGRO if kamikaze else MAG)
    m = m_poli(10, 10, [(5, cy - 4), (9, cy), (5, cy + 4), (1, cy)])
    sombrear(L, m, [oscuro(GRIS[1], 0.2), GRIS[1], GRIS[2], GRIS[3]], luz=1, sombra=1)
    L.px(5, cy, claro(nucleo, 0.5) if f % 2 == 0 else nucleo)
    L.px(4, cy, nucleo); L.px(6, cy, oscuro(nucleo, 0.3))
    L.px(5, cy - 1, JUGADOR if not kamikaze else AVISO)
    if kamikaze:
        for k in range(2):
            L.px(1 - k, cy + 1 + (f + k) % 2, alfa(AVISO, 200 - k * 80))
    L.contorno()
    return L


def orden_consola(f):
    """Orden de la consola (8×8): un «>_» magenta que parpadea."""
    L = Lienzo(8, 8)
    for k in range(3):
        L.px(1 + k, 2 + k, MAG_R[3]); L.px(1 + k, 6 - k, MAG_R[3])
    L.px(4, 4, TINTA)
    if f == 0:
        L.rect(5, 6, 7, 6, MAG_R[2])
    return L


def bala_proceso(f):
    L = Lienzo(6, 6)
    L.rect(2, 2, 3, 3, MAG_R[3] if f == 0 else MAG_R[2])
    L.px(1, 2, alfa(MAG, 150)); L.px(4, 3, alfa(MAG, 150))
    return L


def diapason_bala(f):
    """Onda del diapasón (10×10): anillo ámbar que vibra."""
    L = Lienzo(10, 10)
    r = 3 + (f % 2)
    EN_anillo(L, 5, 5, r, r, AMB_R[3], paso=20)
    EN_anillo(L, 5, 5, r - 1.5, r - 1.5, alfa(AMB, 180), paso=30)
    L.px(5, 5, TINTA)
    return L


def EN_anillo(L, cx, cy, rx, ry, c, paso=12, a0=0, a1=360):
    for a in range(a0, a1, paso):
        ra = math.radians(a)
        L.px(int(round(cx + math.cos(ra) * rx)), int(round(cy + math.sin(ra) * ry)), c)


# ================================================================ FX

def onda_modem(f):
    """Cono sónico del módem (64×48, origen en (2,24)): tres arcos que avanzan (largo ≈ 58 px, arco 70°)."""
    L = Lienzo(64, 48)
    for k in range(3):
        r = 12 + f * 12 + k * 9
        if r > 60:
            continue
        col = alfa(AMB_R[3] if k == 0 else AMB, max(70, 255 - f * 40 - k * 50))
        EN_anillo(L, 2, 24, r, r, col, paso=3, a0=-35, a1=36)
    return L


def tono_2600(f):
    """Pulso del tono 2600 (64×64, centro (32,32), radio 32 px a escala 1): anillos con muescas de onda cuadrada."""
    L = Lienzo(64, 64)
    for k in range(2):
        r = 6 + f * 6 + k * 5
        if r > 31:
            continue
        col = alfa(DATOS if k == 0 else AMB, max(70, 255 - f * 35))
        for a in range(0, 360, 4):
            ra = math.radians(a)
            rr = r + (1 if (a // 20) % 2 else 0)
            L.px(int(round(32 + math.cos(ra) * rr)), int(round(32 + math.sin(ra) * rr)), col)
    if f == 0:
        L.mapa(["..w..", ".wDw.", "wDTDw", ".wDw.", "..w.."], {'w': AMB, 'D': DATOS, 'T': TINTA}, 30, 30)
    return L


def anillo_diapason(f):
    """Anillo que deja el diapasón al parar (32×32, radio 16 a escala 1)."""
    L = Lienzo(32, 32)
    r = 5 + f * 3
    EN_anillo(L, 16, 16, r, r, alfa(AMB_R[3], max(80, 255 - f * 40)), paso=6)
    EN_anillo(L, 16, 16, r - 2, r - 2, alfa(AMB, max(60, 200 - f * 40)), paso=10)
    return L


def explosion_proceso(f):
    """Explosión de un proceso (32×32, radio ≈ 15 a escala 1): destello magenta y esquirlas de píxel."""
    L = Lienzo(32, 32)
    r = 3 + f * 2.5
    m = m_elipse(32, 32, 16, 16, r, r)
    if f < 4:
        L.pintar_mascara(m, alfa(MAG_R[3] if f < 2 else MAG, 255 - f * 40))
        L.pintar_mascara(m_elipse(32, 32, 16, 16, max(1, r - 2.5), max(1, r - 2.5)), TINTA if f < 2 else MAG_R[3])
    else:
        EN_anillo(L, 16, 16, r, r, alfa(MAG, 160 - (f - 4) * 50), paso=8)
    for i in range(8):
        a = math.radians(i * 45 + f * 9)
        d = r + 2 + f
        L.px(int(16 + math.cos(a) * d), int(16 + math.sin(a) * d), alfa(JUGADOR if i % 2 else MAG_R[3], 255 - f * 35))
    return L


def marca_daemon(f):
    """Marca de la consola sobre el enemigo (16×16): retícula magenta que se cierra."""
    L = Lienzo(16, 16)
    d = 7 - f
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        x, y = 8 + sx * d, 8 + sy * d
        L.px(x, y, MAG_R[3]); L.px(x - sx, y, MAG); L.px(x, y - sy, MAG)
    L.px(8, 8, TINTA if f % 2 == 0 else MAG_R[3])
    return L


def sierra_procesos(f):
    """Sierra del enjambre (56×56, radio 26): cuatro procesos con estela girando."""
    L = Lienzo(56, 56)
    for i in range(4):
        base = i * 90 + f * 22
        for k in range(5):
            a = math.radians(base - k * 9)
            x, y = int(round(28 + math.cos(a) * 24)), int(round(28 + math.sin(a) * 24))
            c = MAG_R[3] if k == 0 else alfa(MAG, 220 - k * 45)
            L.px(x, y, c)
            if k == 0:
                L.px(x + 1, y, MAG_R[2]); L.px(x, y + 1, MAG_R[2])
    return L


FX = [  # id, frames, fps, loop, origen
    ('orden_consola', [orden_consola(i) for i in range(2)], 10, True, [4, 4]),
    ('bala_proceso', [bala_proceso(i) for i in range(2)], 12, True, [3, 3]),
    ('diapason_bala', [diapason_bala(i) for i in range(2)], 14, True, [5, 5]),
    ('onda_modem', [onda_modem(i) for i in range(4)], 24, False, [2, 24]),
    ('tono_2600', [tono_2600(i) for i in range(5)], 16, False, [32, 32]),
    ('anillo_diapason', [anillo_diapason(i) for i in range(4)], 16, False, [16, 16]),
    ('explosion_proceso', [explosion_proceso(i) for i in range(6)], 18, False, [16, 16]),
    ('marca_daemon', [marca_daemon(i) for i in range(4)], 14, False, [8, 8]),
    ('sierra_procesos', [sierra_procesos(i) for i in range(4)], 20, False, [28, 28]),
]


# ================================================================ iconos (16/32)

CI = JUGADOR
OSC = EI.OSC
G = EI.G


def w_consola(I):
    I.capa(EI.MET, lambda u: (u.rect(1, 3, 15, 12), u.rect(6, 12, 10, 14.5)), luz=TINTA)
    I.det(mezclar(FONDO, MAG, 0.25), lambda u: u.rect(2.5, 4.5, 13.5, 10.5))
    I.det(MAG, lambda u: (u.seg(4, 6, 6, 7.5, 1.1), u.seg(6, 7.5, 4, 9, 1.1), u.rect(7.5, 8.6, 11, 9.6)))


def w_enjambre(I):
    for i in range(4):
        a = math.radians(i * 90 + 20)
        cx, cy = 8 + math.cos(a) * 5, 8 + math.sin(a) * 5
        I.capa(G, lambda u, cx=cx, cy=cy: u.poli([(cx, cy - 2.4), (cx + 2.4, cy), (cx, cy + 2.4), (cx - 2.4, cy)]), sep=True)
        I.det(MAG, lambda u, cx=cx, cy=cy: u.px(cx, cy))
    I.capa(MAG, lambda u: u.anillo(8, 8, 6.2, 7.2, -30, 60), bisel=False)


def w_modem(I):
    I.capa(G, lambda u: (u.rect(1, 6, 4.5, 11), u.rect(11.5, 6, 15, 11), u.rect(2, 4, 14, 6.5)))
    I.det(AMB, lambda u: (u.rect(2, 8, 3.5, 9.5), u.rect(12.5, 8, 14, 9.5)))
    I.capa(AMB, lambda u: [u.anillo(8, 12, r, r + 1.2, 200, 340) for r in (2.5, 5)], bisel=False)


def w_diapason(I):
    I.capa(EI.MET, lambda u: (u.seg(8, 15, 8, 10, 1.8), u.seg(5.5, 10, 10.5, 10, 1.6), u.seg(5.5, 10, 5.5, 2, 1.6),
                              u.seg(10.5, 10, 10.5, 2, 1.6)), luz=TINTA)
    I.det(AMB, lambda u: (u.seg(2.5, 3, 2.5, 8, 0.9), u.seg(13.5, 3, 13.5, 8, 0.9)))


def h_cron(I):
    I.capa(MET[2], lambda u: u.anillo(8, 8, 5, 7), luz=TINTA)
    I.det(MAG, lambda u: (u.seg(8, 8, 8, 4, 1.2), u.seg(8, 8, 11, 9.5, 1.2)))
    for (x, y) in ((2, 2), (14, 3), (13, 14)):
        I.capa(PELIGRO, lambda u, x=x, y=y: u.circ(x, y, 1.6), sep=True)


def h_sudo_kill(I):
    I.capa(MAG, lambda u: u.poli([(8, 0.5), (10, 6), (15.5, 8), (10, 10), (8, 15.5), (6, 10), (0.5, 8), (6, 6)]),
           luz=claro(MAG, 0.6))
    I.capa(TINTA, lambda u: (u.seg(5.5, 5.5, 10.5, 10.5, 1.4), u.seg(10.5, 5.5, 5.5, 10.5, 1.4)), sep=True)


def h_tono_2600(I):
    I.capa(DATOS, lambda u: [u.anillo(8, 8, r, r + 1.3) for r in (2, 5, 8)], bisel=False)
    I.capa(TINTA, lambda u: u.circ(8, 8, 1.6), sep=True)


def h_ruido_blanco(I):
    I.capa(G, lambda u: u.circ(8, 8, 7), luz=TINTA)
    I.det(TINTA, lambda u: [u.px(3 + (i * 5) % 10, 3 + (i * 3) % 10) for i in range(14)])
    I.det(OSC, lambda u: [u.px(4 + (i * 7) % 9, 4 + (i * 4) % 9) for i in range(10)])


def x_proceso_hijo(I):
    I.capa(G, lambda u: u.poli([(6, 3), (10, 7), (6, 11), (2, 7)]), sep=True)
    I.capa(MAG, lambda u: u.poli([(11, 7), (14.5, 10.5), (11, 14), (7.5, 10.5)]), sep=True, luz=claro(MAG, 0.6))
    I.det(CI, lambda u: (u.rect(11.5, 2.5, 15, 3.6), u.rect(12.7, 1, 13.8, 5)))


def x_prioridad_rt(I):
    I.capa(MAG, lambda u: u.poli([(2, 13), (8, 3), (14, 13)]), luz=claro(MAG, 0.6))
    I.det(TINTA, lambda u: (u.rect(7.4, 6.5, 8.6, 10), u.rect(7.4, 11, 8.6, 12)))


def x_sigkill(I):
    I.capa(PELIGRO, lambda u: u.anillo(8, 8, 4.5, 6.5))
    I.det(PELIGRO, lambda u: (u.rect(7.4, 0.5, 8.6, 4), u.rect(7.4, 12, 8.6, 15.5), u.rect(0.5, 7.4, 4, 8.6),
                              u.rect(12, 7.4, 15.5, 8.6)))
    I.det(MAG, lambda u: u.circ(8, 8, 1.8))


def x_huerfanos(I):
    for (x, y, c) in ((4, 5, G), (12, 11, MAG)):
        I.capa(c, lambda u, x=x, y=y: u.poli([(x, y - 3), (x + 3, y), (x, y + 3), (x - 3, y)]), sep=True)
    flecha(I, 6, 7, 10.5, 10, CI, t=1.2, cab=2.4)


def x_blue_box(I):
    I.capa(RAREZA['raro'], lambda u: u.rect(2, 3, 14, 13), luz=TINTA)
    I.det(TINTA, lambda u: [u.rect(4 + (i % 3) * 3, 5 + (i // 3) * 2.6, 5.6 + (i % 3) * 3, 6.4 + (i // 3) * 2.6) for i in range(9)])


def x_retroalimentacion(I):
    I.capa(AMB, lambda u: (u.anillo(8, 8, 4, 5.6, 200, 520),), bisel=False)
    flecha(I, 12, 5, 12.5, 9, AMB, t=1.2, cab=2.6)
    I.capa(DATOS, lambda u: u.circ(8, 8, 1.8), sep=True)


def x_acople(I):
    I.capa(G, lambda u: (u.circ(4.5, 9, 3), u.circ(11.5, 9, 3)))
    I.det(AMB, lambda u: (u.circ(4.5, 9, 1.2), u.circ(11.5, 9, 1.2)))
    I.capa(DATOS, lambda u: [u.seg(3 + i * 3.4, 2, 4.6 + i * 3.4, 4.6, 0.9) for i in range(3)], bisel=False)


def x_cancelacion(I):
    I.capa(G, lambda u: u.poli([(8, 1), (14, 3.5), (13, 10), (8, 15), (3, 10), (2, 3.5)]), luz=TINTA)
    I.det(AMB, lambda u: [u.rect(4.5 + i * 2.2, 8 - (1.5 if i % 2 else 0.5), 5.5 + i * 2.2, 8 + (1.5 if i % 2 else 0.5)) for i in range(4)])
    I.det(PELIGRO, lambda u: u.seg(3.5, 12, 12.5, 4, 1.0))


ICONOS = {
    'armas': [('consola', w_consola), ('enjambre', w_enjambre), ('modem', w_modem), ('diapason', w_diapason)],
    'habilidades': [('cron', h_cron), ('sudo_kill', h_sudo_kill), ('tono_2600', h_tono_2600), ('ruido_blanco', h_ruido_blanco)],
    'exploits_clase': [('proceso_hijo', x_proceso_hijo), ('prioridad_rt', x_prioridad_rt), ('sigkill', x_sigkill),
                       ('huerfanos', x_huerfanos), ('blue_box', x_blue_box), ('retroalimentacion', x_retroalimentacion),
                       ('acople', x_acople), ('cancelacion', x_cancelacion)],
}


# ================================================================ retratos 96×96

@contextmanager
def _capa_retrato(capa):
    vieja = PR.CAPA
    PR.CAPA = capa
    try:
        yield
    finally:
        PR.CAPA = vieja


def retrato_daemonista(habla):
    with _capa_retrato(CAPA_DM):
        L = PR.null(habla)
    for (x0, y0, x1, y1) in ((27, 16, 19, 2), (64, 15, 74, 1)):       # cuernos de daemon
        for i, (x, y) in enumerate(puntos_linea(x0, y0, x1, y1)):
            for g in range(3 - i // 6):
                L.px(x + g, y, MAG_R[2] if g else MAG_R[3])
    for k in range(4):                                                 # procesos que orbitan
        a = math.radians(k * 90 + (25 if habla else 0))
        x, y = int(48 + math.cos(a) * 40), int(58 + math.sin(a) * 26)
        L.rect(x - 2, y - 2, x + 2, y + 2, GRIS[1]); L.rect(x - 1, y - 1, x + 1, y + 1, MAG)
    return L


def retrato_phreaker(habla):
    with _capa_retrato(CAPA_PH):
        L = PR.null(habla)
    L.rect(14, 38, 22, 58, GRIS[1]); L.rect(16, 42, 20, 54, GRIS[2]); L.rect(17, 46, 19, 50, AMB)   # auricular
    L.linea(18, 38, 30, 14, GRIS[2], 2); L.rect(29, 10, 32, 13, AMB_R[3])                         # antena
    for k, r in enumerate((6, 10, 14)):                                                         # ondas al hablar
        if habla or k == 0:
            for a in range(-40, 41, 8):
                ra = math.radians(a)
                L.px(int(78 + math.cos(ra) * r), int(46 + math.sin(ra) * r), AMB if k else AMB_R[3])
    return L


RETRATOS = {'null_daemonista': retrato_daemonista, 'null_phreaker': retrato_phreaker}


# ================================================================ manifiesto

def generar():
    M = Man()
    M.d['generador'] = 'tools/arte/gen_v24.py'
    M.d['notas'] = 'V2-4: Daemonista y Phreaker (sprites, armas, procesos, FX, iconos y retratos). ' + M.d['notas']
    for vid in JUGADORES:
        for nombre, frames in animaciones(vid).items():
            fps, loop = PN.INFO[nombre]
            M.anim(vid, nombre, frames, fps, loop, 'personajes/' + vid, tipo='jugador', archivo=nombre + '.png', cat='null')
        M.d['sprites'][vid]['sombra'] = 'res://assets/sprites/personajes/sombra_16.png'
        M.d['sprites'][vid]['clase'] = JUGADORES[vid][0]
    for sid, kamikaze in (('proceso', False), ('proceso_kamikaze', True)):
        M.anim(sid, 'quieto', [proceso(i, kamikaze) for i in range(4)], 8, True, 'procesos', tipo='objeto', cat='procesos')
        M.d['sprites'][sid]['sombra'] = 'res://assets/sprites/personajes/sombra_16.png'
    for fid, frames, fps, loop, origen in FX:
        M.anim(fid, 'default', frames, fps, loop, 'fx', tipo='fx', extra={'origen': origen}, cat='fx')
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
                M.hojas.setdefault('iconos_%d' % (16 * k), []).append((nombre, [a_lienzo(im)]))
            M.d['iconos'].setdefault(grupo, {})[nombre] = e
    for rid, fn in RETRATOS.items():
        rutas = {}
        for habla in (False, True):
            ruta = os.path.join(DIR_RET, rid + ('_habla' if habla else '') + '.png')
            L = fn(habla)
            guardar_png(L, ruta)
            rutas['habla' if habla else 'normal'] = res(ruta)
            M.hojas.setdefault('retratos', []).append((rid, [L]))
        M.d['retratos'][rid] = dict(rutas, ancho=96, alto=96)
    return M


def main():
    M = generar()
    M.escribir()
    if '--hojas' in sys.argv:
        M.hojas_contacto(sys.argv[sys.argv.index('--hojas') + 1])
    print('sprites: %d, retratos: %d, iconos: %d -> %s' % (len(M.d['sprites']), len(M.d['retratos']),
                                                        sum(len(g) for g in M.d['iconos'].values()), EB.MANIFIESTO))


if __name__ == '__main__':
    main()
