"""Cápsulas de la página de Steam (V2.2) a partir del arte propio del juego: portada, logo dibujado, retratos de NULL y de
los jefes, con la paleta de paleta.py. Si hay capturas en store/capturas/*.png (1920x1080, tools/capturas.sh), la primera
sirve de fondo en las piezas grandes. Solo logo y arte: ningún texto promocional (reglas de Steam).

Uso:  python tools/arte/gen_store.py
Escribe en store/capsulas/ todos los tamaños de docs/investigacion/steam.md (y el icono 256/184).
"""
import glob
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from PIL import Image, ImageDraw, ImageFilter
from paleta import FONDO, JUGADOR, PELIGRO, ZONA, mezclar

RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..'))
SALIDA = os.path.join(RAIZ, 'store', 'capsulas')
CAPTURAS = os.path.join(RAIZ, 'store', 'capturas')

# Pieza: (archivo, ancho, alto, con logo, con personajes, formato)
PIEZAS = [
    ('header_capsule.png', 920, 430, True, True, 'PNG'),
    ('small_capsule.png', 462, 174, True, False, 'PNG'),
    ('main_capsule.png', 1232, 706, True, True, 'PNG'),
    ('vertical_capsule.png', 748, 896, True, True, 'PNG'),
    ('page_background.png', 1438, 810, False, False, 'PNG'),
    ('library_capsule.png', 600, 900, True, True, 'PNG'),
    ('library_header.png', 920, 430, True, True, 'PNG'),
    ('library_hero.png', 3840, 1240, False, True, 'PNG'),
]


def abrir(ruta):
    return Image.open(os.path.join(RAIZ, ruta)).convert('RGBA')


def escalar_entero(imagen, alto_max, ancho_max=None):
    """Escala entera con vecino más cercano (el pixel art no se emborrona) que quepa en el alto/ancho pedido."""
    factor = max(1, alto_max // imagen.height)
    if ancho_max is not None:
        factor = max(1, min(factor, ancho_max // imagen.width))
    return imagen.resize((imagen.width * factor, imagen.height * factor), Image.NEAREST)


def cubrir(imagen, ancho, alto, suave=False):
    """Escala (entera si se puede) hasta cubrir el lienzo y recorta al centro."""
    factor = max(ancho / imagen.width, alto / imagen.height)
    entero = max(1, int(factor + 0.999))
    metodo = Image.LANCZOS if suave else Image.NEAREST
    grande = imagen.resize((int(imagen.width * (entero if not suave else factor) + 0.5),
                            int(imagen.height * (entero if not suave else factor) + 0.5)), metodo)
    x = (grande.width - ancho) // 2
    y = (grande.height - alto) // 2
    return grande.crop((x, y, x + ancho, y + alto))


def fondo(ancho, alto):
    capturas = sorted(glob.glob(os.path.join(CAPTURAS, '*.png')))
    if capturas and ancho >= 900:
        # Solo la zona de juego: sin la HUD (arriba) ni los rótulos de las puertas, que en una cápsula se ven como texto cortado.
        captura = Image.open(capturas[0]).convert('RGBA')
        captura = captura.crop((int(captura.width * 0.12), int(captura.height * 0.30), captura.width, int(captura.height * 0.96)))
        base = cubrir(captura, ancho, alto, suave=True)
    else:
        base = cubrir(abrir('assets/ui/portada.png'), ancho, alto)
    # Velo de la paleta: oscurece hacia abajo y los lados para que el logo y los personajes destaquen.
    velo = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    dibujo = ImageDraw.Draw(velo)
    for y in range(alto):
        t = y / max(1, alto - 1)
        dibujo.line([(0, y), (ancho, y)], fill=FONDO[:3] + (int(40 + 150 * t * t),))
    base = Image.alpha_composite(base, velo)
    lados = Image.new('L', (ancho, alto), 0)
    ImageDraw.Draw(lados).rectangle([ancho * 0.12, alto * 0.08, ancho * 0.88, alto * 0.92], fill=255)
    lados = lados.filter(ImageFilter.GaussianBlur(max(ancho, alto) * 0.08))
    oscuro = Image.new('RGBA', (ancho, alto), FONDO[:3] + (255,))
    return Image.composite(base, oscuro, lados.point(lambda v: 90 + v * 165 // 255))


def brillo(retrato, color, radio):
    """Halo de neón detrás de un personaje (del color de su zona o del jugador)."""
    halo = Image.new('RGBA', (retrato.width + radio * 2, retrato.height + radio * 2), (0, 0, 0, 0))
    mascara = retrato.split()[3].point(lambda v: 255 if v > 0 else 0)
    capa = Image.new('RGBA', retrato.size, color[:3] + (200,))
    halo.paste(capa, (radio, radio), mascara)
    return halo.filter(ImageFilter.GaussianBlur(radio * 0.6))


def poner(lienzo, imagen, x, y):
    lienzo.alpha_composite(imagen, (int(x), int(y)))


def fotograma(ruta, ancho, alto):
    """Primer fotograma de una tira de animación (sprites con fondo transparente)."""
    return abrir(ruta).crop((0, 0, ancho, alto))


def personajes(lienzo, ancho, alto, con_logo):
    """NULL delante y los tres jefes detrás, en arco (sprites del juego, primer fotograma de «quieto»)."""
    zona_alta = alto * (0.36 if con_logo else 0.05)
    hueco = alto - zona_alta - alto * 0.02
    jefes = [('cerbero_3', ZONA[1][1], False), ('archivista', ZONA[2][0], False), ('arconte', ZONA[3][1], True)]
    lado_jefe = int(hueco * 0.62)
    paso = ancho / (len(jefes) + 1)
    for indice, (nombre, color, voltear) in enumerate(jefes):
        jefe = escalar_entero(fotograma('assets/sprites/personajes/%s/quieto.png' % nombre, 64, 64), lado_jefe, int(paso * 1.1))
        if voltear:
            jefe = jefe.transpose(Image.FLIP_LEFT_RIGHT)
        x = paso * (indice + 1) - jefe.width / 2
        y = zona_alta + (0 if indice == 1 else hueco * 0.06)
        radio = max(4, jefe.width // 12)
        poner(lienzo, brillo(jefe, color, radio), x - radio, y - radio)
        poner(lienzo, jefe, x, y)
    null = escalar_entero(fotograma('assets/sprites/personajes/null_rompehielos/quieto.png', 24, 24), int(hueco * 0.62), int(ancho * 0.4))
    radio = max(6, null.width // 10)
    x = (ancho - null.width) / 2
    y = alto - null.height - alto * 0.02
    poner(lienzo, brillo(null, JUGADOR, radio), x - radio, y - radio)
    poner(lienzo, null, x, y)


def logo(lienzo, ancho, alto, ancho_logo):
    marca = escalar_entero(abrir('assets/ui/logo.png'), alto, int(ancho_logo))
    radio = max(4, marca.height // 6)
    x = (ancho - marca.width) / 2
    y = alto * 0.07
    poner(lienzo, brillo(marca, JUGADOR, radio), x - radio, y - radio)
    poner(lienzo, marca, x, y)


def pieza(archivo, ancho, alto, con_logo, con_personajes, formato):
    lienzo = fondo(ancho, alto)
    if con_personajes:
        personajes(lienzo, ancho, alto, con_logo)
    if con_logo:
        logo(lienzo, ancho, alto, ancho * (0.86 if ancho < alto else 0.7))
    ruta = os.path.join(SALIDA, archivo)
    if formato == 'JPEG':
        lienzo.convert('RGB').save(ruta, 'JPEG', quality=92)
    else:
        lienzo.convert('RGB').save(ruta, 'PNG', optimize=True)
    return ruta


def logo_biblioteca():
    """Library Logo: solo el logo sobre transparente, 1280 de ancho como máximo."""
    marca = escalar_entero(abrir('assets/ui/logo.png'), 720, 1280)
    lienzo = Image.new('RGBA', (marca.width, marca.height), (0, 0, 0, 0))
    lienzo.alpha_composite(marca)
    ruta = os.path.join(SALIDA, 'library_logo.png')
    lienzo.save(ruta, 'PNG', optimize=True)
    return ruta


def iconos():
    """Shortcut icon 256x256 (png) y App icon 184x184 (jpg), del icono del programa."""
    icono = abrir('assets/ui/icono.png')
    rutas = []
    grande = icono.resize((256, 256), Image.NEAREST) if icono.size != (256, 256) else icono
    ruta = os.path.join(SALIDA, 'shortcut_icon_256.png')
    grande.save(ruta, 'PNG', optimize=True)
    rutas.append(ruta)
    fondo_icono = Image.new('RGBA', (184, 184), FONDO)
    fondo_icono.alpha_composite(icono.resize((184, 184), Image.LANCZOS))
    ruta = os.path.join(SALIDA, 'app_icon_184.jpg')
    fondo_icono.convert('RGB').save(ruta, 'JPEG', quality=95)
    rutas.append(ruta)
    return rutas


def main():
    os.makedirs(SALIDA, exist_ok=True)
    hechas = []
    for archivo, ancho, alto, con_logo, con_personajes, formato in PIEZAS:
        hechas.append(pieza(archivo, ancho, alto, con_logo, con_personajes, formato))
    hechas.append(logo_biblioteca())
    hechas.extend(iconos())
    for ruta in hechas:
        with Image.open(ruta) as imagen:
            print('%-28s %dx%d  %d KB' % (os.path.basename(ruta), imagen.width, imagen.height, os.path.getsize(ruta) // 1024))
    print('Usada una captura de fondo' if glob.glob(os.path.join(CAPTURAS, '*.png')) else 'Sin capturas en store/capturas: fondo = portada')


if __name__ == '__main__':
    main()
