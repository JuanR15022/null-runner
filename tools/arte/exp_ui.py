"""UI de la expansión: panel 9-patch del mapa de sector (plano técnico), conectores del mapa, marcador 'estás aquí',
marco de página del Archivo, sello COMPLETADO y medalla de logro. Estilo de docs/ESTILO.md: paneles #0e1430,
borde de 1-2 px del color de acento, esquinas cortadas a 45°."""
from exp_base import *  # noqa: F401,F403

DIR_UI = os.path.join(DIR_EXP, 'ui')


def _L(w, h):
    return Lienzo(w, h)


def _corte(L, w, h, k, c=(0, 0, 0, 0)):
    """Borra las esquinas a 45° (k px)."""
    for y in range(k):
        for x in range(k - y):
            for (xx, yy) in ((x, y), (w - 1 - x, y), (x, h - 1 - y), (w - 1 - x, h - 1 - y)):
                L.px(xx, yy, c) if c[3] else L.borrar(xx, yy)


def panel_mapa():
    """48×48, 9-patch [12,12,12,12]: plano técnico (rejilla fina cada 4 px, gruesa cada 12), borde cian con marcas."""
    w = h = 48
    L = _L(w, h)
    L.rect(0, 0, w - 1, h - 1, PANEL)
    fina, gruesa = mezclar(PANEL, AZUL, 0.18), mezclar(PANEL, JUGADOR, 0.22)
    for i in range(0, w, 4):
        for j in range(h):
            L.px(i, j, fina); L.px(j, i, fina)
    for i in (12, 24, 36):
        for j in range(h):
            L.px(i, j, gruesa); L.px(j, i, gruesa)
    # borde doble con esquinas cortadas
    k = 6
    for t, col in ((0, JUGADOR), (2, oscuro(JUGADOR, 0.45))):
        for x in range(k, w - k):
            L.px(x, t, col); L.px(x, h - 1 - t, col if t else oscuro(JUGADOR, 0.25))
        for y in range(k, h - k):
            L.px(t, y, col); L.px(w - 1 - t, y, col if t else oscuro(JUGADOR, 0.25))
        for d in range(k + 1):
            for (x, y) in ((k - d + t, d + t), (w - 1 - k + d - t, d + t), (k - d + t, h - 1 - d - t), (w - 1 - k + d - t, h - 1 - d - t)):
                if t == 0 or d < k - 1:
                    L.px(x, y, col)
    _corte(L, w, h, k)
    # marcas de cota en las esquinas (estilo plano)
    for (x, y) in ((8, 4), (w - 9, 4), (8, h - 5), (w - 9, h - 5)):
        L.px(x, y, JUGADOR_BRILLO)
    for (x0, y0, dx, dy) in ((4, 9, 1, 0), (w - 5, 9, -1, 0)):
        for k2 in range(3):
            L.px(x0 + dx * k2, y0, JUGADOR)
    return L


def conector(tipo, activo):
    """16×16: h (horizontal), sube (diagonal abajo-izq -> arriba-der), baja (arriba-izq -> abajo-der), v (vertical).
    activo = camino recorrido/accesible (cian brillante); inactivo = punteado gris."""
    L = _L(16, 16)
    pts = {'h': [(x, 7) for x in range(16)], 'v': [(7, y) for y in range(16)],
           'sube': [(x, 15 - x) for x in range(16)], 'baja': [(x, x) for x in range(16)]}[tipo]
    for i, (x, y) in enumerate(pts):
        if activo:
            L.px(x, y, JUGADOR)
            if tipo == 'h':
                L.px(x, y + 1, oscuro(JUGADOR, 0.45))
            elif tipo == 'v':
                L.px(x + 1, y, oscuro(JUGADOR, 0.45))
            else:
                L.px(x + 1, y, oscuro(JUGADOR, 0.45))
            if i % 8 == 4:
                L.px(x, y, JUGADOR_BRILLO)
        else:
            if i % 3 != 2:
                L.px(x, y, mezclar(PARED_2, COMUN, 0.45))
    return L


def estas_aqui(f):
    """Marcador 16×16 (2f): pin con la cabeza de NULL que rebota sobre el nodo."""
    L = _L(16, 16)
    c = _L(16, 16)
    dy = [0, -1][f]
    m = m_elipse(16, 16, 8, 6 + dy, 5, 5) | m_poli(16, 16, [(4, 8 + dy), (12, 8 + dy), (8, 14 + dy)])
    sombrear(c, m, CIAN, luz=1, sombra=1)
    c.a[m_elipse(16, 16, 8, 6 + dy, 3, 3)] = PARED_1
    c.rect(7, 5 + dy, 10, 5 + dy, JUGADOR_BRILLO)
    c.px(10, 5 + dy, TINTA)
    c.contorno()
    L.pegar(c)
    # sombra/anillo en el suelo
    for x in range(5, 11):
        L.px(x, 15, alfa(JUGADOR, 160 if f == 0 else 90))
    return L


def marco_pagina():
    """48×48, 9-patch [12,12,12,12]: página holográfica del Archivo (magenta), con lomo de encuadernación a la izquierda."""
    w = h = 48
    L = _L(w, h)
    papel = mezclar(PANEL, MAGENTA, 0.07)
    L.rect(0, 0, w - 1, h - 1, papel)
    for y in range(14, h - 6, 4):
        for x in range(14, w - 6):
            L.px(x, y, mezclar(papel, MAGENTA, 0.12))
    # borde
    for x in range(w):
        L.px(x, 0, MAGENTA); L.px(x, h - 1, oscuro(MAGENTA, 0.45)); L.px(x, 1, oscuro(MAGENTA, 0.6))
    for y in range(h):
        L.px(w - 1, y, oscuro(MAGENTA, 0.45))
    # lomo con anillas
    L.rect(0, 0, 7, h - 1, mezclar(PANEL, VIOLETA, 0.35))
    L.rect(0, 0, 0, h - 1, VIOLETA); L.rect(7, 0, 7, h - 1, oscuro(VIOLETA, 0.4))
    for y in range(4, h - 2, 6):
        L.rect(5, y, 9, y + 1, mezclar(COMUN, TINTA, 0.3)); L.px(5, y + 1, COMUN)
    # esquina doblada arriba-derecha
    for d in range(6):
        for x in range(w - 6 + d, w):
            L.borrar(x, d)
        L.px(w - 7 + d, d, MAGENTA)
    L.rect(w - 7, 1, w - 7, 5, oscuro(MAGENTA, 0.5))
    return L


def sello_completado():
    """Sello 48×16 'COMPLETADO' en lima, con borde doble y tinta irregular."""
    L = _L(48, 16)
    c = RECOMPENSA
    L.rect(1, 1, 46, 14, alfa(oscuro(c, 0.75), 200))
    for x in range(1, 47):
        L.px(x, 1, c); L.px(x, 14, c)
    for y in range(1, 15):
        L.px(1, y, c); L.px(46, y, c)
    for x in range(3, 45):
        L.px(x, 3, oscuro(c, 0.3)); L.px(x, 12, oscuro(c, 0.3))
    texto35(L, 4, 5, 'COMPLETADO', c)
    # desgaste de tinta (patrón fijo, no aleatorio)
    for (x, y) in ((7, 1), (19, 14), (33, 1), (46, 6), (1, 11), (28, 3), (12, 12), (40, 12)):
        L.borrar(x, y)
    return L


def medalla():
    """Medalla de logro 24×32: cinta bicolor + disco dorado con estrella y brillo."""
    L = _L(24, 32)
    c = _L(24, 32)
    # cinta en V
    poli_sombreado(c, [(5, 0), (11, 0), (13, 12), (9, 14)], R(JUGADOR, 0.55, 0.4))
    poli_sombreado(c, [(13, 0), (19, 0), (15, 14), (11, 12)], R(MAGENTA, 0.55, 0.4))
    c.rect(8, 0, 8, 10, JUGADOR_BRILLO)
    c.rect(16, 0, 16, 9, claro(MAGENTA, 0.4))
    c.contorno()
    L.pegar(c)
    d = _L(24, 32)
    ORO = R(DATOS, 0.6, 0.55)
    m = m_elipse(24, 32, 12, 21, 8, 8)
    sombrear_vol(d, m, ORO)
    d.a[m_elipse(24, 32, 12, 21, 6, 6) & ~m_elipse(24, 32, 12, 21, 5, 5)] = ORO[1]
    import math
    pts = [(12 + math.cos(math.radians(i * 36 - 90)) * (4.2 if i % 2 == 0 else 1.8),
            21 + math.sin(math.radians(i * 36 - 90)) * (4.2 if i % 2 == 0 else 1.8)) for i in range(10)]
    d.a[m_poli(24, 32, pts)] = ORO[3]
    d.px(11, 19, TINTA)
    d.px(8, 16, TINTA); d.px(7, 17, claro(ORO[3], 0.5))
    d.contorno()
    L.pegar(d)
    return L


def generar(M):
    items = [
        ('panel_mapa', panel_mapa(), {'nine_patch': [12, 12, 12, 12]}),
        ('marco_pagina_archivo', marco_pagina(), {'nine_patch': [12, 12, 12, 12]}),
        ('sello_completado', sello_completado(), {}),
        ('medalla_logro', medalla(), {}),
    ]
    for t in ('h', 'v', 'sube', 'baja'):
        for act in (True, False):
            items.append(('conector_%s_%s' % (t, 'activo' if act else 'inactivo'), conector(t, act), {}))
    for nombre, L, extra in items:
        p = os.path.join(DIR_UI, nombre + '.png')
        guardar_png(L, p)
        e = {'ruta': res(p), 'ancho': L.w, 'alto': L.h}
        e.update(extra)
        M.d['ui'][nombre] = e
        M.ver('ui', nombre, [L])
    fr = [estas_aqui(0), estas_aqui(1)]
    M.anim('estas_aqui', 'default', fr, 3, True, 'ui', tipo='ui', cat='ui')
