"""Genera los iconos de mando PlayStation y los faltantes de Xbox (V2-2) en 16x16 y 32x32 con la paleta de paleta.py.

Uso:  python tools/arte/gen_mandos.py
Escribe los PNG en assets/ui/mandos/ y registra cada icono (16 y 32) en assets/sprites/manifiesto_mandos.json.
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from PIL import Image
from mundo_base import L, RAIZ, F35, texto, rel, guardar
from paleta import FONDO, PARED_2, TINTA, JUGADOR, PELIGRO, BITS, DATOS, RECOMPENSA, claro, oscuro, mezclar

MANIFIESTO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_mandos.json')
FONDO_MANDO = (14, 20, 48, 255)
MAGENTA_PS = (255, 111, 216, 255)

F_EXTRA = dict(F35)
F_EXTRA.update({
    'C': ["011", "100", "100", "100", "011"],
    'D': ["110", "101", "101", "101", "110"],
    'E': ["111", "100", "110", "100", "111"],
    'I': ["111", "010", "010", "010", "111"],
    'M': ["101", "111", "111", "101", "101"],
    'N': ["101", "111", "111", "111", "101"],
    'O': ["111", "101", "101", "101", "111"],
    'P': ["110", "101", "110", "100", "100"],
    'V': ["101", "101", "101", "101", "010"],
    'W': ["101", "101", "111", "111", "101"],
    '2': ["111", "001", "111", "100", "111"],
    '3': ["111", "001", "111", "001", "111"],
})


def _circulo_base(col):
    t = L(16, 16)
    t.circ(8, 8, 7, mezclar(PARED_2, col, 0.22))
    t.circ(8, 8, 6, mezclar(FONDO_MANDO, col, 0.14))
    t.anillo(8, 8, 5.4, 7, mezclar(PARED_2, col, 0.35), 180, 270)
    t.contorno()
    return t


def ps_cara(simbolo):
    col = {'cruz': BITS, 'circulo': PELIGRO, 'cuadrado': MAGENTA_PS, 'triangulo': RECOMPENSA}[simbolo]
    t = _circulo_base(col)
    if simbolo == 'cruz':
        t.linea(5, 5, 10, 10, col)
        t.linea(5, 10, 10, 5, col)
    elif simbolo == 'circulo':
        t.anillo(8, 8, 2.4, 4.0, col)
    elif simbolo == 'cuadrado':
        t.marco(5, 5, 10, 10, col)
    elif simbolo == 'triangulo':
        t.linea(8, 4, 4, 11, col)
        t.linea(8, 4, 11, 11, col)
        t.linea(4, 11, 11, 11, col)
    return t


def hombro(etiq, izq=True):
    t = L(16, 16)
    base = mezclar(PARED_2, TINTA, 0.22)
    if izq:
        t.poli([(1, 12), (1, 6), (5, 3), (14, 3), (14, 12)], base)
    else:
        t.poli([(14, 12), (14, 6), (10, 3), (1, 3), (1, 12)], base)
    t.bisel(claro(base, 0.35), oscuro(base, 0.4))
    texto(t, 4, 6, etiq, TINTA, fuente=F_EXTRA)
    t.contorno()
    return t


def gatillo_ps(etiq, izq=True):
    t = L(16, 16)
    base = mezclar(PARED_2, TINTA, 0.2)
    if izq:
        t.poli([(1, 15), (1, 5), (5, 1), (14, 1), (14, 15)], base)
    else:
        t.poli([(14, 15), (14, 5), (10, 1), (1, 1), (1, 15)], base)
    t.bisel(claro(base, 0.35), oscuro(base, 0.4))
    texto(t, 4, 6, etiq, TINTA, fuente=F_EXTRA)
    t.contorno()
    return t


def stick(etiq):
    t = _circulo_base(JUGADOR)
    t.anillo(8, 8, 4.6, 5.8, mezclar(PARED_2, JUGADOR, 0.4))
    texto(t, 4, 6, etiq, TINTA, fuente=F_EXTRA)
    return t


def dpad(dir_nombre):
    t = L(16, 16)
    base = mezclar(PARED_2, TINTA, 0.16)
    t.rect(6, 1, 9, 14, base)
    t.rect(1, 6, 14, 9, base)
    t.bisel(claro(base, 0.25), oscuro(base, 0.4))
    c = JUGADOR
    if dir_nombre == 'arriba':
        t.rect(6, 2, 9, 5, c)
    elif dir_nombre == 'abajo':
        t.rect(6, 10, 9, 13, c)
    elif dir_nombre == 'izq':
        t.rect(2, 6, 5, 9, c)
    elif dir_nombre == 'der':
        t.rect(10, 6, 13, 9, c)
    t.contorno()
    return t


def capsula_ps(tipo):
    t = L(16, 16)
    base = mezclar(PARED_2, TINTA, 0.2)
    t.rect(4, 2, 11, 13, base)
    t.bisel(claro(base, 0.35), oscuro(base, 0.4))
    if tipo == 'create':
        t.set(5, 5, JUGADOR); t.set(7, 4, JUGADOR); t.set(10, 5, JUGADOR)
        t.rect(6, 7, 9, 10, TINTA)
    elif tipo == 'options':
        for y in (5, 7, 9, 11):
            t.rect(5, y, 10, y, TINTA)
    t.contorno()
    return t


def touchpad():
    t = L(16, 16)
    base = mezclar(PARED_2, JUGADOR, 0.18)
    t.rect(1, 3, 14, 12, base)
    t.bisel(claro(base, 0.35), oscuro(base, 0.4))
    t.rect(3, 4, 12, 4, JUGADOR)
    for y in (6, 8, 10):
        for x in (4, 7, 10):
            t.set(x, y, TINTA)
    t.contorno()
    return t


def boton_ps():
    t = _circulo_base(JUGADOR)
    texto(t, 4, 6, 'PS', JUGADOR, fuente=F_EXTRA)
    return t


def boton_view():
    t = _circulo_base(TINTA)
    t.marco(4, 5, 9, 10, TINTA)
    t.marco(6, 7, 11, 12, JUGADOR)
    return t


def boton_menu():
    t = _circulo_base(TINTA)
    for y in (5, 7, 9):
        t.rect(5, y, 10, y, TINTA)
    return t


def stick_dir(lado, dir_nombre):
    """V2.1: stick analógico inclinado hacia una dirección (L o R en el centro y una flecha en el borde)."""
    t = _circulo_base(JUGADOR)
    texto(t, 6, 5, lado, TINTA, fuente=F_EXTRA)
    c = JUGADOR
    if dir_nombre == 'arriba':
        t.poli([(8, 0), (5, 3), (10, 3)], c)
    elif dir_nombre == 'abajo':
        t.poli([(8, 15), (5, 12), (10, 12)], c)
    elif dir_nombre == 'izq':
        t.poli([(0, 8), (3, 5), (3, 10)], c)
    elif dir_nombre == 'der':
        t.poli([(15, 8), (12, 5), (12, 10)], c)
    return t


def construir_iconos():
    items = {
        'ps_cruz': ps_cara('cruz'),
        'ps_circulo': ps_cara('circulo'),
        'ps_cuadrado': ps_cara('cuadrado'),
        'ps_triangulo': ps_cara('triangulo'),
        'ps_l1': hombro('L1', True),
        'ps_r1': hombro('R1', False),
        'ps_l2': gatillo_ps('L2', True),
        'ps_r2': gatillo_ps('R2', False),
        'ps_l3': stick('L3'),
        'ps_r3': stick('R3'),
        'ps_dpad_arriba': dpad('arriba'),
        'ps_dpad_abajo': dpad('abajo'),
        'ps_dpad_izq': dpad('izq'),
        'ps_dpad_der': dpad('der'),
        'ps_create': capsula_ps('create'),
        'ps_options': capsula_ps('options'),
        'ps_touchpad': touchpad(),
        'ps_ps': boton_ps(),
        'xbox_lb': hombro('LB', True),
        'xbox_rb': hombro('RB', False),
        'xbox_ls': stick('LS'),
        'xbox_rs': stick('RS'),
        'xbox_dpad_arriba': dpad('arriba'),
        'xbox_dpad_abajo': dpad('abajo'),
        'xbox_dpad_izq': dpad('izq'),
        'xbox_dpad_der': dpad('der'),
        'xbox_view': boton_view(),
        'xbox_menu': boton_menu(),
    }
    for familia in ('ps', 'xbox'):
        for lado, sufijo in (('L', 'ls'), ('R', 'rs')):
            for d in ('arriba', 'abajo', 'izq', 'der'):
                items[f'{familia}_{sufijo}_{d}'] = stick_dir(lado, d)
    return items


def main():
    iconos = construir_iconos()
    datos = {
        'version': 1,
        'generador': 'tools/arte/gen_mandos.py',
        'escala_motor': 3,
        'filtro': 'nearest',
        'notas': 'Iconos de mandos PlayStation y Xbox faltantes (V2-2) en 16x16 y 32x32.',
        'sprites': {},
        'retratos': {},
        'iconos': {'mandos': {}},
        'atlas': {},
        'ui': {},
    }
    for nombre, lienzo in iconos.items():
        im16 = lienzo.img()
        im32 = im16.resize((32, 32), Image.NEAREST)
        p16 = guardar(im16, 'assets', 'ui', 'mandos', f'{nombre}_16.png')
        p32 = guardar(im32, 'assets', 'ui', 'mandos', f'{nombre}_32.png')
        r16 = rel(p16)
        r32 = rel(p32)
        datos['ui'][nombre] = {'ruta': r16, 'ancho': 16, 'alto': 16}
        datos['ui'][f'{nombre}_32'] = {'ruta': r32, 'ancho': 32, 'alto': 32}
        datos['iconos']['mandos'][nombre] = {'16': r16, '32': r32}
    with open(MANIFIESTO, 'w', encoding='utf-8') as fh:
        json.dump(datos, fh, ensure_ascii=False, indent=1)
    print(f'mandos ok: {len(iconos)} iconos (16 y 32) -> {MANIFIESTO}')


if __name__ == '__main__':
    main()
