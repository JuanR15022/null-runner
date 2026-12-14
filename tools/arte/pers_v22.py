"""V2.2 · Personajes de verdad: los 9 personajes jugables con cuerpo, silueta, paleta y animaciones PROPIOS.

Hasta V2.1 las 5 clases eran la misma capucha de NULL con otra paleta y otra arma (docs/tareas/personajes-v2-2.md).
Aquí cada personaje se dibuja con su propia anatomía (28×28, mira a la derecha, pies en la fila SY):
  rompehielos  tanque acorazado: hombreras de hielo, casco con cresta de rompehielos, hacha enorme
  script_kiddie  chibi: cabeza grande con gorra al revés, cascos rosas, mochila con antena
  rootkit      agazapado: capucha en punta hacia atrás, bufanda larga hecha jirones, un solo ojo
  daemonista   túnica de campana flotante, cuernos, halo con procesos en órbita
  phreaker     abrigo largo, gorro de lana, auricular gigante y antena parabólica a la espalda
  artillera    baja y ancha: casco con gafas, mochila con tubo de mortero en diagonal
  ping         piernas largas, inclinada hacia delante, casco aerodinámico y dos cintas al viento
  geometra     poncho cuadrado con teselas, sombrero plano, báculo con nodo y cubo holográfico
  overflow     alto y fino: chistera con banda roja, frac con faldones, revólver dorado
Todo por código (máscaras + sombreado por bandas + contorno), sin descargar nada. Lo usa gen_v22_personajes.py.
"""
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from exp_base import *  # noqa: E402,F401,F403

W = H = 28
SY = 26                      # fila de los pies

# ---------------------------------------------------------------- paletas propias


def R4(h, s=0.62, l=0.45):
    return R(hx(h), s, l)


PAL = {
    'rompehielos': {'cuerpo': R4('6f86b3'), 'oscuro': R4('2b3557', 0.5, 0.3), 'acento': CIAN, 'metal': METAL,
                    'luz': JUGADOR},
    'script_kiddie': {'cuerpo': R4('6fcf3a'), 'oscuro': R4('4a3a78', 0.5, 0.35), 'acento': R4('ff6fb0'), 'metal': METAL,
                      'luz': hx('ff6fb0'), 'piel': R4('caa58a', 0.5, 0.3)},
    'rootkit': {'cuerpo': [hx('0d0f1e'), hx('1a1a35'), hx('2b2752'), hx('463f7a')], 'oscuro': [hx('07080f'), hx('0d0f1e'), hx('1a1a35'), hx('2b2752')],
                'acento': R4('8a4bff'), 'metal': METAL, 'luz': hx('c8f8ff')},
    'daemonista': {'cuerpo': R4('6a2f8f'), 'oscuro': R4('2d1240', 0.5, 0.3), 'acento': R4('ff3bd4'), 'metal': METAL,
                   'luz': hx('ff3bd4'), 'piel': R4('d6c4f0', 0.55, 0.3)},
    'phreaker': {'cuerpo': R4('8a5a2a'), 'oscuro': R4('3a2614', 0.5, 0.3), 'acento': R(AMBAR), 'metal': METAL,
                 'luz': AMBAR, 'crema': R4('e8d2a0', 0.55, 0.3)},
    'artillera': {'cuerpo': R4('6b7a3a'), 'oscuro': R4('2e3418', 0.5, 0.3), 'acento': R(AVISO), 'metal': METAL_OSC,
                  'luz': AVISO, 'caqui': R4('b8a56a', 0.55, 0.3)},
    'ping': {'cuerpo': R4('2a3f8f'), 'oscuro': R4('141c42', 0.5, 0.3), 'acento': R4('ffe84a', 0.6, 0.6), 'metal': METAL,
             'luz': hx('ffe84a')},
    'geometra': {'cuerpo': R4('2f7f6a'), 'oscuro': R4('12362c', 0.5, 0.3), 'acento': R(MENTA), 'metal': MADERA,
                 'luz': MENTA},
    'overflow': {'cuerpo': [hx('0d0508'), hx('2a0b14'), hx('4a1424'), hx('7a2438')], 'oscuro': [hx('050203'), hx('0d0508'), hx('1c0a10'), hx('2a0b14')],
                 'acento': R4('ffcc4a'), 'metal': METAL, 'luz': PELIGRO, 'piel': R4('b9b4c8', 0.55, 0.3)},
}
ROJO = PELIGRO

# ---------------------------------------------------------------- lienzo con atajos


class F:
    def __init__(s):
        s.L = Lienzo(W, H)

    def masa(s, m, r, vol=True):
        if isinstance(r, tuple):
            r = [r] * 4
        if vol:
            sombrear_vol(s.L, m, r)
        else:
            sombrear(s.L, m, r)
        return m

    def poli(s, pts, r, vol=True):
        return s.masa(m_poli(W, H, [(round(x), round(y)) for x, y in pts]), r, vol)

    def elip(s, cx, cy, rx, ry, r, vol=True):
        return s.masa(m_elipse(W, H, cx, cy, rx, ry), r, vol)

    def rect(s, x0, y0, x1, y1, r, vol=False):
        return s.masa(m_rect(W, H, x0, y0, x1, y1), r, vol)

    def plano(s, m, c):
        s.L.a[m] = c

    def lin(s, x0, y0, x1, y1, c, g=1):
        s.L.a[m_linea(W, H, round(x0), round(y0), round(x1), round(y1), g)] = c

    def px(s, x, y, c):
        s.L.px(round(x), round(y), c)

    def fin(s):
        s.L.contorno(CONTORNO)
        return s.L


def rot(pts, ox, oy, ang):
    """Puntos locales (u a lo largo, v a la derecha del eje) girados `ang` grados (0 = derecha, -90 = arriba)."""
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    px_, py_ = -dy, dx
    return [(ox + u * dx + v * px_, oy + u * dy + v * py_) for (u, v) in pts]


def punta(ox, oy, ang, largo):
    a = math.radians(ang)
    return ox + math.cos(a) * largo, oy + math.sin(a) * largo


def piernas(f, P, cadera_t, cadera_d, r, bota, g=2, abiertas=(0, 0)):
    """Pierna trasera y delantera desde las caderas (se mueven con el bote) hasta los pies (en el suelo)."""
    b = P['b']
    for (cx, cy), pie, tono, sep in ((cadera_t, P['pt'], r[1], abiertas[0]), (cadera_d, P['pd'], r[2], abiertas[1])):
        fx, fy = cx + pie[0] + sep, SY + pie[1]
        f.lin(cx, cy + b, fx, fy - 1, tono, g)
        f.rect(fx - 1, fy - 1, fx + g, fy, bota, vol=False)


# ---------------------------------------------------------------- ángulos del arma por estado del brazo

ANG = {'reposo': -80, 'atk0': -140, 'atk1': -70, 'atk2': 15, 'dash': -160, 'danado': -110,
       'hab0': -100, 'hab1': -150, 'hab2': -40, 'hab3': 20, 'muerto': 60}


def _mano(P, base):
    """Mano delantera según el brazo (base = posición en reposo)."""
    x, y = base
    br = P['br']
    x += P['ln']
    y += P['b']
    return {
        'reposo': (x, y), 'atk0': (x - 2, y - 2), 'atk1': (x + 1, y - 2), 'atk2': (x + 3, y + 1), 'dash': (x - 3, y + 1),
        'danado': (x - 2, y - 1), 'hab0': (x, y - 2), 'hab1': (x - 1, y - 4), 'hab2': (x + 2, y - 2), 'hab3': (x + 3, y),
        'muerto': (x - 1, y + 1),
    }.get(br, (x, y))


def brazo(f, hombro, mano, c, g=2):
    f.lin(hombro[0], hombro[1], mano[0], mano[1], c, g)


# ================================================================ 1. ROMPEHIELOS (tanque)

def _hacha(f, P, mano, p):
    ang = ANG.get(P['br'], -80)
    ex, ey = punta(mano[0], mano[1], ang, 13)
    f.lin(mano[0] - math.cos(math.radians(ang)) * 2, mano[1] - math.sin(math.radians(ang)) * 2, ex, ey, p['metal'][1], 2)
    f.poli(rot([(9, 0), (8, 6), (12, 8), (15, 5), (14, 0)], mano[0], mano[1], ang), p['acento'])
    f.poli(rot([(10, 0), (11, -3), (13, -2)], mano[0], mano[1], ang), p['acento'], vol=False)


def _martillo(f, P, mano, p):
    ang = ANG.get(P['br'], -80)
    ex, ey = punta(mano[0], mano[1], ang, 12)
    f.lin(mano[0], mano[1], ex, ey, p['metal'][1], 2)
    f.poli(rot([(9, -4), (9, 5), (15, 5), (15, -4)], mano[0], mano[1], ang), p['acento'])
    f.poli(rot([(11, -4), (11, 5), (12, 5), (12, -4)], mano[0], mano[1], ang), p['metal'], vol=False)


def _guante(f, x, y, p, grande=True):
    s = 3 if grande else 2
    f.rect(x - 1, y - 1, x + s, y + s - 1, p['acento'], vol=True)
    f.px(x, y - 1, p['acento'][3])


def dib_rompehielos(P, arma):
    p = PAL['rompehielos']
    f = F()
    b, ln = P['b'], P['ln']
    piernas(f, P, (10, 21), (15, 21), p['oscuro'], p['metal'][0], g=3)
    f.elip(8 + ln, 12.5 + b, 3.6, 3.2, [oscuro(c, 0.25) for c in p['cuerpo']])          # hombrera trasera
    f.poli([(6 + ln, 12 + b), (20 + ln, 12 + b), (18 + ln, 22 + b), (8 + ln, 22 + b)], p['cuerpo'])
    f.rect(8 + ln, 20 + b, 18 + ln, 20 + b, p['oscuro'])                                  # cinturón
    f.rect(12 + ln, 14 + b, 14 + ln, 16 + b, p['acento'], vol=True)                       # emblema de hielo
    hx_, hy_ = 0 + ln, b
    f.poli([(10 + hx_, 5 + hy_), (16 + hx_, 5 + hy_), (17 + hx_, 8 + hy_), (17 + hx_, 12 + hy_), (9 + hx_, 12 + hy_), (9 + hx_, 8 + hy_)], p['cuerpo'])
    f.poli([(11 + hx_, 6 + hy_), (14 + hx_, 6 + hy_), (12 + hx_, 1 + hy_)], p['acento'])   # cresta de rompehielos
    visor = p['acento'][3] if P.get('visor') != 'dolor' else ROJO
    f.rect(13 + hx_, 8 + hy_, 17 + hx_, 8 + hy_, p['acento'])
    f.rect(14 + hx_, 8 + hy_, 16 + hx_, 8 + hy_, visor)
    f.rect(13 + hx_, 9 + hy_, 17 + hx_, 9 + hy_, oscuro(p['acento'][2], 0.5))
    hombro = (17 + ln, 14 + b)
    mano = _mano(P, (20, 18))
    if arma == 'guanteletes':
        _guante(f, 6 + ln + (2 if P['br'] in ('atk1', 'atk2') else 0), 18 + b, p, grande=False)
        brazo(f, hombro, mano, p['cuerpo'][1], 3)
        _guante(f, mano[0] + (2 if P['br'] == 'atk2' else 0), mano[1] - 1, p)
    else:
        (_martillo if arma == 'martillo' else _hacha)(f, P, mano, p)
        brazo(f, hombro, mano, p['cuerpo'][1], 3)
    f.elip(17.5 + ln, 12.5 + b, 4.2, 3.3, p['acento'])                                   # hombrera de hielo
    f.px(16 + ln, 11 + b, BLANCO)
    return f


# ================================================================ 2. SCRIPT-KIDDIE (tirador ágil)

def _teclado(f, mano, p, arma, P):
    x, y = mano
    m = p['metal']
    fuego = P['br'] == 'atk1'
    if arma == 'escopeta':
        f.rect(x - 1, y - 2, x + 7, y + 1, m, vol=True)
        f.rect(x + 1, y + 1, x + 3, y + 2, p['oscuro'])
        for k in range(3):
            f.px(x + 1 + k * 2, y - 1, p['acento'][2])
        boca = (x + 8, y - 1)
    elif arma == 'laser':
        f.rect(x - 1, y - 1, x + 3, y + 1, m, vol=True)
        f.lin(x + 3, y, x + 10, y, m[3], 1)
        f.lin(x + 3, y - 1, x + 9, y - 1, m[1], 1)
        f.px(x + 1, y, JUGADOR)
        boca = (x + 11, y)
    else:
        f.rect(x - 1, y - 1, x + 5, y + 1, m, vol=True)
        for k in range(3):
            f.px(x + k * 2, y, p['acento'][2] if k != 1 else JUGADOR)
        boca = (x + 6, y)
    if fuego:
        f.px(boca[0], boca[1], BLANCO)
        f.px(boca[0] + 1, boca[1], p['luz'])
        f.px(boca[0], boca[1] - 1, p['luz'])
        f.px(boca[0], boca[1] + 1, p['luz'])


def dib_script_kiddie(P, arma):
    p = PAL['script_kiddie']
    f = F()
    P = dict(P, b=P['b'] + 3)                                                             # chibi: todo más bajo
    b, ln = P['b'], P['ln']
    luz = p['acento'][3] if P['f'] % 2 == 0 else JUGADOR
    piernas(f, P, (11, 21), (14, 21), p['oscuro'], BLANCO)
    f.poli([(8 + ln, 15 + b), (17 + ln, 15 + b), (18 + ln, 22 + b), (8 + ln, 22 + b)], p['cuerpo'])   # sudadera
    f.rect(11 + ln, 19 + b, 15 + ln, 20 + b, oscuro(p['cuerpo'][2], 0.3))                            # bolsillo
    hy = b + (1 if P.get('visor') == 'dolor' else 0)
    f.elip(13.5 + ln, 9.5 + hy, 6.8, 6.2, p['piel'])                                          # cabezota
    f.elip(12.5 + ln, 5.5 + hy, 6.2, 2.8, p['oscuro'])                                     # gorra
    f.rect(3 + ln, 6 + hy, 7 + ln, 7 + hy, p['oscuro'])                                    # visera hacia atrás
    f.lin(15 + ln, 3 + hy, 17 + ln, 0 + hy, p['metal'][2], 1)                              # antena de la gorra
    f.px(17 + ln, 0 + hy, luz)
    f.rect(13 + ln, 9 + hy, 19 + ln, 11 + hy, p['metal'], vol=True)                        # gafas
    f.rect(14 + ln, 10 + hy, 15 + ln, 10 + hy, JUGADOR)
    f.rect(17 + ln, 10 + hy, 18 + ln, 10 + hy, JUGADOR if P.get('visor') != 'dolor' else ROJO)
    f.elip(9.5 + ln, 10.5 + hy, 3, 3.6, p['acento'])                                      # cascos rosas
    f.px(9 + ln, 9 + hy, p['acento'][3])
    f.lin(10 + ln, 8 + hy, 13 + ln, 4 + hy, p['acento'][1], 1)                             # diadema
    mano = _mano(P, (17, 18))
    brazo(f, (14 + ln, 17 + b), mano, p['cuerpo'][1])
    _teclado(f, mano, p, arma, P)
    return f


# ================================================================ 3. ROOTKIT (sigilo)

def _daga(f, x, y, ang, largo, p):
    ex, ey = punta(x, y, ang, largo)
    f.lin(x, y, ex, ey, p['metal'][3], 1)
    f.px(ex, ey, BLANCO)
    f.px(x, y, p['acento'][1])


def dib_rootkit(P, arma):
    p = PAL['rootkit']
    f = F()
    b, ln, k = P['b'], P['ln'], P['f']
    ondea = [0, 1, 0, -1][k % 4]
    f.poli([(10 + ln, 13 + b), (10 + ln, 19 + b), (7 + ln, 21 + b + ondea), (4, 19 + ondea), (2, 22 + ondea), (0, 17 - ondea),
            (3, 15), (7 + ln, 14 + b)], p['oscuro'])                                      # bufanda hecha jirones
    f.lin(2, 21 + ondea, 4, 19 + ondea, p['acento'][1], 1)
    piernas(f, P, (12, 21), (15, 21), p['cuerpo'], p['oscuro'][0], g=2, abiertas=(-2, 1))
    f.poli([(9 + ln, 15 + b), (17 + ln, 14 + b), (18 + ln, 21 + b), (10 + ln, 22 + b)], p['cuerpo'])
    f.lin(11 + ln, 21 + b, 17 + ln, 20 + b, p['acento'][1], 1)                             # ribete
    f.poli([(11 + ln, 9 + b), (17 + ln, 9 + b), (19 + ln, 13 + b), (18 + ln, 16 + b), (11 + ln, 16 + b), (9 + ln, 13 + b),
            (4 + ln, 5 + b)], p['cuerpo'])                                                # capucha en punta hacia atrás
    f.poli([(15 + ln, 10 + b), (18 + ln, 11 + b), (18 + ln, 14 + b), (15 + ln, 14 + b)], [hx('030409')] * 4, vol=False)
    ojo = p['luz'] if P.get('visor') != 'dolor' else ROJO
    if P.get('visor') != 'cerrado':
        f.rect(16 + ln, 12 + b, 18 + ln, 12 + b, ojo)
    mano = _mano(P, (18, 18))
    f.px(8 + ln, 18 + b, p['cuerpo'][1])
    if arma == 'cuchillas':
        cx, cy = mano[0] + 1, mano[1]
        f.plano(m_elipse(W, H, cx + 0.5, cy + 0.5, 3, 3) & ~m_elipse(W, H, cx + 0.5, cy + 0.5, 1.6, 1.6), p['metal'][3])
        f.px(cx + 2, cy - 2, BLANCO)
    elif arma == 'latigo':
        ang = ANG.get(P['br'], -80) + 100
        pts = [punta(mano[0], mano[1], ang + math.sin(t * 1.3 + k) * 25, t * 1.6) for t in range(6)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            f.lin(x0, y0, x1, y1, p['acento'][2], 1)
        f.px(pts[-1][0], pts[-1][1], p['acento'][3])
    else:
        _daga(f, mano[0], mano[1], 60 if P['br'] not in ('atk1', 'atk2') else 0, 4, p)
        _daga(f, 9 + ln, 19 + b, 120, 3, p)
    brazo(f, (15 + ln, 16 + b), mano, p['cuerpo'][2], 1)
    return f


# ================================================================ 4. DAEMONISTA (invocadora)

def dib_daemonista(P, arma):
    p = PAL['daemonista']
    f = F()
    b, ln, k = P['b'], P['ln'], P['f']
    flota = [0, -1, -1, 0][k % 4] if P['anim'] in ('quieto', 'habilidad') else 0
    by = b + flota
    for i in range(3):                                                                    # halo con procesos en órbita
        a = math.radians(k * 30 + i * 120)
        x, y = 12 + ln + math.cos(a) * 7, 6 + by + math.sin(a) * 2.2
        if math.sin(a) < 0.2:
            f.rect(x, y, x + 1, y + 1, p['acento'], vol=False)
    f.plano(m_elipse(W, H, 12.5 + ln, 6.5 + by, 7, 2.4) & ~m_elipse(W, H, 12.5 + ln, 6.5 + by, 6, 1.4), oscuro(p['acento'][2], 0.25))
    hem = [(23 + ln, 25 + by), (21 + ln, 26 + by), (18 + ln, 25 + by), (15 + ln, 26 + by), (12 + ln, 25 + by), (9 + ln, 26 + by), (6 + ln, 25 + by), (3 + ln, 26 + by)]
    f.poli([(10 + ln, 10 + by), (16 + ln, 10 + by)] + hem, p['cuerpo'])                  # túnica de campana
    f.lin(13 + ln, 13 + by, 13 + ln, 24 + by, p['acento'][1], 1)                           # costura
    f.px(13 + ln, 17 + by, p['acento'][3])
    f.elip(13.5 + ln, 7.5 + by, 3.6, 4, p['piel'])                                         # máscara
    ojo = p['acento'][3] if P.get('visor') != 'dolor' else ROJO
    f.rect(14 + ln, 7 + by, 16 + ln, 7 + by, ojo)
    f.px(12 + ln, 7 + by, ojo)
    for (x0, y0, x1, y1) in ((11, 4, 8, 0), (15, 4, 17, 0)):                               # cuernos
        f.lin(x0 + ln, y0 + by, x1 + ln, y1 + by, p['acento'][2], 1)
        f.px(x0 + ln, y0 + by, p['acento'][1])
        f.px(x1 + ln, y1 + by, BLANCO)
    mano = _mano(P, (19, 16))
    mano = (mano[0], mano[1] + flota)
    f.poli([(15 + ln, 11 + by), (17 + ln, 11 + by), (mano[0] + 1, mano[1] + 1), (mano[0] - 1, mano[1] + 2)], p['cuerpo'])  # manga
    if arma == 'enjambre':
        for i in range(3):
            a = math.radians(k * 50 + i * 120)
            f.rect(mano[0] + 1 + math.cos(a) * 3, mano[1] - 1 + math.sin(a) * 3, mano[0] + 2 + math.cos(a) * 3,
                   mano[1] + math.sin(a) * 3, p['metal'], vol=False)
        f.px(mano[0] + 1, mano[1], p['acento'][3])
    else:
        f.rect(mano[0], mano[1] - 3, mano[0] + 3, mano[1] + 1, p['metal'], vol=True)       # consola-tableta
        f.rect(mano[0] + 1, mano[1] - 2, mano[0] + 2, mano[1], p['acento'][2] if P['br'] != 'atk1' else BLANCO)
    return f


# ================================================================ 5. PHREAKER (sonido)

def dib_phreaker(P, arma):
    p = PAL['phreaker']
    f = F()
    b, ln, k = P['b'], P['ln'], P['f']
    f.lin(8 + ln, 14 + b, 6 + ln, 8 + b, p['metal'][1], 2)                                 # mástil de la parabólica
    f.poli([(1 + ln, 0 + b), (9 + ln, 3 + b), (8 + ln, 11 + b), (0 + ln, 8 + b)], p['crema'])
    f.poli([(2 + ln, 2 + b), (7 + ln, 4 + b), (6 + ln, 9 + b), (1 + ln, 7 + b)], p['oscuro'], vol=False)
    f.lin(4 + ln, 5 + b, 10 + ln, 1 + b, p['metal'][3], 1)
    f.px(10 + ln, 0 + b, p['acento'][3] if k % 2 == 0 else p['acento'][1])
    piernas(f, P, (11, 21), (14, 21), p['oscuro'], p['oscuro'][0])
    f.poli([(9 + ln, 12 + b), (16 + ln, 12 + b), (17 + ln, 22 + b), (14 + ln, 23 + b), (7 + ln, 23 + b), (6 + ln, 21 + b)], p['cuerpo'])
    f.lin(12 + ln, 13 + b, 12 + ln, 21 + b, p['oscuro'][1], 1)
    f.elip(13.5 + ln, 8.5 + b, 3.8, 3.8, p['crema'])                                       # cara
    f.elip(13 + ln, 5.5 + b, 4.2, 2.4, p['acento'])                                        # gorro de lana
    f.px(10 + ln, 2 + b, p['acento'][3])                                                   # pompón
    f.px(11 + ln, 3 + b, p['acento'][2])
    f.rect(15 + ln, 8 + b, 17 + ln, 9 + b, p['oscuro'])                                    # gafas redondas
    f.px(16 + ln, 8 + b, p['acento'][3] if P.get('visor') != 'dolor' else ROJO)
    f.elip(11.5 + ln, 9.5 + b, 2.6, 3, p['metal'])                                         # auricular gigante
    f.px(11 + ln, 9 + b, p['acento'][2])
    f.lin(12 + ln, 11 + b, 16 + ln, 12 + b, p['metal'][1], 1)                              # micro
    mano = _mano(P, (18, 18))
    brazo(f, (14 + ln, 15 + b), mano, p['cuerpo'][1])
    if arma == 'diapason':
        f.lin(mano[0], mano[1] + 2, mano[0], mano[1], p['metal'][3], 1)
        f.lin(mano[0] - 1, mano[1], mano[0] - 1, mano[1] - 5, p['metal'][3], 1)
        f.lin(mano[0] + 1, mano[1], mano[0] + 1, mano[1] - 5, p['metal'][3], 1)
        f.px(mano[0] - 1, mano[1] - 5, p['acento'][3])
    else:
        f.rect(mano[0], mano[1] - 2, mano[0] + 4, mano[1] + 1, p['metal'], vol=True)       # módem
        f.px(mano[0] + 1, mano[1] - 1, p['acento'][3])
        f.px(mano[0] + 3, mano[1] - 1, p['acento'][2] if k % 2 else p['acento'][3])
        f.lin(mano[0], mano[1] + 1, 12 + ln, 20 + b, p['oscuro'][2], 1)                    # cable en espiral
    if P['br'] == 'atk1':
        for r in (3, 5):
            for a in range(-40, 41, 20):
                f.px(mano[0] + 5 + math.cos(math.radians(a)) * r, mano[1] + math.sin(math.radians(a)) * r, p['acento'][3])
    return f


# ================================================================ 6. ARTILLERA (explosivos en arco)

def dib_artillera(P, arma):
    p = PAL['artillera']
    f = F()
    b, ln, k = P['b'], P['ln'], P['f']
    retro = 1 if P['br'] == 'atk1' else 0
    f.lin(7 + ln + retro, 15 + b, 1 + ln + retro, 6 + b, p['metal'][2], 3)                # tubo de mortero a la espalda
    f.rect(0 + ln + retro, 4 + b, 3 + ln + retro, 5 + b, p['metal'], vol=False)
    f.lin(2 + ln + retro, 10 + b, 5 + ln + retro, 10 + b, p['acento'][2], 1)
    f.rect(3 + ln, 12 + b, 8 + ln, 21 + b, p['oscuro'], vol=True)                           # mochila de munición
    f.px(5 + ln, 15 + b, p['acento'][3])
    piernas(f, P, (10, 21), (15, 21), p['cuerpo'], p['oscuro'][0], g=3, abiertas=(-1, 1))
    f.poli([(8 + ln, 13 + b), (18 + ln, 13 + b), (19 + ln, 21 + b), (7 + ln, 21 + b)], p['caqui'])
    for i in range(4):                                                                     # canana
        f.px(10 + i * 2 + ln, 14 + i + b, p['acento'][2])
    f.rect(8 + ln, 19 + b, 18 + ln, 19 + b, p['cuerpo'][1])
    f.elip(13 + ln, 8.5 + b, 4.6, 4, p['cuerpo'])                                          # casco redondo
    f.rect(8 + ln, 10 + b, 18 + ln, 10 + b, p['cuerpo'][0])                                 # ala del casco
    f.rect(12 + ln, 11 + b, 17 + ln, 12 + b, p['caqui'][1])                                 # pañuelo
    gafa = p['acento'][3] if P.get('visor') != 'dolor' else ROJO
    f.rect(13 + ln, 6 + b, 16 + ln, 7 + b, p['metal'], vol=False)                           # gafas subidas
    f.px(14 + ln, 6 + b, gafa)
    f.px(16 + ln, 6 + b, gafa)
    mano = _mano(P, (17, 17))
    brazo(f, (15 + ln, 15 + b), mano, p['caqui'][1], 2)
    ang = {'atk0': -45, 'atk1': -30, 'atk2': -20}.get(P['br'], -25)
    pts = rot([(-2, -2), (-2, 2), (7, 2), (7, -2)], mano[0], mano[1], ang)
    f.poli(pts, p['metal'])                                                                # lanzador corto
    ex, ey = punta(mano[0], mano[1], ang, 7)
    f.px(ex, ey, p['acento'][3] if P['br'] != 'atk1' else BLANCO)
    if P['br'] == 'atk1':
        f.px(ex + 1, ey - 1, p['luz'])
        f.px(ex + 1, ey, BLANCO)
    return f


# ================================================================ 7. PING (velocista)

def dib_ping(P, arma):
    p = PAL['ping']
    f = F()
    b, ln, k = P['b'], P['ln'] + 1, P['f']
    corre = P['anim'] in ('correr', 'dash')
    for i, color in enumerate((p['acento'][2], BLANCO)):                                 # dos cintas al viento
        pts = []
        for t in range(9 if corre else 7):
            ola = math.sin(t * 0.9 + k * 1.4 + i * 1.7) * (1.3 if corre else 0.8)
            pts.append((10 + ln - t * 1.2, 12 + b + i + (t * 0.25 if not corre else 0) + ola))
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            f.lin(x0, y0, x1, y1, color, 1)
    piernas(f, P, (11, 17), (13, 17), p['cuerpo'], p['acento'][1], g=2)
    f.poli([(10 + ln, 11 + b), (15 + ln, 10 + b), (15 + ln, 18 + b), (11 + ln, 18 + b)], p['cuerpo'])
    f.lin(12 + ln, 11 + b, 13 + ln, 18 + b, p['acento'][2], 1)                              # franja de rayo
    f.elip(14.5 + ln, 7.5 + b, 3.6, 3.2, p['acento'])                                       # casco aerodinámico
    f.poli([(12 + ln, 5 + b), (5 + ln, 7 + b), (12 + ln, 10 + b)], p['acento'])             # cola del casco
    f.lin(13 + ln, 4 + b, 9 + ln, 4 + b, p['acento'][1], 1)                                 # aleta
    visor = BLANCO if P.get('visor') != 'dolor' else ROJO
    f.rect(16 + ln, 7 + b, 18 + ln, 8 + b, p['oscuro'])
    f.rect(16 + ln, 7 + b, 18 + ln, 7 + b, visor)
    mano = _mano(P, (17, 15))
    brazo(f, (14 + ln, 13 + b), mano, p['cuerpo'][2], 1)
    f.rect(mano[0], mano[1] - 1, mano[0] + 1, mano[1], p['metal'], vol=False)               # guante bujía
    chispa = p['acento'][3] if (k + (1 if P['br'] == 'atk1' else 0)) % 2 == 0 else BLANCO
    f.px(mano[0] + 2, mano[1] - 1, chispa)
    if P['br'] in ('atk1', 'atk2'):
        for i in range(3):
            f.px(mano[0] + 3 + i, mano[1] - 1 + (i % 2), p['acento'][3])
    return f


# ================================================================ 8. GEÓMETRA (hacker de terreno)

def dib_geometra(P, arma):
    p = PAL['geometra']
    f = F()
    b, ln, k = P['b'], P['ln'], P['f']
    cy = 4 + [0, -1, -1, 0][k % 4]                                                          # cubo holográfico
    c = p['acento'][2] if k % 2 == 0 else p['acento'][3]
    for (x0, y0, x1, y1) in ((2, cy, 5, cy), (2, cy, 2, cy + 3), (5, cy, 5, cy + 3), (2, cy + 3, 5, cy + 3), (3, cy - 1, 6, cy - 1),
                             (6, cy - 1, 6, cy + 2), (5, cy, 6, cy - 1)):
        f.lin(x0 + ln, y0 + b, x1 + ln, y1 + b, c, 1)
    piernas(f, P, (11, 21), (14, 21), p['oscuro'], p['metal'][0])
    f.poli([(6 + ln, 11 + b), (19 + ln, 11 + b), (19 + ln, 18 + b), (6 + ln, 18 + b)], p['cuerpo'])  # poncho cuadrado y corto
    for i in range(4):                                                                     # teselas
        x = 8 + i * 3 + ln
        f.poli([(x, 18 + b), (x + 1, 15 + b), (x + 2, 18 + b)], p['acento'], vol=False)
    f.rect(6 + ln, 13 + b, 19 + ln, 13 + b, p['oscuro'][2])
    f.elip(13.5 + ln, 9 + b, 3.4, 3.2, p['oscuro'])                                         # cara en sombra
    f.rect(14 + ln, 9 + b, 16 + ln, 9 + b, p['acento'][3] if P.get('visor') != 'dolor' else ROJO)
    f.rect(10 + ln, 5 + b, 16 + ln, 7 + b, p['cuerpo'], vol=True)                           # copa del sombrero
    f.rect(6 + ln, 7 + b, 20 + ln, 7 + b, p['oscuro'][2])                                   # ala plana
    f.px(12 + ln, 6 + b, p['acento'][3])
    mano = _mano(P, (20, 16))
    ang = ANG.get(P['br'], -80) if P['br'] not in ('reposo', 'muerto') else -90
    base = punta(mano[0], mano[1], ang + 180, 9)
    tope = punta(mano[0], mano[1], ang, 14)
    f.lin(base[0], base[1], tope[0], tope[1], p['metal'][2], 1)                             # báculo
    tx, ty = tope
    f.poli([(tx, ty - 2), (tx + 2, ty), (tx, ty + 2), (tx - 2, ty)], p['acento'])            # nodo
    f.px(tx, ty, BLANCO)
    brazo(f, (16 + ln, 14 + b), mano, p['cuerpo'][1])
    return f


# ================================================================ 9. OVERFLOW (riesgo)

def dib_overflow(P, arma):
    p = PAL['overflow']
    f = F()
    b, ln, k = P['b'], P['ln'], P['f']
    vuelo = [0, 1, 0, -1][k % 4] + (2 if P['anim'] in ('correr', 'dash') else 0)
    f.poli([(11 + ln, 16 + b), (12 + ln, 20 + b), (8 + ln - vuelo, 24 + b), (6 + ln - vuelo, 23 + b), (9 + ln, 18 + b)], p['oscuro'])  # faldones
    piernas(f, P, (12, 19), (14, 19), p['oscuro'], p['acento'][0])
    f.poli([(10 + ln, 10 + b), (16 + ln, 10 + b), (16 + ln, 19 + b), (11 + ln, 20 + b)], p['cuerpo'])
    f.lin(13 + ln, 11 + b, 15 + ln, 18 + b, p['acento'][1], 1)                               # solapa dorada
    f.px(15 + ln, 14 + b, ROJO)
    f.elip(13.5 + ln, 8 + b, 2.8, 2.8, p['piel'])                                            # cara fina
    ojo = ROJO if P.get('visor') != 'cerrado' else p['piel'][0]
    f.px(15 + ln, 8 + b, ojo)
    f.lin(13 + ln, 10 + b, 15 + ln, 10 + b, p['acento'][2], 1)                               # sonrisa dorada
    f.rect(10 + ln, 0 + b, 16 + ln, 5 + b, p['cuerpo'], vol=True)                            # chistera
    f.rect(10 + ln, 4 + b, 16 + ln, 4 + b, ROJO)
    f.rect(9 + ln, 6 + b, 17 + ln, 6 + b, p['cuerpo'][1])
    mano = _mano(P, (18, 15))
    brazo(f, (15 + ln, 12 + b), mano, p['cuerpo'][2], 1)
    ang = {'atk0': -35, 'atk1': -10, 'atk2': 0}.get(P['br'], 15)
    f.poli(rot([(0, -1), (5, -1), (5, 0), (0, 1)], mano[0], mano[1] - 1, ang), p['acento'], vol=False)   # revólver dorado
    f.px(mano[0], mano[1], p['metal'][1])
    if P['br'] == 'atk1':
        ex, ey = punta(mano[0], mano[1] - 1, ang, 6)
        f.px(ex, ey, BLANCO)
        f.px(ex + 1, ey, ROJO)
    return f


DIBUJO = {
    'rompehielos': dib_rompehielos, 'script_kiddie': dib_script_kiddie, 'rootkit': dib_rootkit, 'daemonista': dib_daemonista,
    'phreaker': dib_phreaker, 'artillera': dib_artillera, 'ping': dib_ping, 'geometra': dib_geometra, 'overflow': dib_overflow,
}
## Arma de base de cada personaje (la que se dibuja en `null_<clase>`); el resto sale como `null_<clase>_<arma>`.
ARMAS = {
    'rompehielos': ['hacha', 'martillo', 'guanteletes'], 'script_kiddie': ['pistola', 'escopeta', 'laser'],
    'rootkit': ['dagas', 'cuchillas', 'latigo'], 'daemonista': ['consola', 'enjambre'], 'phreaker': ['modem', 'diapason'],
    'artillera': ['mortero'], 'ping': ['bujia'], 'geometra': ['baliza'], 'overflow': ['revolver'],
}


def figura(clase, arma, **kw):
    P = dict(b=0, ln=0, pd=(0, 0), pt=(0, 0), br='reposo', f=0, anim='quieto')
    P.update(kw)
    return DIBUJO[clase](P, arma).fin()


# ================================================================ efectos de habilidad sobre el cuerpo

def _brillo(L, color, t):
    """Aclara lo no-contorno hacia el color de la habilidad (destello de activación)."""
    return destello(L, t, color)


def _hab_extra(clase, L, i):
    """Detalle propio de la animación «habilidad» (4 cuadros), encima del cuerpo ya contorneado."""
    p = PAL[clase]
    c = p['luz']
    if clase == 'rompehielos':                     # embestida: escarcha delante
        for k in range(i + 1):
            L.px(22 + k, 20 - k * 2, alfa(JUGADOR_BRILLO, 230 - k * 40))
            L.px(23 + k, 22 - k, alfa(JUGADOR, 200))
    elif clase == 'script_kiddie':                 # fork: ceros y unos saliendo de la mochila
        for k in range(i + 1):
            L.px(4 + (k * 3) % 5, 3 + k, alfa(c, 230))
            L.px(2 + k, 8 - k, alfa(JUGADOR, 200))
    elif clase == 'rootkit':                       # camuflaje: se deshace en tramas
        return fantasma(L, alfa(p['acento'][2], 255), 120 + i * 30, tramado=True) if i >= 2 else L
    elif clase == 'daemonista':                    # cron: procesos que salen del halo
        for k in range(3):
            a = math.radians(i * 40 + k * 120)
            x, y = 13 + math.cos(a) * (5 + i * 2), 6 + math.sin(a) * (2 + i)
            L.rect(int(x), int(y), int(x) + 1, int(y) + 1, alfa(c, 240))
    elif clase == 'phreaker':                      # tono 2600: anillos
        r = 4 + i * 3
        for a in range(0, 360, 18):
            L.px(13 + math.cos(math.radians(a)) * r, 14 + math.sin(math.radians(a)) * r * 0.7, alfa(c, 220 - i * 40))
    elif clase == 'artillera':                     # bombardeo: radio en alto con baliza naranja
        L.px(21, 3 + (i % 2), alfa(c, 255))
        L.px(22, 2, alfa(BLANCO, 200 if i % 2 else 80))
        for k in range(i):
            L.px(23 + k, 5 - k, alfa(c, 160))
    elif clase == 'ping':                          # 0 ms: esfera de reloj detenida
        r = 9
        for a in range(0, 360, 30):
            L.px(14 + math.cos(math.radians(a)) * r, 14 + math.sin(math.radians(a)) * r, alfa(c, 120 + i * 30))
        L.linea(14, 14, 14, 14 - 4, alfa(BLANCO, 220))
    elif clase == 'geometra':                      # chmod: rejilla de casillas en el suelo
        for x in range(2, 27, 3):
            if abs(x - 14) <= 3 + i * 3:
                L.px(x, 27, alfa(c, 230))
                L.px(x + 1, 27, alfa(c, 120))
    elif clase == 'overflow':                      # doble o nada: moneda al aire
        y = [14, 9, 5, 9][i]
        L.rect(21, y, 22, y + (1 if i % 2 else 0), alfa(p['acento'][3], 255))
        L.px(21, y - 1, alfa(BLANCO, 200))
    return L


# ================================================================ animaciones

CORRER_PD = [(3, 0), (1, 0), (0, -2), (-3, 0), (-1, 0), (0, -1)]
CORRER_BOB = [0, 1, -1, 0, 1, -1]
INFO = {  # fps, loop
    'quieto': (6, True), 'correr': (12, True), 'atacar': (14, False), 'dash': (16, False),
    'habilidad': (10, False), 'danado': (10, False), 'muerte': (10, False),
}


def animaciones(clase, arma):
    p = PAL[clase]
    fig = lambda **kw: figura(clase, arma, **kw)  # noqa: E731
    an = {'quieto': [fig(b=[0, 0, 1, 1][i], f=i, anim='quieto') for i in range(4)]}
    an['correr'] = [fig(b=CORRER_BOB[i], ln=1, pd=CORRER_PD[i], pt=CORRER_PD[(i + 3) % 6], f=i, anim='correr') for i in range(6)]
    an['atacar'] = [fig(b=1, ln=-1, br='atk0', pd=(1, 0), pt=(-1, 0), f=0, anim='atacar'),
                    fig(b=0, ln=1, br='atk1', pd=(2, 0), pt=(-2, 0), f=1, anim='atacar'),
                    fig(b=1, ln=1, br='atk2', pd=(2, 0), pt=(-2, 0), f=2, anim='atacar')]
    d = []
    for i in range(2):
        base = fig(b=1, ln=2, br='dash', pd=(1, -1), pt=(-3, -1), f=i, anim='dash')
        L = Lienzo(W, H)
        L.pegar(fantasma(base, p['luz'], 150, tramado=True), -[4, 6][i], 0)
        m = base.mascara()
        for y in (9 + i, 15, 20 - i):
            xs = np.nonzero(m[y])[0]
            if len(xs):
                for k in range([4, 7][i]):
                    L.px(xs[0] - 3 - k, y, alfa(claro(p['luz'], 0.4), 220 - k * 25))
        L.pegar(base)
        d.append(L)
    an['dash'] = d
    h = []
    for i in range(4):
        L = fig(b=[1, 0, 0, 1][i], ln=[0, -1, 1, 1][i], br='hab%d' % i, f=i, anim='habilidad', visor='brillo')
        if i == 1:
            L = _brillo(L, p['luz'], 0.25)
        h.append(_hab_extra(clase, L, i))
    an['habilidad'] = h
    golpe = fig(b=0, ln=-2, br='danado', pd=(-1, 0), pt=(-2, 0), visor='dolor', f=0, anim='danado')
    an['danado'] = [destello(golpe, 0.35)]
    caido = fig(b=2, ln=0, br='muerto', pd=(0, 0), pt=(-1, 0), visor='cerrado', f=0, anim='muerte')
    an['muerte'] = [destello(golpe, 0.65), cortes_glitch(golpe, [(6, 8, 2), (13, 14, -2), (19, 20, 1)]),
                    cortes_glitch(caido, [(9, 10, -1), (16, 17, 2)], color=p['luz'])] + \
                   [disolver(caido, k + 1, 5, p['luz'], bloque=2) for k in range(3)]
    return an


# ================================================================ retratos 96×96 (normal y «habla»)

def _r(h):
    return R(hx(h), 0.6, 0.45) if isinstance(h, str) else h


class RP:
    """Retrato: fondo transparente, busto con hombros abajo; luz desde arriba a la izquierda."""

    def __init__(s):
        s.L = Lienzo(96, 96)

    def elip(s, cx, cy, rx, ry, r):
        sombrear_vol(s.L, m_elipse(96, 96, cx, cy, rx, ry), r)

    def poli(s, pts, r, vol=True):
        m = m_poli(96, 96, pts)
        if vol:
            sombrear_vol(s.L, m, r)
        else:
            s.L.a[m] = r[2] if isinstance(r, list) else r

    def rect(s, x0, y0, x1, y1, c):
        s.L.rect(x0, y0, x1, y1, c)

    def lin(s, x0, y0, x1, y1, c, g=1):
        s.L.a[m_linea(96, 96, int(x0), int(y0), int(x1), int(y1), g)] = c

    def fin(s):
        s.L.contorno(CONTORNO)
        return s.L


def _onda(R_, x, y, ancho, color, habla, alto=3):
    """Boca/visor que «habla»: barra quieta o forma de onda."""
    for i in range(ancho):
        h = 0 if not habla else int(abs(math.sin(i * 0.9)) * alto)
        R_.rect(x + i, y - h, x + i, y + h, color)


def retrato(clase, habla):
    p = PAL[clase]
    R_ = RP()
    if clase == 'rompehielos':
        R_.poli([(4, 96), (8, 70), (30, 60), (66, 60), (88, 70), (92, 96)], p['cuerpo'])
        R_.elip(18, 70, 16, 13, p['acento']); R_.elip(78, 70, 16, 13, p['acento'])
        R_.poli([(28, 22), (68, 22), (74, 40), (72, 64), (24, 64), (22, 40)], p['cuerpo'])
        R_.poli([(40, 24), (56, 24), (48, 2)], p['acento'])
        R_.rect(30, 40, 66, 46, CONTORNO)
        _onda(R_, 33, 43, 30, JUGADOR_BRILLO if not habla else JUGADOR, habla, 2)
        R_.rect(44, 76, 52, 84, JUGADOR)
    elif clase == 'script_kiddie':
        R_.poli([(14, 96), (22, 74), (74, 74), (82, 96)], p['cuerpo'])
        R_.rect(40, 80, 56, 90, oscuro(p['cuerpo'][2], 0.3))
        R_.elip(48, 46, 28, 27, p['piel'])
        R_.elip(44, 24, 28, 12, p['oscuro'])
        R_.rect(6, 28, 22, 33, p['oscuro'][2])
        R_.rect(44, 40, 82, 52, p['metal'][1]); R_.rect(48, 43, 60, 49, JUGADOR); R_.rect(66, 43, 78, 49, JUGADOR)
        R_.elip(30, 50, 12, 15, p['acento']); R_.elip(30, 50, 6, 8, p['acento'][1:] + [BLANCO])
        _onda(R_, 54, 64, 16, oscuro(p['piel'][0], 0.3), habla, 3)
    elif clase == 'rootkit':
        R_.poli([(0, 96), (10, 66), (40, 58), (80, 64), (94, 96)], p['oscuro'])
        R_.poli([(30, 16), (70, 18), (82, 44), (76, 76), (30, 78), (20, 48), (4, 2)], p['cuerpo'])
        R_.poli([(48, 30), (76, 34), (74, 66), (46, 66)], [hx('030409')] * 4, vol=False)
        R_.rect(56, 46, 72, 48 if not habla else 50, p['luz'])
        R_.lin(30, 78, 76, 76, p['acento'][2], 2)
    elif clase == 'daemonista':
        R_.L.a[m_elipse(96, 96, 46, 26, 40, 10) & ~m_elipse(96, 96, 46, 26, 35, 6)] = alfa(p['acento'][1], 255)
        for i in range(3):
            a = math.radians(i * 120 + (30 if habla else 0))
            x, y = 46 + math.cos(a) * 38, 26 + math.sin(a) * 9
            R_.rect(int(x) - 2, int(y) - 2, int(x) + 2, int(y) + 2, p['acento'][3])
        R_.poli([(8, 96), (28, 66), (68, 66), (88, 96)], p['cuerpo'])
        R_.lin(48, 70, 48, 96, p['acento'][2], 2)
        R_.elip(48, 46, 20, 24, p['piel'])
        for (x0, y0, x1, y1) in ((36, 26, 20, 2), (60, 26, 74, 2)):
            R_.lin(x0, y0, x1, y1, p['acento'][2], 4)
        R_.rect(52, 42, 64, 45, p['acento'][3]); R_.rect(34, 42, 42, 45, p['acento'][3])
        _onda(R_, 40, 58, 16, p['acento'][1], habla, 2)
    elif clase == 'phreaker':
        R_.L.a[m_poli(96, 96, [(2, 10), (26, 22), (22, 54), (0, 42)])] = p['crema'][2]
        R_.lin(10, 30, 0, 4, p['metal'][3], 2)
        R_.poli([(10, 96), (24, 70), (72, 70), (86, 96)], p['cuerpo'])
        R_.elip(50, 50, 22, 22, p['crema'])
        R_.elip(48, 28, 26, 14, p['acento'])
        R_.elip(30, 12, 6, 6, p['acento'])
        R_.rect(54, 44, 72, 50, p['oscuro'][1]); R_.rect(60, 45, 66, 49, p['acento'][3])
        R_.elip(28, 52, 12, 14, p['metal']); R_.rect(26, 50, 30, 54, p['acento'][2])
        R_.lin(34, 62, 62, 68, p['metal'][1], 2)
        _onda(R_, 50, 62, 14, p['oscuro'][1], habla, 3)
    elif clase == 'artillera':
        R_.lin(16, 70, 0, 6, p['metal'][2], 10)
        R_.poli([(6, 96), (14, 70), (80, 70), (90, 96)], p['caqui'])
        for i in range(5):
            R_.rect(24 + i * 10, 78 + i * 3, 28 + i * 10, 82 + i * 3, p['acento'][2])
        R_.elip(48, 40, 30, 26, p['cuerpo'])
        R_.rect(14, 50, 82, 54, p['cuerpo'][0])
        R_.rect(40, 54, 76, 66, p['caqui'][1])
        R_.rect(42, 28, 74, 38, p['metal'][1]); R_.elip(50, 33, 6, 5, p['acento']); R_.elip(66, 33, 6, 5, p['acento'])
        _onda(R_, 46, 60, 24, p['caqui'][0], habla, 2)
    elif clase == 'ping':
        R_.lin(28, 64, 0, 70, p['acento'][2], 3); R_.lin(28, 68, 0, 78, BLANCO, 2)
        R_.poli([(12, 96), (26, 66), (70, 66), (84, 96)], p['cuerpo'])
        R_.lin(46, 66, 52, 96, p['acento'][2], 4)
        R_.poli([(40, 18), (4, 34), (40, 56)], p['acento'])
        R_.elip(54, 40, 26, 22, p['acento'])
        R_.lin(52, 18, 26, 14, p['acento'][1], 3)
        R_.rect(58, 36, 84, 46, p['oscuro'][1])
        _onda(R_, 60, 41, 22, BLANCO, habla, 3)
    elif clase == 'geometra':
        R_.poli([(4, 96), (8, 66), (86, 66), (92, 96)], p['cuerpo'])
        for i in range(6):
            x = 10 + i * 13
            R_.poli([(x, 94), (x + 6, 78), (x + 12, 94)], p['acento'], vol=False)
        R_.elip(48, 48, 20, 20, p['oscuro'])
        R_.rect(52, 46, 66, 50, p['acento'][3])
        R_.rect(28, 14, 68, 30, p['cuerpo'][1]); R_.rect(10, 30, 86, 34, p['oscuro'][2])
        R_.lin(86, 96, 86, 6, p['metal'][2], 3)
        R_.poli([(86, 0), (94, 8), (86, 16), (78, 8)], p['acento'])
        _onda(R_, 40, 60, 16, p['acento'][1], habla, 2)
    elif clase == 'overflow':
        R_.poli([(18, 96), (30, 66), (66, 66), (78, 96)], p['cuerpo'])
        R_.poli([(42, 66), (50, 96), (46, 66)], p['acento'], vol=False)
        R_.elip(48, 50, 16, 18, p['piel'])
        R_.rect(30, 2, 66, 30, p['cuerpo'][1]); R_.rect(30, 24, 66, 28, ROJO); R_.rect(22, 30, 74, 34, p['cuerpo'][0])
        R_.rect(54, 46, 58, 50, ROJO)
        _onda(R_, 40, 60, 18, p['acento'][2], habla, 2)
        if habla:
            R_.elip(84, 60, 5, 5, p['acento'])
    return R_.fin()
