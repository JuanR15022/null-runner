# NULL//RUNNER

Juego de acción visto desde arriba. Eres NULL, un programa rebelde que se cuela en la red de la empresa OBELISCO.
Cada partida es distinta: peleas sala por sala, eliges mejoras ("exploits"), vences a tres jefes y decides cómo termina la historia.
Si mueres, guardas los "datos" que juntaste para mejorar en tu base, /dev/null.

## Descargar y jugar

Descarga la última versión en **[Releases](https://github.com/JuanR15022/null-runner/releases/latest)** (NULL-RUNNER.exe).
Windows 10/11, sin instalar nada y sin internet.

Proyecto de Juan José Restrepo, hecho con asistentes de IA (Claude, Codex y Gemini) bajo su dirección.
Código bajo licencia MIT; las voces y los recursos de terceros tienen sus propias condiciones (ver `LICENSE` y `CREDITS.md`).


## Cómo abrirlo
- Baja `NULL-RUNNER-2.7.exe` desde [Releases](https://github.com/JuanR15022/null-runner/releases/latest) y ábrelo con doble clic.
- Windows puede mostrar «Windows protegió su PC» porque el archivo no está firmado: pulsa **Más información → Ejecutar de todas formas**.
- Si no abre (equipos viejos sin Vulkan), ábrelo desde una terminal en esa carpeta con:
  `NULL-RUNNER-2.7.exe --rendering-method gl_compatibility --rendering-driver opengl3`
- Es un solo archivo: no necesita instalar nada ni internet. Si lo copias a otro computador con Windows, funciona igual.
- La primera vez sale una intro corta; se salta manteniendo E, Esc o el ataque.

## Controles
| Acción | Teclado y mouse | Mando |
|---|---|---|
| Moverse | W A S D | Stick izquierdo |
| Apuntar | Mouse | Stick derecho (si no lo tocas, apunta hacia donde caminas) |
| Atacar | Clic izquierdo (se puede mantener) | RT |
| Habilidad | Clic derecho | LT |
| Esquivar (dash, eres invulnerable un instante) | Espacio | A |
| Usar / hablar / abrir | E | X |
| Mapa del sector | Tab | Select (Back) |
| Pausa | Esc | Start |
| Aceptar / volver en menús | Enter / Esc | A / B |

Todo se puede cambiar en **Opciones**.

## Las 3 clases
Cada clase tiene 3 armas y 3 habilidades. Empiezas con la primera de cada una; las demás se desbloquean jugando.
- **Rompehielos** (cuerpo a cuerpo, aguanta mucho): hacha, martillo o guanteletes; embestida, muro de hielo o grito de guerra.
- **Script-Kiddie** (a distancia): pistola, escopeta o láser; lluvia de disparos (fork bomb), torreta o teletransporte (ssh).
- **Rootkit** (rápido y sigiloso, dos esquivas): dagas, cuchillas que vuelven o látigo; camuflaje, señuelo o cadena de minas.

## 6 consejos
1. Lo rojo y naranja te hace daño. Antes de cada ataque fuerte hay un aviso: cuando lo veas, esquiva.
2. El dash te hace invulnerable un momento: úsalo para atravesar balas, no solo para correr.
3. Antes de cruzar una puerta mira qué premio muestra. Tab abre el mapa para planear la ruta.
4. Las mejoras con etiquetas que combinan activan "SINERGIA". Busca parejas.
5. Gasta los datos en el taller de PARCHE después de cada partida, aunque hayas perdido.
6. Los jefes repiten sus ataques: cada intento te enseña algo. Pégales en la pausa después de cada ataque.

## Qué hay para descubrir
Sin contar demasiado: el mapa de cada sector tiene varios caminos y salas que no son obligatorias. Hay paredes que esconden cosas,
terminales para hackear, llaves, altares con tratos peligrosos, eventos raros y personajes escondidos que, si los encuentras
varias veces, se mudan a tu base. Tu base (/dev/null) crece con lo que logras. Hay fragmentos de historia para coleccionar,
contratos para hacer las partidas más difíciles (y dar más premio), 37 logros y dos finales distintos.

## Opciones útiles
- **Pantalla:** pantalla completa, sin bordes o ventana; resolución de la ventana; sincronización vertical.
- **Sonido y voces:** volumen general, música, efectos, interfaz y voces en español por separado; opción para activar o desactivar las voces habladas (225 líneas con subtítulos sincronizados).
- **Controles:** cambiar cualquier tecla o botón del mando; zona muerta y sensibilidad del stick; vibración.
- **Efectos:** apagar o bajar la sacudida de pantalla y el glitch y los destellos (útil si marean).
- **Idioma:** español o inglés.

## Dónde está el guardado
El progreso y las opciones se guardan en un solo archivo:
`%APPDATA%\Godot\app_userdata\NULL--RUNNER\guardado.json`
(pega esa ruta, sin el nombre del archivo, en la barra del Explorador de archivos para abrir la carpeta).
Para empezar de cero: en el juego, **Opciones → Borrar progreso**. O cierra el juego y borra esa carpeta.

## Si algo falla
Anota, por favor:
1. Qué estabas haciendo (clase, sector, sala o menú) y qué pasó; si se puede, una captura de pantalla (tecla Windows + Shift + S).
2. Si pasa siempre o solo una vez, y qué hiciste justo antes.
3. El archivo de registro del juego, que está en `%APPDATA%\Godot\app_userdata\NULL--RUNNER\logs\godot.log`
   (cópialo antes de volver a abrir el juego, porque se reemplaza).
