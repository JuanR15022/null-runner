"""Iconos 16×16 y 32×32 de la expansión (mismo sistema que mundo_iconos: rejilla de 16 unidades, k=2 -> 32 px,
capas con bisel arriba-izquierda y contorno de 1 px). Grupos: nodos del mapa, armas, habilidades, exploits exclusivos,
contratos, reglas de desafío, comandos de terminal, eventos, logros y series de lore."""
import math

from exp_base import *  # noqa: F401,F403
import mundo_iconos as MI
from mundo_iconos import (Ico, flama, copo, bolt, gota, corazon, escudo, flecha, calavera, chip, mira, mas, chevron,
                          torreta_g, espada, TAG)

G = MI.GRIS
MET = MI.METAL
OSC = MI.OSC
HIE = TAG['HIELO']
CI = JUGADOR
LIM = RECOMPENSA
VEN = TAG['VENENO']
CONTRATO = AVISO          # contratos = dificultad voluntaria: naranja
REGLA = mezclar(AVISO, DATOS, 0.5)


def tachar(I, c=PELIGRO):
    """Señal de prohibido: aro + barra diagonal roja encima de todo."""
    I.capa(c, lambda u: (u.anillo(8, 8, 5.6, 7.6), u.seg(3.2, 3.2, 12.8, 12.8, 2.0)), sep=True)


def pantalla(I, c=CI, x0=1, y0=2, x1=15, y1=14):
    I.capa(MET, lambda u: u.rect(x0, y0, x1, y1), luz=TINTA)
    I.det(mezclar(FONDO, c, 0.18), lambda u: u.rect(x0 + 1.5, y0 + 1.5, x1 - 1.5, y1 - 1.5))


def silueta_null(I, cx, cy, c=CI, punteada=False):
    """NULL en miniatura: capucha con pico hacia atrás, visor y abrigo."""
    def f(u):
        u.circ(cx, cy - 3, 3.6)
        u.poli([(cx - 2.6, cy - 5.6), (cx - 5.6, cy - 7.4), (cx - 3.6, cy - 2.4)])
        u.poli([(cx - 3.6, cy - 0.6), (cx + 3.2, cy - 0.6), (cx + 4.4, cy + 6.5), (cx - 4.8, cy + 6.5)])
    I.capa(c, f, sep=True)
    I.det(INTERIOR_I, lambda u: u.rect(cx - 0.4, cy - 4.4, cx + 3.6, cy - 1.6))
    I.det(JUGADOR_BRILLO if c == CI else TINTA, lambda u: u.rect(cx + 0.4, cy - 3.6, cx + 3.2, cy - 2.6))
    if punteada:
        I.det(FONDO, lambda u: [u.rect(cx - 5, y, cx + 4.6, y + 0.7) for y in range(int(cy + 1), int(cy + 7), 2)])


INTERIOR_I = PARED_1


def puno(I, cx, cy, c=HIE):
    I.capa(c, lambda u: (u.rect(cx - 3, cy - 3, cx + 3.5, cy + 2.5), u.rect(cx - 4, cy - 1, cx - 2.5, cy + 2)))
    I.det(oscuro(c, 0.45), lambda u: [u.rect(cx - 1.4 + i * 1.7, cy - 3, cx - 1.0 + i * 1.7, cy - 0.5) for i in range(3)])
    I.capa(MET, lambda u: u.rect(cx - 2.6, cy + 2.5, cx + 3.2, cy + 4.6), sep=True)


def chakram_i(I, cx, cy, r, c=HIE):
    def f(u):
        u.anillo(cx, cy, r * 0.42, r * 0.78)
        for i in range(4):
            a = math.radians(i * 90 + 20)
            u.poli([(cx + math.cos(a) * r * 0.6, cy + math.sin(a) * r * 0.6),
                    (cx + math.cos(a + 0.9) * r * 1.15, cy + math.sin(a + 0.9) * r * 1.15),
                    (cx + math.cos(a + 0.7) * r * 0.62, cy + math.sin(a + 0.7) * r * 0.62)])
    I.capa(c, f, luz=claro(c, 0.6))


def emisor(I, x0, y0, largo, c=CI, alto=4):
    I.capa(MET, lambda u: (u.rect(x0, y0, x0 + largo, y0 + alto), u.rect(x0 + 1, y0 + alto, x0 + 4, y0 + alto + 3.5)),
           luz=TINTA)
    I.det(c, lambda u: [u.rect(x0 + 1 + i * 2.2, y0 + 1.4, x0 + 2.2 + i * 2.2, y0 + 2.6) for i in range(int(largo / 3.2))])
    I.det(c, lambda u: u.rect(x0 + largo - 0.8, y0 + 0.8, x0 + largo + 0.6, y0 + alto - 0.8))


def mina_i(I, cx, cy, c=EPICO):
    I.capa(G, lambda u: u.elipse(cx, cy + 0.6, 2.8, 1.6))
    I.capa(c, lambda u: u.elipse(cx, cy - 0.4, 1.8, 1.3))
    I.det(CI, lambda u: u.px(cx, cy - 0.8))


# ================================================================== NODOS DEL MAPA
def n_combate(I):
    c = TINTA
    for flip in (False, True):
        def f(u, flip=flip):
            a, b = ((2, 14), (13, 3)) if not flip else ((14, 14), (3, 3))
            u.seg(a[0], a[1], b[0], b[1], 2.0)
        I.capa(mezclar(TINTA, COMUN, 0.4), f, sep=True)
    I.capa(MET, lambda u: (u.seg(1.5, 10.5, 5.5, 14.5, 1.6), u.seg(14.5, 10.5, 10.5, 14.5, 1.6)), sep=True)
    I.det(AVISO, lambda u: (u.px(2, 14), u.px(14, 14)))


def n_elite(I):
    MI.m_elite(I)


def n_tienda(I):
    MI.m_tienda(I)


def n_jefe(I):
    MI.m_jefe(I)


def n_desafio(I):
    calavera(I, 8, 7.5, 5.8, mezclar(TINTA, AVISO, 0.35), ojos=CONTORNO)
    I.det(AVISO, lambda u: (u.circ(5.6, 7.4, 1.0), u.circ(10.4, 7.4, 1.0)))


def n_evento(I):
    c = mezclar(CI, TINTA, 0.25)
    I.capa(c, lambda u: (u.anillo(8, 5.8, 2.4, 4.8, 180, 45), u.seg(11, 8.4, 8.4, 10.4, 2.4), u.rect(7.2, 10, 9.6, 11.6),
                         u.rect(7.2, 13, 9.6, 15.4)), luz=JUGADOR_BRILLO)


def n_tesoro(I):
    I.capa(MET, lambda u: u.rect(1.5, 8, 14.5, 14.5), luz=TINTA)
    I.capa(claro(MET, 0.2), lambda u: u.poli([(1.5, 7.6), (3, 3.5), (13, 3.5), (14.5, 7.6)]), luz=TINTA)
    I.det(LIM, lambda u: u.rect(3.5, 11.5, 12.5, 12.5))
    I.capa(DATOS, lambda u: u.rect(6.6, 6.5, 9.4, 9.8), sep=True, luz=claro(DATOS, 0.6))


def n_memoria(I):
    c = MENTA
    I.capa(c, lambda u: u.poli([(8, 0.5), (13, 8), (8, 15.5), (3, 8)]), luz=claro(c, 0.6))
    I.det(claro(c, 0.55), lambda u: u.poli([(8, 0.5), (8, 8), (3, 8)]))
    I.det(oscuro(c, 0.45), lambda u: u.poli([(8, 15.5), (13, 8), (8, 8)]))
    I.det(TINTA, lambda u: (u.px(6, 6), u.rect(7.6, 9, 8.4, 9.8), u.rect(7.6, 11, 8.4, 11.8)))


def n_boveda(I):
    I.capa(MET, lambda u: u.rect(0.5, 1.5, 15.5, 15), luz=TINTA)
    d = [mezclar(PARED_2, DATOS, t) for t in (0.3,)][0]
    I.capa(d, lambda u: u.circ(8, 8.3, 5.6), sep=True, luz=claro(d, 0.5))
    I.det(claro(d, 0.6), lambda u: [u.seg(8, 8.3, 8 + math.cos(math.radians(a)) * 4, 8.3 + math.sin(math.radians(a)) * 4, 1.2)
                                    for a in (-90, 30, 150)])
    I.det(LIM, lambda u: u.rect(7.2, 2.4, 8.8, 3.4))


def n_atajo(I):
    c = DATOS
    I.capa(c, lambda u: u.poli([(1, 9), (7, 2), (7, 6), (15, 4.5), (9, 14), (9, 10)]), luz=claro(c, 0.6))
    I.det(VIOLETA, lambda u: (u.px(3, 13), u.px(13, 12), u.px(12, 1.5)))


def n_entrada(I):
    I.capa(MET, lambda u: (u.rect(2, 1, 14, 15),), luz=TINTA)
    I.det(FONDO, lambda u: u.rect(4, 3, 12, 15))
    flecha(I, 8, 14, 8, 4.5, CI, t=2.4, cab=3.6)


def n_desconocido(I):
    c = mezclar(PARED_2, COMUN, 0.55)
    I.capa(c, lambda u: (u.anillo(8, 5.8, 2.4, 4.8, 180, 45), u.seg(11, 8.4, 8.4, 10.4, 2.4), u.rect(7.2, 10, 9.6, 11.6),
                         u.rect(7.2, 13, 9.6, 15.4)), bisel=False)
    I.det(FONDO, lambda u: (u.rect(0, 6, 16, 6.7), u.rect(0, 11, 16, 11.6)))


# ================================================================== ARMAS
def w_hacha(I):
    I.capa(MI.mezclar(PARED_2, AMBAR, 0.5), lambda u: u.seg(3, 15, 11, 3, 1.8))
    I.capa(HIE, lambda u: u.poli([(9, 1), (15, 2.5), (15.5, 9), (12, 7), (10, 4)]), luz=claro(HIE, 0.6), sep=True)
    I.det(TINTA, lambda u: u.seg(11, 1.8, 15, 3, 0.8))


def w_martillo(I):
    I.capa(mezclar(PARED_2, AMBAR, 0.5), lambda u: u.seg(3.5, 15, 10, 6, 1.8))
    I.capa(HIE, lambda u: u.poli([(6, 4), (11, -0.5), (16, 4.5), (11, 9.5)]), luz=claro(HIE, 0.6), sep=True)
    I.det(MET, lambda u: u.poli([(8.2, 1.9), (9.2, 1.0), (14.2, 6), (13.2, 7)]))
    I.det(TINTA, lambda u: u.px(9, 3))


def w_guanteletes(I):
    puno(I, 6, 9.5, oscuro(HIE, 0.25))
    puno(I, 10.5, 7, HIE)
    I.det(TINTA, lambda u: u.px(8.5, 4.5))


def w_pistola(I):
    emisor(I, 1, 5, 11)
    I.det(JUGADOR_BRILLO, lambda u: (u.px(14, 6), u.px(15, 7), u.px(14, 8)))


def w_escopeta(I):
    I.capa(MET, lambda u: (u.rect(0.5, 4, 13.5, 9.5), u.rect(1, 9.5, 4.5, 13.5), u.rect(6, 9.5, 11, 11)), luz=TINTA)
    I.det(OSC, lambda u: u.rect(1.5, 6.6, 13.5, 7.2))
    I.det(CI, lambda u: (u.rect(12.6, 4.8, 14, 6.2), u.rect(12.6, 7.6, 14, 9)))
    I.det(JUGADOR_BRILLO, lambda u: (u.px(15, 3.5), u.px(15.4, 7), u.px(15, 10.5)))


def w_laser(I):
    I.capa(MET, lambda u: (u.rect(0.5, 5, 11, 9.5), u.rect(2, 9.5, 5, 13)), luz=TINTA)
    I.det(oscuro(CI, 0.25), lambda u: [u.rect(x, 4.4, x + 1, 10.1) for x in (3, 5.5, 8)])
    I.capa(JUGADOR_BRILLO, lambda u: u.poli([(11, 5), (13.5, 7.25), (11, 9.5)]), sep=True)
    I.det(TINTA, lambda u: u.rect(13, 6.8, 16, 7.8))


def w_dagas(I):
    for flip, c in ((True, oscuro(HIE, 0.2)), (False, HIE)):
        def f(u, flip=flip):
            if flip:
                u.poli([(13, 2), (14.5, 3.5), (6, 11), (5, 10)])
            else:
                u.poli([(3, 2), (1.5, 3.5), (10, 11), (11, 10)])
        I.capa(c, f, luz=claro(HIE, 0.6), sep=True)
    I.capa(MET, lambda u: (u.seg(3.5, 12.5, 6.5, 9.5, 1.6), u.seg(12.5, 12.5, 9.5, 9.5, 1.6), u.seg(2, 14, 4, 12, 2),
                           u.seg(14, 14, 12, 12, 2)), sep=True)


def w_cuchillas(I):
    chakram_i(I, 8, 8, 6.8)
    I.det(FONDO, lambda u: u.circ(8, 8, 1.4))


def w_latigo(I):
    I.capa(MET, lambda u: u.seg(1.5, 14.5, 4.5, 11, 2.2), luz=TINTA)
    pts = [(4.5, 11), (6, 6), (10, 3), (14, 4.5), (13.5, 8.5), (10.5, 9.5)]
    I.capa(CI, lambda u: [u.seg(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], 1.4) for i in range(len(pts) - 1)],
           bisel=False)
    I.capa(VEN, lambda u: u.circ(10, 9.8, 1.5), sep=True)
    I.det(JUGADOR_BRILLO, lambda u: (u.px(6, 6), u.px(10, 3), u.px(14, 5)))


# ================================================================== HABILIDADES
def h_embestida(I):
    I.capa(HIE, lambda u: u.poli([(6, 2), (12, 4), (14, 8), (12, 12), (6, 14), (8, 8)]), luz=claro(HIE, 0.6))
    for y in (4, 8, 12):
        I.capa(CI, lambda u, y=y: u.rect(0.5, y - 0.6, 5 - abs(y - 8) * 0.3, y + 0.6), bisel=False)
    I.det(TINTA, lambda u: (u.px(13, 7), u.px(12, 5)))


def h_muro_hielo(I):
    I.capa(HIE, lambda u: u.poli([(2, 15), (2, 5), (4, 2), (6.5, 4), (9, 1), (11.5, 3.5), (14, 2), (14, 15)]),
           luz=claro(HIE, 0.65))
    I.det(claro(HIE, 0.5), lambda u: (u.seg(5, 6, 6, 12, 0.9), u.seg(10, 5, 11, 10, 0.9)))
    I.det(TINTA, lambda u: (u.px(3.5, 7), u.px(8, 9)))


def h_grito(I):
    I.capa(CI, lambda u: [u.anillo(3, 8, r, r + 1.5, -50, 50) for r in (3.5, 7.5, 11.5)], bisel=False)
    I.capa(TINTA, lambda u: (u.rect(1.2, 4, 3.4, 9.6), u.rect(1.2, 11, 3.4, 13.2)), sep=True)


def h_fork_bomb(I):
    for a in (-40, -20, 0, 20, 40):
        ra = math.radians(a)
        flecha(I, 2, 8, 2 + math.cos(ra) * 13, 8 + math.sin(ra) * 13, CI, t=1.4, cab=2.6)
    I.capa(TINTA, lambda u: u.circ(2.4, 8, 2.2), sep=True)


def h_torreta(I):
    torreta_g(I, 7, 7.5, CI)


def h_ssh(I):
    pantalla(I)
    I.det(CI, lambda u: (u.seg(3.5, 5, 6, 7.5, 1.3), u.seg(6, 7.5, 3.5, 10, 1.3), u.rect(7.5, 9.6, 11.5, 10.8)))
    flecha(I, 9, 4, 15.5, 1, JUGADOR_BRILLO, t=1.6, cab=2.8, sep=True)


def h_camuflaje(I):
    silueta_null(I, 7, 8, CI, punteada=True)
    I.capa(TINTA, lambda u: (u.elipse(12.5, 4, 3.2, 2), ), sep=True)
    I.det(FONDO, lambda u: (u.circ(12.5, 4, 1), u.seg(9.5, 6.5, 15.5, 1.5, 0.9)))


def h_senuelo(I):
    silueta_null(I, 6, 8, oscuro(CI, 0.25), punteada=True)
    I.capa(METAL[1] if False else G, lambda u: u.circ(12, 11.5, 3.2))
    I.det(CI, lambda u: (u.rect(11, 10.6, 13, 12.4),))
    I.det(TINTA, lambda u: (u.seg(13.5, 8.5, 15, 6.5, 0.9), u.px(15.2, 6)))


def h_cadena_minas(I):
    I.capa(JUGADOR_BRILLO, lambda u: (u.seg(3, 12, 8, 7.5, 0.9), u.seg(8, 7.5, 13, 3.5, 0.9)), bisel=False)
    for (x, y) in ((3, 12.5), (8, 8), (13, 4)):
        mina_i(I, x, y)


def h_camuflaje_alias(I):
    h_camuflaje(I)


# ================================================================== EXPLOITS EXCLUSIVOS
def x_permafrost(I):
    copo(I, 7, 9, 6.2, HIE)
    I.capa(TINTA, lambda u: (u.seg(10.5, 0.5, 15, 5, 1.4), u.seg(15, 0.5, 10.5, 5, 1.4)), sep=True)


def x_rompeguardias(I):
    I.capa(G, lambda u: u.poli([(2, 2), (7, 2), (6, 7), (8, 9), (6, 15), (2, 9)]))
    I.capa(G, lambda u: u.poli([(9, 2), (14, 2), (14, 9), (9, 15), (10.5, 9), (8.5, 7)]))
    I.capa(HIE, lambda u: u.poli([(7.5, 0), (9.5, 0), (9, 8), (8, 16), (7, 8)]), sep=True, luz=claro(HIE, 0.6))


def x_avalancha(I):
    c = claro(HIE, 0.15)
    I.capa(c, lambda u: u.poli([(0.5, 15), (2, 9), (5, 4.5), (9.5, 2), (14, 3), (15.5, 6), (12, 5.5), (10, 7.5), (11.5, 9.5),
                                (9, 10.5), (8, 15)]), luz=claro(HIE, 0.65))
    I.det(TINTA, lambda u: (u.seg(5, 4.5, 9.5, 2, 1.0), u.seg(9.5, 2, 14, 3, 1.0), u.px(14.6, 5)))
    for (x, y, r) in ((11, 13, 1.8), (14, 11, 1.2), (13.5, 15, 1.0)):
        I.capa(HIE, lambda u, x=x, y=y, r=r: u.circ(x, y, r), sep=True)


def x_corazon_frio(I):
    corazon(I, 8, 9, 6.2, claro(HIE, 0.25))
    copo(I, 8, 8.4, 3.2, TINTA)


def x_copiar_pegar(I):
    for dx, c in ((0, oscuro(CI, 0.3)), (4, CI)):
        I.capa(c, lambda u, dx=dx: u.poli([(1 + dx, 3 + dx), (7 + dx, 3 + dx), (9 + dx, 5 + dx), (9 + dx, 11 + dx),
                                            (1 + dx, 11 + dx)]), sep=True)
    I.det(TINTA, lambda u: (u.rect(6.5, 9.5, 11, 10.3), u.rect(6.5, 11.5, 10, 12.3)))


def x_macro(I):
    I.capa(CI, lambda u: (u.poli([(1, 5), (10, 5), (15, 8), (10, 11), (1, 11)]),), luz=JUGADOR_BRILLO)
    I.det(TINTA, lambda u: u.rect(3, 6.6, 9, 7.6))
    I.capa(G, lambda u: [u.rect(x, 13, x + 1.6, 14.6) for x in (1, 4, 7, 10, 13)], bisel=False)
    I.capa(G, lambda u: [u.rect(x, 1.4, x + 1.6, 3) for x in (1, 4, 7, 10, 13)], bisel=False)


def x_latencia_cero(I):
    I.capa(CI, lambda u: u.poli([(5, 6), (12, 6), (15.5, 8), (12, 10), (5, 10)]), luz=JUGADOR_BRILLO)
    I.capa(JUGADOR_BRILLO, lambda u: [u.rect(0.5, y, 4, y + 0.9) for y in (5.5, 8, 10.5)], bisel=False)
    I.capa(TINTA, lambda u: u.anillo(8, 3, 1.4, 2.6), sep=True)


def x_ddos(I):
    I.capa(PELIGRO, lambda u: (u.anillo(11.5, 8, 2, 4), ))
    for y in (2.5, 6, 10, 13.5):
        flecha(I, 0.5, y, 7.5, 8 + (y - 8) * 0.4, CI, t=1.2, cab=2.2)


def x_puerta_trasera(I):
    I.capa(MET, lambda u: u.rect(4, 1, 14, 15), luz=TINTA)
    I.det(FONDO, lambda u: u.rect(6, 3, 12, 15))
    I.capa(HIE, lambda u: u.poli([(1, 13), (2.5, 14.5), (10, 7), (9, 6)]), sep=True, luz=claro(HIE, 0.6))
    I.det(TINTA, lambda u: u.px(9.5, 6.5))


def x_inyeccion_letal(I):
    I.capa(G, lambda u: (u.poli([(5, 9), (10, 4), (12, 6), (7, 11)]), u.seg(11, 5, 14, 2, 1.6), u.seg(13, 0.8, 15.2, 3, 1.4)),
           luz=TINTA)
    I.det(VEN, lambda u: u.poli([(5.8, 9), (9, 5.8), (10.6, 7.4), (7.4, 10.6)]))
    I.capa(TINTA, lambda u: u.seg(1, 15, 5.5, 10.5, 1.0), bisel=False)
    gota(I, 3, 13, 1.3, VEN)


def x_persistencia(I):
    I.capa(TINTA, lambda u: u.elipse(7, 8, 6.2, 3.6))
    I.det(FONDO, lambda u: u.rect(1, 8, 13, 12.5))
    I.det(VIOLETA, lambda u: u.rect(1.5, 7.4, 12.5, 8.4))
    I.capa(CI, lambda u: (u.anillo(12, 11.5, 2.2, 3.8), u.rect(11.4, 9.2, 12.4, 11.8), u.rect(11.4, 11, 13.6, 11.9)), sep=True)


def x_trampa_osos(I):
    c = G
    I.capa(c, lambda u: (u.anillo(8, 10, 4, 6.2, 180, 360), u.rect(1, 10, 15, 12)), luz=TINTA)
    I.capa(TINTA, lambda u: [u.poli([(x - 1, 10), (x + 1, 10), (x, 7.6)]) for x in (4, 6.6, 9.4, 12)], bisel=False)
    mina_i(I, 8, 13.6)


# ================================================================== CONTRATOS
def c_veloces(I):
    for i, y in enumerate((4, 9, 14)):
        chevron(I, 2 + i * 0.8, y - 1, 2.6, CONTRATO, 1.8)
        chevron(I, 7 + i * 0.8, y - 1, 2.6, CONTRATO, 1.8)
    I.det(TINTA, lambda u: u.px(14, 2))


def c_sin_tiendas(I):
    MI.m_tienda(I)
    tachar(I)


def c_elites_dobles(I):
    for dx, c in ((-2.5, oscuro(ELITE, 0.3)), (2.5, ELITE)):
        I.capa(c, lambda u, dx=dx: u.poli([(2 + dx, 13), (2 + dx, 5), (4.8 + dx, 8), (8 + dx, 3), (11.2 + dx, 8),
                                            (14 + dx, 5), (14 + dx, 13)]), sep=True, luz=claro(c, 0.6))


def c_una_vida(I):
    corazon(I, 8, 9, 6.6, PELIGRO)
    I.det(TINTA, lambda u: (u.rect(7.2, 5, 9, 11), u.rect(6, 5.4, 7.2, 6.6), u.rect(6, 10.6, 10.2, 11.6)))


def c_furia(I):
    flama(I, 3.5, 15, 10, 3, PELIGRO, core=False)
    flama(I, 12.5, 15, 10, 3, PELIGRO, core=False)
    MI.calavera(I, 8, 8.5, 5, mezclar(TINTA, PELIGRO, 0.25), ojos=PELIGRO)
    I.det(CONTORNO, lambda u: (u.seg(4.6, 5, 7, 6.6, 1.0), u.seg(11.4, 5, 9, 6.6, 1.0)))


def c_a_ciegas(I):
    I.capa(TINTA, lambda u: u.elipse(8, 8, 7, 4.6))
    I.det(FONDO, lambda u: u.circ(8, 8, 2.2))
    I.capa(CONTRATO, lambda u: (u.rect(0, 6, 16, 10), u.poli([(1, 8), (0, 13), (3, 10)])), sep=True)


def c_niebla(I):
    for i, (y, x0, x1) in enumerate(((3.5, 2, 14), (8, 0.5, 12.5), (12.5, 3.5, 15.5))):
        def f(u, y=y, x0=x0, x1=x1):
            pts = [(x, y + math.sin(x * 0.9 + y) * 1.0) for x in [x0 + k * (x1 - x0) / 6 for k in range(7)]]
            for j in range(len(pts) - 1):
                u.seg(pts[j][0], pts[j][1], pts[j + 1][0], pts[j + 1][1], 2.2)
        I.capa(mezclar(COMUN, TINTA, 0.35 if i % 2 else 0.1), f, sep=True)


def c_reloj(I):
    I.capa(CONTRATO, lambda u: (u.rect(3, 0.5, 13, 2.5), u.rect(3, 13.5, 13, 15.5)))
    I.capa(claro(CONTRATO, 0.5), lambda u: u.poli([(4, 2.5), (12, 2.5), (8.8, 8), (12, 13.5), (4, 13.5), (7.2, 8)]))
    I.det(DATOS, lambda u: (u.poli([(5.5, 3.6), (10.5, 3.6), (8, 6.5)]), u.poli([(8, 10), (11, 13.4), (5, 13.4)])))


def c_inflacion(I):
    w = 5
    I.capa(DATOS, lambda u: u.poli([(7 - w, 6), (7, 3), (7 + w, 6), (7 + w, 12), (7, 15), (7 - w, 12)]), luz=claro(DATOS, 0.6))
    I.det(oscuro(DATOS, 0.4), lambda u: u.poli([(7, 9), (7 + w, 6), (7 + w, 12), (7, 15)]))
    flecha(I, 13, 15, 13, 1, PELIGRO, t=2.2, cab=3.4, sep=True)


def c_fragil(I):
    corazon(I, 8, 9, 6.6, mezclar(PELIGRO, TINTA, 0.25))
    I.det(CONTORNO, lambda u: (u.seg(8, 4.5, 6, 8, 1.1), u.seg(6, 8, 9.5, 10.5, 1.1), u.seg(9.5, 10.5, 7.5, 15, 1.1)))


# ================================================================== REGLAS DE DESAFÍO
def d_sin_dano(I):
    escudo(I, 2.5, 1.5, 13.5, 15, REGLA)
    I.det(TINTA, lambda u: (u.seg(4.5, 8.5, 7, 11, 1.6), u.seg(7, 11, 11.5, 5, 1.6)))


def d_contrarreloj(I):
    I.capa(REGLA, lambda u: (u.circ(8, 9.2, 6.4), u.rect(6.5, 0.5, 9.5, 2.5), u.seg(12.5, 3, 14, 1.5, 1.4)))
    I.det(oscuro(REGLA, 0.8), lambda u: u.circ(8, 9.2, 4.6))
    I.det(TINTA, lambda u: u.anillo(8, 9.2, 0, 4.6, 270, 360))


def d_horda(I):
    for (x, y, r) in ((4, 5, 2.6), (12, 5, 2.6), (8, 7, 3.2), (3.5, 12, 2.6), (12.5, 12, 2.6), (8, 12.5, 2.8)):
        I.capa(G, lambda u, x=x, y=y, r=r: u.circ(x, y, r), sep=True)
        I.det(PELIGRO, lambda u, x=x, y=y: u.rect(x, y - 0.5, x + 1.2, y + 0.6))


def d_sin_dash(I):
    chevron(I, 1.5, 8, 5, CI, 2.4)
    chevron(I, 6.5, 8, 5, CI, 2.4)
    tachar(I)


def d_oscuras(I):
    I.capa(REGLA, lambda u: u.circ(8, 8, 6.6), luz=claro(REGLA, 0.5))
    I.det(FONDO, lambda u: u.circ(10.6, 6, 5.6))
    I.det(TINTA, lambda u: (u.px(12, 12), u.px(14, 3)))


def d_suelo_borrado(I):
    for (x, y) in ((1, 1), (6, 1), (11, 1), (1, 6), (11, 6), (6, 11), (11, 11)):
        I.capa(mezclar(PARED_2, COMUN, 0.5), lambda u, x=x, y=y: u.rect(x, y, x + 4.2, y + 4.2), sep=True)
    I.capa(ZONA[3][0], lambda u: (u.rect(6, 6, 10.2, 10.2), u.rect(1, 11, 5.2, 15.2)), bisel=False)
    I.det(FONDO, lambda u: (u.rect(6.8, 6.8, 9.4, 9.4), u.rect(1.8, 11.8, 4.4, 14.4)))


def d_solo_habilidad(I):
    I.capa(CI, lambda u: u.poli([(8 + math.cos(math.radians(i * 36 - 90)) * (7 if i % 2 == 0 else 3),
                                  8 + math.sin(math.radians(i * 36 - 90)) * (7 if i % 2 == 0 else 3)) for i in range(10)]),
           luz=JUGADOR_BRILLO)
    I.det(TINTA, lambda u: u.circ(8, 8, 1.4))


def d_proteger(I):
    c = CI
    I.capa(c, lambda u: u.poli([(8, 3), (12, 8), (8, 13), (4, 8)]), luz=JUGADOR_BRILLO)
    I.capa(REGLA, lambda u: (u.anillo(8, 8, 6.4, 7.8, 200, 340), u.anillo(8, 8, 6.4, 7.8, 20, 160)), bisel=False)


# ================================================================== COMANDOS DE TERMINAL
def _cmd(I, txt, simbolo):
    pantalla(I, CI)
    if I.k == 2:
        I.det(CI, lambda u: (u.seg(3, 4, 4.5, 5, 0.6), u.seg(4.5, 5, 3, 6, 0.6)))
        texto35(_Adaptador(I.out), 11, 7, txt.upper(), JUGADOR_BRILLO)
    simbolo(I)


class _Adaptador:
    """Permite usar texto35 (pensado para Lienzo) sobre el lienzo L de mundo_base."""

    def __init__(s, l):
        s.l = l

    def px(s, x, y, c):
        s.l.set(x, y, c)


def k_ls(I):
    _cmd(I, 'ls', lambda I: I.det(TINTA, lambda u: [u.rect(3.5, y, 3.5 + w, y + 0.9) for y, w in ((9, 8), (11, 5), (6.5 if I.k == 1 else 13.5, 7 if I.k == 1 else 3))]))


def k_sudo(I):
    _cmd(I, 'sudo', lambda I: I.det(DATOS, lambda u: (u.anillo(5.5, 10, 0.8, 2.2), u.rect(7, 9.4, 12, 10.6), u.rect(10, 10.6, 11, 12),
                                                     u.rect(11.6, 10.6, 12.6, 11.6))))


def k_rm(I):
    _cmd(I, 'rm', lambda I: (I.det(PELIGRO, lambda u: (u.rect(5, 8, 11, 12.2), u.rect(4, 7, 12, 7.8), u.rect(7, 6, 9, 7))),
                             I.det(oscuro(PELIGRO, 0.5), lambda u: (u.rect(6.5, 8.6, 7.1, 11.6), u.rect(8.9, 8.6, 9.5, 11.6)))))


def k_cat(I):
    _cmd(I, 'cat', lambda I: (I.det(MAGENTA, lambda u: u.rect(5, 6.5 if I.k == 1 else 8, 11, 12.4)),
                              I.det(TINTA, lambda u: [u.rect(6, y, 10, y + 0.6) for y in ((7.6, 9.2, 10.8) if I.k == 1 else (9.2, 10.8))])))


def k_make(I):
    def s(I):
        def g(u):
            u.anillo(8, 10, 1.1, 2.6)
            for a in range(0, 360, 60):
                ra = math.radians(a)
                u.circ(8 + math.cos(ra) * 2.9, 10 + math.sin(ra) * 2.9, 0.9)
        I.det(LIM, g)
    _cmd(I, 'make', s)


# ================================================================== EVENTOS
def e_mercado_negro(I):
    I.capa(mezclar(PARED_2, FONDO, 0.1), lambda u: (u.elipse(8, 6.5, 7.5, 1.8), u.rect(4, 1.5, 12, 6.5)), luz=G)
    I.det(VIOLETA, lambda u: u.rect(4, 4.6, 12, 5.6))
    I.capa(mezclar(PARED_2, AMBAR, 0.45), lambda u: (u.circ(8, 12, 3.8), u.rect(6.5, 7.6, 9.5, 9)))
    I.det(DATOS, lambda u: (u.rect(7.4, 10, 8.6, 14), u.rect(6.4, 10.6, 9.4, 11.4)))


def e_proceso_huerfano(I):
    I.capa(LIM, lambda u: u.rect(4, 6, 12, 14), luz=claro(LIM, 0.5))
    I.det(CONTORNO, lambda u: (u.rect(6, 8.5, 7, 10), u.rect(9.5, 8.5, 10.5, 10), u.seg(6.5, 12.6, 9.6, 12, 0.8)))
    I.det(BITS, lambda u: u.rect(6, 10.2, 6.8, 11.4))
    I.capa(LIM, lambda u: (u.rect(7.5, 3, 8.5, 6), ), bisel=False)
    I.det(TINTA, lambda u: u.px(8.5, 2))


def e_fuente_entropia(I):
    I.capa(MET, lambda u: (u.poli([(1, 11), (15, 11), (13, 15), (3, 15)]), u.rect(6.5, 7, 9.5, 11)), luz=TINTA)
    I.capa(BITS, lambda u: (u.anillo(4.5, 8, 2.2, 3.4, 180, 300), u.anillo(11.5, 8, 2.2, 3.4, 240, 360)), bisel=False)
    I.capa(TINTA, lambda u: u.rect(5.4, 0.8, 10.6, 6), sep=True)
    I.det(CONTORNO, lambda u: (u.px(6.6, 2), u.px(8, 3.4), u.px(9.4, 4.8)))


def e_actualizacion_forzosa(I):
    I.capa(CI, lambda u: (u.anillo(8, 8, 4.6, 6.8, 20, 160), u.poli([(15.5, 6), (11, 6), (13.4, 10)]),
                          u.anillo(8, 8, 4.6, 6.8, 200, 340), u.poli([(0.5, 10), (5, 10), (2.6, 6)])), luz=JUGADOR_BRILLO)
    flecha(I, 8, 3, 8, 12, AVISO, t=2.0, cab=3.2, sep=True)


def e_copia_pirata(I):
    I.capa(mezclar(PARED_2, AZUL, 0.6), lambda u: u.rect(1.5, 1.5, 14.5, 14.5), luz=claro(AZUL, 0.4))
    I.det(TINTA, lambda u: u.rect(4, 1.5, 12, 6))
    calavera(I, 8, 10.5, 3.2, TINTA)
    I.det(FONDO, lambda u: u.rect(9.5, 2.2, 11, 5.2))


def e_auditor(I):
    I.capa(TINTA, lambda u: u.rect(2, 2, 11, 15), luz=TINTA, sombra=G)
    I.det(G, lambda u: [u.rect(3.5, y, 9.5, y + 0.8) for y in (5, 7.5, 10)])
    I.capa(MET, lambda u: u.rect(4.5, 0.8, 8.5, 3), luz=TINTA)
    I.capa(DATOS, lambda u: (u.anillo(11.5, 10, 1.8, 3.4), u.seg(13.8, 12.4, 15.5, 15, 1.8)), sep=True, luz=claro(DATOS, 0.6))


def e_espejo_roto(I):
    I.capa(MET, lambda u: u.elipse(8, 8, 6.4, 7.6), luz=TINTA)
    I.det(mezclar(PARED_2, CI, 0.45), lambda u: u.elipse(8, 8, 4.8, 6))
    I.det(TINTA, lambda u: (u.seg(9, 2.4, 7, 7, 0.8), u.seg(7, 7, 10, 9, 0.8), u.seg(10, 9, 8, 13.6, 0.8), u.seg(7, 7, 4, 8.6, 0.8)))
    I.det(oscuro(CI, 0.5), lambda u: u.rect(4.6, 4, 6, 6))


def e_cuello_de_botella(I):
    I.capa(mezclar(MENTA, PARED_2, 0.45), lambda u: (u.rect(3.5, 8, 12.5, 15), u.poli([(3.5, 8), (12.5, 8), (9.5, 5), (6.5, 5)]),
                                                     u.rect(6.5, 1.5, 9.5, 5)), luz=claro(MENTA, 0.4))
    I.capa(MADERA[2], lambda u: u.rect(6.2, 0.5, 9.8, 2.2))
    I.det(BITS, lambda u: [u.rect(x, y, x + 1, y + 1) for x, y in ((5, 12), (8, 13), (10.5, 11), (6.6, 10))])


def e_huevo_de_pascua(I):
    I.capa(TINTA, lambda u: (u.elipse(8, 9.4, 5.4, 6.2), u.circ(8, 5.5, 3.8)), luz=TINTA, sombra=G)
    I.det(MAGENTA, lambda u: u.rect(2.6, 8, 13.4, 9.4))
    I.det(CI, lambda u: [u.rect(x, 11, x + 1.4, 12.4) for x in (4.5, 7.4, 10.3)])
    I.det(LIM, lambda u: (u.px(6, 5), u.px(10, 4)))


def e_banco_de_datos(I):
    I.capa(MET, lambda u: (u.poli([(1, 6), (8, 1.5), (15, 6)]), u.rect(1.5, 13, 14.5, 15)), luz=TINTA)
    I.capa(G, lambda u: [u.rect(x, 6.5, x + 2, 12.5) for x in (2.5, 7, 11.5)], luz=TINTA)
    I.det(DATOS, lambda u: u.poli([(6.6, 4.6), (8, 3.2), (9.4, 4.6), (8, 5.4)]))


def e_radio_pirata(I):
    I.capa(mezclar(PARED_2, ROSA, 0.4), lambda u: u.rect(1, 6, 15, 15), luz=claro(ROSA, 0.4))
    I.det(OSC, lambda u: u.circ(5, 10.5, 2.8))
    I.det(TINTA, lambda u: (u.rect(9, 8, 13.5, 9.2), u.rect(9, 11, 13.5, 12)))
    I.capa(G, lambda u: u.seg(11, 6, 14.5, 0.8, 1.0), bisel=False)
    I.capa(ROSA, lambda u: u.anillo(5, 10.5, 0.1, 1.2))


def e_cementerio_de_versiones(I):
    I.capa(G, lambda u: (u.circ(8, 6, 5), u.rect(3, 6, 13, 14)), luz=TINTA)
    I.capa(mezclar(PARED_2, LIM, 0.3), lambda u: u.rect(0.5, 14, 15.5, 15.5), bisel=False)
    I.det(OSC, lambda u: (u.seg(5, 6, 6.5, 10, 1.0), u.seg(6.5, 10, 8, 6, 1.0), u.rect(9.5, 6, 10.6, 10.4)))


def e_cron_job(I):
    I.capa(CI, lambda u: u.circ(8, 8, 6.8), luz=JUGADOR_BRILLO)
    I.det(oscuro(CI, 0.8), lambda u: u.circ(8, 8, 5))
    I.det(TINTA, lambda u: (u.rect(7.5, 4, 8.6, 8.6), u.rect(7.5, 7.6, 11, 8.6)))
    I.capa(DATOS, lambda u: (u.anillo(13, 13, 1, 2.4), ), sep=True)


def e_fork(I):
    I.capa(CI, lambda u: (u.seg(8, 15, 8, 8, 2.0), u.seg(8, 8.6, 3, 3, 2.0), u.seg(8, 8.6, 13, 3, 2.0)), luz=JUGADOR_BRILLO)
    for x in (3, 13):
        I.capa(CI, lambda u, x=x: u.circ(x, 2.6, 2.2), sep=True)
    I.det(TINTA, lambda u: (u.px(2.4, 2), u.px(12.4, 2)))


def e_el_cartero(I):
    I.capa(CARTON[2], lambda u: u.rect(1.5, 5, 14.5, 15), luz=CARTON[3], sombra=CARTON[0])
    I.det(mezclar(CARTON[3], TINTA, 0.35), lambda u: u.rect(7, 5, 9, 15))
    I.capa(BITS, lambda u: (u.elipse(8, 4, 5.4, 2.6), u.rect(8, 3.6, 15, 5)), sep=True)
    I.det(TINTA, lambda u: u.rect(2.6, 10.5, 6, 13.6))


def e_abuela_cobol(I):
    I.capa(mezclar(PARED_2, CREMA, 0.6), lambda u: u.rect(1, 2, 15, 15), luz=CREMA)
    for x in (5, 11):
        I.capa(G, lambda u, x=x: u.circ(x, 7, 3.2), sep=True)
        I.det(mezclar(PARED_2, AMBAR, 0.35), lambda u, x=x: u.anillo(x, 7, 1.0, 2.4))
    I.det(EPICO, lambda u: u.rect(1, 12, 15, 13))


def e_cuatro_cero_cuatro(I):
    I.capa(COMUN, lambda u: [u.rect(x, 1, x + 1.2, 2.2) for x in range(1, 15, 3)] + [u.rect(x, 13.8, x + 1.2, 15) for x in range(2, 15, 3)] +
           [u.rect(1, y, 2.2, y + 1.2) for y in range(4, 13, 3)] + [u.rect(13.8, y, 15, y + 1.2) for y in range(3, 13, 3)], bisel=False)
    I.capa(TINTA, lambda u: (u.anillo(8, 5.8, 1.8, 3.8, 180, 45), u.seg(10.4, 7.6, 8.2, 9.4, 2.0), u.rect(7.2, 11.4, 9.2, 13)),
           bisel=False)


def e_kernel_panic(I):
    I.capa(AZUL, lambda u: (u.poli([(0.5, 10), (4, 5), (8, 3), (12, 5), (15.5, 10), (8, 9)]),), luz=claro(AZUL, 0.5))
    I.capa(G, lambda u: u.rect(4.5, 9.5, 11.5, 15.5), luz=TINTA)
    I.det(OSC, lambda u: u.rect(5.5, 10.5, 10.5, 14.5))
    I.det(TINTA, lambda u: (u.px(6.6, 11.6), u.px(9, 11.6), u.seg(6, 13.6, 10, 13.6, 0.8), u.px(6.6, 5.6), u.px(6.6, 7)))
    I.det(DATOS, lambda u: u.circ(11.5, 6.4, 1.1))


# ================================================================== LOGROS
def g_combate(I):
    espada(I, TINTA, 8)


def g_exploracion(I):
    I.capa(DATOS, lambda u: u.circ(8, 8, 7), luz=claro(DATOS, 0.6))
    I.det(oscuro(DATOS, 0.75), lambda u: u.circ(8, 8, 5.4))
    I.det(PELIGRO, lambda u: u.poli([(8, 2.6), (9.6, 8), (6.4, 8)]))
    I.det(TINTA, lambda u: u.poli([(8, 13.4), (9.6, 8), (6.4, 8)]))


def g_clases(I):
    silueta_null(I, 8, 8.5, CI)


def g_lore(I):
    I.capa(MAGENTA, lambda u: (u.poli([(1, 3), (7.6, 4), (7.6, 15), (1, 14)]), u.poli([(15, 3), (8.4, 4), (8.4, 15), (15, 14)])),
           luz=claro(MAGENTA, 0.5))
    I.det(TINTA, lambda u: [u.rect(2.6, y, 6.4, y + 0.7) for y in (6, 8.5, 11)] + [u.rect(9.6, y, 13.4, y + 0.7) for y in (6, 8.5)])


def g_desafio(I):
    n_desafio(I)


def g_secreto(I):
    I.capa(G, lambda u: (u.circ(8, 10.5, 3.6), u.circ(3.6, 6.4, 1.8), u.circ(6.6, 3.4, 1.8), u.circ(10, 3.4, 1.8),
                         u.circ(12.8, 6.4, 1.8)), sep=True, luz=TINTA)
    I.det(ROSA, lambda u: (u.circ(8, 11, 1.6),))


# ================================================================== SERIES DE LORE
def l_diario(I):
    I.capa(MENTA, lambda u: u.rect(3, 1, 14, 15), luz=claro(MENTA, 0.5))
    I.det(oscuro(MENTA, 0.5), lambda u: u.rect(3, 1, 5, 15))
    I.det(TINTA, lambda u: [u.rect(6.5, y, 12.5, y + 0.7) for y in (4, 6.5, 9)])
    I.capa(G, lambda u: [u.rect(1.6, y, 4, y + 1) for y in (3, 7, 11)], bisel=False)


def l_actas(I):
    I.capa(TINTA, lambda u: u.rect(2, 1, 13, 15), luz=TINTA, sombra=G)
    I.det(G, lambda u: [u.rect(3.5, y, 11.5, y + 0.7) for y in (3, 5, 7)])
    I.capa(AMBAR, lambda u: (u.circ(10.5, 11.5, 3.6),), sep=True)
    I.det(oscuro(AMBAR, 0.5), lambda u: u.anillo(10.5, 11.5, 1.4, 2.4))


def l_recuerdos(I):
    I.capa(TINTA, lambda u: u.rect(1.5, 2, 14.5, 14.5), luz=TINTA, sombra=G)
    I.det(mezclar(PARED_2, ROSA, 0.35), lambda u: u.rect(3, 3.5, 13, 11))
    corazon(I, 8, 7.6, 2.8, ROSA)


def l_registros(I):
    pantalla(I, CI)
    I.det(CI, lambda u: [u.rect(3.5, y, 3.5 + w, y + 0.8) for y, w in ((5, 7), (7.5, 4), (10, 6))])
    I.det(PELIGRO, lambda u: (u.rect(10, 7.4, 12, 8.4),))


# ================================================================== registro y marcos de logro
GRUPOS = {
    'nodos': [('combate', n_combate), ('elite', n_elite), ('tienda', n_tienda), ('jefe', n_jefe), ('desafio', n_desafio),
              ('evento', n_evento), ('tesoro', n_tesoro), ('memoria', n_memoria), ('boveda', n_boveda), ('atajo', n_atajo),
              ('entrada', n_entrada), ('desconocido', n_desconocido)],
    'armas': [(n, globals()['w_' + n]) for n in ('hacha', 'martillo', 'guanteletes', 'pistola', 'escopeta', 'laser', 'dagas',
                                                  'cuchillas', 'latigo')],
    'habilidades': [(n, globals()['h_' + n]) for n in ('embestida', 'muro_hielo', 'grito', 'fork_bomb', 'torreta', 'ssh',
                                                        'camuflaje', 'senuelo', 'cadena_minas')],
    'exploits_clase': [(n, globals()['x_' + n]) for n in ('permafrost', 'rompeguardias', 'avalancha', 'corazon_frio',
                                                           'copiar_pegar', 'macro', 'latencia_cero', 'ddos', 'puerta_trasera',
                                                           'inyeccion_letal', 'persistencia', 'trampa_osos')],
    'contratos': [(n, globals()['c_' + n]) for n in ('veloces', 'sin_tiendas', 'elites_dobles', 'una_vida', 'furia',
                                                      'a_ciegas', 'niebla', 'reloj', 'inflacion', 'fragil')],
    'desafios': [(n, globals()['d_' + n]) for n in ('sin_dano', 'contrarreloj', 'horda', 'sin_dash', 'oscuras',
                                                     'suelo_borrado', 'solo_habilidad', 'proteger')],
    'comandos': [(n, globals()['k_' + n]) for n in ('ls', 'sudo', 'rm', 'cat', 'make')],
    'eventos': [(n, globals()['e_' + n]) for n in ('mercado_negro', 'proceso_huerfano', 'fuente_entropia',
                                                    'actualizacion_forzosa', 'copia_pirata', 'auditor', 'espejo_roto',
                                                    'cuello_de_botella', 'huevo_de_pascua', 'banco_de_datos', 'radio_pirata',
                                                    'cementerio_de_versiones', 'cron_job', 'fork', 'el_cartero', 'abuela_cobol',
                                                    'cuatro_cero_cuatro', 'kernel_panic')],
    'logros': [(n, globals()['g_' + n]) for n in ('combate', 'exploracion', 'clases', 'lore', 'desafio', 'secreto')],
    'lore': [(n, globals()['l_' + n]) for n in ('diario', 'actas', 'recuerdos', 'registros')],
}


def marco_logro(desbloqueado, k):
    """Marco de logro (16/32): octógono de esquinas cortadas; bloqueado = gris con candado, desbloqueado = dorado con laurel."""
    I = Ico(k)
    c = ELITE if desbloqueado else mezclar(PARED_2, COMUN, 0.35)
    oct_ = [(4, 0.5), (12, 0.5), (15.5, 4), (15.5, 12), (12, 15.5), (4, 15.5), (0.5, 12), (0.5, 4)]
    I.capa(c, lambda u: u.poli(oct_), luz=claro(c, 0.55), sombra=oscuro(c, 0.45))
    I.det(PANEL, lambda u: u.poli([(4.8, 2), (11.2, 2), (14, 4.8), (14, 11.2), (11.2, 14), (4.8, 14), (2, 11.2), (2, 4.8)]))
    if desbloqueado:
        I.det(oscuro(ELITE, 0.4), lambda u: [u.px(8 + math.cos(math.radians(a)) * 6.6, 8 + math.sin(math.radians(a)) * 6.6)
                                             for a in range(100, 260, 30)] +
              [u.px(8 + math.cos(math.radians(a)) * 6.6, 8 + math.sin(math.radians(a)) * 6.6) for a in range(-80, 80, 30)])
    else:
        I.capa(G, lambda u: (u.anillo(8, 6.6, 1.4, 2.6, 180, 360), u.rect(5, 7, 11, 11.6)), luz=TINTA)
        I.det(OSC, lambda u: u.rect(7.5, 8.2, 8.5, 10.2))
    return I.fin()


def dibujar(fn, k):
    I = Ico(k)
    fn(I)
    return I.fin()


def generar(M):
    base = os.path.join(DIR_EXP, 'iconos')
    for grupo, lista in GRUPOS.items():
        ims16, ims32 = [], []
        for nombre, fn in lista:
            e = {}
            for k in (1, 2):
                im = dibujar(fn, k)
                p = os.path.join(base, str(16 * k), grupo, nombre + '.png')
                guardar_png(im, p)
                e[str(16 * k)] = res(p)
                (ims16 if k == 1 else ims32).append(im)
            M.d['iconos'].setdefault(grupo, {})[nombre] = e
        M.hojas.setdefault('iconos_16', []).append((grupo, [a_lienzo(i) for i in ims16]))
        M.hojas.setdefault('iconos_32', []).append((grupo, [a_lienzo(i) for i in ims32]))
    for est in (False, True):
        nombre = 'marco_desbloqueado' if est else 'marco_bloqueado'
        e = {}
        for k in (1, 2):
            im = marco_logro(est, k)
            p = os.path.join(base, str(16 * k), 'logros', nombre + '.png')
            guardar_png(im, p)
            e[str(16 * k)] = res(p)
            M.hojas.setdefault('iconos_%d' % (16 * k), []).append((nombre, [a_lienzo(im)]))
        M.d['iconos'].setdefault('logros', {})[nombre] = e
