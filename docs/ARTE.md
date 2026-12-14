# Dirección de arte — fase 4B (antes / después)

Números en `src/datos/arte.gd` (todo ajuste de luz, color, HUD y capturas vive ahí). Método previsto: capturar con
`tools/capturas.sh` → mirar las PNG → ajustar → repetir. **Estado:** en esta fase no se pudo abrir el juego con ventana
(la herramienta de quien la ejecutó lo bloqueó), así que los valores se ajustaron con una simulación offline del render
(HDR 2D lineal + CanvasModulate + PointLight2D aditivas + glow + tonemap, con los tiles y sprites reales) que reproduce
la captura del 23 nov ("casi negra, enemigos azul oscuro"). **Falta la ronda con capturas reales** (ver «Pendiente»).

## Qué cambió y por qué

| Antes | Después | Por qué |
|---|---|---|
| `CanvasModulate` 0,42–0,58 (sRGB) | Ambiente por zona casi neutro: zona 1 (0,72, 0,80, 0,98) cian frío, zona 2 (0,86, 0,72, 0,98) magenta, zona 3 (0,98, 0,84, 0,66) ámbar, hub (1,0, 0,88, 0,76) cálido | Con HDR 2D el color se aplica en lineal: 0,42 sRGB es ×0,15 y la sala salía negra. Ahora la oscuridad la dan los propios tiles, como en el atlas. |
| Suelo y paredes con el mismo brillo | `TileData.modulate`: suelo ×0,72 (hub ×0,9), paredes ×1,0 | El suelo queda oscuro pero visible y las paredes con su tira de neón destacan. |
| Tonemap fílmico (blanco 6) y glow *softlight* umbral 0,95 | Tonemap lineal; glow aditivo, umbral 0,9, niveles 2-4 (0,6 / 0,8 / 0,5), intensidad 0,9 | El fílmico comprimía el neón a ×0,66 y el softlight casi no se veía. Solo brilla lo que pasa de 0,9 (HDR); la UI va en capas > 0 y no recibe glow. |
| Enemigos teñidos un 22 % con el acento | Sin tinte, contorno rojo tenue (α 0,3) y emisión ×1,4 de sus píxeles rojo/naranja (shader `entidad`, `emision`) | Recuperan su gris azulado, se separan del suelo y sus acentos disparan el bloom. Jefes: emisión ×1,8. |
| Luz del jugador cian, escala 1,7 | Cian claro amplia (escala 3,2, energía 0,75) + núcleo cálido (escala 1,0) + contorno cian α 0,35 | NULL nunca se pierde entre enemigos y decoración. |
| Balas HDR ×1,8; avisos y peligros sin HDR | Balas ×3,0; avisos de ataque, apariciones, peligros y patrones de jefe con `self_modulate` ×1,45; FX ×1,4; recogibles ×1,35 | Balas y avisos son lo más brillante de la pantalla; las recompensas llaman la atención. |
| Puertas y recompensas con luces pequeñas | Puerta 1,6 / 1,1, cerrada 1,4 / 1,0, recompensa 1,1 / 1,0, decoración 1,2 / 0,9, NPC 1,3 / 0,75 (escala / energía) | Focos de atención. |
| Jefe con luz roja genérica | Luz de su color (CERBERO naranja, ARCHIVISTA violeta, ARCONTE rojo), escala 3,2, y chispas que suben alrededor (`Particulas.aura`) | Los jefes imponen. |
| Viñeta 0,32 | 0,25 | Más suave. |
| Sin orden de dibujo: el jugador siempre encima de todo | `Sala.y_sort_enabled`; personajes, objetos altos, NPC, muebles y decoración del atlas en `Z_ENTIDADES`; lo plano del suelo en `Z_SUELO` | Lo de abajo tapa a lo de arriba; NULL pasa por detrás de servidores, estanterías y arcos. |
| Cámara ×3 | Se queda en ×3 | A 1280×720 se ven 26×15 casillas: casi toda una sala pequeña (28×18) y la mitad de una grande; con ×3,5 los personajes ganan poco y se pierde visión de las oleadas. A 1920×1080 el estiramiento `canvas_items` da la misma vista. |

**HUD** (`src/ui/hud.gd`): tres zonas con el panel 9-patch del arte. Arriba a la izquierda vida (número dentro de la
barra), nivel con su barra de XP, bits y datos con icono y llaves solo con iconos (el texto «Llaves: x/3» queda como
respaldo oculto: ya no se duplica), estados y exploits. Centro: ubicación y oleada discreta (α 0,75), premio y
desafío. Derecha: habilidad y dash como iconos de 56 px con velo de enfriamiento, segundos y cargas, con su tecla;
debajo el minimapa al despejar. Abajo: aviso de puerta u objeto cercano y barra del jefe centrada. La ayuda de teclas
solo sale en el hub y en la primera sala y se desvanece al despejarla (o a los 25 s). Paneles de menú: título más grande
en el acento; las tarjetas de exploit y de tienda tienen ancho fijo (640) y texto en varias líneas (no se salen en inglés).

**Tirones**: la causa encontrada en la prueba sin ventana es la carga perezosa: el primer jefe o enemigo cargaba su
guion y sus tiras en pleno combate (fotograma de ~60 ms, reproducible en headless con `--escena=jefe`). Ahora
`Precalentar.recursos()` carga en el menú (y al empezar `--perf`) todos los SpriteFrames, los sonidos, los guiones de
enemigos, jefes, armas y habilidades y los materiales de partículas, que además se comparten por id (antes se creaban
un material y una textura de degradado en cada golpe). Cada sala dibuja durante 0,3 s, casi transparente junto al
jugador, una muestra de cada partícula, FX, bala, material de entidad y los dígitos de daño para compilar sus pipelines
tras el fundido. Medido sin ventana: jefe de la zona 1 de 56 ms a 9,6 ms de fotograma máximo; zonas 2 y 3 de 63 ms a
11 ms. `--perf` cuenta aparte la carga de cada sala (`carga_max_ms`, tapada por el fundido).

**Arte nuevo** (`tools/arte/gen_extra.py` → `assets/sprites/manifiesto_extra.json`): armario de la Plaza (24×32, con
capuchas de los colores de visor), interruptor de Sobrecarga (16×32, `apagada` / `activa` con piloto rojo), trono del
ARCONTE para la cinemática final (48×48, blanco-ámbar con el ojo del sistema) y retrato de SISTEMA (96×96 + «habla»:
monolito de servidores con una lente blanca y ecualizador al hablar).

## Rendimiento

| Medida | Sin ventana (headless, solo CPU) | Con ventana 1280×720 | Con ventana 1920×1080 |
|---|---|---|---|
| Partida del bot 45 s | 143 fps medio, máx. 22 ms | pendiente | pendiente |
| Jefe zona 1 / 2 / 3 (10 s) | 144 fps, máx. 9,6 / 11 / 9,5 ms | pendiente | pendiente |
| Con `--oclusores` | — | pendiente | pendiente |

Objetivo: fps medio ≥ 120, 1 % peor ≥ 60 y ningún fotograma > 33 ms tras el primer segundo. Oclusores: siguen
apagados (`DatosArte.OCLUSORES = false`) hasta medirlos con ventana; la decisión queda pendiente de esa medida.
En headless queda una racha de fotogramas de ~15 ms al despejar algunas salas: es el planificador de tareas del bot
(`Partida.tarea_bot`, se recalcula cada fotograma sin enemigos), no el juego; con jugador humano no existe.

## Capturas

`bash tools/capturas.sh` (todas, 1280×720), `--resolucion=1920x1080`, `--idioma=en`, `--cada=0.1 --segundos=4 sala`
para ráfagas de animación. Salida en `logs/capturas/<escena>/`. Las 12 mejores deben copiarse a `docs/capturas/`
(≤ 300 KB): **pendiente** hasta poder abrir la ventana.

## Pendiente (necesita ventana)

1. Ejecutar `bash tools/capturas.sh` a 1280×720 y 1920×1080 (y `--idioma=en`), mirar las PNG y ajustar los números de
   este documento (mínimo 6 rondas).
2. Medir `-- --perf --segundos=30` a 1280×720 y 1920×1080, con y sin `--oclusores`, y rellenar la tabla.
3. Copiar las 12 mejores capturas a `docs/capturas/`.
