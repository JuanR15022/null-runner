# Arquitectura — NULL//RUNNER

Godot **4.7.2 estable**, GDScript tipado. Motor en `tools/godot/` (modo autocontenido, sin instalar nada global).
Leer junto con `docs/GDD.md` (qué es el juego) y `AGENTS.md` (reglas para quien programe).

## 1. Decisiones base
- **Resolución:** ventana 1280×720, estiramiento `canvas_items`, aspecto `expand`. El mundo usa unidades de pixel art (tile = 16 px) y la
  cámara tiene zoom ×3. Texturas con filtro *nearest*. La UI va en `CanvasLayer` a 1280×720 (texto nítido).
- **Render:** Forward+, HDR 2D activado, `WorldEnvironment` con fondo Canvas y glow. Todo debe funcionar también con `--headless`.
- **Escenas mínimas:** cada `.tscn` tiene solo el nodo raíz con su script; **los hijos se crean por código en `_ready()`** (más fácil de revisar por diff
  y menos frágil). Excepción: nada. Los datos del juego viven en `src/datos/*.gd` como constantes (diccionarios tipados), no en .tres.
- **Azar:** toda aleatoriedad de juego sale de `Juego.rng` (RandomNumberGenerator con semilla). Nada de `randf()` global ni de hora del sistema en la lógica.
- **Entrada:** el jugador nunca lee `Input` directo: lee un `ControlFuente` (`ControlHumano` o `ControlBot`). Así el bot juega en headless.
- **Textos:** todo texto visible con `tr("CLAVE")`; claves en `i18n/textos.csv` (columnas: keys, es, en). Español por defecto.
- **Pruebas:** corredor propio `tests/run_tests.gd` (sin addons de terceros).

## 2. Carpetas
```
project.godot  AGENTS.md  README.md  CREDITS.md  export_presets.cfg
src/
  autoload/   eventos.gd  juego.gd  guardado.gd  ajustes.gd  sonido.gd  efectos.gd
  datos/      clases.gd  exploits.gd  sinergias.gd  artefactos.gd  enemigos.gd  zonas.gd  meta.gd  dialogos.gd
  combate/    estadisticas.gd  salud.gd  estados.gd  golpe.gd  proyectil.gd  area_dano.gd
  jugador/    jugador.tscn/.gd  control_fuente.gd  control_humano.gd  ataque_*.gd  habilidad_*.gd
  enemigos/   enemigo.gd (base)  tipos/<id>.gd  jefes/<id>.gd  generador_oleadas.gd
  mejoras/    gestor_exploits.gd  gestor_sinergias.gd  efectos/<id>.gd (solo los que necesitan lógica propia)
  mundo/      sector.gd (grafo de salas)  generador_sala.gd  sala.tscn/.gd  puerta.gd  recogible.gd  tienda.gd  hub.tscn/.gd
  ui/         hud.gd  menu_principal.tscn/.gd  pausa.gd  opciones.gd  eleccion_exploit.gd  dialogo.gd  arbol_meta.gd  fin_partida.gd
  cine/       cinematica.gd (reproductor de guiones)  guiones/*.gd
  arte/       arte.gd (manifiestos → SpriteFrames/iconos/retratos/UI, con caché)  figura.gd (sprite de entidad)  tiles_ambiente.gd
              luces.gd (PointLight2D con tope)  particulas.gd (GPU con respaldo CPU)  fx.gd (efectos de un uso)
  bot/        control_bot.gd  director_bot.gd  informe.gd
  main.tscn/.gd   (raíz: cambia de pantalla; lee argumentos de línea de comandos)
assets/       sprites/  retratos/  ui/  audio/sfx/  audio/musica/  fuentes/  shaders/
i18n/textos.csv
tests/        run_tests.gd  test_*.gd
tools/        godot/ (ignorado en git)  *.py (generadores de arte y sonido)  check.sh
docs/         GDD.md  ARQUITECTURA.md  PROGRESO.md  BUGS.md  QA.md  PLAYTEST.md  ESTILO.md
build/        (salida de exportación; ignorado en git)
```

## 3. Autoloads (singletons)
| Nombre | Archivo | Responsabilidad |
|---|---|---|
| `Eventos` | eventos.gd | Bus de señales global (lista abajo). Sin estado. |
| `Juego` | juego.gd | Estado de la partida (`Juego.partida`: clase, nivel, xp, bits, datos, exploits, artefactos, zona, sala, semilla, decisiones) y meta (`Juego.meta`). `rng`. Iniciar/terminar partida. |
| `Guardado` | guardado.gd | Lee/escribe `user://guardado.json` (meta, historia, ajustes, partida en curso al inicio de cada sala). Versión de esquema + migración. Escritura atómica (tmp + rename). |
| `Ajustes` | ajustes.gd | Volumen por bus, modo de ventana, resolución, V-Sync, sacudida, glitch/destellos, idioma, vibración, stick y remapeo (`asignar`/`restaurar`, intercambio en conflicto). `cambiar(clave, valor)` aplica y guarda al instante. |
| `Sonido` | sonido.gd | `Sonido.sfx("id", posicion?)` (repeticiones atenuadas, tope de copias), `Sonido.musica("contexto")` con fundido, `Sonido.atenuar(motivo, activo)` (diálogos y pausa −30 %). Buses: Master, Musica, SFX. En headless no falla si falta el audio. |
| `Sonido` (V2.6) | sonido.gd | Además: voces habladas pregrabadas (`reproducir_voz(clave)`, `detener_voz()`, `voces_simuladas` para pruebas) con ducking de música y SFX. Números en `DatosVoces`; ver `docs/VOCES.md`. |
| `Efectos` | efectos.gd | `sacudir(fuerza, dur)`, `hit_stop(ms)`, `destello(nodo)`, `particulas("id", pos)`, `numero_dano(pos, n, critico)`, `glitch(intensidad, dur)`. Todo no-op seguro en headless. |

### Señales de `Eventos`
`enemigo_muerto(enemigo, pos)`, `jugador_danado(cant, vida)`, `jugador_muerto()`, `golpe_dado(info: Golpe)`, `xp_ganada(n)`, `nivel_subido(nivel)`,
`exploit_obtenido(id, nivel)`, `sinergia_activada(id)`, `artefacto_obtenido(id)`, `sala_iniciada(sala)`, `sala_despejada(sala)`,
`puerta_elegida(idx)`, `jefe_iniciado(id)`, `jefe_fase(id, fase)`, `jefe_derrotado(id)`, `moneda_cambiada(tipo, total)`,
`partida_terminada(victoria: bool, resumen: Dictionary)`, `decision_tomada(id, opcion)`.

## 4. Combate
- `Estadisticas` (RefCounted): valores base + modificadores (suma y multiplicación) con `obtener("dano")`. Los exploits y la meta solo añaden modificadores.
- `Golpe` (RefCounted): `dano, critico, origen, direccion, empuje, estados: Array, etiquetas`. Todo daño pasa por `Salud.recibir(golpe)`; ahí se aplican
  armadura, invulnerabilidad, escudos y se emiten señales. **Un único camino de daño** = fácil de probar.
- `Estados`: componente con Quemado, Lag, Corrupto, Aturdido (duración, acumulaciones, tick).
- Capas de física (2D): 1 mundo (paredes), 2 jugador, 3 enemigos, 4 golpes_jugador, 5 golpes_enemigos, 6 recogibles, 7 interactuables.
- El jugador y los enemigos son `CharacterBody2D`; proyectiles y áreas de daño son `Area2D`.
- Gestor de exploits: `GestorExploits.aplicar(id)` → modifica `Estadisticas` (los simples, definidos solo con datos) o instancia `mejoras/efectos/<id>.gd`
  (los que reaccionan a señales). `GestorSinergias` mira las etiquetas activas y enciende/apaga cada sinergia.

## 5. Mundo y generación
- `MapaSector.generar(zona, rng, garantizados)` → mapa de nodos del sector (GDD §14.1; `Sector.PASOS` es su columna vertebral).
  `MapaSector.validar` comprueba las garantías. `Exploracion` llena cada sala (objetos `Interactuable`, `Desafio`) y resuelve las interacciones;
  `Sucesos` aplica los eventos de `DatosEventos` y `Modificadores` los efectos de partida. `GeneradorSala.generar(tipo, zona, dificultad, rng)` →
  `DatosSala`: rejilla de tiles (suelo/pared/hueco/peligro), puntos de aparición, posición de puertas y del jugador.
- Tamaños: combate 28–44 × 18–28 tiles; jefe 40 × 26 fijo; tienda y hub hechos a mano por código.
- **Validación obligatoria:** relleno por inundación desde la entrada: todas las puertas y todos los puntos de aparición alcanzables, y ≥ 55 % del
  suelo conectado; si falla, se regenera con otra semilla derivada (máx. 20 intentos; luego sala rectangular vacía). Esto es lo que prueba "ninguna sala imposible".
- Oleadas: `GeneradorOleadas` con presupuesto de dificultad por sala y costes por enemigo; avisos de aparición de 0,6 s antes de que el enemigo exista.

## 5b. Arte y luz (fase 4)
- Los sprites salen de `assets/sprites/manifiesto_{personajes,mundo,expansion}.json` (claves `fotogramas` o `frames`). `Arte` los lee una vez
  y crea por código, con caché, los `SpriteFrames` (un `AtlasTexture` por fotograma), iconos 16/32, retratos (normal y "habla"), piezas de UI y atlas.
  Nada falla si una pieza no carga: devuelve null y la entidad sigue con su marcador dibujado en `_draw`.
- `Figura` (hija `Figura` de cada entidad): `AnimatedSprite2D` con sombra y pies en el pivote del manifiesto, volteo por dirección y material
  `assets/shaders/entidad.gdshader` (destello, contorno de élite, disolución al morir, camuflaje, tinte por estado). Las balas usan `aditivo.gdshader` (HDR, sin luz).
- `MapaSala` usa el TileSet del ambiente (`TilesAmbiente`): autotile de paredes/huecos por máscara (arriba 1, derecha 2, abajo 4, izquierda 8), suelo
  con variantes por un azar derivado de `rng_mundo` (no gasta el de la sala), peligro animado y capa de decoración.
- Luz: `WorldEnvironment` (fondo Canvas, glow con umbral HDR, tonemap) en `PantallaPrincipal.crear_entorno()`; cada sala pone su `CanvasModulate`
  y un nodo `Luces` que deja como mucho `DatosArte.LUCES_MAX` (40) luces encendidas. Oclusores de pared: `DatosArte.OCLUSORES` (apagado hasta medir).
- Pantalla: `Efectos` crea dos `CanvasLayer` con shaders (onda de choque en la capa 1; glitch, aberración, viñeta y líneas en la 2); la HUD va en la 3.
  Todo se apaga con `efectos_pantalla`, y sin pantalla (headless) no se crean luces, partículas ni shaders.
- Rendimiento: `-- --perf [--segundos=N] [--informe=ruta] [--oclusores]` juega con el bot y escribe `logs/perf.json`.
- Fase 4B: la sala ordena por Y (`DatosArte.Z_ENTIDADES` para personajes, objetos altos y decoración; `Z_SUELO` para lo plano).
  `Precalentar` carga en el menú todo lo que el combate pedía de forma perezosa y compila pipelines al entrar en cada sala.
  Capturas: `-- --perf --escena=<DatosArte.ESCENAS_CAPTURA> [--zona --clase --arma --jefe --capturas --cada]`; `tools/capturas.sh`.
- **V2-1: orden de dibujo (regla única, `OrdenDibujo`).** Capas en `DatosArte` (sin números sueltos): `Z_FONDO` < `Z_SUELO` (lo plano:
  capa base, marcas `Tile.MARCA`, peligros, grietas, baldosas, avisos, puertas) < `Z_ENTIDADES` (personajes, objetos, decoración y muebles)
  < `Z_ENCIMA` (rótulos del mundo, muro de hielo) < `Z_VELO` < `Z_BALAS`/`Z_PARTICULAS` < `Z_FX` < `Z_NUMEROS` < `Z_CINE`.
  En `Z_ENTIDADES` todo se ordena por la **Y de su base**: la posición de una entidad (`Jugador`, `Enemigo`) es el **centro del cuerpo**
  (colisión y lógica) y su `Figura` va `pie` píxeles más abajo con el pivote en los pies; `OrdenDibujo.preparar(entidad)` le activa
  `y_sort_enabled`, así la Figura se ordena en la sala por los pies. Los tiles `deco_*` llevan `y_sort_origin` = borde inferior de su casilla
  (las piezas de 1×2 suben con `texture_origin` y apoyan en la misma casilla). `OrdenDibujo.clave(item)` / `clave_celda` / `clave_entidad`
  dan la clave efectiva (z efectivo, Y de orden) que usan las pruebas (`tests/test_superposicion.gd`).
- **V2-1: lo sólido.** `DatosSala.solida(i)` (= no transitable) cubre pared, hueco, grieta, decoración y `Tile.MUEBLE` (pedestales de la
  Archivista, muebles del hub). La colisión de todas las casillas sólidas la pone la capa base `MapaSala` (paredes y huecos con su pieza;
  decoración y muebles con la alternativa `TilesAmbiente.SOLIDA` del suelo); la capa `Decoracion` solo dibuja. Navegación, visión, balas
  y láseres paran en ella. El generador solo pone decoración donde `admite_objeto` (a más de 1 casilla de entrada, puertas, reserva,
  apariciones y centro, y con sus 8 vecinos libres: nunca parte la sala); las salas de jefe convierten su decoración en marcas planas.
- **V2-1: aparición segura.** `Sala.punto_libre(pos, radio)` (o `Sala.libre_para(nodo, pos, radio)` si no se tiene la sala) devuelve el
  punto libre más cercano (casilla alcanzable desde la entrada y sin solaparse con sólidos con ese radio). Pasan por ella los avisos y
  enemigos de oleadas, refuerzos e invocados, recogibles soltados, torretas, señuelos y los saltos del Espejo y de la Archivista.

## 6. Bot y simulador
`godot --headless --path . -- --bot --partidas=50 --semilla=1 --clase=todas --informe=logs/bot.json`
- `DirectorBot` arranca partidas completas sin menús, con `Engine.time_scale` alto y sin esperas de cinemáticas (se saltan).
- `ControlBot`: esquiva proyectiles y avisos, mantiene distancia según clase, ataca al más cercano, usa habilidad y dash, elige puertas y exploits con una
  heurística simple. Parámetro `--habilidad=0..1` (qué tan bien juega) y `--inmortal` (para recorrer todo el contenido buscando errores).
- Informe JSON: por partida → victoria, sala alcanzada, tiempo simulado, daño recibido por sala, exploits, causa de muerte; global → tasa de victoria por
  clase, duración media, salas atascadas (> 180 s simulados sin progreso = error), errores del log.
- El proceso sale con código ≠ 0 si hubo un error de script, una sala atascada o una sala no válida.
- Simulador de balance (fase 7B): `bash tools/balance.sh [--partidas=N] [--procesos=P] [--solo=grupos] [--informe-solo]` lanza tandas del bot en
  paralelo (máx. 6 procesos, APPDATA propio por proceso en `logs/balance/appdata/`, semillas distintas) y `tools/balance_informe.gd` escribe
  `docs/BALANCE.md` con `AnalisisBalance` (`src/bot/analisis_balance.gd`; objetivos en `src/datos/balance.gd`). Opciones nuevas del bot:
  `--meta=nada|mitad|completo|progresivo` (árbol de PARCHE de cada partida; progresivo compra con lo ganado hasta completarlo),
  `--contrato=a,b` (un contrato por partida, rotando) y `--aprende` (anticipa mejor los patrones de un jefe con cada intento). El informe
  añade por partida `salas_bot` (zona, columna, tipo, tiempo, tiempo de combate y daño de cada sala), `muerte` (zona, columna, tipo y causa,
  con el patrón si fue un jefe) e `intento` en cada pelea de jefe.

## 7. Comandos (desde la carpeta del juego, en Git Bash)
```
GODOT=tools/godot/Godot_v4.7.2-stable_win64_console.exe
$GODOT --headless --path . --import                      # importar recursos (después de añadir assets)
$GODOT --headless --path . -s tests/run_tests.gd         # pruebas; sale 0 si todo pasa
$GODOT --headless --path . -- --bot --partidas=5         # bot
bash tools/check.sh                                      # todo lo anterior + falla si el log tiene ERROR o WARNING
```

## 8. Guardado (esquema v2; v1 se migra: nodo = sala)
```json
{"version":2,"meta":{"datos":0,"nodos":{},"partidas":0,"victorias":0,"finales":[],"sobrecarga":false},
 "historia":{"dialogos_vistos":{},"bit_en_hub":false,"intro_vista":false,"fragmentos":[],"series":[],"escondidos":{},"escondidos_hub":[]},
 "ajustes":{"vol_master":0.8,"vol_musica":0.7,"vol_sfx":0.9,"pantalla_completa":true,"resolucion":"1280x720","efectos_pantalla":true,"teclas":{}},
 "partida":null}
```
`partida` (si hay una en curso) guarda: semilla, clase, zona, índice de sala (columna del mapa), nodo, visitados, vida, nivel, xp, bits, datos recogidos,
exploits, artefactos, decisiones, llaves, efectos temporales, pactos y registros de exploración. Tras una decisión de jefe se guarda con `despejada`.
Fase X2 (mismo esquema v2; las claves nuevas se completan al leer): `partida` añade arma, habilidad_clase, contratos, mapa_version,
usados_sala, efectos_sala, llaves_sector, artefactos_sector, vistos y dano_hecho; `historia` añade armas, habilidades, seleccion, logros,
contadores, records, vistos, eventos_distintos, cosmeticos, colores, encargo, contratos_activos, contratos_desbloqueados, premios_serie,
artefacto_inicial, retirada_extra, hub_abiertas, hub_nuevas y visitas_hub.
Fase X3 (punto de control coherente): `partida` añade ataques, habilidades_usadas, sala_registrada, evento_sorpresa, tienda_sala y rm_sala.
Al usar un objeto, comprar, decidir ante un jefe o cambiar la historia en plena sala, la partida queda con guardado pendiente y se guarda
entera (con la historia) en cuanto la sala está estable: despejada, sin pelea extra, hackeo, minijuego, oferta, pregunta ni decisión pendientes
y sin botín en el aire (`Partida.punto_estable`). La foto (`Partida.foto_sala`) va con `despejada`, la sala ya sumada al tiempo y al recorrido
(`sala_registrada`: al salir solo se suma lo de después), el evento sorpresa del nodo y la tienda con lo vendido. Hasta entonces el archivo
conserva el punto de control anterior: al continuar no se duplica ni se pierde nada.
Fase X4: nada escribe el punto de control a mitad de unos efectos (la historia en plena sala solo lo marca; se escribe en `Partida._physics_process`)
y nada escribe la historia por separado mientras hay partida en una sala. Continuar una sala despejada no repite su regeneración ni gasta `rm`.
Se guarda al entrar a cada sala, en los puntos de control y al cambiar meta/ajustes. Al cargar un archivo corrupto: copia `.bak` y empieza limpio sin fallar.
**V2-3 (esquema v3):** migración aditiva (claves nuevas en GDD §15.1); antes de escribir encima de un guardado de versión anterior
queda `guardado.v<N>.bak` (una vez por versión); si un guardado antiguo no se puede migrar no se escribe encima; uno de versión
futura no se toca. Armas con rareza: `Jugador.firmware` (`GestorArma`), `Armeria` (caídas, recogida, comerciante), `Tienda` ampliada;
FX en `DatosEfectosArma.CATALOGO` (respaldo de `DatosArte.CATALOGO_EFECTOS`).
**V2-4 (personajes y skins):** datos en `src/datos/personajes.gd` (desbloqueo, números de la Daemonista y el Phreaker),
`src/datos/skins.gd` (paletas, condiciones, `skin_de` con vuelta a `serie`) y `src/datos/efectos_personajes.gd` (recetas de
FX; `Efectos.disparar` las busca tras las de armas). La pasiva de la Daemonista es el nodo `Procesos` (hijo del jugador,
`src/jugador/procesos.gd`, con `Proceso` y `ProcesoKamikaze`); la del Phreaker y los exclusivos de ambas se aplican en
`GestorCombate._preparar_clase`. La skin llega a la Figura por `Figura.aplicar_skin` (uniformes `skin_*` del shader de
entidad) y a las vistas dibujadas por `Figura.material_skin`. Arte: `tools/arte/gen_v24.py` → `manifiesto_v24.json`.
ARCONTE: emisor `cron` en `Emisor` y copias en `DatosJefes.COPIAS`. El portal bloquea en `PantallaPrincipal._empezar_seleccion`.

**V2.3 (ranuras de guardado; números y cuentas en `src/datos/ranuras.gd`):** el guardado deja de ser un solo archivo.
- **Ranuras de campaña** (`DatosRanuras.CAMPANA` = 4): cada una es un guardado completo con el esquema v3 de siempre en
  `user://ranuras/ranura_<N>.json` (meta, historia, `partida` y `partida_arcade`). `Guardado.RUTA` ya no nombra un archivo
  fijo: es «el guardado del juego» y `Guardado.ruta_real` lo lleva a la ranura activa, así que todo el código que guarda o
  lee con la ruta por defecto trabaja sobre la ranura activa sin saberlo. Cualquier otra ruta (las de las pruebas) es ese archivo.
- **Ranura PRUEBA** (`user://ranuras/prueba.json`, `Guardado.ruta_prueba`): ahí va SIEMPRE la partida en modo prueba (la
  marcada `modo_prueba`), de la historia o del Arcade. `Guardado.guardar_partida` la desvía por su marca (o con
  `de_prueba` al vaciar su hueco) y en la ranura de campaña solo escribe el progreso (la instantánea de `ModoPrueba`) con
  sus dos huecos tal como estaban. Es el arreglo de B-054: antes la partida de prueba se escribía en el hueco de la campaña
  y «Continuar» llevaba para siempre a ella. Sin partidas dentro, el archivo de prueba se quita.
- **Global** (`user://global.json`): lo que es de la cuenta y no de una campaña. Historia: logros, contadores, récords,
  galería (`vistos`), eventos distintos y `armeria_vista`; meta: `records_arcade`. También recuerda la ranura activa. Al
  leer una ranura se une encima (`DatosRanuras.fusionar`: listas unidas, de cada contador el mayor, de cada récord el
  mejor; los récords del Arcade, los del global) y al escribirla se actualiza. Por ranura queda la campaña: datos, árbol de
  PARCHE, finales, partidas, lore, diálogos, hub, personajes, armas y skins desbloqueados, cosméticos y la partida en curso.
  Criterio: un logro o un arma vista «ya pasó» y no tiene sentido volver a ganarlo en otra campaña (y en Steam los logros son
  de la cuenta); lo que hace que una campaña nueva empiece de cero (historia, mejoras, desbloqueos comprados) es de la ranura.
- **Operaciones** (`Guardado`): `activar_ranura` (la meta y la historia en memoria cambian dentro de los mismos
  diccionarios, que otros objetos tienen por referencia; no se puede con una partida de prueba abierta), `copiar_ranura` y
  `borrar_ranura` (nunca destruyen: de lo reemplazado o borrado queda `<archivo>.bak`), `resumen_ranura` (lo que enseña
  la tarjeta: `DatosRanuras.resumen`) y `borrar_progreso` (Opciones: limpia la ranura activa y conserva lo global).
- **Migración** (`Guardado.migrar_ranuras`, una vez, al arrancar): `user://guardado.json` pasa a la ranura 1 y siembra el
  global; el archivo antiguo no se toca. Si la partida que había era de prueba, va a la ranura PRUEBA y en la ranura 1 queda
  la partida normal de la copia por versión (`guardado.v<N>.bak`) siempre que desde esa copia no se haya acabado ninguna
  partida (mismas `partidas` y `victorias`).
- **Pantalla** (`src/ui/panel_ranuras.gd`): «Jugar» abre la selección de partida (V2.5: «Continuar» ya no: carga directo
  la historia en curso guardada más recientemente, `Guardado.ranuras_para_continuar` por la marca `guardada_en` o, si falta,
  la fecha del archivo; la activa gana los empates; una ranura ilegible o de versión futura se salta y se ve así en su
  tarjeta; si ninguna carga, se abre la pantalla con un aviso). Nueva partida y borrar piden confirmación con el foco en
  «Volver»; un botón de un panel ya cerrado no actúa (`_accion_del_panel`, evita dobles pulsaciones). Cada tarjeta es
  un botón con foco (teclado, ratón, cruceta y stick izquierdo por `NavegadorStick`). El tiempo jugado de la campaña es
  `historia.tiempo_total` (clave aditiva: se suma al acabar cada partida) más el de la partida en curso.

**V2-5 (Arcade):** `partida_arcade` es un segundo hueco de partida en el mismo archivo (aditivo, sin subir VERSION). Cada
escritura de un hueco conserva el otro tal como está en el disco (`Guardado._base_con_partidas`); un hueco del Arcade ilegible se
descarta (null) sin invalidar la meta ni la historia. Las reglas por modo viven en `Modo` (src/mundo/modo.gd) y
`DatosArcade.REGLAS`: la Partida y la Sala le preguntan; no hay comparaciones de nombre de modo repartidas por el código.
