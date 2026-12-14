# Hoja de estilo visual — NULL//RUNNER

**Una sola paleta** (usar estos hex exactos en sprites, UI, luces y pedidos de imagen):

| Uso | Color |
|---|---|
| Fondo profundo | #0a0d1a |
| Fondo medio / paredes | #141a33 · #1f2850 |
| Suelo | #10152b con rejilla #1a2347 |
| Tinta / texto | #e8f1ff |
| Jugador (NULL) y lo aliado | #29f0ff (brillo #a8fbff) |
| Peligro / balas enemigas | #ff3b5c · avisos #ff9a3c |
| Recompensa / XP | #b6ff3c |
| Datos (moneda permanente) | #ffd23c |
| Bits (moneda de partida) | #7cc4ff |
| Zona 1 Perímetro | #29f0ff · #2a6bff |
| Zona 2 Bóveda | #ff3bd4 · #8a4bff |
| Zona 3 Núcleo | #ffb02e · #fff3d6 |
| Élite | #ffd23c (aura) |
| Rareza común / raro / épico | #9fb3d9 · #4da3ff · #c77dff |

**Reglas**
- Pixel art limpio: sprites de 16–32 px (jefes 48–64), contorno oscuro #0a0d1a de 1 px, 3–4 tonos por material, sin degradados suaves ni anti-alias. Se muestran ×3.
- Lectura primero: silueta clara; lo que hace daño es rojo/naranja y brilla; lo del jugador es cian; nunca usar rojo para algo bueno.
- Formas: enemigos geométricos y "de software" (ojos-lente, escudos, engranajes de datos, cubos, gusanos de segmentos), no humanoides realistas. NULL: figura pequeña con capucha y visor cian.
- Luz: fondo oscuro, cada fuente importante con PointLight2D de su color; bloom moderado (que no queme el texto).
- UI: paneles #0e1430 con borde de 1–2 px del color de acento, esquinas cortadas a 45°, tipografía monoespaciada, MAYÚSCULAS para títulos.
- Retratos: 96×96 px pixel art, busto, fondo liso #141a33, misma luz desde arriba-izquierda, un color de acento por personaje:
  NULL cian · ECO verde menta #7dffc8 · PARCHE ámbar · LUCI rojo-rosa · BIT lima · ARCONTE blanco-ámbar · CERBERO azul · ARCHIVISTA magenta.
