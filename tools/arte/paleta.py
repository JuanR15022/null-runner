"""Paleta única de NULL//RUNNER (docs/ESTILO.md). Todos los generadores de arte importan de aquí."""
def hx(h):
    h = h.lstrip('#'); return (int(h[0:2],16), int(h[2:4],16), int(h[4:6],16), 255)
FONDO = hx('0a0d1a'); PARED_1 = hx('141a33'); PARED_2 = hx('1f2850'); SUELO = hx('10152b'); REJILLA = hx('1a2347')
TINTA = hx('e8f1ff'); CONTORNO = hx('0a0d1a')
JUGADOR = hx('29f0ff'); JUGADOR_BRILLO = hx('a8fbff')
PELIGRO = hx('ff3b5c'); AVISO = hx('ff9a3c')
RECOMPENSA = hx('b6ff3c'); DATOS = hx('ffd23c'); BITS = hx('7cc4ff')
ZONA = {1: (hx('29f0ff'), hx('2a6bff')), 2: (hx('ff3bd4'), hx('8a4bff')), 3: (hx('ffb02e'), hx('fff3d6'))}
ELITE = hx('ffd23c')
RAREZA = {'comun': hx('9fb3d9'), 'raro': hx('4da3ff'), 'epico': hx('c77dff')}
PERSONAJE = {'null': hx('29f0ff'), 'eco': hx('7dffc8'), 'parche': hx('ffb02e'), 'luci': hx('ff5c8a'), 'bit': hx('b6ff3c'),
             'arconte': hx('fff3d6'), 'cerbero': hx('2a6bff'), 'archivista': hx('ff3bd4')}
TRANSPARENTE = (0, 0, 0, 0)
def mezclar(a, b, t):
    return tuple(int(round(a[i] + (b[i]-a[i])*t)) for i in range(3)) + (255,)
def oscuro(c, t=0.45): return mezclar(c, FONDO, t)
def claro(c, t=0.45): return mezclar(c, TINTA, t)
