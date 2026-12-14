"""Arte del pulido de la v2 (V2-pulido), 100 % por código con la paleta de paleta.py y docs/ESTILO.md:
sprite propio del comerciante PROXY (24×32, quieto ×4) y su retrato (96×96, normal y habla), iconos de los 10 módulos
de arma (categoría «modulos») y de los 4 consumibles (categoría «consumibles») en 16 y 32 px.

Uso:  python tools/arte/gen_pulido.py [--hojas CARPETA]
  - Escribe las tiras en assets/sprites/expansion/pulido/, los iconos en assets/sprites/expansion/iconos/{16,32}/,
    el retrato en assets/retratos/ y el manifiesto en assets/sprites/manifiesto_pulido.json
    (lo lee src/arte/arte.gd como los demás: DatosArte.MANIFIESTOS).
  - --hojas: además guarda hojas de contacto ampliadas para revisión, fuera de assets.
No modifica los generadores ni los manifiestos anteriores; solo importa sus utilidades.
"""
import json
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from exp_base import *  # noqa: E402,F401,F403
import mundo_iconos as MI  # noqa: E402
from mundo_iconos import Ico, flama, copo, bolt, gota, corazon, flecha, mira, mas, chevron, TAG  # noqa: E402
from pers_enemigos import _poli, _rect, _bola  # noqa: E402

MANIFIESTO_PULIDO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_pulido.json')
# Acento de PROXY: menta de ECO hacia el verde de recompensa (el tinte del comerciante en el juego, #7dffb0).
VERDE = mezclar(PERSONAJE['eco'], RECOMPENSA, 0.3)
VERDE_R = [oscuro(VERDE, 0.6), oscuro(VERDE, 0.3), VERDE, claro(VERDE, 0.5)]
GR = GRIS
GO = GRIS_OSC
GIco = MI.GRIS
MET = MI.METAL
OSC = MI.OSC


class ManPulido(Man):
    """Mismo formato que el manifiesto de la expansión, en su propio archivo."""

    def __init__(s):
        super().__init__()
        s.d['generador'] = 'tools/arte/gen_pulido.py'
        s.d['notas'] = ('Pulido v2: sprite y retrato de PROXY, iconos de módulos de arma y de consumibles. '
                        'Mismo formato que manifiesto_expansion.json.')

    def escribir(s):
        with open(MANIFIESTO_PULIDO, 'w', encoding='utf-8') as fh:
            json.dump(s.d, fh, ensure_ascii=False, indent=1)


# ================================================================ PROXY 24×32: intermediario con gabardina y monitor
def proxy(f):
    """Mira a la derecha. Flota (sin piernas): gabardina de datos, cabeza-monitor con visor verde y maletín."""
    L = Lienzo(24, 32)
    bob = [0, -1, -1, 0][f]
    cx = 11
    # estela de flotación bajo la gabardina (parpadea)
    for x in range(cx - 4, cx + 5):
        if (x + f) % 2 == 0:
            L.px(x, 30, alfa(VERDE, 120))
    L.px(cx - 2 + f % 3, 31, alfa(VERDE, 80))
    c = Lienzo(24, 32)
    # gabardina (trapecio) con faldón en picos
    _poli(c, [(cx - 3, 13 + bob), (cx + 4, 13 + bob), (cx + 6, 27 + bob), (cx - 6, 27 + bob)], GO, luz=1, sombra=1)
    for i, x in enumerate(range(cx - 6, cx + 7, 3)):
        c.px(x, 28 + bob, GO[1] if i % 2 else GO[2])
    # solapas y ribete verde
    c.linea(cx, 14 + bob, cx + 2, 20 + bob, VERDE_R[1])
    c.linea(cx + 1, 14 + bob, cx + 3, 19 + bob, VERDE_R[2])
    for y in range(20 + bob, 27 + bob):
        c.px(cx + 1, y, GO[0])
    c.linea(cx - 6, 27 + bob, cx + 6, 27 + bob, VERDE_R[1])
    # cinturón con hebilla de flechas ⇄
    c.rect(cx - 4, 21 + bob, cx + 5, 21 + bob, GO[0])
    c.px(cx + 2, 21 + bob, VERDE_R[3])
    # cuello alto
    c.rect(cx - 2, 11 + bob, cx + 3, 13 + bob, GO[1])
    c.px(cx + 3, 11 + bob, GO[2])
    # cabeza: monitor CRT pequeño en 3/4
    _rect(c, cx - 4, 2 + bob, cx + 5, 10 + bob, GR, luz=1, sombra=1)
    c.rect(cx - 3, 3 + bob, cx + 4, 9 + bob, PANEL)
    # antena de red (proxy) con piloto
    c.linea(cx - 2, 1 + bob, cx - 3, -1 + bob, GR[2])
    c.contorno()
    L.pegar(c)
    # visor: dos ojos-flecha que miran a los lados (⇄); parpadean en el último fotograma
    v = Lienzo(24, 32)
    y = 5 + bob
    if f == 3:
        v.rect(cx - 2, y + 1, cx + 3, y + 1, VERDE_R[1])
    else:
        v.mapa(["g..", "Gg.", "g.."], {'g': VERDE_R[2], 'G': VERDE_R[3]}, cx - 2, y)
        v.mapa(["..g", ".gG", "..g"], {'g': VERDE_R[2], 'G': VERDE_R[3]}, cx + 1, y)
    # boca: línea de carga
    for i in range(4):
        v.px(cx - 1 + i, y + 3, VERDE_R[3] if i <= f else VERDE_R[0])
    L.pegar(v)
    L.px(cx - 3, -1 + bob if bob < 0 else 0, VERDE if f % 2 == 0 else VERDE_R[1])
    # brazo con maletín de datos (cubos de bits asomando)
    b = Lienzo(24, 32)
    b.linea(cx + 4, 15 + bob, cx + 7, 19 + bob, GO[2])
    _rect(b, cx + 5, 19 + bob, cx + 11, 24 + bob, METAL_OSC, luz=1, sombra=1)
    b.rect(cx + 7, 18 + bob, cx + 9, 18 + bob, GR[1])
    b.rect(cx + 6, 21 + bob, cx + 10, 21 + bob, VERDE_R[1])
    b.px(cx + 8, 21 + bob, DATOS if f % 2 == 0 else claro(DATOS, 0.6))
    b.contorno()
    L.pegar(b)
    # glitch de llegada en un fotograma (se «descarga»)
    if f == 2:
        L = cortes_glitch(L, [(4, 5, 1), (17, 18, -1)])
    return L


# ================================================================ retrato de PROXY 96×96 (fondo liso, acento verde)
def r_proxy(habla):
    from pers_retratos import montar, capa, poli, elip
    cuerpo = capa()
    # gabardina: hombros anchos con solapas
    sombrear_vol(cuerpo, poli([(10, 96), (16, 66), (34, 58), (62, 58), (80, 66), (86, 96)]), [GO[0], GO[1], GO[2], GO[3]],
                 foco=(-0.6, -0.7))
    cuerpo.a[poli([(40, 60), (48, 84), (56, 60)])] = PANEL
    for (x0, x1) in ((34, 44), (62, 52)):
        cuerpo.linea(x0, 60, x1 + (0 if x0 < x1 else 0), 82, VERDE_R[2])
    cuerpo.linea(16, 70, 30, 96, VERDE_R[1])
    cuerpo.linea(80, 70, 66, 96, VERDE_R[1])
    cuerpo.contorno()
    # cabeza-monitor en 3/4
    cabeza = capa()
    sombrear_vol(cabeza, poli([(22, 14), (70, 14), (72, 56), (24, 58)]), [GR[0], GR[1], GR[2], GR[3]], foco=(-0.6, -0.7))
    cabeza.a[poli([(70, 14), (80, 20), (80, 52), (72, 56)])] = GR[0]
    cabeza.a[poli([(28, 20), (66, 20), (67, 50), (29, 52)])] = PANEL
    # antena
    cabeza.linea(30, 14, 22, 2, GR[2])
    cabeza.contorno()
    visor = capa()
    if habla:
        # ecualizador al hablar
        for i, h in enumerate((3, 6, 9, 5, 8, 4, 7, 3)):
            x = 32 + i * 4
            visor.rect(x, 46 - h, x + 2, 46, VERDE if h > 5 else VERDE_R[1])
    else:
        visor.linea(32, 45, 62, 45, VERDE_R[1])
    # ojos ⇄
    for (x, d) in ((36, -1), (56, 1)):
        for k in range(5):
            visor.px(x + d * k, 30 - k, VERDE)
            visor.px(x + d * k, 30 + k, VERDE)
        visor.rect(x - 1, 29, x + 1, 31, claro(VERDE, 0.5))
    L = montar([cuerpo, cabeza, visor])
    L.px(22, 2, VERDE)
    L.px(21, 1, alfa(VERDE, 160))
    # líneas de escaneo verdes sobre el visor
    for y in range(22, 50, 3):
        for x in range(30, 66):
            r, g, b, a = L.get(x, y)
            if (r, g, b) == PANEL[:3]:
                L.px(x, y, mezclar(PANEL, VERDE, 0.12))
    return L


# ================================================================ iconos de módulos (rejilla 16, k=1/2)
COL_MOD = {
    'eco': JUGADOR, 'fragmentacion': AVISO, 'sobretension': DATOS, 'iman': ZONA[2][1], 'desfase': claro(JUGADOR, 0.45),
    'centinela': RECOMPENSA, 'parasito': mezclar(PELIGRO, ZONA[2][0], 0.35), 'carga': DATOS, 'minero': BITS,
    'polaridad': AVISO,
}


def m_eco(I):
    c = COL_MOD['eco']
    I.capa(oscuro(c, 0.45), lambda u: u.anillo(8, 8, 5.2, 7.2, 300, 60), bisel=False)
    I.capa(c, lambda u: u.anillo(8, 8, 2.4, 4.2, 300, 60))
    chevron(I, 2, 8, 4, c, t=2.2)
    chevron(I, 6.5, 8, 3, oscuro(c, 0.3), t=1.6)


def m_fragmentacion(I):
    c = COL_MOD['fragmentacion']
    def esquirlas(u):
        for i in range(6):
            a = math.radians(i * 60 + 15)
            px, py = 8 + math.cos(a) * 6.2, 8 + math.sin(a) * 6.2
            u.poli([(px + math.cos(a) * 1.8, py + math.sin(a) * 1.8),
                    (px + math.cos(a + 1.9) * 1.4, py + math.sin(a + 1.9) * 1.4),
                    (px + math.cos(a - 1.9) * 1.4, py + math.sin(a - 1.9) * 1.4)])
    I.capa(c, esquirlas)
    I.capa(DATOS, lambda u: u.circ(8, 8, 2.6), sep=True, luz=claro(DATOS, 0.6))


def m_sobretension(I):
    c = COL_MOD['sobretension']
    I.capa(OSC, lambda u: [u.rect(1.5 + i * 3, 13 - i * 2.2, 3.5 + i * 3, 15) for i in range(4)], bisel=False)
    I.det(mezclar(c, AVISO, 0.4), lambda u: [u.rect(1.5 + i * 3, 13 - i * 2.2, 3.5 + i * 3, 13.8 - i * 2.2) for i in range(4)])
    bolt(I, 9.5, 7, 0.8, c)


def m_iman(I):
    c = COL_MOD['iman']
    I.capa(c, lambda u: (u.anillo(8, 7.5, 2.6, 6, 180, 360), u.rect(2, 7.5, 5.4, 12), u.rect(10.6, 7.5, 14, 12)))
    I.capa(TINTA, lambda u: (u.rect(2, 11, 5.4, 14.5), u.rect(10.6, 11, 14, 14.5)), luz=TINTA, sep=True)
    I.det(PELIGRO, lambda u: u.rect(10.6, 12, 14, 14.5))


def m_desfase(I):
    c = COL_MOD['desfase']
    I.capa(GIco, lambda u: u.poli([(9, 2), (14, 2), (14, 9), (11.5, 14), (9, 9)]), luz=TINTA)
    I.det(OSC, lambda u: u.rect(10, 3, 13, 8))
    # flecha fantasma que atraviesa el escudo
    I.det(alfa(c, 120), lambda u: u.rect(1, 7, 5, 9))
    flecha(I, 3, 8, 15.5, 8, c, t=2.0, cab=3.4, sep=True)


def m_centinela(I):
    c = COL_MOD['centinela']
    I.capa(GIco, lambda u: (u.seg(4, 15, 8, 10, 1.4), u.seg(12, 15, 8, 10, 1.4), u.seg(8, 10, 8, 15, 1.2)), bisel=False)
    mira(I, 8, 6.5, 5, c)
    I.det(PELIGRO, lambda u: u.circ(8, 6.5, 1.2))


def m_parasito(I):
    c = COL_MOD['parasito']
    corazon(I, 6.5, 8.5, 5, c)
    I.capa(VERDE, lambda u: (u.circ(12, 5, 2.6), u.seg(12, 5, 8.5, 9.5, 1.4)), sep=True)
    I.det(FONDO, lambda u: u.px(12.5, 4.5))


def m_carga(I):
    c = COL_MOD['carga']
    I.capa(MET, lambda u: (u.rect(2, 4, 13.5, 12), u.rect(13.5, 6.5, 15, 9.5)), luz=TINTA)
    I.det(OSC, lambda u: u.rect(3.2, 5.2, 12.3, 10.8))
    I.det(c, lambda u: [u.rect(4 + i * 2.8, 6, 6 + i * 2.8, 10) for i in range(3)])
    I.det(claro(c, 0.6), lambda u: [u.rect(4 + i * 2.8, 6, 6 + i * 2.8, 7) for i in range(3)])


def m_minero(I):
    c = COL_MOD['minero']
    # pico
    I.capa(MADERA[2], lambda u: u.seg(3, 14, 10, 5, 1.6), luz=MADERA[3])
    I.capa(GIco, lambda u: u.anillo(10, 9, 6, 8, 210, 330), luz=TINTA, sep=True)
    # bit que salta
    I.capa(c, lambda u: u.rect(11, 10.5, 15, 14.5), sep=True)
    I.det(TINTA, lambda u: u.rect(12.5, 11.5, 13.5, 13.5))


def m_polaridad(I):
    I.capa(AVISO, lambda u: u.poli([(8, 1.5), (8, 14.5), (3, 13), (1.5, 8), (3, 3)]))
    I.capa(BITS, lambda u: u.poli([(8, 1.5), (13, 3), (14.5, 8), (13, 13), (8, 14.5)]))
    I.det(DATOS, lambda u: (u.circ(5, 9, 1.6), u.rect(4.4, 5, 5.6, 8)))
    I.det(TINTA, lambda u: (u.seg(9.5, 8, 13, 8, 1.0), u.seg(11.25, 6, 11.25, 10, 1.0)))


# ================================================================ iconos de consumibles
def c_parche_rapido(I):
    c = RECOMPENSA
    I.capa(claro(AMBAR, 0.35), lambda u: u.poli([(2, 11), (11, 2), (14, 5), (5, 14)]))
    I.det(oscuro(AMBAR, 0.15), lambda u: u.poli([(6, 7), (7, 6), (10, 9), (9, 10)]))
    mas(I, 11.5, 11.5, 3.2, c)


def c_bomba_logica(I):
    c = PELIGRO
    I.capa(MET, lambda u: u.circ(7, 9.5, 5.5), luz=TINTA)
    I.det(OSC, lambda u: u.circ(7, 9.5, 4))
    I.det(c, lambda u: (u.rect(4.5, 8, 5.5, 11.5), u.anillo(8.8, 9.7, 0.7, 1.7)))
    I.capa(GIco, lambda u: u.seg(10.5, 5, 13, 2.5, 1.4), bisel=False)
    I.det(DATOS, lambda u: (u.circ(13.5, 2, 1.3)))
    I.det(AVISO, lambda u: u.px(14.5, 1))


def c_congelar_reloj(I):
    c = BITS
    I.capa(MET, lambda u: u.circ(7.5, 8.5, 6.2), luz=TINTA)
    I.det(PANEL, lambda u: u.circ(7.5, 8.5, 4.8))
    I.det(TINTA, lambda u: (u.seg(7.5, 8.5, 7.5, 5, 1.0), u.seg(7.5, 8.5, 10, 9.5, 1.0)))
    copo(I, 12, 4, 3.4, c)


def c_humo(I):
    c = mezclar(TINTA, PARED_2, 0.45)
    I.capa(c, lambda u: (u.circ(5, 10, 3.6), u.circ(9.5, 8, 4.2), u.circ(12, 11, 3), u.rect(3, 10, 13, 14)),
           luz=claro(c, 0.5))
    I.det(oscuro(c, 0.3), lambda u: u.rect(4, 12.5, 12.5, 13.5))
    I.capa(JUGADOR, lambda u: u.circ(11, 4, 1.6), sep=True)


MODULOS = [('eco', m_eco), ('fragmentacion', m_fragmentacion), ('sobretension', m_sobretension), ('iman', m_iman),
           ('desfase', m_desfase), ('centinela', m_centinela), ('parasito', m_parasito), ('carga', m_carga),
           ('minero', m_minero), ('polaridad', m_polaridad)]
CONSUMIBLES = [('parche_rapido', c_parche_rapido), ('bomba_logica', c_bomba_logica),
               ('congelar_reloj', c_congelar_reloj), ('humo', c_humo)]


def _iconos(M, grupo, lista):
    base = os.path.join(DIR_EXP, 'iconos')
    ims16, ims32 = [], []
    for nombre, fn in lista:
        e = {}
        for k in (1, 2):
            I = Ico(k)
            fn(I)
            im = I.fin()
            p = os.path.join(base, str(16 * k), grupo, nombre + '.png')
            guardar_png(im, p)
            e[str(16 * k)] = res(p)
            (ims16 if k == 1 else ims32).append(im)
        M.d['iconos'].setdefault(grupo, {})[nombre] = e
    M.hojas.setdefault('iconos_16', []).append((grupo, [a_lienzo(i) for i in ims16]))
    M.hojas.setdefault('iconos_32', []).append((grupo, [a_lienzo(i) for i in ims32]))


def generar(M):
    M.anim('proxy', 'quieto', [proxy(i) for i in range(4)], 5, True, 'pulido', tipo='npc', cat='pulido')
    M.d['sprites']['proxy']['sombra'] = 'res://assets/sprites/personajes/sombra_24.png'
    a, b = r_proxy(False), r_proxy(True)
    pa, pb = os.path.join(DIR_RET, 'proxy.png'), os.path.join(DIR_RET, 'proxy_habla.png')
    guardar_png(a, pa)
    guardar_png(b, pb)
    M.d['retratos']['proxy'] = {'normal': res(pa), 'habla': res(pb), 'ancho': 96, 'alto': 96}
    M.ver('retratos', 'proxy', [a, b])
    _iconos(M, 'modulos', MODULOS)
    _iconos(M, 'consumibles', CONSUMIBLES)


def main():
    hojas = None
    if '--hojas' in sys.argv:
        hojas = sys.argv[sys.argv.index('--hojas') + 1]
    M = ManPulido()
    generar(M)
    M.escribir()
    if hojas:
        M.hojas_contacto(hojas)
    print('sprites: %d, retratos: %d, iconos: %d -> %s' % (len(M.d['sprites']), len(M.d['retratos']),
                                                          sum(len(g) for g in M.d['iconos'].values()), MANIFIESTO_PULIDO))


if __name__ == '__main__':
    main()
