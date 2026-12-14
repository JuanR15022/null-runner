# Capturas de la tienda (1920x1080)

**Estado (26 nov):** las 10 capturas de la tabla ya están aquí (`01_combate.png` … `10_tienda.png`, 1920×1080, en español, tomadas
con el bot y una carpeta de datos propia). Sirven para la página, pero las de combate salen con pocas cosas en pantalla: si Juan
quiere unas más vistosas, que juegue y pulse la tecla de captura del sistema en una sala llena, y reemplace el archivo. Faltan las
de inglés (mismo comando con `--idioma=en`). Las cápsulas grandes usan `01_combate.png` recortada (sin HUD) como fondo.

Steam pide capturas de al menos 1920x1080 en 16:9 (cantidad mínima NO CONFIRMADA; se asume 5). Hay que tomar estas 10 con
ventana (no se pueden en headless) y dejar las elegidas aquí como `01_….png`, `02_….png`… Luego
`python tools/arte/gen_store.py` usa la primera como fondo de las cápsulas grandes.

Cada comando deja PNG cada 2 s en `logs/capturas/<escena>_1920x1080/`; elegir el mejor y copiarlo aquí con su nombre.
No subir capturas con la interfaz de depuración (contador de fps apagado en Opciones > Gráficos).

| # | Archivo | Qué enseña | Comando |
|---|---|---|---|
| 1 | `01_combate.png` | Sala de combate llena: disparos, partículas, HUD | `bash tools/capturas.sh --resolucion=1920x1080 --segundos=12 sala` |
| 2 | `02_jefe.png` | Entrada cinematográfica del jefe de la zona 1 | `bash tools/capturas.sh --resolucion=1920x1080 --cine jefe` |
| 3 | `03_jefe_zona3.png` | ARCONTE en fase 2 | `bash tools/capturas.sh --resolucion=1920x1080 --fase2=1 jefe:3` |
| 4 | `04_hub.png` | El Sótano con los NPC | `bash tools/capturas.sh --resolucion=1920x1080 hub` |
| 5 | `05_exploits.png` | Elección de exploit (tres tarjetas) | `bash tools/capturas.sh --resolucion=1920x1080 exploit` |
| 6 | `06_zona2.png` | Combate en la zona 2 con la Daemonista | `bash tools/capturas.sh --resolucion=1920x1080 --clase=daemonista sala:2` |
| 7 | `07_arcade.png` | Bucle Infinito, oleada alta | `bash tools/capturas.sh --resolucion=1920x1080 --oleada=30 arcade` |
| 8 | `08_mapa.png` | Mapa del sector | `bash tools/capturas.sh --resolucion=1920x1080 mapa` |
| 9 | `09_mando.png` | Juego con mando: retícula del stick derecho y glifos | `bash tools/capturas.sh --resolucion=1920x1080 mando` |
| 10 | `10_tienda.png` | Tienda / comerciante | `bash tools/capturas.sh --resolucion=1920x1080 tienda` |

Versión en inglés: el mismo comando con `--idioma=en` (Steam deja subir capturas por idioma).
No usar capturas del final verdadero (`final_c`, `poscreditos`).
