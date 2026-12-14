# QA final — NULL//RUNNER (fase 8Q)

Fecha: 24 de noviembre de 2026. Motor: **Godot 4.7.2 estable** (`tools/godot/Godot_v4.7.2-stable_win64_console.exe`).
Todo lo de este documento se comprobó sin ventana (`--headless`), salvo el rendimiento, que midió el arquitecto con ventana.

## V2.2 · Rendimiento (25 nov, agente de rendimiento; medidas con ventana en el portátil de Juan)

### Cierre (26 nov, 1:20 a. m., Claude Fable 5.2): repetido con el PC casi libre

Árbol `e86969f`, `--resolution 1920x1080 --disable-vsync -- --perf ... --segundos=25`, una pasada por fila (dos en la fila de la
meta). Había 6 procesos de Godot en headless de otro proyecto (no 10–24 como en la tanda de abajo), así que no es un PC del todo libre.

| GPU | Escena | Preset | FPS medio | 1 % bajo | Fotograma máx. (ms) |
|---|---|---|---|---|---|
| RTX 4060 | Arcade oleada 30 | Alto | 411,5 | 220,5 | 15,68 |
| RTX 4060 | Sala zona 3 | Alto | 463,0 | 263,6 | 6,68 |
| RTX 4060 | Jefe zona 3 | Ultra | 407,6 | 239,4 | 14,2 |
| Iris Xe | Arcade oleada 30 | Medio (1.ª pasada) | 99,9 | 66,6 | 25,98 |
| Iris Xe | Arcade oleada 30 | Medio (2.ª pasada) | 99,6 | 60,3 | 26,17 |
| Iris Xe | Arcade oleada 30 | Bajo | 162,1 | 93,0 | 16,15 |
| Iris Xe | Arcade oleada 30 | Alto | 100,1 | 59,4 | 24,37 |
| Iris Xe | Jefe zona 3 | Medio | 106,7 | 66,3 | 23,12 |
| Iris Xe | Sala zona 3 | Medio | 100,7 | 68,4 | 21,53 |

Lectura: **la meta «60 FPS estables en Iris Xe en Medio» se cumple** también en el 1 % bajo (60–68 FPS; media ~100). Bajo da
~160 FPS en la Iris Xe. En la RTX 4060 sobra (400+ FPS). Informes en `logs/perf22/*.json` (no se versionan).

Medido con `-- --perf` (bot a velocidad real, V-Sync apagado, ventana 1920×1055) sobre copias congeladas del árbol
(HEAD = v2.1; «v2.2» = árbol de trabajo a las 18:45). **Aviso:** durante todas las medidas había 10–24 procesos de Godot
de otros agentes en el PC: la CPU estaba saturada y en la Iris Xe (que comparte potencia con la CPU) los FPS quedan
limitados por CPU (~90). Por eso el informe trae ahora el **tiempo de GPU** medido por el motor (no depende de la carga).
Medianas de 2–3 pasadas intercaladas.

| GPU | Escena | Árbol / preset | FPS medio | 1 % bajo | GPU ms | Vídeo MB |
|---|---|---|---|---|---|---|
| Iris Xe | Arcade oleada 30 | v2.1 (HEAD) | 89,2 | 56,8 | — | — |
| Iris Xe | Arcade oleada 30 | v2.2 Alto | 88,5–89,1 | 53,6–53,9 | 6,23 | 190 |
| Iris Xe | Arcade oleada 30 | v2.2 Medio | 86,7 | 52,3 | 6,27 | 190 |
| Iris Xe | Arcade oleada 30 | v2.2 Bajo | 94,5 | 46,9 | 3,63 | 101 |
| Iris Xe | Arcade oleada 30 | v2.2 Ultra | 78,3 | 49,6 | 7,29 | 198 |
| Iris Xe | Jefe zona 3 | v2.1 (HEAD) | 92,9 | 55,5 | — | — |
| Iris Xe | Jefe zona 3 | v2.2 Alto / Medio / Bajo / Ultra | 91,6 / 92,7 / 94,3 / 84,9 | 52,7 / 53,4 / 48,0 / 50,3 | 5,80 / 5,86 / 3,67 / 6,66 | 187 / 187 / 101 / 196 |
| Iris Xe | Sala zona 3 | v2.2 Alto / Medio / Bajo / Ultra | 92,5 / 93,3 / 93,6 / 73,7 | 50,8 / 62,1 / 48,8 / 42,5 | 6,18 / — / 3,86 / 8,23 | 171 / 171 / 95 / 180 |
| RTX 4060 | Arcade oleada 30 | v2.1 (HEAD) / v2.2 Alto | 253,3 / 259,1 | 132,8 / 136,5 | — / 0,78 | — / 201 |

Lectura: en la Iris Xe a 1080p la GPU necesita ~6 ms por fotograma en Alto/Medio (≈ 160 FPS si no limitara la CPU) y
~3,7 ms en Bajo (−40 %, la mitad de memoria de vídeo); Ultra (sombras de pared, 60 luces) cuesta +1–2 ms. **La meta
«60 FPS estables en Iris Xe en Medio» se cumple** (FPS medio ~90 y GPU muy por debajo de 16,7 ms aun con la CPU
saturada); el 1 % bajo (~50) lo ponen los tirones de CPU de los otros procesos. Alto antes/después: igual (dentro del
ruido), como se buscaba. Probado y descartado: viñeta «ligera» sin copia de pantalla: la LUT del entorno que hace falta
para conservar el aspecto cuesta lo mismo en GPU (5,79 frente a 5,86 ms) → quitada.

- **Simulación intacta:** bot con `--semilla=1` y `--semilla=2` (1 sector, inmortal) sobre HEAD y HEAD + el cambio de
  `proyectil.gd`: informes JSON idénticos.
- **Compatibilidad (OpenGL 3.3):** arranca sin errores; arreglado que el shader de pantalla y la onda salían lavados
  (convertían a sRGB una imagen que sin HDR 2D ya lo es; capturas comparadas). Relanzado real probado: con
  `renderizador = compatibilidad` el proceso Vulkan se reinicia una vez y el segundo arranca en «OpenGL API 3.3.0 –
  Compatibility» sin volver a relanzarse. En este portátil OpenGL usa siempre la NVIDIA (no admite `--gpu-index`).
- **Pendiente:** al empezar la primera oleada del Arcade se compila 1 tubería (también en HEAD; 16–28 ms de fotograma);
  no hay nodos nuevos en ese fotograma: falta localizarla. Medir con el PC libre (comandos en docs/REQUISITOS.md).

## V2.1 · Comprobación de cierre (25 nov, Claude Fable 5.2 como arquitecto)

Todo medido sobre el commit `cc52a42` (el mismo árbol que se exportó). Sin ventana, salvo las capturas.

- **`bash tools/check.sh`**: salida 0, `CHECK OK` · **474/474 pruebas** · bot **33/33** partidas (2 inmortales, 3 normales, explorar,
  azar, 15 de armas, 6 de firmware, 2 Sprints, 1 Infinito y **2 con el código secreto**, marcadas `MODO PRUEBA`) · 0 `ERROR`/`WARNING`
  (`logs/check-v21.out`). Una primera pasada, lanzada a la vez que la QA, se cortó a mitad de las pruebas con un error de cierre
  del motor (`Unreferenced static string`); repetida sola salió limpia.
- **`bash tools/qa.sh`**: **`QA OK: 60/60 partidas limpias`** (17 inmortales y 43 normales; 39 victorias; 1048 min simulados;
  cobertura agregada completa). Pelea de jefe más larga: **192 s** (ARCONTE); tope 300 s. El tiempo real no vale como medida:
  el portátil se suspendió varias veces durante la tanda.

  | Clase | Partidas | Victorias | Normales | Victorias normales |
  |---|---|---|---|---|
  | rompehielos | 12 | 8 | 9 | 5 (56 %) |
  | script_kiddie | 12 | 7 | 9 | 4 (44 %) |
  | rootkit | 12 | 8 | 8 | 4 (50 %) |
  | daemonista | 12 | 6 | 8 | 2 (25 %) |
  | phreaker | 12 | 10 | 9 | 7 (78 %) |

  Son los mismos números que en la V2: la V2.1 no cambia el balance.
- **Exportación**: `build/NULL-RUNNER.exe`, 122 872 704 bytes (117 MB), SHA-256
  `82eb142637d58ecb3535b4a0610513d2c6e7935bbc105441720aab3f8d9832c4`; prueba de humo fuera del proyecto: 2/2 partidas, 0 errores.
- **Acceso directo**: `NULL-RUNNER.lnk` del escritorio apunta a ese `.exe` y el archivo existe. No se abrió con ventana en este cierre.
- **Partidas guardadas**: `guardado.json` y `guardado.v2.bak` de Juan tienen el mismo SHA-256 antes y después de exportar; hay copia
  en `NULL--RUNNER-copias/guardado-2026-11-25-antes-de-v2-1.json`.
- **Revisión de otra familia**: Antigravity · GPT-OSS 120B (único modelo de otra familia con cupo): **VEREDICTO: APROBADO**; sus 8
  observaciones se comprobaron contra el código y ninguna es un fallo. Segunda lectura de Claude Sonnet: **APROBADO**, 3 P3.
  Detalle en `docs/tareas/revision-v2-1.md`. Codex (28 nov) y Gemini (30 nov) siguen sin cupo: una revisión suya queda pendiente.
- **Bugs**: 0 P1 y 0 P2 abiertos; B-048 (P3) abierto con los puntos menores.

### Capturas (`docs/capturas/v2-1/`)

**1. Stick derecho** — retícula a 76 px del personaje.

![Retícula](capturas/v2-1/stick_reticula_detalle.png)
![Retícula en una partida de prueba](capturas/v2-1/stick_reticula_modo_prueba.png)

**2. Puerta torcida** — arco del pasillo hacia arriba y portal del hub, antes y después.

| Antes | Después |
|---|---|
| ![Arco antes](capturas/v2-1/puerta_hub_arco_antes.png) | ![Arco después](capturas/v2-1/puerta_hub_arco_despues.png) |
| ![Portal antes](capturas/v2-1/puerta_hub_portal_antes.png) | ![Portal después](capturas/v2-1/puerta_hub_portal_despues.png) |

Puertas de sala en las tres zonas (ya estaban bien): ![Zona 1](capturas/v2-1/puerta_sala_zona1_derecha.png)
![Zona 2](capturas/v2-1/puerta_sala_zona2_derecha.png) ![Zona 3](capturas/v2-1/puerta_sala_zona3_derecha.png)

**3. Código secreto** — teclado en pantalla y cinemática «ACCESO ROOT CONCEDIDO».

![Teclado en pantalla](capturas/v2-1/codigo_teclado_pantalla.png)
![Cinemática root 1](capturas/v2-1/codigo_cine_root_1.png)
![Cinemática root 2](capturas/v2-1/codigo_cine_root_2.png)
![Cinemática root 3](capturas/v2-1/codigo_cine_root_3.png)

**4. Cinemáticas de jefe** — entrada, aparición, cambio de fase y derrota.

![CERBERO, entrada](capturas/v2-1/jefe_cerbero_entrada.png)
![LA ARCHIVISTA, entrada](capturas/v2-1/jefe_archivista_entrada.png)
![ARCONTE, aparición](capturas/v2-1/jefe_arconte_aparicion.png)
![ARCONTE, entrada](capturas/v2-1/jefe_arconte_entrada.png)
![LA ARCHIVISTA, fase 2](capturas/v2-1/jefe_archivista_fase2.png)
![CERBERO, derrota](capturas/v2-1/jefe_cerbero_derrota.png)

### Lo que no se comprobó

- **Mando físico**: el stick derecho, el teclado en pantalla y los glifos se probaron con eventos simulados, no con un DualSense.
- **Ritmo y sonido de las cinemáticas**: se comprobó la línea de tiempo y hay capturas, pero nadie las ha visto en movimiento ni oído.
- **Skins para siempre**: el código no las deja desbloqueadas tras la partida de prueba (no había un camino sin efectos secundarios).
- En la captura de la derrota, los avisos de logro y nivel se apilan sobre el haz de luz: se lee, pero queda cargado.

## V2 · Comprobación de cierre (24–25 nov, Claude Fable 5.2 como arquitecto)

Todo medido sobre el árbol final (el mismo que se exportó). Lo de las secciones 0–8 es la QA de la v1.

- **`bash tools/check.sh`**: salida 0, `CHECK OK` · **428/428 pruebas** · bot **31/31** partidas (2 inmortales, 3 normales, explorar,
  azar, 15 de armas con las 5 clases y skins, 6 de firmware, 2 Sprints y 1 Infinito de 22 oleadas) · 0 `ERROR`/`WARNING`
  (`logs/check-fable3.out`).
- **`bash tools/qa.sh`**: **`QA OK: 60/60 partidas limpias`** (50 de historia con las 5 clases + 10 del Arcade; 457 s reales;
  39 victorias; cobertura agregada completa). Pelea de jefe más larga: **192 s** (ARCONTE); tope 300 s.

  | Clase | Partidas | Victorias | Normales | Victorias normales |
  |---|---|---|---|---|
  | rompehielos | 12 | 8 | 9 | 5 (56 %) |
  | script_kiddie | 12 | 7 | 9 | 4 (44 %) |
  | rootkit | 12 | 8 | 8 | 4 (50 %) |
  | daemonista | 12 | 6 | 8 | 2 (25 %) |
  | phreaker | 12 | 10 | 9 | 7 (78 %) |

  La primera pasada dio **59/60** (Phreaker: 330 s contra CERBERO). Causa y arreglo en docs/BUGS.md (B-037) y
  docs/BALANCE.md («V2 cierre»): módem 15, diapasón 20 y desgaste de los jefes desde los 150 s.
- **GPU**: el log de cada medida con ventana dice `Using Device #0: NVIDIA - NVIDIA GeForce RTX 4060 Laptop GPU` y el juego
  informa `GPU: NVIDIA GeForce RTX 4060 Laptop GPU (NVIDIA · Dedicada · vulkan)` (también el .exe exportado). El .exe lleva
  `NvOptimusEnablement` y `AmdPowerXpressRequestHighPerformance` (lo comprueba `tools/exportar.sh`) y Windows tiene
  `GpuPreference=2` para `build\NULL-RUNNER.exe` (`tools/gpu_preferencia.ps1`).
- **Rendimiento con ventana, sin capturas** (40 s por escena, bot jugando; «en juego» = sin los fotogramas de carga, que van
  bajo el fundido):

  | Escena | Ventana | FPS medio | FPS del 1 % peor | Fotograma más lento en juego |
  |---|---|---|---|---|
  | sala (zona 1) | 1280×720 | 144,1 | 99,8 | 13,8 ms |
  | sala (zona 3) | 1920×1080 | 144,0 | 102,3 | 20,3 ms (caché de shaders en frío) |
  | sala (zona 3, Phreaker) | 1920×1080 | 144,1 | 98,7 | 13,6 ms |
  | sala (zona 2, Daemonista, caché en frío) | 1920×1080 | 144,0 | 107,6 | 11,8 ms |
  | hub | 1280×720 | 144,0 | 111,1 | 11,2 ms |
  | jefe (zona 3) | 1920×1080 | 144,0 | 106,0 | 18,4 ms (presentación del jefe) |
  | jefe (zona 2, caché en frío) | 1920×1080 | 144,0 | 101,5 | 22,4 ms (presentación del jefe) |
  | Arcade Infinito, oleada 30 (caché en frío) | 1280×720 | 144,1 | 107,5 | 12,0 ms |

  **Tirón encontrado y arreglado de raíz:** al aparecer un jefe (o en la primera explosión de la sesión) había un fotograma de
  30 ms, y de 74–90 ms con la caché de shaders en frío. El informe de `--perf` ahora dice, en cada uno de los peores
  fotogramas, el tiempo de proceso, el de física y cuántas tuberías de dibujo se compilaron (`proceso_ms`, `fisica_ms`,
  `tuberias`): ese fotograma compilaba 1. Era el shader de la onda de choque (`assets/shaders/onda_choque.gdshader`),
  oculto hasta su primer uso; ahora se dibuja una vez bajo el velo de carga (`Efectos.precalentar_onda`, desde
  `Precalentar`). Después: 0 tuberías compiladas en juego en las escenas de jefe, Arcade y sala que se volvieron a medir.
  **Queda:** un fotograma de 18–22 ms justo en la presentación del jefe (no es compilación; un fotograma a 60 Hz), y en una
  pasada con otros 10 procesos de Godot abiertos en el PC (otro proyecto) salieron picos sueltos de 30–100 ms que no se
  repitieron al medir de nuevo: son del PC cargado, no del juego.
- **Guardado de Juan**: el real (`%APPDATA%\Godot\app_userdata\NULL--RUNNER\guardado.json`, v2) **no se tocó** (mismo SHA-256
  que su copia `NULL--RUNNER-copias\guardado-v1-2026-11-24-antes-de-v2.json`). Sobre una copia, con el código del juego:
  `Guardado.leer` lo lee como v3 conservando todo (20 datos, logros `sinergias_4` y `primer_jefe`, fragmentos, habilidades,
  cosméticos, selección, zonas del hub; 0 claves perdidas; nuevas: `skins`, `skin`, `personajes`, `armeria_vista`) y al
  guardar deja `guardado.v2.bak` con el original y el archivo en versión 3. El bot no escribe guardado, así que la primera
  escritura real será cuando Juan abra el juego.
- **Ejecutable** (rehecho el 25 nov tras los arreglos de la revisión final): `bash tools/exportar.sh` → **EXPORTAR OK**. `build/NULL-RUNNER.exe`, 122.769.800 bytes (117 MB), SHA-256
  `3a433865de927bacf1c913db4f808220ec2b328a26f805640200d7ec2294e772`, con NvOptimusEnablement y AmdPowerXpressRequestHighPerformance; prueba de humo fuera del proyecto 2/2 partidas, 0 errores.
  Abierto con ventana 10 s (menú, sin sonido por la hora, APPDATA temporal): NVIDIA, 144 fps, sin errores de script.
- **Acceso directo**: `OneDrive\Escritorio\NULL-RUNNER.lnk` apunta a `build\NULL-RUNNER.exe` (existe).
- **Bugs**: B-037 y B-039 a B-042 cerrados; 0 P1 y 0 P2 abiertos; P3 abiertos B-034 a B-036 y B-038 (el Phreaker gana demasiado con el bot).
- **Revisión de otra familia**: V2-4, V2-5 y el pulido los revisó Gemini 4 Neon (`logs/revision-v24.md`, `revision-v25.md`,
  `revision-pulido.md`; BLOQUEADO → arreglos aplicados). Revisión final (Gemini 4 Carbon, 25 nov, `logs/revision-final-v2.md`):
  los 16 P1/P2 anteriores arreglados (uno incompleto) y 2 P2 + 2 P3 nuevos → B-039 a B-042, cerrados con prueba; después
  `check.sh` 0 (433 pruebas), `qa.sh` 60/60 y exportación OK. **Falta** la re-revisión de otra familia sobre esos arreglos
  (`logs/diff-revision-final-v2.patch`): Gemini sin cupo semanal hasta el 30 nov y Codex hasta el 28 nov 12:40.
- **No comprobado (hace falta una persona):** mando físico (DualSense/Xbox: vibración, gatillos, luz), sonido al oído, y la
  sensación de las clases nuevas y del Arcade. Capturas nuevas de V2-4/V2-5 no se rehicieron en este cierre.

## 0. Fase 8R (24 nov): números nuevos tras la revisión de Gemini sobre 8Q

Lo de abajo (secciones 1–8) es la QA de la fase 8Q; estos son los números rehechos en la fase 8R con el juego actual.

- **QA de 50 partidas** (`bash tools/qa.sh`, números finales): **50/50 limpias** (`QA OK: 50/50 partidas limpias`, 5 min 43 s reales),
  ahora con la verificación más estricta (semilla, habilidad usada en las inmortales, los 3 jefes con id distinto, ninguna
  pelea de jefe > 300 s, ERROR/WARNING también en `verificacion.txt`) y la **cobertura agregada completa** (10 enemigos,
  todos los tipos de nodo, finales A y B, victorias normales y las inmortales exploradoras juntas exploran de verdad).
  30 victorias de 50 (18 de 38 normales: Rompehielos 6/13, Script-Kiddie 6/13, Rootkit 6/12). Tiempo simulado total
  957,6 min. 111 peleas de jefe; la más larga 251 s (Script-Kiddie contra CERBERO); ninguna llega a 300 s.
- La primera tanda de la QA 8R dio 46/50 y encontró dos cosas: (1) **atasco real**: con el exploit Rebote las balas de
  Script-Kiddie rebotaban en la grieta sin golpearla y el bot se quedaba atacándola para siempre (qa10, semilla 9010);
  arreglado en `src/combate/proyectil.gd` (la bala que rebota también golpea la grieta) y comprobado con la misma semilla;
  (2) tres inmortales exploradoras sueltas sin cofre o sin desafío cumplido por azar: la exigencia de exploración pasó a
  ser del conjunto de las inmortales exploradoras (`CoberturaInforme.qa_agregado`).
- **Aguante** (`test_doce_partidas_seguidas_sin_fugas`): cada partida cruza una puerta y pelea 360 fotogramas en una sala
  de combate con el bot; misma clase contra sí misma, vuelta 1 → 10 (y 2 → 11, 3 → 12): nodos 150 → 150, huérfanos
  0 → 0, objetos 2704 → 2710 (un salto único de 6 hacia la 7.ª vuelta medida; en una medida de 24 vueltas se queda plano
  las 17 siguientes), memoria estática 75,6 → 76,5 MB.
- **Escopeta frente a pistola** (pedido 4; `--bot --partidas=6 --sectores=1 --clase=script_kiddie --todo_desbloqueado
  --arma=escopeta|pistola --semilla=4100 --habilidad=0.7`, números finales): escopeta 5 victorias de 6, duración media
  428 s; pistola 4 de 6, 442 s (−3 %, pedido ±20 %). A 70 px entran 4 de 6 perdigones (`test_p6_escopeta_dps_real_a_su_distancia`).
- **Balance**: ver docs/BALANCE.md, «Fase 8R» (4 tandas; la tasa global a 0,7 queda en 60 %, fuera del 20–40 % pedido).
- **check.sh**: sale con 0 (`CHECK OK`): 320/320 pruebas, 16 partidas del bot sin atascos ni errores, informes verificados.
- **Ejecutable** (`bash tools/exportar.sh`): `build/NULL-RUNNER.exe`, 116 MB, SHA-256
  `dca28bdad39bf709f8cdcccb359c68577c78477b03eddb7959388aedbb11a4b6`, prueba de humo fuera del proyecto superada.

## 1. Comprobación completa (`bash tools/check.sh`)

**Sale con 0** (`CHECK OK`, 6 min 42 s): importación limpia, **309/309 pruebas** (incluidas las 7 de aguante), el
simulador de balance comprobado sin jugar (`tools/probar_balance.sh`), 16 partidas del bot (2 inmortales, 3 normales con
segunda vida y reinicio, 1 exploradora, 1 de ruta al azar y 9 de armas/habilidades con 3 contratos) verificadas, todos los
tipos de nodo del mapa visitados y arranque de rendimiento en headless. Final de la salida:

```
Pruebas: 309/309 | fallos: 0
== Simulador de balance (sin jugar) ==
balance.sh comprobado: lotes por ciclo, errores propagados y grupos limpios
Bot: 2/2 partidas; 0 atascadas; 0 errores | res://logs/bot-inmortal.json
Informe verificado | res://logs/bot-inmortal.json
Bot: 3/3 partidas; 0 atascadas; 0 errores | res://logs/bot-normal.json
Informe verificado | res://logs/bot-normal.json
Bot: 1/1 partidas; 0 atascadas; 0 errores | res://logs/bot-explorar.json
Informe verificado | res://logs/bot-explorar.json
Bot: 1/1 partidas; 0 atascadas; 0 errores | res://logs/bot-azar.json
Informe verificado | res://logs/bot-azar.json
Bot: 9/9 partidas; 0 atascadas; 0 errores | res://logs/bot-armas.json
Informe verificado | res://logs/bot-armas.json
Tipos de nodo verificados | 4 informes
CHECK OK
```

## 2. 50 partidas completas del bot (`bash tools/qa.sh`)

**Resultado: 50/50 limpias** (`QA OK: 50/50 partidas limpias`, 333 s reales con 6 procesos a la vez).

Cómo se jugaron: 50 procesos de Godot en headless, 6 a la vez, cada uno con su APPDATA temporal (`logs/qa/appdata/qaNN`)
y su semilla (8000 + 101 × n). Todas las partidas son de 3 sectores (`--sectores=3`) con todo desbloqueado
(`--todo_desbloqueado`). La tabla mezcla: las 3 clases; las 9 armas y las 9 habilidades (cada clase pasa por sus
3 × 3 combinaciones); rutas corta, explorar y azar; decisiones empatía, control y azar; habilidad del bot 0,4, 0,7 y 0,95;
0 a 3 contratos; y **12 partidas inmortales** (recorren el juego entero y las tres rutas).

Qué se exige a cada partida (el script sale con error si una falla): 0 líneas con `ERROR`, `SCRIPT ERROR` o `WARNING`
en su log; que el proceso termine solo (vigilante de cuelgue a 1200 s reales por partida, y el vigilante del propio bot
corta una sala sin progreso en 180 s simulados); 0 salas no válidas; y su informe escrito y verificado por
`CoberturaInforme.qa` (coincide con lo pedido —clase, arma, habilidad, ruta, decisiones, contratos, habilidad del bot,
modo—, sin errores ni salas atascadas, partida terminada de verdad: victoria con los 3 jefes vencidos y su final
coherente con las decisiones, o derrota con su causa; y los totales del informe suman bien).

Logs, informes y tabla: `logs/qa/` (`qaNN.log`, `qaNN.json`, `qaNN.estado`, `resumen.md`, `verificacion.txt`).

| # | Clase | Arma | Habilidad | Hab. bot | Ruta | Decisiones | Contratos | Modo | Resultado | Duración simulada | Sala alcanzada | Real | Verificación |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| qa00 | rompehielos | hacha | embestida | 0.40 | corta | empatia | 0 | normal | derrota (centinela) | 2.2 min | 4 (sector 1, sala 4) | 9 s | OK |
| qa01 | script_kiddie | pistola | fork | 0.70 | corta | empatia | 0 | normal | victoria (final a) | 36.0 min | 24 (sector 3, sala 8) | 60 s | OK |
| qa02 | rootkit | dagas | camuflaje | 0.95 | corta | control | 0 | normal | victoria (final b) | 23.5 min | 24 (sector 3, sala 8) | 41 s | OK |
| qa03 | rompehielos | martillo | embestida | 0.70 | corta | control | 0 | inmortal | victoria (final b) | 26.4 min | 24 (sector 3, sala 8) | 39 s | OK |
| qa04 | script_kiddie | escopeta | fork | 0.95 | explorar | azar | 0 | normal | derrota (peligro) | 3.7 min | 5 (sector 1, sala 5) | 10 s | OK |
| qa05 | rootkit | cuchillas | camuflaje | 0.40 | explorar | azar | 1 | normal | derrota (archivista:expedientes) | 14.0 min | 16 (sector 2, sala 8) | 27 s | OK |
| qa06 | rompehielos | guanteletes | embestida | 0.95 | explorar | empatia | 1 | normal | derrota (cerbero:embestida_doble) | 7.3 min | 8 (sector 1, sala 8) | 19 s | OK |
| qa07 | script_kiddie | laser | fork | 0.40 | explorar | empatia | 1 | inmortal | victoria (final a) | 43.6 min | 24 (sector 3, sala 8) | 86 s | OK |
| qa08 | rootkit | latigo | camuflaje | 0.70 | azar | control | 1 | normal | derrota (cerbero:espiral) | 6.6 min | 8 (sector 1, sala 8) | 13 s | OK |
| qa09 | rompehielos | hacha | muro_hielo | 0.40 | azar | control | 1 | normal | derrota (gusano) | 3.9 min | 7 (sector 1, sala 7) | 11 s | OK |
| qa10 | script_kiddie | pistola | torreta_desplegable | 0.70 | azar | azar | 0 | normal | derrota (arconte:radial) | 37.9 min | 24 (sector 3, sala 8) | 70 s | OK |
| qa11 | rootkit | dagas | senuelo | 0.95 | azar | azar | 0 | inmortal | victoria (final a) | 21.9 min | 24 (sector 3, sala 8) | 40 s | OK |
| qa12 | rompehielos | martillo | muro_hielo | 0.70 | corta | empatia | 0 | normal | victoria (final a) | 29.5 min | 24 (sector 3, sala 8) | 43 s | OK |
| qa13 | script_kiddie | escopeta | torreta_desplegable | 0.95 | corta | empatia | 0 | normal | victoria (final a) | 41.4 min | 24 (sector 3, sala 8) | 79 s | OK |
| qa14 | rootkit | cuchillas | senuelo | 0.40 | corta | control | 0 | normal | victoria (final b) | 25.8 min | 24 (sector 3, sala 8) | 48 s | OK |
| qa15 | rompehielos | guanteletes | muro_hielo | 0.95 | corta | control | 2 | inmortal | victoria (final b) | 29.8 min | 24 (sector 3, sala 8) | 59 s | OK |
| qa16 | script_kiddie | laser | torreta_desplegable | 0.40 | explorar | azar | 2 | normal | derrota (escaner) | 3.2 min | 6 (sector 1, sala 6) | 12 s | OK |
| qa17 | rootkit | latigo | senuelo | 0.70 | explorar | azar | 2 | normal | derrota (arconte:radial) | 17.1 min | 24 (sector 3, sala 8) | 28 s | OK |
| qa18 | rompehielos | hacha | grito_guerra | 0.40 | explorar | empatia | 2 | normal | derrota (arconte:ondas) | 32.1 min | 24 (sector 3, sala 8) | 50 s | OK |
| qa19 | script_kiddie | pistola | ssh | 0.70 | explorar | empatia | 2 | inmortal | victoria (final a) | 41.4 min | 24 (sector 3, sala 8) | 60 s | OK |
| qa20 | rootkit | dagas | cadena_minas | 0.95 | azar | control | 0 | normal | victoria (final b) | 17.8 min | 24 (sector 3, sala 8) | 35 s | OK |
| qa21 | rompehielos | martillo | grito_guerra | 0.70 | azar | control | 0 | normal | victoria (final b) | 32.3 min | 24 (sector 3, sala 8) | 52 s | OK |
| qa22 | script_kiddie | escopeta | ssh | 0.95 | azar | azar | 0 | normal | derrota (espejo) | 28.5 min | 15 (sector 2, sala 7) | 48 s | OK |
| qa23 | rootkit | cuchillas | cadena_minas | 0.40 | azar | azar | 0 | inmortal | victoria (final b) | 25.1 min | 24 (sector 3, sala 8) | 50 s | OK |
| qa24 | rompehielos | guanteletes | grito_guerra | 0.95 | corta | empatia | 0 | normal | derrota (cerbero:espiral) | 11.7 min | 8 (sector 1, sala 8) | 25 s | OK |
| qa25 | script_kiddie | laser | ssh | 0.40 | corta | empatia | 3 | normal | derrota (peligro) | 2.8 min | 4 (sector 1, sala 4) | 10 s | OK |
| qa26 | rootkit | latigo | cadena_minas | 0.70 | corta | control | 3 | normal | derrota (cerbero:espiral) | 4.5 min | 8 (sector 1, sala 8) | 13 s | OK |
| qa27 | rompehielos | hacha | embestida | 0.40 | corta | control | 3 | inmortal | victoria (final b) | 27.2 min | 24 (sector 3, sala 8) | 39 s | OK |
| qa28 | script_kiddie | pistola | fork | 0.70 | explorar | azar | 3 | normal | victoria (final b) | 24.4 min | 24 (sector 3, sala 8) | 46 s | OK |
| qa29 | rootkit | dagas | camuflaje | 0.95 | explorar | azar | 3 | normal | derrota (encriptador) | 10.2 min | 11 (sector 2, sala 3) | 20 s | OK |
| qa30 | rompehielos | martillo | embestida | 0.70 | explorar | empatia | 0 | normal | victoria (final a) | 28.7 min | 24 (sector 3, sala 8) | 42 s | OK |
| qa31 | script_kiddie | escopeta | fork | 0.95 | explorar | empatia | 0 | inmortal | victoria (final a) | 66.4 min | 24 (sector 3, sala 8) | 128 s | OK |
| qa32 | rootkit | cuchillas | camuflaje | 0.40 | azar | control | 0 | normal | victoria (final b) | 19.3 min | 24 (sector 3, sala 8) | 33 s | OK |
| qa33 | rompehielos | guanteletes | embestida | 0.95 | azar | control | 0 | normal | victoria (final b) | 32.1 min | 24 (sector 3, sala 8) | 59 s | OK |
| qa34 | script_kiddie | laser | fork | 0.40 | azar | azar | 0 | normal | derrota (centinela) | 3.2 min | 4 (sector 1, sala 4) | 10 s | OK |
| qa35 | rootkit | latigo | camuflaje | 0.70 | azar | azar | 1 | inmortal | victoria (final b) | 25.0 min | 24 (sector 3, sala 8) | 43 s | OK |
| qa36 | rompehielos | hacha | muro_hielo | 0.40 | corta | empatia | 1 | normal | derrota (centinela) | 2.9 min | 5 (sector 1, sala 5) | 10 s | OK |
| qa37 | script_kiddie | pistola | torreta_desplegable | 0.70 | corta | empatia | 1 | normal | victoria (final a) | 29.7 min | 24 (sector 3, sala 8) | 55 s | OK |
| qa38 | rootkit | dagas | senuelo | 0.95 | corta | control | 1 | normal | derrota (cerbero:espiral) | 6.8 min | 8 (sector 1, sala 8) | 15 s | OK |
| qa39 | rompehielos | martillo | muro_hielo | 0.70 | corta | control | 1 | inmortal | victoria (final b) | 22.8 min | 24 (sector 3, sala 8) | 36 s | OK |
| qa40 | script_kiddie | escopeta | torreta_desplegable | 0.95 | explorar | azar | 0 | normal | victoria (final a) | 49.0 min | 24 (sector 3, sala 8) | 89 s | OK |
| qa41 | rootkit | cuchillas | senuelo | 0.40 | explorar | azar | 0 | normal | derrota (cerbero:embestida) | 3.4 min | 8 (sector 1, sala 8) | 12 s | OK |
| qa42 | rompehielos | guanteletes | muro_hielo | 0.95 | explorar | empatia | 0 | normal | victoria (final a) | 26.9 min | 24 (sector 3, sala 8) | 49 s | OK |
| qa43 | script_kiddie | laser | torreta_desplegable | 0.40 | explorar | empatia | 0 | inmortal | victoria (final a) | 27.0 min | 24 (sector 3, sala 8) | 44 s | OK |
| qa44 | rootkit | latigo | senuelo | 0.70 | azar | control | 0 | normal | derrota (archivista:rejilla) | 12.6 min | 16 (sector 2, sala 8) | 24 s | OK |
| qa45 | rompehielos | hacha | grito_guerra | 0.40 | azar | control | 2 | normal | derrota (cerbero:embestida) | 3.9 min | 8 (sector 1, sala 8) | 11 s | OK |
| qa46 | script_kiddie | pistola | ssh | 0.70 | azar | azar | 2 | normal | derrota (centinela) | 2.3 min | 5 (sector 1, sala 5) | 9 s | OK |
| qa47 | rootkit | dagas | cadena_minas | 0.95 | azar | azar | 2 | inmortal | victoria (final b) | 19.6 min | 24 (sector 3, sala 8) | 32 s | OK |
| qa48 | rompehielos | martillo | grito_guerra | 0.70 | corta | empatia | 2 | normal | victoria (final a) | 27.5 min | 24 (sector 3, sala 8) | 37 s | OK |
| qa49 | script_kiddie | escopeta | ssh | 0.95 | corta | empatia | 2 | normal | derrota (cuarentena) | 4.7 min | 5 (sector 1, sala 5) | 14 s | OK |

**Totales.** Partidas: 50 (12 inmortales, 38 normales) · limpias: 50/50 · victorias: 27 · tiempo simulado total: 1045.7 min.

| Clase | Partidas | Victorias | Tasa | Normales (sin inmortal) | Victorias normales | Tasa normal |
|---|---|---|---|---|---|---|
| rompehielos | 17 | 10 | 59 % | 13 | 6 | 46 % |
| script_kiddie | 17 | 9 | 53 % | 13 | 5 | 38 % |
| rootkit | 16 | 8 | 50 % | 12 | 4 | 33 % |

En las 38 partidas normales gana el 39 % (15). Por habilidad del bot (normales): 0,4 → 2 de 12; 0,7 → 7 de 13;
0,95 → 6 de 13. Causas de derrota más repetidas: Cerbero (espiral y embestidas, 7), centinela (4), Arconte (3),
baldosas de peligro (2).

Fallos reales encontrados por la QA: ninguno en estas 50 partidas. Fuera de ellas, las tandas del simulador de balance
dieron con **B-030** (abajo).

## 3. Aguante (`tests/test_aguante.gd`, dentro del check)

Las 7 pruebas pasan en el check (8,1 s en total) y cada una falla también si el motor registra un solo error o aviso
mientras dura (registro propio con `OS.add_logger`).

| Prueba | Qué hace | Resultado |
|---|---|---|
| 12 partidas seguidas sin fugas | Menú → Sótano → partida → morir → Sótano, 12 veces en el mismo proceso (tras 3 de calentamiento, una por clase, para llenar cachés de sprites y sonidos). Se mide al volver al Sótano. | Partida 2 → 12: **nodos 150 → 150**, **huérfanos 0 → 0**, objetos 2586 → 2592, **memoria estática 74,8 → 75,7 MB (+1,2 %)**, dentro de ±10 %. |
| Guardar y cargar 500 veces | 500 escrituras y lecturas con partidas distintas (semillas de 64 bits, zona, exploits, tiempo); cada 50, lo cargado se vuelve a guardar y a cargar. | Sin corrupción ni diferencias; nunca quedan `.tmp` ni `.bak` (5,5 s). |
| Guardados rotos | Archivo vacío, truncado a la mitad, JSON inválido y versión futura. | Arranca con un guardado nuevo, deja `.bak` con el contenido original, el menú aparece, se llega al Sótano y se puede guardar encima (la versión futura no se sobrescribe). |
| Morir y subir de nivel a la vez | En el mismo fotograma: subir varios niveles y morir (y al revés). | Sale la pantalla de muerte (la elección de exploit no la tapa), no se sube de nivel después de morir, se vuelve al Sótano jugable. |
| Matar al jefe en el cambio de fase | Golpe que cruza el umbral + golpe letal + quemadura en el mismo fotograma; luego golpe letal al salir de la transición; y un único golpe que cruza las dos fases y mata. | La transición bloquea los golpes; el jefe muere una sola vez, la sala se despeja, no se anuncian fases tras la muerte y no quedan patrones. |
| Pausa durante una transición | Pausa y mapa pulsados en pleno cambio de sala, 3 veces. | Se ignoran; la sala nueva entra sin pausa ni velo y después la pausa abre y cierra bien (una tienda que pausa a propósito se cierra como lo haría el jugador). |
| Idioma y resolución en plena partida | es → en, 1920×1080, ventana, 1280×720, pantalla completa, en → es, también con la pausa abierta. | En headless no rompe nada y la partida sigue. |

Limitación: las 12 partidas mueren a los 45 fotogramas de juego (no son partidas completas); las 50 partidas completas
del punto 2 se juegan en procesos separados.

## 4. Rendimiento con ventana (medido por el arquitecto)

Copia de `logs/perf-real-sala.json` y `logs/perf-real-jefe.json` (RTX 4060 Laptop, medido **sin** `--capturas`):

| Escena | Ventana | FPS medio | FPS del 1 % peor | Fotograma más lento (ms) | Fotogramas |
|---|---|---|---|---|---|
| sala | 1280x720 | 141.9 | 88.2 | 12.26 | 5513 |
| jefe | 1920x1080 | 143.9 | 102.4 | 38.35 | 4172 |

Los cambios de esta fase son de números de balance y de pruebas: no tocan dibujo, luces ni partículas.

## 5. Ejecutable (`bash tools/exportar.sh`)

**EXPORTAR OK.** `build/NULL-RUNNER.exe` (release, PCK incrustado): **122.238.608 bytes (116 MB)**,
SHA-256 `caf014e4d0c043476a30be6bba246c79e0de23fd9c5f17b4afd0379d8389a8ff`. La prueba de humo juega 2 partidas del bot de
1 sector con una copia del .exe fuera del proyecto y un APPDATA temporal (no toca el guardado real). Salida:

```
== Importación ==
== Exportación (release) ==
Archivo: build/NULL-RUNNER.exe
Tamaño: 122238608 bytes (116 MB)
SHA-256: caf014e4d0c043476a30be6bba246c79e0de23fd9c5f17b4afd0379d8389a8ff
== Prueba de humo (copia fuera del proyecto) ==
Carpeta: C:/Users/JUANJ~1.LAP/AppData/Local/Temp/null-runner-humo.KQgaxa
Jefe cerbero | 239.87 s | fase 3 | derrotado | daño por patrón {"conos":70.0}
Bot 2/2 | script_kiddie | victoria | 576.67 s | 79 bajas | decisiones {"bit":"liberar"} | final -
Arma pistola | habilidad fork | contratos []
Ruta corta | nodos {"combate":5,"elite":1,"entrada":1,"jefe":1} | secretos {"fragmentos":1} | eventos 0 | desafíos []
Bot: 2/2 partidas; 0 atascadas; 0 errores | C:/Users/JUANJ~1.LAP/AppData/Local/Temp/null-runner-humo.KQgaxa/informe.json
Informe escrito: 14707 bytes
EXPORTAR OK
```

## 6. Estado de docs/BUGS.md

**29 cerrados y 1 abierto** (B-001 … B-030). Abiertos P1: **0**. Abiertos P2: **1**:

- **B-030** (P2, abierto): en una semilla concreta (Script-Kiddie, habilidad 0,7, `--partidas=2 --semilla=3000`, 2.ª
  partida) el bot se queda 180 s simulados sin poder dañar a la Archivista en su fase 3: está a 55 px, con visión, apuntando
  y disparando, pero sus balas no le quitan vida (un golpe directo sí). Determinista; no salió en las 50 partidas de la QA.
  Falta encontrar qué para las balas. Reproducción y datos en docs/BUGS.md.

Cerrado en esta fase: **B-029** (los 9 P2 y 2 P3 de la revisión de Gemini Neon sobre el balance 7B), cada punto con su
prueba (lista en docs/BUGS.md).

## 7. Balance de clases (paso 0)

Detalle en docs/BALANCE.md («Fase 8Q»). Con 5 tandas a habilidad 0,7 (sin meta, ruta corta) las tres clases quedan a
5 puntos entre sí (Rompehielos 55 %, Script-Kiddie 54,5 %, Rootkit 50 %: cumple «≤ 15 puntos»), pero la tasa global
es del **52,9 %** (objetivo 20–40 %: **no se logró**). Tras B-029 casi todas las muertes son en los jefes. En las 50
partidas de la QA (con todas las armas, habilidades, rutas y contratos) las normales ganan el 39 %.

## 8. Lo que NO se pudo comprobar sin una persona

- **La sensación al jugar**: si el control responde bien, si los golpes «pesan», si es justo o frustrante. El bot no siente.
- **Mando físico con vibración**: el remapeo y la vibración se prueban con eventos simulados, no con un mando de verdad.
- **Sonido y música al oído**: que suenen, que no saturen, que los fundidos se oigan bien. En headless el audio no suena.
- **Un monitor distinto**: otras resoluciones, refresco y escalado de Windows; solo se midió en el portátil del arquitecto.
- **Los textos en pantalla**: que no se corten ni se monten en todos los idiomas y tamaños (las pruebas miran el diseño, no la imagen).

## Comprobación final del arquitecto (24 nov 2026, 05:10)
- `bash tools/check.sh`: salida 0 · **324/324 pruebas** · bot 16/16 partidas (inmortal, normal, explorar, azar, 9 armas) · 0 ERROR/WARNING en el log (`logs/check.log`).
- `tools/qa.sh`: **50/50 partidas completas limpias** (tabla en `logs/qa/resumen.md`; 0 logs con ERROR/WARNING; pelea de jefe más larga 251 s).
- Rendimiento con ventana, sin capturas, RTX 4060 Laptop: sala 1280×720 → **142,2 fps de media, 88,1 fps en el 1 % peor**, fotograma máx. 12,9 ms; jefe 1920×1080 → **144,0 fps de media, 111,4 fps en el 1 % peor**, máx. 17,9 ms (`logs/perf-real-sala.json`, `logs/perf-real-jefe.json`). Los fotogramas de carga de sala (140–165 ms) ocurren bajo el fundido.
- Bugs (`docs/BUGS.md`): B-001 a B-033 cerrados; **0 P1 y 0 P2 abiertos**; 3 P3 abiertos (B-034 a B-036).
- Revisión final de otra familia (Antigravity · Gemini 4 Neon · high): **VEREDICTO: APROBADO** en la 2.ª pasada (`docs/tareas/revision-final.md`).
- Exportación: `build/NULL-RUNNER.exe`, 122 259 784 bytes (116 MB), SHA-256 `e5a4378e655c7a6d07330d7ec26cf2e66f53db4a38c0034d7fe4d884206cceaa`; prueba de humo fuera del proyecto: 2/2 partidas, 0 errores.
- Acceso directo: `%USERPROFILE%\OneDrive\Escritorio\NULL-RUNNER.lnk` → el .exe. Apertura comprobada lanzando ese mismo .exe 12 s (con audio mudo por la hora): ventana "NULL//RUNNER", responde, log sin errores; no quedó ningún guardado de prueba.
- **No cumplido / pendiente de una persona:** el balance fino. Tiempos bien (partida ganada ~24–30 min, jefes < 300 s), pero el bot de habilidad media gana 60 % (se buscaba 20–40 %) y hay 25 puntos entre clases (`docs/BALANCE.md`). La vida de los enemigos se multiplicó ×8–13 para alargar los combates y **ninguna persona lo ha jugado**: ver `docs/PLAYTEST.md`, "Para que Juan lo pruebe". Tampoco se han oído el sonido y la música ni se ha probado un mando físico.

## Comprobación v2.3 (26 nov 2026, 19:44)
- `bash tools/check.sh`: salida 0 · **661/661 pruebas** · bot 36/36 partidas, 0 atascadas, 0 errores · sin ERROR/WARNING (`logs/check-v23b.salida`).
- `bash tools/qa.sh`: **60/60 partidas limpias**, cobertura agregada completa (`logs/qa-v23b.salida`).
- Exportación: `build/NULL-RUNNER.exe`, 123 540 200 bytes, SHA-256 `e7adcf71f8cbaa4c3fb262953e2c3149678db82a0ab8f97f1b4223432077c99b`; humo 2/2, 0 errores.
- Revisión de otra familia: Gemini 4 Neon, APROBADO (puntos 1 y 2 en ronda 2; cinemática inicial en ronda 4) — docs/tareas/revision-v2-3.md.

## V2.4 (2026-11-27)
- `bash tools/check.sh` → `CHECK OK`: `667/667` pruebas unitarias (con regresión en `test_solapes_textos.gd`), `balance` OK, `36/36` partidas de bots (`inmortal` 2/2, `normal` 3/3, `explorar` 2/2, `azar` 1/1, `armas` 17/17, `firmware` 6/6, `sprint` 2/2, `infinito` 1/1, `prueba` 2/2) con `0 atascadas; 0 errores`, perf headless `144.9 fps` medio (`130.7 fps` 1 %, `7.82 ms` máx.).
- `bash tools/qa.sh` → `QA OK: 60/60 partidas limpias y estrés sin errores`: `60` partidas (`17` inmortales, `43` normales), `45` victorias, `1096.9 min` simulados (`qa21` `script_kiddie` victoria en `1355.50 s`), cobertura completa y escena de estrés `estres_dash` sin errores.
- Rendimiento en ventana 1080p sin VSync (`--perf --escena=estres_dash`, `60 s`, `NVIDIA GeForce RTX 4060 Laptop GPU`):
  - `--preset=medio`: `234.6 fps` medio (`65.8 fps` 1 %, `4.26 ms` frame medio, `0.93 ms` GPU, `3` tirones >33 ms).
  - `--preset=alto`: `241.4 fps` medio (`66.2 fps` 1 %, `4.14 ms` frame medio, `0.99 ms` GPU, `7` tirones >33 ms).
- Capturas y revisión visual (`hub`, `sala`, `sala:2`, `sala:3`, `jefe`, `tienda`, `minimapa`, `estres_dash`): verificado sin solapes de puertas ni de textos; corrección final en `puerta.gd` (`_poner_iconos()`) re-validada con `check.sh --rapido` (`667/667`) y recaptura de `sala:3`.
- Revisión final de código y capturas: Gemini 4 Neon, `APROBADO` — `docs/tareas/revision-v2-4.md` (Ronda 4).
