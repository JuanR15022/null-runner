"""Genera todo el arte de personajes de NULL//RUNNER (100 % por código, píxel a píxel).

Uso:  python tools/arte/gen_personajes.py [--hojas CARPETA]
  - Escribe tiras PNG en assets/sprites/personajes/<id>/<anim>.png
  - Retratos en assets/retratos/<id>.png y <id>_habla.png
  - Sombras en assets/sprites/personajes/sombra_<n>.png
  - Manifiesto en assets/sprites/manifiesto_personajes.json
  - --hojas: además guarda hojas de contacto ×6 para revisión (fuera de assets).
Módulos: pers_base (utilidades), pers_null, pers_enemigos, pers_jefes, pers_npcs, pers_retratos.
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from pers_base import *  # noqa: E402,F401,F403
import pers_null  # noqa: E402
import pers_enemigos  # noqa: E402
import pers_jefes  # noqa: E402
import pers_npcs  # noqa: E402
import pers_retratos  # noqa: E402

RAIZ = os.path.normpath(os.path.join(AQUI, '..', '..'))
DIR_PERS = os.path.join(RAIZ, 'assets', 'sprites', 'personajes')
DIR_RET = os.path.join(RAIZ, 'assets', 'retratos')
MANIFIESTO = os.path.join(RAIZ, 'assets', 'sprites', 'manifiesto_personajes.json')


def res(ruta):
    return 'res://' + os.path.relpath(ruta, RAIZ).replace('\\', '/')


def pivote(L):
    """Centro inferior de lo opaco (los pies / la base): punto de anclaje sugerido."""
    m = L.mascara()
    ys, xs = np.nonzero(m)
    return [int(round((xs.min() + xs.max()) / 2)), int(ys.max())]


def sombra(n):
    h = max(4, int(round(n * 0.375)))
    L = Lienzo(n, h)
    fuera = m_elipse(n, h, n / 2, h / 2, n / 2, h / 2)
    dentro = m_elipse(n, h, n / 2, h / 2, n / 2 - max(1, n // 12), h / 2 - max(1, h // 6))
    L.a[fuera] = alfa(FONDO, 90)
    L.a[dentro] = alfa(FONDO, 140)
    return L


SOMBRA_DE = {
    'null_rompehielos': 16, 'null_script_kiddie': 16, 'null_rootkit': 16,
    'escaner': 16, 'centinela': 16, 'cuarentena': 24, 'gusano': 24, 'gusanito': 16, 'cortafuegos': 24,
    'encriptador': 16, 'espejo': 16, 'daemon': 16, 'guardia_kernel': 32, 'glitch': 16,
    'cerbero_3': 64, 'cerbero_2': 64, 'cerbero_1': 64, 'archivista': 32, 'arconte': 64,
    'eco': 16, 'parche': 24, 'luci': 24, 'bit': 16,
}


def main():
    hojas = None
    if '--hojas' in sys.argv:
        hojas = sys.argv[sys.argv.index('--hojas') + 1]
    man = {
        'version': 1,
        'generador': 'tools/arte/gen_personajes.py',
        'notas': ('Tiras horizontales RGBA, fotogramas del mismo tamaño, fondo transparente. Personajes miran a la '
                  'DERECHA (voltear con flip_h). Mostrar ×3 con filtro nearest. "pivote" = centro inferior '
                  '(pies/base) en píxeles del fotograma, medido en el primer fotograma de la animación base. '
                  'Cuerpos de enemigos en grises azulados neutros + acento rojo/naranja: se pueden teñir por zona '
                  'con modulate. "sombra" = sombra sugerida (dibujar debajo, centrada en el pivote).'),
        'sprites': {}, 'retratos': {}, 'sombras': {},
    }
    revision = {'jugador': [], 'enemigos': [], 'jefes': [], 'npcs': []}

    def registrar(sid, tipo, an, info, w, h, base):
        ent = {'tipo': tipo, 'ruta': res(os.path.join(DIR_PERS, sid)) + '/', 'ancho': w, 'alto': h,
               'pivote': pivote(an[base][0]), 'sombra': res(os.path.join(DIR_PERS, 'sombra_%d.png' % SOMBRA_DE[sid])),
               'animaciones': {}}
        for nombre, frames in an.items():
            ruta = os.path.join(DIR_PERS, sid, nombre + '.png')
            guardar_tira(frames, ruta)
            fps, loop = info[nombre]
            ent['animaciones'][nombre] = {'archivo': res(ruta), 'fila': 0, 'fotogramas': len(frames),
                                          'fps': fps, 'loop': loop}
            assert all(f.w == w and f.h == h for f in frames), (sid, nombre)
        man['sprites'][sid] = ent
        revision[{'jugador': 'jugador', 'enemigo': 'enemigos', 'jefe': 'jefes', 'npc': 'npcs'}[tipo]].append(
            (sid, [f for fr in an.values() for f in fr]))

    for clase in pers_null.CLASES:
        an = pers_null.animaciones(clase)
        registrar('null_' + clase, 'jugador', an, pers_null.INFO, 24, 24, 'quieto')
    for eid, (fn, w) in pers_enemigos.ENEMIGOS.items():
        registrar(eid, 'enemigo', pers_enemigos.animaciones(eid), pers_enemigos.INFO, w, w, 'mover')
    for jid in pers_jefes.JEFES:
        registrar(jid, 'jefe', pers_jefes.animaciones(jid), pers_jefes.INFO, 64, 64, 'quieto')
    for nid, (fn, w, h) in pers_npcs.NPCS.items():
        registrar(nid, 'npc', pers_npcs.animaciones(nid), pers_npcs.INFO, w, h, 'quieto')

    os.makedirs(DIR_RET, exist_ok=True)
    rets = []
    for rid, fn in pers_retratos.RETRATOS.items():
        a, b = fn(False), fn(True)
        pa, pb = os.path.join(DIR_RET, rid + '.png'), os.path.join(DIR_RET, rid + '_habla.png')
        a.img().save(pa)
        b.img().save(pb)
        man['retratos'][rid] = {'normal': res(pa), 'habla': res(pb), 'ancho': 96, 'alto': 96}
        rets.append((rid, [a, b]))

    for n in (16, 24, 32, 64):
        L = sombra(n)
        p = os.path.join(DIR_PERS, 'sombra_%d.png' % n)
        os.makedirs(DIR_PERS, exist_ok=True)
        L.img().save(p)
        man['sombras'][str(n)] = {'archivo': res(p), 'ancho': L.w, 'alto': L.h}

    with open(MANIFIESTO, 'w', encoding='utf-8') as fh:
        json.dump(man, fh, ensure_ascii=False, indent=1)

    if hojas:
        for k, filas in revision.items():
            esc = 3 if k == 'jefes' else 6
            hoja_contacto(filas, os.path.join(hojas, 'hoja_%s.png' % k), escala=esc)
        hoja_contacto(rets, os.path.join(hojas, 'hoja_retratos.png'), escala=3)
    n_spr = len(man['sprites'])
    n_png = sum(len(s['animaciones']) for s in man['sprites'].values())
    print('Sprites: %d (%d tiras), retratos: %d (+habla), sombras: 4 -> %s' % (n_spr, n_png, len(rets), MANIFIESTO))


if __name__ == '__main__':
    main()
