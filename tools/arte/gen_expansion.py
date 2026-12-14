"""Genera todo el arte de la EXPANSIÓN "Recorrer y descubrir" (GDD §14), 100 % por código, píxel a píxel.

Uso:  python tools/arte/gen_expansion.py [--hojas CARPETA] [--solo null,npcs,objetos,iconos,hub,ui]
  - Escribe en assets/sprites/expansion/ (tiras PNG), assets/retratos/ (solo retratos nuevos)
    y assets/sprites/manifiesto_expansion.json.
  - --hojas: además guarda hojas de contacto ampliadas (×6 / ×4 / ×3) para revisión, fuera de assets.
Módulos: exp_base (utilidades + manifiesto), exp_null (armas y FX), exp_npcs (NPCs escondidos, gato, retratos),
exp_objetos (objetos de sala), exp_iconos (iconos 16/32), exp_hub (atlas extra del hub), exp_ui (UI del mapa y archivo).
No modifica los generadores base (pers_*.py, mundo_*.py); solo importa sus funciones.
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from exp_base import *  # noqa: E402,F401,F403


def gen_null(M):
    import exp_null as EN
    for vid in EN.VARIANTES:
        an = EN.animaciones(vid)
        for nombre, frames in an.items():
            fps, loop = EN.INFO[nombre]
            M.anim(vid, nombre, frames, fps, loop, 'personajes/' + vid, tipo='jugador', archivo=nombre + '.png',
                   cat='null')
        M.d['sprites'][vid]['sombra'] = 'res://assets/sprites/personajes/sombra_16.png'
        M.d['sprites'][vid]['clase'] = EN.VARIANTES[vid][0]
    for fid, frames, fps, loop, origen, nota in EN.FX:
        M.anim(fid, 'default', frames, fps, loop, 'fx', tipo='fx', extra={'origen': origen, 'nota': nota} if nota
               else {'origen': origen}, cat='fx')
    for fid, anims in EN.FX_MULTI.items():
        for nombre, (frames, fps, loop) in anims.items():
            M.anim(fid, nombre, frames, fps, loop, 'fx', tipo='fx', cat='fx')


SECCIONES = [('null', gen_null)]


def _opcional(nombre, mod):
    def f(M):
        m = __import__(mod)
        m.generar(M)
    SECCIONES.append((nombre, f))


for _n, _m in (('npcs', 'exp_npcs'), ('objetos', 'exp_objetos'), ('iconos', 'exp_iconos'), ('hub', 'exp_hub'),
               ('ui', 'exp_ui')):
    if os.path.exists(os.path.join(AQUI, _m + '.py')):
        _opcional(_n, _m)


def main():
    hojas = None
    if '--hojas' in sys.argv:
        hojas = sys.argv[sys.argv.index('--hojas') + 1]
    solo = None
    if '--solo' in sys.argv:
        solo = sys.argv[sys.argv.index('--solo') + 1].split(',')
    M = Man()
    if solo:   # conservar lo ya generado de otras secciones en el manifiesto
        import json
        if os.path.exists(MANIFIESTO):
            with open(MANIFIESTO, encoding='utf-8') as fh:
                viejo = json.load(fh)
            for k in ('sprites', 'retratos', 'iconos', 'atlas', 'ui'):
                M.d[k].update(viejo.get(k, {}))
    for nombre, fn in SECCIONES:
        if solo and nombre not in solo:
            continue
        fn(M)
    M.escribir()
    if hojas:
        M.hojas_contacto(hojas)
    n_png = sum(len(s['animaciones']) for s in M.d['sprites'].values())
    n_ico = sum(len(g) for g in M.d['iconos'].values())
    print('sprites: %d (%d tiras), retratos: %d, iconos: %d (x2 tamaños), atlas: %d, ui: %d -> %s' % (
        len(M.d['sprites']), n_png, len(M.d['retratos']), n_ico, len(M.d['atlas']), len(M.d['ui']), MANIFIESTO))


if __name__ == '__main__':
    main()
