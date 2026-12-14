"""Arte que faltaba tras la fase 4 (fase 4B), 100 % por código con la paleta de paleta.py y docs/ESTILO.md:
puesto del armario (Plaza del hub), interruptor de Sobrecarga (Sótano), trono de la cinemática final y retrato de SISTEMA.

Uso:  python tools/arte/gen_extra.py [--hojas CARPETA]
  - Escribe las tiras en assets/sprites/expansion/extra/, el retrato en assets/retratos/ y su manifiesto en
    assets/sprites/manifiesto_extra.json (lo lee src/arte/arte.gd como los otros tres).
  - --hojas: además guarda una hoja de contacto ampliada para revisión, fuera de assets.
No modifica los generadores ni los manifiestos anteriores; solo importa sus utilidades (exp_base, pers_retratos).
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from exp_base import *  # noqa: E402,F401,F403
from pers_retratos import montar, capa, poli, elip  # noqa: E402

MANIFIESTO_EXTRA = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_extra.json')
S = 96
ORO = R(DATOS, 0.6, 0.55)
ROJO = R(PELIGRO, 0.62, 0.45)


class ManExtra(Man):
    """Mismo formato que el manifiesto de la expansión, en su propio archivo."""

    def __init__(s):
        super().__init__()
        s.d['generador'] = 'tools/arte/gen_extra.py'
        s.d['notas'] = ('Arte que faltaba (fase 4B): armario y Sobrecarga del hub, trono de la cinemática final y retrato '
                        'de SISTEMA. Mismo formato que manifiesto_expansion.json.')

    def escribir(s):
        with open(MANIFIESTO_EXTRA, 'w', encoding='utf-8') as fh:
            json.dump(s.d, fh, ensure_ascii=False, indent=1)


# ================================================================ armario de la Plaza 24×32 (colores de visor y estela)
def armario(f):
    L = Lienzo(24, 32)
    c = Lienzo(24, 32)
    # cuerpo metálico con dos puertas, la derecha entreabierta
    caja_sombreada(c, 1, 2, 22, 30, METAL_OSC, fondo=1)
    c.rect(2, 1, 21, 2, METAL[2]); c.rect(2, 1, 21, 1, METAL[3])
    c.rect(11, 4, 12, 29, METAL_OSC[0])
    # interior de la puerta abierta: perchas con capuchas de colores (los colores de visor elegibles)
    c.rect(13, 4, 21, 29, mezclar(FONDO, PARED_1, 0.5))
    c.rect(13, 6, 21, 6, METAL[2])
    for i, col in enumerate((JUGADOR, RECOMPENSA, MAGENTA, AMBAR)):
        x = 14 + i * 2
        c.px(x, 7, METAL[3])
        c.rect(x - 0 if i else x, 8, x + 1, 15 + (i % 2) * 2, oscuro(col, 0.35))
        c.px(x, 8, col); c.px(x + 1, 9, claro(col, 0.3))
    # puerta izquierda cerrada: rejilla de ventilación y placa con un visor pintado
    for y in range(6, 12, 2):
        c.rect(4, y, 9, y, METAL_OSC[0])
    c.rect(4, 15, 9, 19, PANEL)
    c.rect(5, 17, 8, 17, JUGADOR if f == 0 else JUGADOR_BRILLO)
    c.px(5, 16, oscuro(JUGADOR, 0.4)); c.px(8, 16, oscuro(JUGADOR, 0.4))
    # tirador y patas
    c.px(10, 20, METAL[3]); c.px(10, 21, METAL[2])
    c.rect(2, 30, 4, 31, METAL_OSC[0]); c.rect(19, 30, 21, 31, METAL_OSC[0])
    # cajón inferior con botas
    c.rect(13, 24, 21, 24, METAL[1])
    c.rect(14, 26, 16, 28, oscuro(AVISO, 0.45)); c.rect(18, 26, 20, 28, oscuro(AVISO, 0.45))
    c.contorno()
    L.pegar(c)
    # brillo del neón interior (parpadea)
    if f == 1:
        L.px(21, 5, JUGADOR_BRILLO)
    return L


# ================================================================ interruptor de Sobrecarga 16×32 (palanca y piloto)
def sobrecarga(activa, f):
    L = Lienzo(16, 32)
    c = Lienzo(16, 32)
    col = PELIGRO if activa else COMUN
    # pedestal
    caja_sombreada(c, 2, 20, 13, 31, METAL_OSC, fondo=1)
    c.rect(3, 22, 12, 22, METAL[2])
    # bandas de advertencia
    for x in range(3, 13):
        c.px(x, 26, AVISO if (x // 2) % 2 == 0 else FONDO)
        c.px(x, 27, AVISO if ((x + 1) // 2) % 2 == 0 else FONDO)
    # cuadro con la palanca
    caja_sombreada(c, 1, 6, 14, 19, METAL_OSC, fondo=1)
    c.rect(3, 8, 12, 17, PANEL)
    c.rect(7, 9, 8, 16, FONDO)                       # ranura
    if activa:
        c.rect(5, 9, 10, 10, ROJO[2]); c.rect(5, 9, 10, 9, ROJO[3])
        c.rect(7, 11, 8, 12, METAL[2])
    else:
        c.rect(5, 15, 10, 16, METAL[2]); c.rect(5, 15, 10, 15, METAL[3])
        c.rect(7, 13, 8, 14, METAL[1])
    # piloto arriba
    c.rect(6, 2, 9, 5, METAL_OSC[1])
    c.rect(7, 3, 8, 4, col if (activa and f == 0) or not activa else oscuro(col, 0.4))
    c.contorno()
    L.pegar(c)
    if activa and f == 0:
        L.px(7, 1, alfa(PELIGRO, 170)); L.px(8, 1, alfa(PELIGRO, 170))
        L.px(5, 3, alfa(PELIGRO, 120)); L.px(10, 3, alfa(PELIGRO, 120))
    return L


# ================================================================ trono del ARCONTE 48×48 (cinemática final)
def trono(f):
    L = Lienzo(48, 48)
    c = Lienzo(48, 48)
    blanco = R(CREMA, 0.62, 0.35)
    # escalones
    caja_sombreada(c, 2, 41, 45, 47, METAL_OSC, fondo=1)
    caja_sombreada(c, 6, 36, 41, 41, METAL_OSC, fondo=1)
    c.rect(3, 42, 44, 42, METAL[2]); c.rect(7, 37, 40, 37, METAL[2])
    # respaldo alto en punta, de placas blanco-ámbar con circuitos
    resp = m_poli(48, 48, [(12, 30), (12, 9), (24, 1), (35, 9), (35, 30)])
    sombrear(c, resp, blanco, luz=1, sombra=1, fondo=1)
    for (x0, y0, x1, y1) in ((24, 5, 24, 26), (17, 12, 24, 12), (24, 17, 31, 17), (18, 22, 24, 22)):
        c.linea(x0, y0, x1, y1, AMBAR)
    for (x, y) in ((17, 12), (31, 17), (18, 22)):
        c.px(x, y, claro(AMBAR, 0.4))
    # núcleo: el ojo del sistema en el respaldo
    c.a[m_elipse(48, 48, 24, 9, 3, 3)] = FONDO
    c.a[m_elipse(48, 48, 24, 9, 2, 2)] = AMBAR if f == 0 else claro(AMBAR, 0.5)
    c.px(23, 8, TINTA)
    # brazos y asiento
    caja_sombreada(c, 8, 26, 14, 36, blanco, fondo=1)
    caja_sombreada(c, 33, 26, 39, 36, blanco, fondo=1)
    caja_sombreada(c, 13, 29, 34, 35, METAL, fondo=1)
    c.rect(14, 29, 33, 29, METAL[3])
    # cables que bajan del respaldo a los escalones
    for (x, sgn) in ((10, -1), (37, 1)):
        for y in range(30, 41):
            c.px(x + sgn * ((y - 30) // 4), y, oscuro(AMBAR, 0.5) if y % 3 else AMBAR)
    c.contorno()
    L.pegar(c)
    # halo que late
    if f == 1:
        for (x, y) in ((24, 0), (19, 3), (29, 3), (14, 8), (34, 8)):
            L.px(x, y, alfa(CREMA, 180))
    return L


# ================================================================ retrato de SISTEMA 96×96 (fondo liso #141a33, acento tinta)
def r_sistema(habla):
    torre = capa()
    # monolito de servidores en 3/4 que llena el busto
    frente = poli([(18, 22), (70, 22), (70, 96), (18, 96)])
    lado = poli([(70, 22), (84, 14), (84, 96), (70, 96)])
    tapa = poli([(18, 22), (32, 14), (84, 14), (70, 22)])
    sombrear_vol(torre, frente, METAL_OSC, foco=(-0.6, -0.7))
    torre.a[lado] = METAL_OSC[0]
    torre.a[tapa] = METAL[2]
    for y in range(28, 96, 8):                         # bahías con pilotos
        torre.linea(20, y, 68, y, METAL_OSC[0])
        for k, x in enumerate(range(22, 34, 3)):
            torre.px(x, y + 3, (RECOMPENSA, BITS, TINTA, JUGADOR)[(k + y // 8) % 4] if (k + y) % 3 else METAL_OSC[1])
    for y in range(20, 96, 6):
        torre.linea(72, y + (84 - 72) // 6, 82, y, METAL_OSC[1])
    torre.contorno()
    # el ojo: lente blanca con anillos de datos
    ojo = capa()
    ojo.a[elip(48, 50, 17, 17)] = FONDO
    ojo.a[elip(48, 50, 15, 15)] = mezclar(PARED_1, TINTA, 0.12)
    ojo.a[elip(48, 50, 11, 11)] = mezclar(PARED_2, TINTA, 0.3)
    ojo.a[elip(48, 50, 7, 7)] = TINTA
    ojo.a[elip(49, 50, 3, 3)] = FONDO
    ojo.px(45, 47, TINTA); ojo.px(46, 46, TINTA)
    for ang in range(0, 360, 30):                      # marcas del anillo exterior
        import math
        x = 48 + round(math.cos(math.radians(ang)) * 13)
        y = 50 + round(math.sin(math.radians(ang)) * 13)
        ojo.px(x, y, TINTA if ang % 90 else claro(BITS, 0.3))
    ojo.contorno()
    capas = [torre, ojo]
    # boca: ecualizador al hablar, línea quieta si no
    voz = capa()
    if habla:
        for i, h in enumerate((2, 5, 8, 4, 9, 6, 3, 7, 4, 2)):
            x = 34 + i * 3
            voz.rect(x, 80 - h, x + 1, 80, TINTA if h > 5 else claro(BITS, 0.4))
    else:
        voz.linea(34, 79, 62, 79, mezclar(TINTA, COMUN, 0.5))
    capas.append(voz)
    L = montar(capas)
    # líneas de escaneo sobre todo el retrato
    for y in range(0, S, 3):
        for x in range(S):
            r, g, b, a = L.get(x, y)
            L.px(x, y, (max(0, r - 10), max(0, g - 10), max(0, b - 8), a))
    return L


def generar(M):
    M.anim('armario', 'default', [armario(0), armario(0), armario(0), armario(1)], 3, True, 'extra', cat='extra')
    M.anim('sobrecarga', 'apagada', [sobrecarga(False, 0)], 1, False, 'extra', cat='extra')
    M.anim('sobrecarga', 'activa', [sobrecarga(True, 0), sobrecarga(True, 1)], 4, True, 'extra', cat='extra')
    M.anim('trono', 'default', [trono(0), trono(0), trono(1)], 3, True, 'extra', cat='extra')
    a, b = r_sistema(False), r_sistema(True)
    pa, pb = os.path.join(DIR_RET, 'sistema.png'), os.path.join(DIR_RET, 'sistema_habla.png')
    guardar_png(a, pa)
    guardar_png(b, pb)
    M.d['retratos']['sistema'] = {'normal': res(pa), 'habla': res(pb), 'ancho': 96, 'alto': 96}
    M.ver('retratos', 'sistema', [a, b])


def main():
    hojas = None
    if '--hojas' in sys.argv:
        hojas = sys.argv[sys.argv.index('--hojas') + 1]
    M = ManExtra()
    generar(M)
    M.escribir()
    if hojas:
        M.hojas_contacto(hojas)
    print('sprites: %d, retratos: %d -> %s' % (len(M.d['sprites']), len(M.d['retratos']), MANIFIESTO_EXTRA))


if __name__ == '__main__':
    main()
