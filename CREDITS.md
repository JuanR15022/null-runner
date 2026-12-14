# Créditos — NULL//RUNNER

Versión 2.6.0 · 2026 · Proyecto de Juan José Restrepo.

## Idea, dirección y decisiones
Juan José Restrepo. Las decisiones creativas que Juan dejó abiertas (nombres, tono, final alterno, colores) las tomó el
equipo de IA siguiendo sus pedidos; están marcadas con ★ en `docs/GDD.md`.

## Programación, diseño, textos y pruebas
Hechos con asistentes de inteligencia artificial bajo la dirección de Juan:
- **Claude** (Anthropic): arquitectura, diseño del juego, programación, arte por código y revisiones.
- **Codex** (OpenAI): programación y revisiones de código.
- **Gemini / Antigravity** (Google): programación de tareas especificadas, revisiones e investigación.

Todo el código del juego (`src/`), las pruebas (`tests/`) y las herramientas (`tools/`) se escribieron para este proyecto.

## Arte
Todos los sprites, retratos, fondos, objetos, iconos, la interfaz y el icono del programa (`assets/sprites/`, `assets/retratos/`,
`assets/ui/`) están **generados por código propio**, píxel a píxel, con los scripts de Python (Pillow) de `tools/arte/`
(`gen_personajes.py`, `gen_mundo.py`, `gen_expansion.py`, `gen_extra.py` y sus módulos). Los shaders de `assets/shaders/`
(pantalla, entidad, onda de choque, aditivo) también se escribieron para el juego. Luces y partículas se crean por código en Godot.

## Sonido y música

Todos los efectos de sonido (`assets/audio/sfx/*.wav`) y toda la música (`assets/audio/musica/*.ogg`)
están generados por código propio, por síntesis (Python + numpy), con los scripts de `tools/audio/`
(`gen_sfx.py`, `gen_musica.py`, `dsp.py`; verificación en `verificar_audio.py`). No se usa ningún
sample, pack, descarga ni material de terceros, así que el audio es propiedad del proyecto.
La semilla es fija: volver a ejecutar los scripts reproduce los mismos archivos.

## Voces
v2.6: las voces habladas (`assets/voces/es/*.ogg`) se generaron con **ElevenLabs** (plan de pago Creator, 1 dic 2026,
uso comercial permitido). El casting usó Voice Design y contempló voces predeterminadas de ElevenLabs. El procesado (filtro, volumen, formato) es código propio (`tools/voces/`, detalle en `docs/VOCES.md`).

## Tipografía
El juego **no incluye archivos de fuente**. Usa la fuente monoespaciada que ya tiene Windows, en este orden:
Cascadia Mono, Consolas, DejaVu Sans Mono, Liberation Mono, Courier New (`src/datos/arte.gd`, `FUENTES_MONO`).
Si ninguna está, usa la fuente que trae Godot por dentro (Open Sans SemiBold, licencia SIL Open Font License 1.1,
parte del motor).

## Material externo y licencias
No hay arte, efectos de sonido, música, fuentes descargadas, addons ni plugins de terceros en el proyecto. Los únicos elementos externos son el motor Godot (licencia MIT, abajo; con sus bibliotecas de terceros como FreeType y su fuente integrada Open Sans SIL OFL 1.1) y las voces en español generadas con ElevenLabs (plan Creator, uso comercial permitido).

## Motor: Godot Engine 4.7.2
Hecho con Godot Engine (https://godotengine.org), licencia MIT:

```
Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```

Godot incluye bibliotecas de otros autores con sus propias licencias (por ejemplo FreeType, ENet, mbed TLS, HarfBuzz).
La lista completa con sus avisos está en https://godotengine.org/license y en el archivo `COPYRIGHT.txt` del código fuente de Godot.
Portions of this software are copyright © The FreeType Project (www.freetype.org). All rights reserved.
