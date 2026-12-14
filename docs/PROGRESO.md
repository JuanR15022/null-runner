# PROGRESO — NULL//RUNNER

Quien retome lee esto primero.

## Fase 0 · GDD y arquitectura

- [x] 23 nov 11:12 · Arranque del repositorio y Godot 4.7.2 en `tools/`.
- [x] GDD y arquitectura. Las decisiones creativas del GDD siguen abiertas a Juan.

## Fase 1 · Prototipo en gris

- [x] Proyecto Godot, autoloads, guardado v1, entrada de teclado/mouse y mando, textos en español e inglés.
- [x] Sala de 36×22 tiles con tres oleadas, Escáner y Centinela, XP, ataques y habilidades de las tres clases, dash, impactos y HUD.
- [x] Reinicio con R o X al terminar. Las teclas 1/2/3 reinician la sala con la clase elegida.
- [x] Pruebas y bot acelerado con informe en `logs/bot.json`. `bash tools/check.sh` registra la importación y las pruebas en `logs/check.log`.

## Fase 2A · Partida completa en gris

- Menú, Sótano con selector de clase y portal, tres sectores de ocho salas, tienda, élites, jefes provisionales, victoria y resumen de muerte. E o X activa la puerta cercana. La elección de exploit pausa la partida.
- Seis arquetipos de sala con colisiones y validación por inundación. La semilla de mundo reproduce el mapa, las oleadas y las recompensas al continuar. El punto de control conserva la vida, las monedas, los exploits, los artefactos y el estado del azar de combate.
- Ocho exploits comunes tienen sus tres niveles funcionales. Los demás aparecen como provisionales. La tienda identifica el artefacto antes de cobrar. Los datos acumulados pasan a la meta al finalizar.
- La revisión de fase 1 quedó incorporada en combate, componentes de clase, guardado, sonido y pruebas. El bot comparte la partida del jugador. Los informes de las dos simulaciones están en `logs/bot-inmortal.json` y `logs/bot-normal.json`.
- `bash tools/check.sh` comprueba 2.000 semillas, la reanudación desde disco, la economía y cinco partidas. El detalle de cada ejecución queda en `logs/check.log`.

## Fase 2B · Mejoras, tienda y PARCHE

- Los 36 exploits tienen tres niveles, rareza y etiquetas. Las tres clases usan sus variantes de arma. Las ocho sinergias se anuncian al activarse y los doce artefactos se consiguen en élites, jefes y tiendas.
- Las ofertas ponderan suerte y afinidad, excluyen mejoras al máximo y admiten re-tiradas. La tienda vende curación, dos exploits y un artefacto, con un exploit extra por meta. El inventario de pausa muestra las descripciones en español e inglés.
- El Sótano tiene el árbol persistente de PARCHE y el interruptor de Sobrecarga. La revisión 2B fijó los costes definitivos que se indican en la fase 3A. La victoria desbloquea Sobrecarga mientras se incorporan los finales.
- El bot prioriza completar sinergias. Sus informes registran cuántas veces se eligió cada exploit y la tasa de victoria de las partidas con cada sinergia.
- Las pruebas cubren los efectos por nivel, las tres clases, los artefactos, la tienda, el progreso persistente, la entrada de menú en headless y 10.000 tiradas de ofertas. El resultado completo se guarda en `logs/check.log`.

## Fase 3A · Enemigos, élites y zonas

- Los diez enemigos del GDD y los gusanitos usan avisos de aparición y ataque. El Cortafuegos bloquea de frente, Cuarentena se aturde contra paredes, el Daemon mantiene hasta cuatro escáneres propios y las explosiones de muerte dejan tiempo para salir.
- Cada zona tiene su paleta, composición, peligro y escala de vida y daño. Los dos primeros combates presentan una especie nueva por sala. El informe del bot registra el presupuesto, los daños por atacante, las causas de muerte, las compras y las elecciones reales.
- Las élites llevan aura dorada y un modificador. Veloz corre un 40 % más, Blindado reduce un 35 % el daño, Explosivo deja una detonación avisada y Vampiro recupera la mitad del daño que causa. Al morir dejan un artefacto recogible.
- Las revisiones 2A y 2B incorporaron la detección documentada en `docs/BUGS.md`, los estados de combate, la protección del guardado y las puertas con previsiones por rama. PARCHE requiere completar el nodo anterior. Los seis costes de base son 30, 60, 120, 200, 320 y 450. El primer nodo cuesta 15, 23 y 30 por rango. Los exploits de tienda cuestan 18, 24 o 32 bits según su rareza.
- `bash tools/check.sh` ejecuta las pruebas de combate y economía, la generación con 2.000 semillas, la persecución con colisiones reales en 200 salas y cinco partidas del bot. El log queda en `logs/check.log` y los dos informes JSON se verifican contra sus resultados por partida.

## Fase 3B · Jefes

- CERBERO, LA ARCHIVISTA y ARCONTE tienen tres fases con su vida del GDD (`src/enemigos/jefes/`). Cada ataque sigue el ciclo aviso → ejecución → ventana para pegar. Al cruzar el 66 % y el 33 % hay una transición invulnerable de 1,1 s con una onda que empuja, y se emite `jefe_fase`. La presentación dura 3 s y se salta con E o con el ataque. El HUD muestra la barra del jefe con las marcas de fase.
- Los patrones salen de `Emisor` (radial, abanico, espiral, apuntado, muro con hueco, rejilla de láseres, carga, archivo, lluvia, rayo barrido, ondas con hueco y explosión). Los números están en `src/datos/jefes.gd`. ARCONTE copia en la fase 2 la habilidad de la clase. En la fase 3 encoge la arena y obliga a sobrevivir 20 s antes del golpe final, cuando recibe el triple de daño. Quemar los recuerdos le quita el 20 % de la vida.
- Las salas de jefe miden 40×26 y se generan por código: el jefe aparece en el centro, la Archivista tiene cuatro pedestales y la arena mínima de Arconte está marcada. Al vencer al jefe se recibe un artefacto, curación completa y 25, 40 o 60 datos. Después se emite `decision_pendiente(id)` y, hasta la fase 3C, se toma la opción por defecto.
- `tests/test_jefes.gd` simula con conjuntos alcanzables que cada patrón, desde cinco posiciones y con dos semillas, deja una trayectoria sin daño a 150 px/s con un dash. También limita el daño por golpe al 25 % de 90 y prueba los umbrales, la muerte con recompensa y 60 s de pelea de cada jefe con cada clase. El bot salta la presentación, busca huecos y zonas seguras y se aparta de las amenazas. Su informe incluye en `jefes` la duración, la fase alcanzada y el daño por patrón.

## Fase 3C · Historia

- Diálogo (`src/ui/dialogo.gd`): retrato desde `assets/retratos/<id>.png` (en headless, recuadro con color e inicial), nombre, texto letra a letra con `dialogo_letra`, avance con E, ataque, Enter, clic o botón A, Esc salta hasta las opciones. La opción bloqueada sale tachada con su motivo. Los guiones son datos en `src/datos/dialogos.gd`.
- Hub /dev/null (`src/mundo/hub.gd`): sala por código con ECO, PARCHE (después del diálogo abre su árbol), LUCI, BIT si fue liberado (regala un artefacto común al empezar cada partida), interruptor de Sobrecarga y portal con selector de clase. Cada NPC dice una parte nueva por visita y repite la última; las visitas quedan en `historia.dialogos_vistos`.
- Decisiones 1-3 con contadores Empatía/Control: absorber da +20 % de daño en toda la partida, quemar quita el 20 % de vida a ARCONTE y liberar trae a BIT al hub. Con Empatía 0 la opción "Abrir la Malla" queda tachada. Tras el trono se reproduce el final A o B con sus variantes, después los créditos, se registra `meta.finales`, se desbloquea Sobrecarga y se vuelve al menú.
- Cinemáticas (`src/cine/cinematica.gd`, guiones en `src/cine/guiones.gd`): intro (la primera vez y con "Ver intro" en el menú), líneas de presentación y muerte de los jefes, líneas de fase de ARCONTE, finales y créditos. Se saltan manteniendo E, Esc o ataque; en modo bot se saltan solas.
- Textos del GUION §5: subtítulo y frase al azar al morir, carteles "SALA DESPEJADA" y "NIVEL +1", carteles de controles en la primera sala de la primera partida.
- El bot acepta `--decisiones=empatia|control|azar` (o una lista que rota por partida). check.sh corre las inmortales con `empatia,control` (una por final) y las normales con `azar`; el verificador exige que cada victoria tenga el final que le toca.
- Revisiones 3A y 3B (puntos 1–15) resueltas en código y pruebas (B-002 agravado, B-003, B-004 y B-005 cerrados en `docs/BUGS.md`). Pendiente para quien delegó: eliminar `src/enemigos/jefes/marcador.gd` y sus constantes `JEFE_*` (punto 16 de 3B) y ejecutar `bash tools/check.sh`.

## Fase X1 · Mapa con rutas, salas opcionales, secretos, eventos y lore (GDD §14.1–14.4)

- Revisión 3C (P3 1–9) resuelta: fuera `marcador.gd` y las constantes `JEFE_*`; el ataque ya no salta cinemáticas y no avanza líneas en sus primeros 0,3 s; guardado justo tras decidir (al continuar, la sala del jefe sale despejada, sin jefe ni premio repetido); `verificar_informe.gd` recibe el modo esperado; `--revivir` arranca con `Partida.empezar`; pruebas de la pausa del jefe y de continuar tras un jefe; el aviso de fase no captura la entrada; `BIT_REGALO` en el HUD, `CINE_SALTAR` según teclado o mando; la política azar usa su propio generador.
- Mapa de nodos (`src/mundo/mapa_sector.gd`, datos en `src/datos/mapa.gd`): la antigua fila de 8 salas es la columna vertebral (carril 0); columnas 1–5 con 2–3 carriles, élite obligatoria y jefe; 3–5 opcionales por sector colgando entre columnas (desvío: una sala más; atajo: salta una). Entre los tres sectores salen los seis tipos opcionales en la columna vertebral. `Juego.partida["sala"]` es la columna (dificultad, presentación de enemigos y HUD no cambian) y `"nodo"` el nodo. Puertas = salidas del nodo con tipo y premio; el jefe tiene el portal. Pantalla de mapa con la acción `mapa` (Tab / Select) o desde la pausa; minimapa en el HUD al despejar; niebla salvo antena, nodo de meta del mapa o `ls`.
- Guardado v2 (`Guardado.VERSION = 2`): migración v1 → v2 (nodo = sala, visitados = salas anteriores) y claves nuevas de partida (llaves, efectos, pactos, recorrido, secretos...) y de historia (fragmentos, series, NPC escondidos).
- Salas opcionales y secretos (`src/mundo/exploracion.gd`, `interactuable.gd`, `desafio.gd`, números en `src/datos/secretos.gd`): desafío con las 8 reglas (premio doble o normal), evento, tesoro con y sin cerradura, cámara de memoria (a veces con NPC), bóveda (1 de 3 artefactos), atajo inestable (2 salas con +25 % de daño recibido). Paredes agrietadas en ~1 de 4 combates con sala oculta tallada y validada (`GeneradorSala.tallar_oculta`, `DatosSala.oculta_valida`); se rompen con 3 golpes o una explosión. Terminales con hackeo de 6 s junto a la terminal mientras llegan 1–2 oleadas, eligiendo 3 de `ls`, `sudo`, `rm`, `cat`, `make`. Llaves (máx. 3, HUD; élites, salas ocultas, eventos, desafíos). 7 pactos de altar. Cofres trampa (Glitch élite).
- Eventos (`src/datos/eventos_raros.gd` + motor `src/mundo/sucesos.gd`): los 18 ids del GDD §14.3 con condiciones (opción tachada con su motivo), probabilidades visibles en el texto y efectos; usan la caja de diálogo. Salen en nodos Evento y con un 8 % tras un combate. Efectos de partida en `src/mundo/modificadores.gd`.
- Lore (`src/datos/lore.gd`): 24 fragmentos escritos (4 series × 6) sin repetir hasta tenerlos todos, por cámaras, salas ocultas, `cat` y jefes. 4 NPC escondidos: con 2 encuentros quedan en `historia.escondidos_hub` (el hub los usa en la fase X2).
- Bot: `--ruta=corta|explorar|azar` (puertas, objetos, eventos, altares y terminales). El informe suma nodos por tipo, secretos, eventos y desafíos. `check.sh` añade una partida inmortal `--ruta=explorar` y comprueba que entre todos los informes se visitan los 11 tipos de nodo.
- Pruebas nuevas: `test_sector` (mapa, 2000 semillas), `test_salas_opcionales`, `test_desafios`, `test_terminal`, `test_llaves`, `test_pactos`, `test_eventos_raros`, `test_lore`, `test_salas_ocultas` (1000 semillas) y la migración en `test_guardado`.
- Arte: objetos y mapa con marcadores dibujados por código hasta la fase 4 (ids de objetos: cofre, terminal, grieta, altar, fragmento, llave, evento, boveda, baldosa, nodo).

## Fase X2 · Builds por clase, hub que crece, contratos, logros y Archivo (GDD §14.5–14.7)

- Revisión X1 resuelta: B-006 a B-010 cerrados en `docs/BUGS.md` con sus pruebas (`tests/test_revision_x1.gd`). P3: premio de desafío raro+ y llave (fallar no da nada extra), `mapa_version` en la partida (si cambia, se recoloca al inicio del sector con lo ganado), validación de las claves nuevas en `guardado.gd`, números a `src/datos` (apuesta con valor esperado 1, desplazamientos y radios de exploración), política del bot en `src/bot/politica_bot.gd`, `Sucesos` usa el azar recibido también para el artefacto, topes de 2 artefactos opcionales y 4 llaves por sector, premios reales de las series y escena extra tras los créditos con los 24 fragmentos. El clon de `fork` comparte la vida con NULL.
- Armas y habilidades (`src/datos/armas.gd`): 3 armas y 3 habilidades por clase como componentes `ataque_*.gd` / `habilidad_*.gd` (hacha, martillo, guanteletes, pistola, escopeta, láser, dagas, cuchillas, látigo; embestida, muro de hielo, grito de guerra, fork, torreta desplegable, ssh, camuflaje, señuelo, cadena de minas). El modo del arma decide multihilo, perforar y rebote (tabla al principio de `armas.gd`); el resto de exploits de ataque valen para todas porque todo daño de arma pasa por `Jugador._crear_golpe`. 12 exclusivos de clase en `DatosExploits.CATALOGO` con `"clase"` (solo se ofrecen a su clase).
- Portal: clase → arma → habilidad con vista previa dibujada y ficha (`src/ui/paneles_hub.gd`); la elección se recuerda en `historia.seleccion`; variantes bloqueadas caen a la de base. Desbloqueos persistidos en `historia.armas` / `historia.habilidades` (Abuela COBOL con datos o logros).
- Hub que crece (`src/datos/hub.gd`, `src/mundo/hub.gd`): 9 zonas unidas por pasillos que se abren por progreso, cartel NUEVO hasta pisarlas y mini-escena (nombre y línea de ECO que avanza sola). NPC escondidos con diálogos por partes (5/5/4/5) y servicios: El Cartero (1 llave al empezar y 8 encargos de 3 partidas), Abuela COBOL (altar de variantes), 404 (Sala de espejos con 3 maniquíes, medidor de daño por segundo y prueba libre de exploits y combinaciones), Kernel Pánico (tablón de contratos). Secretos: pared agrietada con la sala del desarrollador (créditos en el suelo), gato que cambia de sitio en cada visita, cartel según las muertes, jardín de BIT y Mirador según el final.
- Archivo: lore por series con botón para cobrar el premio de cada serie, lista de logros, récords y galería de enemigos y jefes vistos.
- Contratos (`src/datos/contratos.gd`, `src/mundo/contratos.gd`): los 10 con su regla, hasta 3, bonus de datos al acabar y créditos especiales al ganar con 3. Reloj y Frágil se desbloquean con la serie Actas y con el logro de 3 contratos.
- Logros (`src/datos/logros.gd`, `src/mundo/logros.gd`): los 30 con seguimiento en `historia` (contadores, récords, galería), aviso en el HUD y premio pagado una vez (datos, colores de visor y estela, variantes, contrato, fragmento). Colores elegibles en el armario de la Plaza.
- Bot: `--arma=`, `--habilidad_clase=` (id, `rotar` o al azar entre las desbloqueadas), `--todo_desbloqueado`, `--contratos=N`, `--sectores=N`. El informe desglosa victorias por arma y habilidad. `check.sh` añade una partida `--ruta=azar` y 9 partidas de un sector que pasan por las 9 armas y las 9 habilidades con 3 contratos. Ahora tarda unos 10 min (las pruebas tienen 15 min de margen: las de jefes ya rozaban los 5 min de antes).
- Pruebas nuevas: `test_armas` (daño, cadencia, efectos, matriz arma × exploits de ataque, exclusivos), `test_habilidades`, `test_contratos_juego`, `test_logros`, `test_hub`, `test_archivo`, `test_revision_x1`. `run_tests.gd` admite `-- --solo=test_a,test_b`.

## Fase 4 · Arte y luz

- Cargador (`src/arte/arte.gd`): lee los tres manifiestos (acepta `fotogramas` y `frames`) y crea por código, con caché, los `SpriteFrames`, iconos 16/32, retratos (normal y "habla"), piezas de UI y atlas. `Figura` (`src/arte/figura.gd`) pone el sprite animado con sombra y pies en el pivote, se voltea según la dirección y lleva el material de entidad. Lo usan NULL (variante por clase y arma), los 12 enemigos, los jefes (CERBERO cambia de sprite por fase), la sombra del evento (tu sprite oscurecido), los NPC del hub y escondidos, el gato, maniquíes, recogibles, puertas y portal, objetos de exploración (cofres normal/cerradura/trampa, terminal, grieta por zona, altar, fragmentos, llave, bóveda, baldosas, nodo), invocaciones, minas, torreta, señuelo, bomba lógica, muro de hielo, cuchillas, balas (bala de jugador, enemiga, de jefe y perdigón) y actores de las cinemáticas. FX de un uso (`src/arte/fx.gd`): tajo/dagas/látigo/guantelete apuntando a donde se apunta, fogonazo, onda del martillo, grito, ssh, explosiones, impactos, muerte, rayo, onda de fase y efectos de estado. Si un sprite no carga se mantiene el marcador dibujado.
- Tiles (`src/arte/tiles_ambiente.gd`): TileSet por ambiente (zona1-3 y hub) desde el atlas con autotile de paredes y huecos por máscara, variantes de suelo con un azar derivado de `rng_mundo` (no gasta el de la sala: la generación no cambia), peligro animado y capa de decoración. El hub usa además el atlas extra (arcos de cada zona, farolillos, alfombra, muebles del taller, el archivo y el mirador, ventanal según el final).
- Luz (`src/arte/luces.gd`): `WorldEnvironment` con glow por umbral HDR y tonemap; `CanvasModulate` oscuro por zona con su acento; `PointLight2D` con textura radial generada en jugador, jefes, puertas (roja cerrada, verde abierta), recompensas, peligros, objetos, NPC, torreta y decoración luminosa. Un nodo `Luces` por sala deja como mucho 40 encendidas (prioridad y cercanía). Las balas no llevan luz: material aditivo con color HDR. Oclusores de pared: implementados pero apagados (`DatosArte.OCLUSORES`) hasta medir con `-- --perf --oclusores`.
- Shaders (`assets/shaders/`): `entidad` (destello de golpe, contorno dorado de élite, disolución en píxeles al morir, camuflaje del Rootkit, tinte por estado), `pantalla` (glitch ≤ 0,25 s al recibir daño, en transiciones y en fases de jefe; aberración cromática breve en golpes fuertes; viñeta y líneas de escaneo), `onda_choque` (explosiones, martillo, grito, fases de jefe) y `aditivo` (balas). Todos se apagan con `efectos_pantalla` y no existen en headless.
- Partículas (`src/arte/particulas.gd`): GPUParticles2D con respaldo CPUParticles2D convertido de las mismas para golpes, críticos, muerte, dash (más la estela del sprite), recoger, subir de nivel, aparición, puertas y bits flotando por la sala con el color de la zona.
- Interfaz (`src/ui/tema.gd`, `src/ui/barra.gd`): paneles y botones 9-patch en el tema por defecto, fuente monoespaciada del sistema (SystemFont con respaldo a la de Godot), tarjetas de exploit por rareza con icono, HUD con barras de vida, XP y jefe del arte, iconos de monedas, llaves, estados, exploits, habilidad, dash y desafío, iconos de teclas o mando según el último dispositivo, retratos que alternan la variante "habla" al escribir, retícula como cursor, logo y portada en el menú, mapa con iconos de nodo, conectores y "estás aquí", Archivo con marco, iconos de serie y logro, sello y galería con sprites; iconos en inventario, tienda, árbol de PARCHE, tablón de contratos, selector de armas y habilidades y comandos de terminal.
- Rendimiento: `-- --perf` (`src/bot/modo_perf.gd`) juega 60 s con el bot a velocidad real y escribe `logs/perf.json` (fps medio, 1 % peor, fotograma máximo, nodos y luces). En headless dura 2 s; `check.sh` lo arranca así (`logs/perf-headless.json`). Pendiente: que el arquitecto lo ejecute con ventana, y otra vez con `--oclusores` para decidir las sombras.
- `bash tools/check.sh --rapido`: importación, pruebas y una partida inmortal y una normal (unos 3 min). El check completo baja a unos 5 min y al final arranca `--perf` en headless. `test_jefes` pasó de ~5-10 min a ~1 min con atajos exactos en su simulación (ventana activa de cada amenaza, zonas y balas sin pasar por la búsqueda de puntos); `run_tests.gd` marca las pruebas de más de 2 s.
- Pruebas: `tests/test_arte.gd` (manifiestos bien formados, ids obligatorios con sprite o icono, SpriteFrames y caché, figuras y marcador, TileSets y colisiones, tope de luces, partículas con respaldo CPU, FX, shaders, tema y resumen de rendimiento).
- Arte que falta (se queda el marcador): puestos del armario y de la Sobrecarga en el hub, el trono de la cinemática final y el retrato de SISTEMA; la escolta del proceso huérfano usa el icono del evento.

## Fase X3 · Arreglos de la revisión de Codex (X1 + X2)

- Punto de control coherente (B-011, B-012, B-013): la partida se guarda entera con la historia en cuanto la sala queda estable tras usar un objeto, comprar, decidir o cambiar la historia; la foto lleva la sala sumada una vez al reloj y al recorrido, el evento sorpresa del nodo y la tienda con lo vendido. Ya no se mezcla la entrada de la sala con los objetos usados.
- Tope de artefactos opcionales también para las élites de peleas opcionales (B-014). Inflación y Sin tiendas son incompatibles al elegir, en el bot y al cargar (B-015).
- Verificación del bot: el explorador debe completar un hackeo y cumplir un desafío (B-016); la tanda de armas exige los contratos efectivos y que cada partida ataque y use su habilidad (B-017, `--contratos=N` en `verificar_informe.gd`).
- `rm` sigue surtiendo efecto al continuar en su sala (`rm_sala`, B-018).
- Pruebas: `tests/test_revision_x3.gd`, incluida la genérica usar → guardar → recargar para cada objeto interactuable y cada evento.

## Fase X4 · Arreglos de la revisión de Gemini sobre X3 (guardado)

- B-019: la historia cambiada en plena sala solo marca el punto de control; se escribe en `_physics_process` cuando terminan todos los efectos del NPC, pacto u objeto (antes se perdía el premio que venía después del encuentro).
- B-020: una sala que se continúa ya despejada no gasta el comando `rm` recién ganado. B-021: regenerar al despejar cura solo en el primer despeje real (ni al continuar ni tras reabrir la sala). B-022: liberar a BIT ya no escribe la historia por su cuenta; va al disco con el punto de control de la partida.
- P3: la migración de mapa limpia evento sorpresa, sala registrada, tienda y `rm_sala`; la élite opcional sin artefactos por dar entrega bits sin gastar el tope; un desafío ya despejado no se vuelve a preparar; el guardado valida `ataques` y `habilidades_usadas`.
- Pruebas: `tests/test_revision_x4.gd` (una por arreglo); la genérica de `test_revision_x3.gd` (B-023) responde con decisión manual cada opción de cada evento, los 5 comandos, los 7 pactos, la bóveda y las 3 ranuras de la tienda y compara el guardado completo con la memoria y tras recargar; la de B-017 (B-024) llega a la comprobación de ataques y habilidades. `tests/test_continuar_propiedad.gd`: 30 semillas, un bot de prueba juega 11 salas y tras cada una guarda y recarga 3 veces; el guardado completo es idéntico y coincide con la memoria, con puntos de control en los 11 tipos de sala. Ayudas comunes en `tests/escenario_guardado.gd`.

## Fase 4B · Dirección de arte (detalle en `docs/ARTE.md`)

- Luz y color: ambiente por zona casi neutro con su tono (el CanvasModulate de 0,42 era ×0,15 en lineal), suelo un escalón por debajo de las paredes (`TileData.modulate`), tonemap lineal y glow aditivo por umbral HDR. Enemigos sin tinte, con contorno rojo tenue y acentos emisivos (shader `entidad`, `emision`); jefes con luz de su color, emisión mayor y chispas (`Particulas.aura`). NULL con luz cian amplia, núcleo cálido y contorno. Balas ×3, avisos, peligros y patrones con `self_modulate` HDR, FX y recogibles en HDR, puertas y recompensas como focos, viñeta 0,25.
- Composición: la sala ordena por Y (`Z_ENTIDADES` / `Z_SUELO`), la decoración del atlas y los muebles y NPC del hub entran en el orden. La cámara se queda en ×3 (razonado en `docs/ARTE.md`).
- HUD en paneles con el 9-patch: vida con número dentro, nivel y XP, monedas e iconos de llave sin texto duplicado, habilidad y dash con velo de enfriamiento, minimapa, oleada discreta, aviso de puerta abajo y ayuda de teclas solo en el hub y la primera sala (se desvanece al despejar). Títulos de panel con jerarquía; tarjetas de exploit y tienda de ancho fijo con texto en varias líneas.
- Tirones: `Precalentar` (`src/arte/precalentar.gd`) carga en el menú sprites, sonidos (`Sonido.precargar`), guiones y materiales de partículas (compartidos por id) y cada sala compila sus pipelines con una muestra casi transparente. El tirón de ~60 ms del primer jefe desaparece en headless. `--perf` separa la carga de sala (`carga_max_ms`).
- Modo de capturas: `-- --perf --escena=menu|hub|sala|jefe|mapa|exploit|tienda|dialogo|pausa|muerte|arbol|archivo|selector|cinematica_intro|final_a|final_b` con `--zona`, `--clase`, `--arma`, `--jefe`, `--idioma`, `--ventana=WxH` y `--cada` desde 0,05 s; `bash tools/capturas.sh` las saca todas a `logs/capturas/<escena>/`. Prueba: `tests/test_capturas.gd` (todas se montan en headless).
- Arte nuevo (`tools/arte/gen_extra.py`, `manifiesto_extra.json`): armario, interruptor de Sobrecarga (apagada/activa), trono de la cinemática final y retrato de SISTEMA.
- Pendiente: no se pudo abrir la ventana en esta fase; faltan las rondas con capturas reales, la medida de fps con ventana (1280×720, 1920×1080, con y sin `--oclusores`) y las 12 capturas de `docs/capturas/`.

## Fase 6 · Menús, opciones, remapeo y pulido de cinemáticas

- Revisión del 23 nov: menú sin título duplicado, portada más brillante (×2,4 HDR, respira) con el logo arriba a la izquierda y los botones en columna abajo a la izquierda sin caja opaca. 9-patch dibujados a escala entera (`DatosArte.UI_PIXEL`) y repasados contra los manifiestos: el mapa y el Archivo repiten su centro (`NINE_PATCH_MOSAICO`, márgenes del Archivo corregidos en código) y las tarjetas de exploit ya no se estiran a lo ancho (`Arte.estilo_tarjeta`: 64×88 ×3, solo se estira la franja lisa). Tarjetas verticales en fila (icono 32 px ×2 en su hueco, nombre, rareza con su color, etiquetas, descripción), foco destacado y entrada escalonada (`src/ui/eleccion_exploit.gd`).
- "0123456789" junto al jugador: `Precalentar` dibuja ahora de verdad (opacidad 1) bajo su propio velo negro (capa 120) durante 4 fotogramas y después lo funde; incluye un sprite de cada enemigo con el material de entidad, aura de jefe, una luz, un rayo y, la primera vez, los glifos de la fuente en los tamaños y contornos de la HUD. También precarga la música y los estilos 9-patch escalados.
- Hub: la sala del desarrollador queda tapada (velo y créditos ocultos) hasta romper la pared; HUD del hub mínima (sin vida, nivel ni habilidad). Carteles del HUD apilados en huecos (nunca se solapan). HUD de combate: habilidad y dash solo con icono y tecla en la esquina (cambia con el dispositivo y con el remapeo); panel derecho y minimapa más compactos.
- Rootkit: contorno 0,95, sprite realzado ×1,45 y luz propia (`DatosArte.REALCE_CLASE`).
- Tirones: los enemigos de una oleada nacen como mucho de 2 en 2 por fotograma (`AvisoAparicion`), el bot de `--perf` recalcula su tarea cada 0,25 s (`ControlBot.replanificar`) y `--perf` escribe en `peores` los 10 peores fotogramas con instante, sala, zona, nodo, oleada, enemigos, si era carga y nodos creados.
- Menú principal: Continuar (si hay partida), Nueva partida, Opciones, Ver intro, Créditos (con el resumen de CREDITS.md), Salir; música `menu`. Atrás (Esc / B) funciona en todos los paneles, también sin partida.
- Pausa (`src/ui/pausa.gd`): Reanudar, Opciones, Build (estadísticas, exploits, sinergias, artefactos), mapa, Abandonar partida (confirmación, empieza en Cancelar; acaba como derrota) y Salir al menú. La música baja un 30 % en la pausa y en los diálogos.
- Opciones (`src/ui/opciones.gd`, `src/autoload/ajustes.gd`, números en `src/datos/controles.gd`): volúmenes con sonido de prueba, modo completa/ventana/sin bordes, resolución (solo las que caben en el monitor), V-Sync, sacudida 0-100 %, glitch/destellos, vibración, idioma en caliente, zona muerta y sensibilidad del stick, remapeo de teclado y mando para todas las acciones (captura con Esc para cancelar, intercambio si hay conflicto, restaurar por defecto, nunca deja una acción sin asignar) y Borrar progreso con doble confirmación y copia `.bak` (solo desde el menú). Todo se guarda al instante; claves nuevas en `ajustes` (aditivo en `guardado.gd`, que además emite `guardado` y tiene `borrar_progreso`).
- Pantallas: elección de clase con vista previa animada, descripción y estadísticas; fin de partida y victoria con resumen (tiempo, salas, enemigos, daño hecho y recibido, exploits con iconos, datos ganados) y frase al azar; aviso de guardado automático abajo a la derecha.
- Cinemáticas: bandas de cine, actores que corren y miran hacia donde van, pasos nuevos `pose`, `retrato` (retrato grande con nombre), `fx` y `particulas`; presentaciones de jefe con su música (ARCONTE con `jefe_final`), retrato y sacudida; finales con más cámara y efectos.
- Sonido: música por contexto con fundidos de 0,6/0,8 s, efectos repetidos más bajos (−2,5 dB por repetición seguida, tope de 5 copias) y bases por efecto (`src/datos/sonido.gd`). Mando: vibración en golpes recibidos y momentos de jefe.
- Capturas nuevas: `opciones`, `teclas`, `victoria`, `creditos`.
- Pruebas: `tests/test_opciones.gd` (remapeo con conflicto, restaurar y persistencia; ajustes ida y vuelta; borrar progreso con .bak; idioma en caliente; captura y cancelación; vibración) y `tests/test_menus.gd` (menú, opciones, pausa, build, abandonar, fin, tarjetas, selector: navegación con acciones simuladas y sin trampas de foco; HUD del hub, sala del desarrollador, carteles, rótulos del hub sin solaparse, aviso de guardado, cinemática).
- Pendiente para el arquitecto: medir con ventana `-- --perf` (1 % peor y `peores`) y sacar las capturas nuevas; probar mando físico (vibración y remapeo de gatillos).

## Fase 6F · Arreglos de la revisión de Gemini sobre arte y menús (B-026)

- Transiciones y modales (`src/main.gd`, `src/mundo/partida.gd`): pausa y mapa se ignoran durante el fundido entre salas y el temporizador de `_cambiar` se para con la pausa; Salir al menú y el fin de partida quitan el velo negro, cierran el diálogo abierto, su cola y la cinemática. Un momento de jefe (presentación o caída) que llega con un modal abierto espera y suena al reanudar; al acabar su cinemática se vuelve a la elección de exploit, la tienda o el juego (nada de softlock en pausa).
- Ventana (`src/autoload/ajustes.gd`, `src/ui/opciones.gd`): la ventana con su barra de título cabe siempre en el área útil del monitor (`encajar_ventana`); solo se ofrecen resoluciones que caben y la guardada que ya no cabe se cambia por la mayor que cabe (el desplegable siempre la muestra). Con `--windowed`, `--perf` o `--bot` no se fuerza el modo guardado al arrancar.
- Remapeo: se rechazan teclas sin código (`KEY_NONE`, respaldo con el keycode lógico, Esc lógico o físico cancela) y un `"k:0"` guardado vuelve a la de serie; `aplicar_teclas()` parte siempre de las de serie. La HUD rehace las insignias de habilidad/dash y la ayuda de teclas al remapear.
- Música (`src/autoload/sonido.gd`): al acabar un fundido de pista el volumen se ajusta a la atenuación vigente y `atenuar()` mata el ajuste anterior (`poner_musica`, `_ajustar_nivel`).
- Efectos (`src/autoload/efectos.gd`): casilla «Efectos de pantalla» en Opciones; con ella apagada la capa del shader se oculta; «Glitch y destellos» apaga también el destello blanco de golpe, la onda de choque y un glitch o aberración ya activos. Partículas y números de daño cuelgan de la sala activa (`Efectos.contenedor`, lo pone `Sala`), no de `current_scene`.
- Menús: Archivo y Build marcan el texto enfocado con un recuadro (`Tema.foco_visible`); B cierra la pausa; contratos, altar y artefacto inicial van en una lista desplazable (`PanelesHub.lista_desplazable`) que cabe en 1280×720. La primera tarjeta de exploit conserva su escala de foco tras la entrada.
- `--perf` en el .exe respeta `--informe=` (`ModoPerf.configurar`); el mando se detecta con la zona muerta de Opciones; el precalentado de pipelines se hace una vez por ejecución y `PERF_FOTOGRAMAS_CARGA` = `PRECALENTAR_FOTOGRAMAS`; shaders de pantalla con `repeat_disable`; la cinemática coloca terminal y retrato según el tamaño real de la pantalla.
- Pruebas: `tests/test_revision_fase6.gd` (una por punto de `docs/tareas/revision-fase6.md`).

## Fase 7B · Simulador de balance, balance, primera experiencia y PLAYTEST

- Revisión X4 (P3 1–6) y **B-025** cerrados con pruebas (`tests/test_revision_x4_p3.gd`, propiedad de guardado más estricta en `test_continuar_propiedad.gd`; detalle al final de `docs/tareas/revision-faseX4.md`).
- Simulador: `bash tools/balance.sh` (tandas en paralelo, máx. 6 procesos con APPDATA propio, vigía de cuelgues si el proyecto no compila) → `docs/BALANCE.md` vía `tools/balance_informe.gd` y `AnalisisBalance` (objetivos en `src/datos/balance.gd`). Bot con `--meta`, `--contrato`, `--aprende` y registro por sala, muerte con patrón e intento de jefe.
- Balance (números en `src/datos/`, cada cambio con su porqué en `docs/BALANCE.md`): enemigos con ~×8–13 de vida, 4–5 oleadas, jefes 21000/35500/66000, escalado de sectores más suave, datos ×0,7, invocados ×0,35 de vida, ajustes de clases. Medido (bot 0,7, sin meta): combate ~50 s, jefes ~120–140 s, gana 31–46 %, 122–137 datos por partida. Pendiente: árbol a la mitad (~89 %), 0,4 al jefe 1 (<50 %), curva sin saltos, partida ganada aún algo corta, y las tandas largas de armas, explorar, contratos, progresivo y aprende.
- Primera experiencia medida (`tests/test_primera_experiencia.gd`): ~18 s de abrir a pelear; reinicio tras morir 1,5 s. `docs/PLAYTEST.md` con la evidencia y las 6 preguntas para Juan.
- Pruebas nuevas: `test_balance.gd` (economía, topes de armadura, sin estadísticas negativas, cadencias extremas, todos los exploits a nivel 3, análisis del simulador), `test_primera_experiencia.gd`, `test_revision_x4_p3.gd`. Las pruebas que tenían números escritos leen ahora `src/datos`.

## Siguiente

- Revisión del arquitecto y prueba presencial del tacto, la presentación y el mando físico.
- Ajustar la duración de las peleas: el bot vence a CERBERO y a la Archivista en unos 10 s.
- Prueba presencial de la intro, los diálogos del hub y los finales con ventana.
- Fase 4B: `bash tools/capturas.sh` con ventana (1280×720 y 1920×1080, es y en), ajustar los números de `docs/ARTE.md` mirando las PNG y medir `-- --perf` con y sin `--oclusores`.

## Fase 8Q · QA final, B-029 y aguante (24 nov)

- **B-029** (revisión de Gemini Neon sobre 7B, 9 P2 + 2 P3) cerrado: daño de enemigos comunes con escala propia y tope (ningún golpe común por encima del jefe de su sector ni del 25 % de la vida de la clase más frágil), habilidades reescaladas como múltiplo del arma de base y «solo habilidad» posible, horda = oleadas + 2, «sin daño» = máx. 1 golpe, armas a ±25 % del DPS de su clase, árbol de PARCHE ×2, Reloj 45 min, suelo de vida máxima, `balance.sh` arreglado (`tools/probar_balance.sh` en el check). Detalle y prueba de cada punto en docs/BUGS.md.
- Ajuste de clases (docs/BALANCE.md, «Fase 8Q»): 5 tandas a 0,7; las tres clases quedan a 5 puntos (50–55 %) pero la tasa global sigue en ~53 % (objetivo 20–40 %).
- `tools/qa.sh`: 50 partidas completas del bot en paralelo (6 procesos, APPDATA y semilla propios, 12 inmortales, vigilante de cuelgue), verificadas por `tools/qa_informe.gd` + `CoberturaInforme.qa`; tabla en `logs/qa/resumen.md`.
- `tests/test_aguante.gd`: 12 partidas seguidas sin fugas, 500 guardados, guardados rotos con .bak, morir y subir de nivel a la vez, matar al jefe en el cambio de fase, pausa en la transición, idioma y resolución en plena partida.
- `docs/QA.md` con la evidencia. Abierto: **B-030** (bot atascado contra la Archivista en una semilla concreta).

## Fase 8R · Coherencia de números tras el reescalado (24 nov)

- Revisión de Gemini sobre 8Q (docs/tareas/revision-fase8q.md, 6 P2 + 5 P3) resuelta: **B-031** cerrado con la prueba de cada punto en docs/BUGS.md (nuevas: `tests/test_revision_8q.gd`, `tests/test_descripciones.gd`; ampliadas: `test_cobertura_informe`, `test_aguante`, `test_jefes`, `test_balance`, `test_contratos_juego`).
- Daños relativos: todo daño fijo de estados, exploits, sinergias e invocaciones es un múltiplo del golpe del arma de base de la clase con una sola función (`DatosArmas.dano_relativo`); las habilidades usan la clase de la habilidad (prestadas incluidas). El Quemado sobre NULL sigue siendo daño enemigo (`QUEMADO_DANO`).
- Curación acotada: robo de vida (sanguijuela, Corazón frío) con tope `DatosCombate.ROBO_TOPE` (2 % de la vida máxima por segundo) y sin contar el daño sobrante (`GestorCombate.robar_vida`).
- Textos desde datos: `src/ui/descripciones.gd` rellena marcadores (`{dano}`, `{pct}`…) de armas, habilidades, exploits, sinergias, artefactos, contratos, pactos, desafíos y eventos; 221 filas de `i18n/textos.csv` sin números escritos (es y en).
- Furia acelera (`FURIA_RITMO` 0,75); escopeta usable de cerca (abanico 24°, `distancia_bot` 70 px, `ESCOPETA_IMPACTOS`); martillo con su onda en `GOLPES_POR_ATAQUE`; `Estadisticas.obtener` acota cada término.
- Peleas de jefe (añadido del arquitecto): invocados de jefe de 2 golpes, sin crías y con tope por pelea (`DatosJefes.INVOCACIONES_PELEA`); el bot prioriza al jefe; comprobación dura de 300 s y P90 por clase y jefe en el simulador (`AnalisisBalance.peleas_largas`, tabla en docs/BALANCE.md) y en la QA.
- QA: semilla, habilidad usada, jefes distintos, cobertura agregada, exploración de las inmortales exploradoras, `.get` y ERROR/WARNING en `verificacion.txt`; `probar_balance.sh` con un Godot falso que solo falla con `--bot`. Arreglado de paso: las balas con Rebote no golpeaban las grietas (atasco del bot).
- Balance (4 tandas, docs/BALANCE.md): armas igualadas por clase, jefes con más ritmo y daño al tope, Archivista y CERBERO con menos vida, oleadas +30 %, árbol de meta recortado. **Sin cumplir**: tasa global a 0,7 = 60 % (pedido 20–40 %), medio árbol 81,7 % (≤ 65 %), clases a 25 puntos (≤ 15). Cumple: ninguna pelea de jefe > 300 s.
- QA 50/50 limpias (docs/QA.md §0), check.sh 0, exportado con `tools/exportar.sh`.

## V2-1 · Superposición: decoración sólida, orden por la base, aparición segura y rótulos (24 nov)

- **Decoración sólida** (`DatosSala.solida`, `SOLIDOS`): pared, hueco, grieta, decoración y el nuevo `Tile.MUEBLE` (pedestales de la Archivista, muebles del hub). `Tile.MARCA` es plana y transitable (marcas de ARCONTE y decoración de las salas de jefe, pieza `DatosArte.PIEZA_MARCA` en la capa `Marcas`, Z_SUELO). La colisión la pone solo la capa base de `MapaSala` (alternativa `TilesAmbiente.SOLIDA` del suelo); balas, láseres, visión y navegación paran en ella.
- Generador: la decoración va donde `DatosSala.admite_objeto` (a más de 1 casilla de entrada, puertas, reserva, apariciones y centro; sus 8 vecinos libres, así nunca parte la sala ni estrecha un paso). `valida()` cuenta el 55 % sobre las casillas transitables. La Archivista salta al sitio libre junto a su pedestal.
- Hub: muebles del atlas extra sólidos y la fila de decoración solo contra la pared de arriba, nunca junto a un puesto, sitio del gato, maniquí, grieta ni boca de pasillo (`Hub.sitios_protegidos`). El sitio del gato del taller pasa a (42, 9) (la bobina es sólida).
- **Orden de dibujo** (`src/arte/orden_dibujo.gd`, ARQUITECTURA §5b): capas `DatosArte.Z_*` sin números sueltos en src/; entidades con `y_sort_enabled` (se ordenan por los pies de su Figura), tiles `deco_*` con `y_sort_origin` en su base; `OrdenDibujo.clave*` calcula la clave efectiva.
- **Aparición segura**: `Sala.punto_libre(pos, radio)` / `Sala.libre_para`: oleadas, refuerzos, invocados (Daemon, gusanos, jefes), oleadas extra, élites forzadas, recogibles, torretas (habilidad y exploit), señuelo, saltos del Espejo y de la Archivista. `Exploracion.celda_libre` evita las casillas pegadas a decoración; el nodo de «proteger» ya no puede caer en el hueco del centro.
- **Rótulos**: hub sin solapes (`Hub.separar_rotulos`: el cartel queda fijo y los nombres bajan; rótulos del mundo en `Z_ENCIMA`); la puerta de las filas de arriba lleva su rótulo debajo (`Puerta.rotulo_debajo`) para no quedar bajo el panel de la HUD.
- Pruebas: `tests/test_superposicion.gd` (600 semillas × 3 zonas × 5 tipos + hub; sala real con oleadas e invocaciones; `punto_libre`; orden de dibujo por la base del jugador y los 12 tipos de enemigo; rótulos del hub y de puertas contra los paneles reales de la HUD), `test_hub.gd` (interactuables alcanzables). Ajustadas: `test_jefes` (pedestales sólidos, marcas planas), `test_navegacion_sala` (sala sin decoración), `test_balance` (exploits a nivel 3: espera hasta 30 s a que el bot ataque).

## V2-2 · Mandos (DualSense), GPU y opciones gráficas (24 nov)

- **Detección de mando e iconos dinámicos** (`src/jugador/tipo_mando.gd`, `src/ui/controles.gd`, `src/datos/controles.gd`, `src/datos/arte.gd`): identifica `playstation` (Sony VID `0x054c`, DualSense/Edge/DualShock 4 o nombre), `xbox` (Microsoft/XInput) y `generico`. Iconos pixel-art separados para PS (cruz, círculo, cuadrado, triángulo, L1/R1, L2/R2, L3/R3, D-pad, Crear, Opciones, Touchpad, PS) y Xbox (`tools/arte/gen_mandos.py` + `assets/sprites/manifiesto_mandos.json`), con preferencia `auto` / `playstation` / `xbox` en Opciones y cambio dinámico en caliente mediante `Eventos.dispositivo_cambiado` (actualiza HUD, diálogos, cinemática y sugerencias).
- **Lectura de mando y reasignación completa** (`src/jugador/control_humano.gd`, `src/autoload/ajustes.gd`, `src/ui/opciones.gd`, `project.godot`): acciones nuevas `usar_objeto` (`Q` / D-pad arriba), `auto_apuntado` (`L3`), `minimapa` (`R3`, alterna versión ampliada en HUD), `ui_tab_izq` (`L1`) y `ui_tab_der` (`R1`), además de `atacar` en `R1`, `habilidad` en `L1`, `mapa` en Touchpad y `pausa` en `GUIDE`/`PS` (no reasignable). Gatillos analógicos con `umbral_gatillo` + histéresis (`evaluar_gatillo`), zonas muertas radiales separadas para stick izquierdo (`zona_muerta`) y derecho (`zona_muerta_der`), e intercambio automático de conflictos al reasignar controles de mando.
- **Vibración y barra LED DualSense** (`src/jugador/salida_mando.gd`, `src/autoload/efectos.gd`): adaptador único seguro en `--headless` con fuerza configurable (`vibracion_fuerza`), silencio inmediato en pausa/salida de foco, vibración atenuada por distancia en explosiones y color de barra LED por estado/clase/poca vida/jefe (sin romper `--headless`).
- **GPU y pestaña «Gráficos»** (`src/arte/gpu_info.gd`, `src/arte/luces.gd`, `src/arte/particulas.gd`, `src/ui/opciones.gd`, `src/main.gd`, `tools/exportar.sh`): `V-Sync` de 4 modos (`desactivado`, `activado`, `adaptable`, `buzon`) con migración aditiva de `vsync` antiguo sin subir `VERSION` en `Guardado`; `fps_max`, calidad de brillo (`bajo`/`medio`/`alto`), densidad de `particulas` (0–100 %), `luces_max` (20/40/60), `mostrar_fps` en esquina del juego, lectura de GPU en Opciones con aviso ámbar si es integrada y línea de log `"GPU: …"` al arrancar. `tools/exportar.sh` verifica símbolos `NvOptimusEnablement` y `AmdPowerXpressRequestHighPerformance` en `NULL-RUNNER.exe` y ejecuta `tools/gpu_preferencia.ps1` si hay PowerShell.
- **Límites de Godot 4.7.2**: no existe API nativa para gatillos adaptativos de DualSense ni para DLSS/NVIDIA Reflex (se deja documentado sin hacks). En Windows, el botón `PS` puede ser interceptado por Xbox Game Bar si el usuario no lo desactiva en Windows.
- **Pruebas nuevas**: `tests/test_mandos.gd` y `tests/test_graficos.gd`.
- ~~Pendiente (V2-2): carteles de la primera sala con `Controles.texto_tutorial` y refresco al cambiar de dispositivo~~ → hecho en «V2 pulido».

### Falta probar con el mando físico
- Conectar un DualSense real por USB-C y Bluetooth en Windows y confirmar `TipoMando` (`playstation`), botones `PS`, `Touchpad` (índice 20), `Crear`, `Opciones`, `L3`/`R3` y mapeo `R1`/`L1`/`R2`/`L2`.
- Confirmar la barra LED (`Input.set_joy_light`) y el tacto/intensidad de `vibracion_fuerza` en disparo, daño, golpe crítico, dash, explosiones, jefe y pausa.
- Probar alternancia en caliente teclado/ratón ↔ DualSense ↔ Xbox en partida, diálogos, cinemática y hub.
- Comprobar en el binario exportado (`bash tools/exportar.sh`) que aparece el log `"GPU: …"` con la GPU dedicada en equipo híbrido.


## V2-3 · Guardado v3, armas por rareza, tienda ampliada, comerciante y consumibles (24 nov)

- **Guardado v3** (`src/autoload/guardado.gd`, `src/autoload/juego.gd`): migración aditiva v2 → v3 (y v1 → v2 → v3), copia
  `guardado.v<N>.bak` antes de escribir encima de un guardado antiguo (una por versión, no se pisa), migración fallida = no se escribe
  (`_sin_escribir`), versión futura = no se toca (`Guardado.version_futura`). Pruebas en `tests/test_guardado.gd` (comparación profunda
  v1 y v2 reales, .bak, continuar la migrada, v4).
- **Firmware** (`src/datos/rarezas_arma.gd`, `src/mejoras/gestor_arma.gd`, `src/jugador/jugador.gd`): `Jugador.firmware` (GestorArma)
  con rareza, 10 módulos y 6 legendarios enganchados a `GestorCombate.preparar/confirmar/muerte_enemigo`; `Jugador.cambiar_arma` cambia
  de arma base en plena partida (ataque, alcance, arco, sprite). Desfase atraviesa escudo (`Enemigo.bloquea_golpe`) y armadura;
  kernel panic usa `Estados.congelar`; polaridad añade etiquetas (`GestorExploits.etiquetas_extra`); parásito usa `GestorCombate.curar_acotado`.
- **Armería** (`src/mundo/armeria.gd`): armas que caen (élite, jefe, tesoro, bóveda, sala oculta), comparación y Equipar/Desmontar/Dejar
  (diálogo con opciones), armas en el suelo que persisten al continuar (`partida.armas_sala`), reforja, mejora, venta de artefactos,
  consumibles de cofres y el comerciante PROXY. Interactuables nuevos `arma` (haz de luz y rótulo) y `comerciante`.
- **Tienda** (`src/mundo/tienda.gd`, `src/ui/tienda.gd`, `src/datos/tienda.gd`): surtido ampliado, servicios, rejilla por categorías,
  precio en rojo; `Partida.tienda_actual/abrir_tienda/cerrar_tienda` (tienda de la sala o PROXY). **Consumibles** (`src/datos/consumibles.gd`,
  `src/mejoras/consumibles.gd`) con ranura en la HUD (insignia de `usar_objeto`).
- **Presentación:** FX propios (`src/datos/efectos_arma.gd`, se buscan desde `Efectos.disparar`), 5 sonidos nuevos generados con
  `tools/audio/gen_sfx.py` (arma_cae, arma_legendaria, arma_equipar, comerciante, consumible), HUD (rótulo del arma y ranura), Build
  y Archivo («Armería»), textos es/en (al final de `i18n/textos.csv`).
- **Bot:** recoge armas mejores, compra en tienda y PROXY (`ControlBot.visitar_tienda`), reforja si le sobran bits, usa consumibles;
  `--armas_rareza=legendaria|azar`; el informe añade `firmware` (equipadas por rareza, módulos, legendarios, efectos, compras por
  tipo en tienda y comerciante, consumibles, caídas y comerciantes). `tools/check.sh` añade la tanda «firmware» (6 partidas de un
  sector `--inmortal --armas_rareza=legendaria`, verificada con `CoberturaInforme.firmware`).
- **Pruebas nuevas:** `tests/test_armas_rareza.gd`, `tests/test_tienda_v2.gd`, `tests/test_consumibles.gd`; ampliadas `test_guardado`,
  `test_armas` (DPS de cada módulo y legendario con maniquí contra 1 y 3 blancos; tope +35 %), `test_balance` (economía) y `test_tienda`.
- **Balance:** ver GDD §15.2 (sobretensión, centinela y TTL rebajados para cumplir el tope de +35 %).
- **Pendiente:** sprite propio de PROXY (ahora PARCHE recoloreado); iconos propios de módulos y consumibles (se usan rombos de color e
  iconos existentes); la comparación de armas va en la caja de diálogo (texto) y no en un panel con columnas.


## V2-4 · Personajes (Daemonista y Phreaker) y estilos (skins) (24 nov)

- **Clases nuevas** (`src/datos/clases.gd`, `src/datos/armas.gd`, `src/datos/personajes.gd`; GDD §15.4): Daemonista (95 de vida,
  160 de velocidad; consola que marca + enjambre; cron + sudo kill) y Phreaker (110, 170; módem en cono + diapasón; tono 2600 +
  ruido blanco), con 4 exploits exclusivos cada una (`src/datos/exploits.gd`). Componentes `src/jugador/ataque_{consola,enjambre,
  modem,diapason}.gd`, `habilidad_{cron,sudo_kill,tono_2600,ruido_blanco}.gd`; pasiva de procesos en `procesos.gd` (+ `proceso.gd`,
  `proceso_kamikaze.gd`); pasiva del Phreaker y exclusivos en `GestorCombate._preparar_clase`. La Daemonista lleva la etiqueta
  INVOC (`GestorExploits.etiquetas`) y sus procesos son nodos de la Red en malla y reciben botnet y Enjambre.
- **Desbloqueo**: Daemonista con 1 victoria o 350 datos; Phreaker con la oleada 15 de Infinito (`meta.records_arcade`, probado con
  un récord falso) o 500 datos. El portal enseña la condición y el precio y compra ahí; `PantallaPrincipal._empezar_seleccion`
  no deja empezar con una bloqueada. Aviso «Clase nueva» en el fin de partida.
- **ARCONTE fase 2** copia `cron` (emisor nuevo `cron` en `Emisor`: explosiones por turnos con aviso) y `tono_2600` (ondas con
  hueco) (`DatosJefes.COPIAS`, telegrafía en `Jefe`); pasan la prueba de patrón esquivable.
- **Skins** (`src/datos/skins.gd`; GDD §15.5): 10 estilos con paleta por shader (`assets/shaders/entidad.gdshader`, uniformes
  `skin_*`, sin romper destello/contorno/disolución/camuflaje), luz, estela (fantasma: larga), partículas de golpe y marco del
  retrato en la HUD. `Figura.aplicar_skin` / `Figura.material_skin`; se ve en partida, hub, selector, Armario, cinemáticas
  (actor de NULL) y fin de partida. Glitch respeta «Glitch y destellos»; todo no-op en headless. Visor y estela del armario
  se combinan (mandan si no son los de base).
- **Armario** (`src/ui/paneles_hub.gd`): pestañas Visor / Estela / Estilo, vista previa animada con la skin, precio o condición,
  comprar/equipar por clase. Cartel NUEVO sobre el Armario y el portal cuando hay algo comprable por primera vez
  (`Hub.marcar_comprables`, `historia.comprables_vistos`).
- **Arte** (`tools/arte/gen_v24.py` → `assets/sprites/manifiesto_v24.json`, `assets/sprites/v24/`, `assets/retratos/null_*`):
  NULL Daemonista (capa violeta, cuernos, consola flotante) y Phreaker (capa ámbar, antena y auricular, módem/diapasón) con las
  6 animaciones y su variante de segunda arma, procesos (dron y kamikaze), balas, 6 FX, 16 iconos y 2 retratos (+ habla).
  Sonidos nuevos (`tools/audio/gen_sfx.py`): modem, tono_2600, proceso y cron.
- **Bot y check**: `--clase=todas` incluye las clases nuevas solo con `--todo_desbloqueado` o si el guardado las tiene;
  `--skin=<id>|rotar` (también en `tools/capturas.sh` y `--perf`); política de habilidad de corto alcance (`alcance_estricto`).
  La tanda de armas de `tools/check.sh` pasa de 9 a 15 partidas (13 armas y 13 habilidades, una skin distinta en cada una;
  verificador `CoberturaInforme.cortas`). `tools/balance.sh` juega las 5 clases (ciclo de armas 15).
- **Pruebas**: `tests/test_personajes.gd` (20) y `tests/test_skins.gd` (10). Arregladas de raíz por tener 5 clases:
  `test_aguante` (rota por las clases elegibles), `test_efectos_exploits` (clases a distancia sin arco), `test_revision_x1`
  (rotación de 15 partidas), `AnalisisBalance` (P90 por las clases que jugaron).
- **Balance** (docs/BALANCE.md, «V2-4»): 0,7 sin meta, 12 partidas por clase: Daemonista 50 %, Phreaker 75 % (referencia
  55 / 75 / 50; media 61 %, ninguna a más de 15 puntos). DPS de cada arma dentro de ±25 % de su clase.
- **Pendiente**: tanda larga de `tools/balance.sh` con las 5 clases; logro propio de la oleada 25 cuando llegue Infinito (la
  skin glitch ya lee `meta.records_arcade`); fantasmas de las clases nuevas en el evento del cementerio de versiones.

- ~~Pendiente: sprite propio de PROXY, iconos propios de módulos y consumibles, comparación de armas en columnas~~ → hecho en
  «V2 pulido».

## V2 pulido · Pendientes de V2-1/2/3 (24 nov)

- **Cruceta fuera del movimiento** (`project.godot`): `mover_*` ya no llevan los botones 11–14 (cruceta arriba estaba a la vez en
  `mover_arriba` y `usar_objeto`). En juego mueve el stick izquierdo (y WASD); la cruceta sigue navegando menús (`ui_*`) y arriba usa
  el objeto. El cartel de «mover» del tutorial con mando ya no dice «/ D-pad». Pruebas: `test_mandos.gd`
  (`test_cruceta_no_mueve_en_juego`; mapa por defecto y entrada simulada actualizados).
- **Rótulos y HUD** (`src/mundo/puerta.gd`, `src/ui/hud.gd`, `src/mundo/hub.gd`, `src/arte/figura.gd`): regla general de márgenes.
  La HUD publica cada fotograma sus zonas de pantalla (`Hud.zonas`: paneles visibles y textos del centro, con
  `DatosArte.HUD_MARGEN_ROTULOS`); cada puerta pone su rótulo en el lado preferido (`Puerta.rotulo_debajo`) si en pantalla queda
  fuera de ellas, si no en el otro, y si los dos chocan (puerta casi fuera de la vista, bajo un panel) lo funde a 0
  (`Puerta.lado_rotulo`, `ajustar_a_hud`). Era el «Tesoro» de una puerta de arriba con la cámara desplazada en una sala alta.
  El cartel de bienvenida del Sótano parte líneas a `CARTEL_HUB_ANCHO` y se centra debajo del tablero; si ahí tocara un interactuable
  (tablero, puestos, portal: `Hub.cajas_interactuables`, con `Figura.caja`), prueba encima, a la derecha y a la izquierda
  (`Hub.colocar_cartel`). Pruebas: `test_superposicion.gd` (`test_rotulos_de_puerta_fuera_de_la_hud` con 8 posiciones de cámara
  por puerta; `test_cartel_del_hub_sin_tapar_interactuables`: los 5 carteles en es/en, contra interactuables, pantalla y HUD).
- **Aviso de GPU integrada** (`src/arte/gpu_info.gd`, `src/ui/opciones.gd`): solo sale si se pidió alto rendimiento (preferencia
  de Windows `GpuPreference=2` para el ejecutable en `HKCU\Software\Microsoft\DirectX\UserGpuPreferences`, la que deja
  `tools/gpu_preferencia.ps1`; se lee con `reg query` al abrir Gráficos, nunca sin pantalla) y aun así corre en la integrada. Texto
  nuevo `GPU_AVISO_INTEGRADA_PEDIDA`. Prueba: `test_graficos.gd::test_aviso_integrada_solo_si_se_pidio_alto_rendimiento`.
- **Refresco al cambiar de dispositivo**: la HUD ya rehacía insignias y ayuda con `Eventos.dispositivo_cambiado`; faltaban los
  carteles del tutorial (`Partida.refrescar_tutorial`). Prueba: `tests/test_hud_dispositivo.gd` (teclado → Xbox → PlayStation →
  teclado, solo con la señal: insignias de habilidad, dash y objeto, ayuda de teclas y carteles).
- **Arte propio** (`tools/arte/gen_pulido.py` → `assets/sprites/manifiesto_pulido.json`, en `DatosArte.MANIFIESTOS`): PROXY 24×32
  (quieto ×4: monitor con visor ⇄, gabardina con ribete verde, maletín de bits, glitch) y su retrato 96×96 (normal y habla);
  iconos 16/32 de los 10 módulos (categoría `modulos`) y de los 4 consumibles (`consumibles`). El comerciante usa `proxy` sin
  tinte; la HUD pinta el icono de cada módulo junto al arma (el rombo queda de respaldo); la ranura, la tienda y la Build usan los
  iconos de consumible (`Consumibles.icono`). Prueba: `tests/test_arte_pulido.gd`.
- **Comparación de armas en columnas** (`src/ui/comparacion_armas.gd`, `src/ui/dialogo.gd`, `src/mundo/armeria.gd`): al recoger un
  arma el diálogo abre `ComparacionArmas` (equipada ↔ encontrada: nombre en su color, rareza, daño y cadencia con la diferencia en
  verde/rojo, módulos con icono y descripción, efecto legendario) junto a Equipar / Desmontar / Dejar; la opción enfocada (flechas,
  cruceta, ratón) resalta la columna del arma con la que te quedas. Textos `COMPARAR_*`. Prueba: `tests/test_comparacion_armas.gd`
  (celdas, cabe en es/en en el peor caso, navegación con teclado y mando, `Armeria.recoger` manda la comparación).
- **Estado compartido en pruebas** (`tests/test_partida.gd::test_puerta_transicion_y_abono_unico`): usaba `Juego.meta` y
  `Guardado.historia` globales; sola, la victoria pagaba además el logro «primera victoria» (+50) y fallaba, y dejaba ese logro en
  la historia global para las siguientes. Ahora usa meta e historia propias (con los logros ya cobrados) y restaura la meta.

## V2-5 · Modo Arcade: Infinito y Sprint, con récords (24 nov)

- **Modo** (`src/mundo/modo.gd`, `src/datos/arcade.gd`): `Juego.partida["modo"]` = historia | infinito | sprint. Las reglas
  por modo están en `DatosArcade.REGLAS` y las lee `Modo`; la `Partida` y la `Sala` le delegan oleadas, escalas, topes, respiro,
  mapa, premios al despejar, sala siguiente y final. La historia usa el mismo objeto con sus valores de siempre.
- **Infinito** (`src/mundo/arena_infinita.gd`): arena `arena` 44×28 (`GeneradorSala.sala_arena`), salas de 5 oleadas con
  PROXY al final y punto de control, jefe cada 10, zona cada 10, élites desde la 5, exploit cada 3, tope de vivos con cola de
  refuerzos (`Sala._cola`), tope de balas (`Proyectil.tope_enemigas`) y tope por golpe (`Salud.tope_golpe`). Jefes del Arcade:
  `Jefe.factor_vida/factor_dano`.
- **Sprint:** sector de 6 salas por semilla (`Modo.mapa_sprint`), nivel 3, 2 exploits, arma rara; acaba al vencer al jefe.
- **Marcador y récords** (`src/mundo/marcador_arcade.gd`, `src/mundo/records_arcade.gd`): puntos, racha, top 10 por modo.
- **Guardado:** hueco `partida_arcade` (aditivo; `Guardado.guardar_partida(..., hueco)` conserva el otro hueco del disco;
  uno ilegible se descarta sin tocar la historia).
- **UI:** «Arcade» en el menú (`src/ui/panel_arcade.gd`: tarjetas con vista previa viva, tabla, semilla, Continuar arcade,
  fin con «¡NUEVO RÉCORD!»), HUD propia (`src/ui/hud_arcade.gd`), pestaña Arcade en el Archivo; el selector del portal sirve
  con destino `arcade`.
- **Logros:** 6 nuevos (`DatosLogros`, `Logros.comprobar_arcade`); `tests/test_logros.gd` pasa a 36.
- **Bot:** `--modo=infinito|sprint`, `--oleadas=N`; informe con oleada, puntos, racha máxima, jefes y compras al comerciante
  (`src/bot/informe_arcade.gd`, verificado en `tools/verificar_informe.gd`). `tools/check.sh` añade 2 Sprints y 1 Infinito
  inmortal de 22 oleadas. Escena de capturas `arcade` (`--oleada=N`) en `DatosArte.ESCENAS_CAPTURA` y `tools/capturas.sh`.
- **Pruebas:** `tests/test_arcade.gd` (12); ajustadas `test_menus` (botón Arcade), `test_logros` (36) y `test_capturas`.
- **Pendiente:** medir los 60 fps de la oleada 30 con ventana (`bash tools/capturas.sh arcade` o
  `-- --perf --escena=arcade --oleada=30`): aquí solo se comprobó en headless. La skin `glitch` de la oleada 25 ya está integrada con `DatosSkins` y `RecordsArcade`.

## V2 cierre · Verificación, tirones y balance del Phreaker (24–25 nov, Claude Fable 5.2)

- **Estado recibido**: V2-4, V2-5 y el pulido estaban en el árbol sin commit y sin verificar (Antigravity no puede correr
  Godot). Revisado el diff de arreglos (`logs/diff-arreglos-v2.patch`) y corrida la cadena completa.
- **Tirones (mensaje de Juan)**: medido con ventana en la RTX 4060 (sala, jefe, hub, Arcade oleada 30, Daemonista, Phreaker;
  también con la caché de shaders en frío). Encontrado y arreglado el único tirón reproducible: la onda de choque
  (`onda_choque.gdshader`) compilaba su tubería al aparecer el jefe o en la primera explosión (30 ms; 74–90 ms en frío).
  `Efectos.precalentar_onda` la dibuja una vez bajo el velo de `Precalentar`. `--perf` añade a cada peor fotograma
  `proceso_ms`, `fisica_ms` y `tuberias` (`ModoPerf.tuberias_compiladas`). Tabla en docs/QA.md («V2 · Comprobación de cierre»).
- **QA 59/60 → 60/60 (B-037)**: el Phreaker tardaba 330 s contra CERBERO y, con «builds» de control, más de 1.000 s contra
  ARCONTE. Trazado con el bot: no era un atasco, era poco daño y control total del jefe. Módem 11 → 15, diapasón 13 → 20
  (`src/datos/armas.gd`, `clases.gd`) y **desgaste de los jefes** (`DatosJefes.DESGASTE_DESDE` = 150 s,
  `DESGASTE_POR_SEGUNDO` = 0,25, `DatosJefes.desgaste`, `Jefe._desgastar`). Pruebas: `test_jefes.gd /
  test_desgaste_acota_las_peleas`, `test_efectos.gd / test_precalentar_onda_seguro_sin_pantalla`.
- **Comprobado**: `check.sh` 0 (428 pruebas, bot 31/31), `qa.sh` 60/60, `exportar.sh` OK (117 MB), el .exe abre en la NVIDIA,
  el acceso directo apunta al .exe, y el guardado v2 de Juan migra a v3 sobre una copia sin perder nada (el real no se tocó).
- **Pendiente / para una persona**: balance del Phreaker (B-038: gana demasiado con el bot); un fotograma de 18–22 ms en la
  presentación del jefe; mando físico, sonido y capturas nuevas de V2-4/V2-5; lo ya anotado en V2-2 sobre el DualSense.

## V2.1 · Stick derecho (25 nov, Claude)

- **Apuntado**: el stick derecho fija la puntería (`ControlHumano`, zona muerta propia `zona_muerta_der`, ya en Opciones); suelto se apunta
  como antes (movimiento o auto-apuntado). `ControlFuente.apuntando_stick` lo indica. Todas las armas (13, con legendarias) y las
  habilidades dirigidas de las 5 clases lo siguen (prueba por arma y dirección).
- **Retícula** (`src/jugador/reticula.gd`, números en `DatosControles.RETICULA_*`): aro neón a 76 px, solo con mando; nítida con el stick,
  tenue (28 %) suelto, así se ve hacia dónde se ataca solo.
- **Ayuda de apuntado suave** (Opciones > Mando, apagada por defecto; `DatosControles.AYUDA_SUAVE_*`): con el stick inclinado la mira
  se pega poco a poco al enemigo más cercano a esa dirección dentro de un cono de 14°; fuerza 0 en el borde, sin saltos. No sustituye al auto-apuntado.
- **Menús**: `DesplazadorStick.instalar(scroll)` en todas las listas (Opciones, Armario, Archivo, PARCHE/exploits, pausa, tienda, récords).
  No hay puntero: no hacía falta.
- **Remapeo y glifos**: `apuntar_*` ya eran remapeables; ahora muestran glifo de stick derecho (`ps_rs_*`, `xbox_rs_*`, y `ls` para el izquierdo)
  generado con `tools/arte/gen_mandos.py`. Un guardado con un eje inexistente vuelve al de serie.
- **Robustez**: el movimiento de ratón no le quita el mando mientras un stick está inclinado (ver B-044 en BUGS.md).
- **Pruebas**: `tests/test_stick_derecho.gd`. **Pendiente**: probar con el DualSense físico (sin hardware aquí) y capturas con ventana.

## V2.1 · Puertas alineadas (25 nov, Claude)

- **Causa**: el arco de entrada de cada zona del hub (`Hub._decorar`) se centraba en la arista entre dos casillas, pero el pasillo
  mide 2 casillas: quedaba 16 px a la izquierda del hueco (el "torcido" del pasillo hacia arriba, Plaza -> Taller). El óvalo del
  portal apoyaba como una puerta de frente (pies a 8 px) y quedaba 4,5 px por encima de su casilla.
- **Arreglo**: `DatosHub.pie_arco(rect, lado, fila)` (los 4 lados) y `pie_arco_zona`; `DatosArte.PIE_PORTAL` + `Puerta.pie_figura`.
  Las puertas de las salas ya estaban bien (de frente, 32 x 32, centradas y apoyadas en su casilla; solo salen a la derecha y
  no van en un hueco de muro), por eso no cambian; el sprite es el mismo en los 4 lados (de frente, sin giro).
- **Capturas**: `--puerta=N` y `--casilla=X,Y` en `modo_perf` encuadran una puerta o casilla; antes/después en `docs/capturas/v2-1/puerta_*.png`.
- **Pruebas**: `tests/test_puertas_alineadas.gd` (arco en 4 lados, arcos reales del hub, portal, puertas de las 3 zonas en 4 lados).

## V2.1 · Cinemáticas de jefe (25 nov, Claude)

- **Entrada** (`src/cine/cine_jefe.gd` + `src/datos/cine_jefes.gd`): corte (barras de cine, la sala se oscurece, el juego en pausa),
  viaje de cámara al jefe, **aparición propia** (CERBERO: tres ojos que se encienden y un escáner; LA ARCHIVISTA: páginas que vuelan y se
  ordenan en rejilla; ARCONTE: oscuridad total, haz de luz, líneas de terminal y copias que parpadean), golpe (sacudida, onda,
  destello, **la música vuelve** de golpe: estaba casi muda con el motivo `cine_jefe`), cartel (nombre que se descifra con glitch,
  título con letras separadas, etiqueta y línea del color del jefe) y regreso. 4,45 / 4,65 / 5,25 s; versión corta 1,4 s.
- **Cuándo es corta**: segundo encuentro con ese jefe (`historia["cine_jefes"]`, clave aditiva) y, en el Infinito, todo jefe tras
  el primero (`Modo.cine_jefe_corta`). Se salta con aceptar, atacar o pausa (tras 0,3 s) y deja el estado final exacto.
- **Cambio de fase** (~1,07 s, sin pausa; el jefe sigue en su `TRANSICION` invulnerable): parón de impacto, destello, golpe de zoom y
  cartel «FASE n» con una frase por jefe. **Derrota** (~3,5 s): cámara lenta (`Efectos.camara_lenta`, convive con el hit-stop y
  se restaura siempre, también al saltar o cambiar de escena), estallidos encadenados, destello, haz de luz y cartel «FIREWALL CAÍDO»;
  la recompensa cae con un haz y una onda (`CineJefe.recompensa`, una vez por derrota, desde `Partida` y `Modo`).
- **Sin pantalla / bot / efectos apagados**: no se crea nada y queda la presentación de 3 s de siempre (`Jefe.con_cine` apaga solo
  la tarjeta de la HUD). `-- --perf --cine` la fuerza con el bot (capturas); `--derrotar=S` y `--fase2=S` provocan derrota y fase.
- **Pruebas**: `tests/test_cine_jefes.gd` (10). Capturas en `docs/capturas/v2-1/jefe_*.png`.
- **Pendiente**: probar con ojos humanos el ritmo con el mando; la transición de fase no se salta (dura ~1 s y no bloquea).

## V2.1 · Código secreto
- **Qué es**: Opciones → «Código» (campo de texto + teclado en pantalla propio, `TecladoPantalla`, navegable con cruceta/stick, cruz escribe, cuadrado borra, Start envía). Escribir exactamente el código deja pendiente UNA partida de prueba: todo desbloqueado y al máximo. Código malo: aviso amable + glitch + sonido, sin castigo. Si ya está pendiente, avisa.
- **Datos**: `src/datos/codigos.gd` (hash SHA-256, comparación exacta sin recortar ni minúsculas; cantidades, cinemática, teclado). Lógica: `src/mundo/modo_prueba.gd` (`ModoPrueba`). Bandera `historia["modo_prueba_pendiente"]` (aditiva, no sube la versión) y `partida["modo_prueba"]`.
- **Capa temporal**: al empezar la partida se hace una instantánea de meta e historia; mientras dura, `Guardado.guardar_partida` escribe SIEMPRE esa instantánea (nada llega al disco, ni cerrando a mitad) y al acabar/abandonar la memoria vuelve a ella. Sin cambios en meta, logros, contadores, récords, finales ni partida guardada. La partida de prueba se puede continuar y sigue siendo de prueba. Si se abandona antes de entrar en una sala, el código sigue pendiente.
- **Todo abierto**: clases, armas (13) y habilidades, skins, contratos, Sobrecarga, Sótano y NPC responden `ModoPrueba.visible()`. Dentro: todos los exploits compatibles con la clase a nivel 3 (todas las sinergias), 12 artefactos, arma legendaria con módulos (se puede elegir cualquiera de las 13), consumible, 3 llaves, 9999 bits y datos, PARCHE completo.
- **HUD/fin**: rótulo «MODO PRUEBA» fijo arriba (el centro de la HUD y el del Arcade bajan 20 px); la pantalla de fin dice que no cuenta. `RecordsArcade.registrar` no registra en prueba.
- **Cinemática**: `src/cine/cine_root.gd` («ACCESO ROOT CONCEDIDO», 6,6 s, terminal, barrido de luz, cascada de 44 iconos reales sobre NULL, clímax; se salta con aceptar/cancelar/pausa/interactuar tras 0,45 s; no-op en headless; respeta Sacudida y Glitch/destellos).
- **Bot**: `--codigo=juanjose` activa el camino real en cada partida (empieza directo en la primera sala: con el Sótano abierto entero los maniquíes del hub no se despejan).
- **Decisión**: las skins NO quedan desbloqueadas para siempre (no hay un camino cosmético sin efectos secundarios; se anota).
- **Pruebas**: `tests/test_codigo_secreto.gd` (10).
- **Pendiente**: ver la cinemática con ojos humanos (el dibujo solo se comprobó con la línea de tiempo en headless).

## V2.1 cierre · Verificación, exportación y revisión (25 nov, Claude Fable 5.2)

- Sobre el commit `cc52a42`: `check.sh` 0 (474/474 pruebas, bot 33/33), `qa.sh` 60/60, `exportar.sh` OK (117 MB, humo 2/2).
  Números, capturas y lo no comprobado en docs/QA.md («V2.1 · Comprobación de cierre»).
- Revisión: GPT-OSS 120B (otra familia) APROBADO, 8 observaciones descartadas con prueba; Claude Sonnet APROBADO, 3 P3 que
  quedan en B-048. Detalle en docs/tareas/revision-v2-1.md. Falta una revisión a fondo de Codex o Gemini cuando tengan cupo.
- Sin cambios de código en este cierre: el build exportado es exactamente el árbol revisado y probado.
- **Pendiente de una persona**: DualSense físico (stick derecho, teclado en pantalla, glifos) y ver y oír las cinemáticas.

## V2.2 · Lobby sin puertas falsas (25 nov, Claude Fable 5.2)

- **Causa**: `Hub._decorar` ponía el arco de cada zona en su propio muro de arriba, hubiera pasillo o no. Buzón y Altar de COBOL
  (abajo izquierda y derecha) se unen al Tablón por un pasillo lateral: su arco de arriba era una puerta a ninguna parte (igual en
  Taller, Archivo, Mirador, Rincón de BIT y Sala de espejos). Capturas de antes en `docs/capturas/v2-2/lobby_antes_*.png`.
- **Arreglo**: una entrada por zona, en el muro de su madre y sobre la boca del pasillo (`DatosHub.entradas`, `lado_entrada`,
  `pie_entrada`, `casilla_tras_entrada`; `Hub._crear_entradas`). Si la zona aún no existe (progreso), la entrada sale **sellada**:
  arco apagado, candado y, al acercarse, cartel «SELLADO · Se abre al…» (`Hub.EntradaSellada`, textos `HUB_SELLADA_*`).
- **Sala secreta del desarrollador**: el velo era un bloque negro en mitad del muro (delataba el secreto y parecía un fallo); ahora
  se pinta con la misma pieza de muro y solo se ve la pared agrietada.
- **Pruebas**: `tests/test_hub_puertas.gd` (recorre todas las entradas en 8 estados de progreso: la abierta tiene pasillo y su zona se
  alcanza; la bloqueada está sellada con cartel en es/en y muro detrás; no hay más arcos que entradas) y `test_puertas_alineadas` adaptada.

## V2.2 · Código secreto en vivo y animación nueva (25 nov, Claude Opus 5.5; revisado por el arquitecto con capturas)

- **Qué es**: Pausa → «Código» (dentro de una partida, no en el hub; historia y Arcade) con campo de texto y teclado en pantalla. El código
  bueno enciende el modo prueba EN ESA partida al instante y sin reiniciar la sala: exploits compatibles a nivel 3 con sus sinergias, 12
  artefactos, arma legendaria con módulos, consumible, llaves, 9999 bits y datos, árbol de PARCHE, vida llena y recargas listas
  (`ModoPrueba.kit`, una sola lista). Escribirlo otra vez, o el interruptor «Modo prueba», lo apaga y todo vuelve exactamente a la foto de
  antes (`prueba_foto` en la partida, aditiva: se guarda y se continúa con ella). Opciones → «Código» fuera de partida sigue igual.
- **Qué restaura la foto**: el poder de NULL (`DatosCodigos.FOTO_CLAVES` + vida, escudo, recargas); el avance (sala, mapa, tiempo) no vuelve atrás.
- **Marca permanente**: `modo_prueba` no vuelve atrás. Sin récords, logros, contadores, finales ni meta. HUD: «MODO PRUEBA» activo y
  «PARTIDA DE PRUEBA (no cuenta)» atenuado al apagarlo. Una partida empezada con el código desde Opciones no tiene foto: no se apaga.
- **Animación** (`src/cine/cine_root.gd`, línea de tiempo en `DatosCodigos.CINE_FASES`): sobre NULL con el juego en pausa, 5,0 s: corte y
  elevación con aura, torrente de glifos, iconos reales en espiral con tics por tanda, implosión y estallido con onda, rayos y glitch,
  «ROOT ACCESS GRANTED» que se descifra, y bajada. Reversa de 1,8 s con «ROOT ACCESS REVOKED». Se salta tras 0,4 s. Respeta Sacudida,
  Glitch/destellos y reducir destellos; no hace nada en headless.
- **Capturas y bot**: `--escena=cine_root` y `cine_root_fuera`; bot `--codigo_vivo=S --codigo_fuera=S`. **Pruebas**: `tests/test_codigo_vivo.gd`.

## V2.2 · Historia: finales que enganchan y final verdadero (25 nov, Claude Opus 5.5)

- Principios en `docs/investigacion/finales.md`; biblia y cabos sueltos en `docs/GUION.md` §3–§9.
- **Finales A y B** en el mismo Núcleo y el mismo Sótano (B es el espejo de A), con precio visible y epílogo de una línea por personaje
  presente; tras sus créditos, una coda corta. **Final verdadero C, «Punto de restauración»**: tercera opción del trono, tachada «???» con
  motivo críptico hasta tener un final visto, el Diario completo (6 fragmentos) y, en esa partida, BIT liberado y la Bóveda copiada. Variante
  con los 24 fragmentos, aviso en los créditos y poscréditos (TESELA, «Continuará»). Giro: BIT es la rutina de copias que ARCONTE se arrancó.
- **Pistas**: líneas del hub según el último final, jefes y BIT con doble lectura en la segunda partida, fragmentos del Diario primero, página
  «???» en el Archivo, Mirador C, presencia «gc» en la intro, algunas pantallas de muerte, fragmentos y finales.
- **Código**: `src/datos/finales.gd`, `src/cine/escenario_cine.gd` (decorados por código), pasos nuevos de `cinematica.gd` (escenario, rótulo
  que se descifra, susurro, destello). Guardado aditivo (`meta.finales` admite "c", `historia.ultimo_final`). Logro `final_c` (37).
  Bot `--decisiones=verdadero`. Capturas `final_c` y `poscreditos`. **Pruebas**: `tests/test_final_verdadero.gd` (10).

## V2.2 · Listo para Steam (25 nov, Claude Opus 5.5)

- Investigación en `docs/investigacion/steam.md`; checklist y lo que solo puede hacer Juan en `docs/STEAM.md`; tienda en `store/`.
- **Opciones**: Sonido con 5 buses (maestro, música, efectos, interfaz, voces), silencio y pausa al perder el foco. Mando: sensibilidad de
  apuntado e inversión X/Y del stick derecho. Remapeo completo con Restaurar. **Accesibilidad** nueva: texto 100–150 % con letra mínima de
  12 px y paneles que se encogen hasta caber (`Tema`), contraste alto, subtítulos y rótulos de sonidos, daltonismo con paleta y filtro
  (`daltonismo.gdshader`), reducir destellos, sacudida, velocidad 70–100 % y modo asistido (las partidas cuentan; el Arcade las marca
  «[asistida]»). Con los valores de serie el juego queda igual.
- **Ajustes de máquina** en `user://ajustes.json`, migrados desde el guardado (`.tmp`/`.bak`; el guardado antiguo carga intacto).
- **Errores sin cierre brusco** (`src/plataforma/vigia.gd`): guardado ilegible, fallo de escritura con reintento, mando desconectado,
  cinemática con errores; registro `user://logs/errores.log`; botón «Abrir carpeta».
- **Capa de plataforma** (`Plataforma`/`PlataformaSteam`): nula sin GodotSteam; con él envía los 37 logros (`store/logros.csv`). GodotSteam
  4.24 se escaneó con SkillSpector (CRITICAL solo por binarios no analizables) y NO se instaló: lo decide Juan cuando tenga App ID.
- **Créditos** desplazables con declaración de IA y licencias; versión 2.2.0 visible. **Steam Deck**: paneles caben en 1280x800 con letra ≥ 12 px.
- **Pruebas**: test_accesibilidad, test_i18n, test_remapeo, test_buses_audio, test_ajustes_archivo, test_plataforma, test_creditos, test_errores, test_steam_deck.

## V2.2 · Mando en menús: stick izquierdo (25 nov, Claude Opus 5.5) — B-049

- **Causa**: `ui_*` tiene el eje con deadzone 0,25, pero Godot solo mueve el foco con un eje si el evento está pulsado (≥ 0,5) y la acción
  acaba de pulsarse en ese fotograma; un stick real sube por pasos y no navegaba nunca (y los deslizadores saltaban varios pasos).
- **Arreglo genérico**: `NavegadorStick` (`src/ui/navegador_stick.gd`), hijo de PantallaPrincipal y activo en pausa: quita el eje a la
  interfaz cuando hay foco y manda `ui_*` como la cruceta, con eje dominante, histéresis, repetición (0,35 s y luego 0,12 s) y zona muerta
  (`DatosControles.NAV_STICK_*`). No da paso doble con la cruceta, no se mueve durante la captura del remapeo ni en partida.
- **Pruebas**: `tests/test_stick_menus.gd` (11, con eventos simulados del stick). Falta probar con el DualSense físico.

## V2.2 · Mapa del sector y minimapa (25 nov, Claude Opus 5.5)

- El mapa (Tab / Select / pausa) dibuja cada tipo de nodo con forma propia (`DatosMapa.FORMAS`) e icono, caminos recorridos sólidos,
  disponibles punteados y animados, posición actual que late con «Estás aquí», visitados marcados, salas secretas descubiertas, cofres y
  llaves pendientes (`Juego.partida["mapa_marcas"]`, aditivo) y niebla con velo; el jefe se ve siempre. Cabecera con sector y «Sala x/8»,
  panel de detalle del nodo enfocado y leyenda plegable. Con mando el foco va de nodo en nodo por los caminos (cruceta y stick izquierdo).
- Minimapa de la HUD con fondo y borde, vecinos con icono y jefe señalado; tamaño y cuándo se ve en Accesibilidad. R3 alterna
  sector → ampliado → minimapa de la sala (`src/ui/minimapa_sala.gd`). Captura `--escena=minimapa`. **Pruebas**: `tests/test_mapa_ui.gd` (8).

- 18:35 · v2.2 en curso: hechos lobby, código en vivo, historia, Steam, stick y mapa; trabajando rendimiento, personajes, ataques y armas (agentes); después integración, check.sh, qa.sh, exportar y revisión.

## V2.2 · Personajes de verdad (25 nov, Claude Opus 5.5)

- Diagnóstico en `docs/tareas/personajes-v2-2.md`: las 5 clases eran el mismo NULL recoloreado. Ahora hay **9 personajes** con cuerpo,
  silueta, paleta, animaciones (incluida la nueva «habilidad»), retrato, mote y frases propios, generados por código
  (`tools/arte/pers_v22.py`, `gen_v22_personajes.py`, `manifiesto_v22.json`). Nuevos: Artillera (mortero y bombardeo), Ping (bujía, estela
  del dash y 0 ms), Geómetra (balizas enlazadas y chmod) y Overflow (revólver y doble o nada), cada uno con 2 exploits exclusivos.
- **Rarezas**: comunes Rompehielos, Script-Kiddie y Rootkit; raros Artillera y Ping (jugando o rescatándolos en el evento «proceso en
  cuarentena»); épicos Daemonista, Phreaker y Geómetra (con datos); legendario Overflow (cualquier final). Lo ya desbloqueado se conserva.
- **Selector** nuevo (`src/ui/selector_personaje.gd`): rareza en color y texto, siluetas de los bloqueados, vista previa animada, ficha de
  arma y habilidad, barras y condición con progreso; skins aparte. El bot recorre los 17 pares con `--arma=rotar` (check.sh: 17 partidas).
- Balance (4 partidas de un sector por personaje): 2–4 victorias de 4, CERBERO 60–113 s. Falta una tanda larga. **Pruebas**: `tests/test_personajes_v22.gd` (18).

## V2.2 · Armas que se entienden (25 nov, Claude Opus 5.5)

- Diagnóstico en `docs/tareas/armas-v2-2.md`. Tabla única de fuentes (`DatosRarezasArma.FUENTES`): cofres de arma con la rareza a la vista
  (tinte, haz y rótulo «Cofre épico»; tesoro común/rara, sala oculta rara/épica, cerradura épica+), desafío cumplido rara/épica, jefe siempre
  épica o legendaria (15 %), élite 35 % rara+, tienda y PROXY. Reproducible con la semilla; no toca el azar de combate.
- En el suelo, haz de luz por rareza (`HAZ`). Tarjeta única `TarjetaArma` (suelo, tienda, Armería): rareza con texto, tipo, daño, cadencia,
  alcance, DPS, efecto y comparación con ▲/▼, signo y diferencia.
- **Dos ranuras** (`partida.arma_2`, aditiva): `cambiar_arma` en Q, rueda, L1/R1 (`usar_objeto` pasa de Q a F); con las dos llenas, la de
  la mano queda en el suelo. Armas de botín para cualquier clase (`DatosArmasBotin`: lanzagranadas, lanzadrones, cañón de riel con carga;
  +10 % de afinidad) y retroceso/sacudida por tipo.
- **Armería** en el Archivo (rejilla, contador, fuentes, filtro, siluetas con pista). **Tutorial** de 3 carteles solo en la primera partida.
- **Pruebas**: `tests/test_armas_v22.gd` (17). Balance del bot: 3/3 victorias antes y después.

## V2.2 · Variedad de ataques (25 nov, Claude Opus 5.5)

- Diagnóstico y diseño en `docs/tareas/variedad-ataques.md` (el 50 % de los turnos de jefe eran ráfagas de balas; ningún jefe aplicaba estados).
- **Estados** de NULL (`Estados`/`DatosEstados`): corrupción (invierte el movimiento 1,5 s, con preaviso y nunca encadenada), silencio,
  sobrecarga, marca, quemado, escarcha/congelado, cada uno con glifo propio, icono + nombre + segundos en la HUD, pista la primera vez y
  contramedida (dash apaga el quemado, forcejear rompe el hielo, quedarse quieto gasta la corrupción, golpear a quien te silenció o marcó).
  Topes de control y accesibilidad (asistido al 60 %, `sin_inversion`).
- **Identidad por zona** (`DatosZonas.VARIANTES`): el Perímetro marca y llama refuerzos, la Bóveda congela y silencia, el Núcleo sobrecarga y quema.
- **Jefes**: CERBERO con tres cabezas que se turnan y se enfadan; ARCHIVISTA con páginas congeladas, estanterías, ventisca e índice que
  silencia; ARCONTE copia tu arma real, corrompe y borra casillas y reacciona a BIT, la Bóveda y el Diario. Ataques condicionados por
  conducta (`ConductaJugador`) y vida; variantes con Sobrecarga y en el Infinito.
- **Justicia**: la prueba cubre todo lo que cada jefe puede lanzar. Bot: tiempos de jefe +7–14 %; victoria 84 % en 25 partidas (falta tanda grande).
- **Pruebas**: `tests/test_variedad_ataques.gd` (20).

## V2.2 · Rendimiento y gráficos (25 nov, Claude Opus 5.5)

- **Presets** Bajo/Medio/Alto/Ultra en `src/datos/graficos.gd` («Personalizado» al tocar un ajuste suelto) con detección por GPU en el primer
  arranque (`InfoGpu.preset_recomendado`; los ajustes anteriores no cambian). Alto es el aspecto de la v2.1.
- **Opciones > Gráficos** rehecha (preset, «Detectar automáticamente», renderizador auto/Vulkan/compatibilidad con relanzado único al
  reiniciar, escala de resolución nativa/reducida, V-Sync, límite de FPS 30–240, glow, partículas, luces, destellos, fondo, onda, sombras) y
  **Pantalla** con brillo, gamma y patrón de grises. Respaldo D3D12/OpenGL explícito en project.godot y lanzador
  «NULL-RUNNER (compatibilidad).bat». Arreglado el color lavado de los shaders de pantalla en compatibilidad.
- **Optimizaciones** sin cambio de aspecto ni de simulación (mismo informe del bot con la misma semilla): luces fuera de pantalla apagadas,
  pool de números de daño, formas y consultas de las balas reutilizadas, aviso de aparición precalentado.
- `--perf` admite `--preset`, `--escala`, `--ajuste` y mide tiempo de GPU, draw calls y memoria. Iris Xe a 1080p: ~6 ms de GPU por
  fotograma en Medio y ~3,7 en Bajo (los FPS de esa tanda estaban limitados por CPU: había otros procesos; se repite en el cierre).
- Medidas en docs/QA.md («V2.2 · Rendimiento»), requisitos en docs/REQUISITOS.md, pruebas en `tests/test_rendimiento.gd` (15).
- 22:26 · pulido v2.2: arranque, cinco arreglos ya detectados
- 22:31 · pulido v2.2: hechos los 5 detectados (falta comprobar daltonismo con captura), revisando capturas es
- 22:37 · pulido v2.2: daltonismo HDR corregido, teclas traducidas, rótulo de cinemática a una línea; repaso de capturas en/Deck
- 22:41 · pulido v2.2: capturas es/en/Deck repasadas; corriendo check.sh --rapido

## V2.2 · Pulido (25 nov, Claude Fable 5.2)

Pasada a ojo con capturas reales (todas las escenas en español a 1280x720, muestra en inglés y a 1280x800). Sin cambios de balance,
jugabilidad ni guardado.

- **Opciones**: el apartado «Efectos y accesibilidad» pasa a «Efectos» / «Effects» (ya hay uno de «Accesibilidad»).
- **Archivo**: la pestaña activa va rellena en cian con tinta oscura (`Tema.pestana_activa`); el foco sigue siendo solo el marco, así
  que ya no se confunden.
- **Tienda**: el botón de un arma lleva solo nombre y precio; se quita «Frente a la tuya: …» (lo dice la tarjeta) y su clave.
- **Sótano**: el cartel de bienvenida vuelve a caber bajo su tablero (`CARTEL_HUB_ANCHO` 112 → 96: rozaba el Armario, saltaba encima
  y quedaba pegado al rótulo de zona de la HUD y sobre el arco). Los avisos de entrada sellada conservan su ancho (`CARTEL_SELLADA_ANCHO`).
- **Daltonismo y HDR 2D (duda cerrada)**: comprobado con capturas con y sin filtro: el filtro **no** oscurece (las capas por encima
  de todo leen en lineal y lo que escriben no se vuelve a linealizar); se deja como estaba. Con la misma prueba salió un fallo real en
  **brillo/gamma** (`imagen.gdshader`): con cualquier valor no neutro toda la imagen salía lavada, porque devolvía sRGB; ahora trabaja
  en sRGB y devuelve lineal (gamma 1,02 ≈ imagen de serie).
- **Mapa**: la fila de ayuda medía las teclas por el nombre de la clave («TECLA_LETRA_E») y dejaba huecos enormes; ahora por el texto
  visible y la tecla se estira bajo los nombres largos.
- **Teclas con nombre** traducidas (`TECLA_NOMBRE_*`): «Espacio», «Esc», «Intro», «Mayús», flechas… en vez de «Space», «Escape»,
  «Enter» en la interfaz en español (Controles, tutorial, «Mantén E o Esc para saltar»).
- **Cinemáticas**: el rótulo grande se encoge hasta caber en una línea («FINAL VERDADERO — «PUNTO DE RESTAURACIÓN»» se partía y pisaba
  la raya y el subtítulo). Títulos de los finales A y B con comillas «» en español, como el C.
- **Selector de personaje**: la ficha ya no corta la última línea (`DETALLE_ALTO` 150 → 190), la cadencia sale con coma decimal en
  español y la frase del personaje usa las comillas de cada idioma (en inglés salía con «»).
- **Capturas**: la escena `victoria` de `--perf` marcaba la partida como derrota y enseñaba la frase de caída.
- **Pruebas**: `tests/test_pulido_v22.gd` (8).
- **Visto y no tocado**: color de la rareza épica (azul oscuro, poco contraste sobre el panel) en tienda y selector; en salas con dos
  puertas seguidas en el mismo muro los iconos de premio de una pisan la otra (Núcleo, sala 2); títulos de final encima del arte de la
  escena; decimales con punto en otras fichas en español (`HUB_DPS`, `BUILD_*`); en inglés conviven «30%» y «15 %»; el teclado del
  Código tiene «Aceptar» y «Enviar».
- 22:54 · pulido v2.2: terminado; check.sh --rapido OK
- 22:55 · cierre v2.2 (Claude Fable 5.2): check.sh completo en curso
- 23:05 · cierre v2.2 (Claude Fable 5.2): check.sh completo en curso
- 23:15 · cierre v2.2 (Claude Fable 5.2): check.sh completo en curso
- 23:25 · cierre v2.2 (Claude Fable 5.2): check.sh completo en curso
- 23:35 · cierre v2.2 (Claude Fable 5.2): check.sh completo en curso
- 23:38 · cierre v2.2 (Claude Fable 5.2): qa.sh (60 partidas) en curso
- 23:45 · cierre v2.2 (Claude Fable 5.2): qa.sh (60 partidas) en curso
- 23:55 · cierre v2.2 (Claude Fable 5.2): qa.sh (60 partidas) en curso
- 00:14 · B-050 (Claude Fable 5.2): atasco de la QA qa40 arreglado de raíz: el enemigo que persigue sobrepasaba a su presa en cada fotograma (el Cortafuegos encima del jugador no atacaba y el bot fallaba todos los golpes); `Enemigo.rumbo_movimiento` para a `DatosEnemigos.DISTANCIA_CONTACTO`. Prueba `tests/test_cortafuegos_encima.gd`; reproducción 1/1 sin atascos; suite 635/635. Falta repetir check.sh y qa.sh.
- 00:14 · cierre v2.2 (Claude Fable 5.2): check.sh completo (tras B-050) en curso
- 00:24 · cierre v2.2 (Claude Fable 5.2): check.sh completo (tras B-050) en curso
- 00:32 · cierre v2.2 (Claude Fable 5.2): check.sh completo (tras B-050) en curso
- 00:42 · cierre v2.2 (Claude Fable 5.2): check.sh completo (tras B-050) en curso
- 00:52 · cierre v2.2 (Claude Fable 5.2): check.sh completo (tras B-050) en curso
- 00:57 · cierre v2.2 (Claude Fable 5.2): qa.sh (60 partidas, tras B-050) en curso
- 01:02 · cierre v2.2 (Claude Fable 5.2): qa.sh (60 partidas, tras B-050) en curso
- 01:12 · cierre v2.2 (Claude Fable 5.2): qa.sh (60 partidas, tras B-050) en curso
- 02:16 · cierre v2.2 (Claude Fable 5.2): check.sh final (tras B-051) en curso
- 02:26 · cierre v2.2 (Claude Fable 5.2): check.sh final (tras B-051) en curso
- 02:36 · cierre v2.2 (Claude Fable 5.2): check.sh final (tras B-051) en curso
- 02:42 · cierre v2.2 (Claude Fable 5.2): qa.sh final (60 partidas) en curso
- 02:46 · cierre v2.2 (Claude Fable 5.2): qa.sh final (60 partidas) en curso
- 02:56 · cierre v2.2 (Claude Fable 5.2): qa.sh final (60 partidas) en curso
- 03:06 · cierre v2.2 (Claude Fable 5.2): exportar en curso

## V2.2 · Cierre (26 nov, Claude Fable 5.2, arquitecto)

- **Pulido** (sección anterior) y **B-050** (enemigos que oscilaban encima del jugador; el Cortafuegos no atacaba y la QA daba 59/60): `DISTANCIA_CONTACTO`.
- **Verificación sobre el árbol final**: `bash tools/check.sh` 0 (642/642 pruebas; bot 2+3+2+1+17+6+2+1+2 partidas, 0 atascadas, 0 errores; ahora 2
  exploradoras), `bash tools/qa.sh` **60/60** limpias, `bash tools/exportar.sh` OK (117 MB, humo 2/2, SHA-256 d6947511…54de45).
- **Rendimiento con el PC casi libre** (docs/QA.md): Iris Xe en Medio ≈ 100 FPS, 1 % bajo 60–68 (meta cumplida); Bajo ≈ 160; RTX 4060 > 400.
- **Revisión de otra familia** (docs/tareas/revision-v2-2.md): GPT-OSS 120B (Medium) leyó ~390 KB de diff en 9 partes; 35 observaciones, 33
  descartadas con prueba en el código, 1 menor (B-052) y 1 fallo vecino real arreglado (**B-051**: `ajustes.json` con tipos inválidos). Veredicto
  tras comprobar: APROBADO. No sustituye una revisión a fondo de Codex (28 nov) o Gemini (30 nov).
- **Tienda**: 10 capturas 1920×1080 en store/capturas/ y cápsulas regeneradas sin restos de HUD (`gen_store.py`).
- **Herramientas**: `tools/capturas.sh` usa ya su propia carpeta de datos (antes leía y escribía la real del jugador).
- **Build y guardado**: el acceso directo del escritorio apunta a build\NULL-RUNNER.exe (26 nov 3:02 a. m.); el build abre una copia del guardado
  real de Juan sin errores y sin cambiar `guardado.json` ni `ajustes.json`; el guardado real no se tocó (mismas huellas antes y después).
- **Queda abierto**: probar el DualSense físico y ver/oír las cinemáticas (Juan); capturas de tienda en inglés; revisión a fondo de Codex/Gemini;
  B-048, B-052 y B-053 (P3); balance desigual en la QA (Script-Kiddie 33 % de victorias sin inmortal frente a 63–89 % del resto; la QA solo
  recorre las 5 clases antiguas: las 4 nuevas se prueban en la tanda de 17 de check.sh); detalles vistos y no tocados en el pulido (contraste del
  color épico, iconos de dos puertas seguidas, decimales con punto en algunas fichas); lo de docs/STEAM.md §2 que solo puede hacer Juan.

## V2.3 · «Continuar» atrapado en el modo prueba y ranuras de guardado (26 nov, Claude Fable 5.2)

- 16:32 · v2.3 (Claude Fable 5.2): causa de B-054 encontrada y arreglada (la partida de prueba se escribía en el hueco de la campaña); ranuras de guardado, ranura PRUEBA, archivo global y migración escritos; pantalla de selección; suite 654/654. Falta captura de la pantalla, check.sh, qa.sh, revisión, exportar y migrar el guardado real.
- 16:51 · v2.3 (Claude Fable 5.2): revisión de otra familia, ronda 1 (Gemini 4 Neon): 4 P2 y 4 P3, todos arreglados con prueba; ronda 2 y check.sh completo en curso
- 17:12 · v2.3 (Claude Fable 5.2): check-v23 en curso
- 17:22 · v2.3 (Claude Fable 5.2): check-v23 en curso
- 17:41 · v2.3 (Claude Fable 5.2): qa-v23 en curso
- 17:51 · v2.3 (Claude Fable 5.2): qa-v23 en curso
- 18:06 · v2.3 (Claude Fable 5.2): puntos 1 y 2 cerrados sobre el árbol final: check.sh 0 (659 pruebas, bot 2+3+2+1+17+6+2+1+2), qa.sh 60/60, revisión Gemini 4 Neon APROBADO (ronda 2), exportar OK (117 MB, humo 2/2), guardado real migrado y comprobado (ranura 1 = Rootkit sector 2 sala 7, nivel 14). Juan añadió el punto 3 (cinemática inicial) a las 4:30 p. m.: en curso.
- 18:18 · v2.3 (Claude Fable 5.2): punto 3 (cinemática inicial) escrito: guion nuevo en 4 actos, decorados sala_datos/barrera/caida, textos es/en, pruebas; visto en capturas. Revisión de otra familia de lo nuevo en curso; luego check, qa y exportar otra vez.
- 18:28 · v2.3 (Claude Fable 5.2): CORTE POR CUPO. Puntos 1 y 2 HECHOS y verificados sobre el árbol de entonces: check.sh 0 (659 pruebas), qa.sh 60/60, revisión Gemini 4 Neon APROBADO (ronda 2, docs/tareas/revision-v2-3.md), exportar OK (build/NULL-RUNNER.exe 117 MB, 6:00 p. m., humo 2/2), guardado real migrado y comprobado (ranura 1 = Rootkit, Bóveda de Datos sala 7/8, nivel 14; ranura PRUEBA = la Script-Kiddie con todo; guardado.json intacto; copia en NULL--RUNNER-copias/2026-11-26-antes-v2-3). Punto 3 (cinemática inicial) ESCRITO pero SIN cerrar: guion nuevo, decorados sala_datos/barrera/caida, textos es/en, pruebas (suite 661/661 antes del último retoque; 34/34 en las afectadas después). FALTA sobre el árbol actual: (a) segunda pasada de ia revisa de la intro (ronda 3 dio 1 P2 y 2 P3, ya arreglados; logs/rev/v2-3-ronda3.txt; añadirla a docs/tareas/revision-v2-3.md); (b) bash tools/check.sh; (c) bash tools/qa.sh; (d) bash tools/exportar.sh (el build instalado NO lleva aún la intro nueva); (e) sección final en PROGRESO.md y QA.md; (f) ia avisa de cierre, Estado: cerrado, soltar turno. Sin commit en el repo del juego. Ojo: disco C: con ~1 GB libre.
- 19:00 · v2.3 (Claude Opus 5.5): retomo el cierre tras el corte por cupo; check.sh y ronda 4 de revisión de la intro (Gemini) en curso
- 19:14 · v2.3 (Claude Opus 5.5): check.sh en curso (bot)
- 19:23 · v2.3 (Claude Opus 5.5): check.sh 0 sobre el árbol final; qa.sh en curso
- 19:31 · v2.3 (Claude Opus 5.5): qa.sh en curso

- 19:44 · v2.3 (Claude Opus 5.5): CIERRE.

## V2.3 · Cierre (26 nov, Claude Opus 5.5, arquitecto)

- **Punto 3 (cinemática inicial)**: revisión de otra familia Gemini 4 Neon, ronda 3 BLOQUEADO (1 P2, 2 P3, arreglados) y ronda 4 **APROBADO**
  (1 P3 de comentario, arreglado). Detalle en docs/tareas/revision-v2-3.md.
- **Verificación sobre el árbol final**: `bash tools/check.sh` 0 (**661/661** pruebas; bot 2+3+2+1+17+6+2+1+2 = 36/36, 0 atascadas, 0 errores;
  sin ERROR/WARNING; logs/check-v23b.salida), `bash tools/qa.sh` **60/60** limpias (logs/qa-v23b.salida), `bash tools/exportar.sh` OK
  (build/NULL-RUNNER.exe 123 540 200 bytes, SHA-256 e7adcf71…77c99b, humo 2/2). El acceso directo del escritorio apunta a ese .exe.
- **Guardado real**: sin cambios en esta pasada (ranura 1 = partida normal de Juan, ranura PRUEBA aparte; guardado.json intacto).
- **Progreso global o por ranura** (criterio, detalle en docs/ARQUITECTURA.md «V2.3»): logros, contadores, récords, galería y Armería vista son
  globales (ya pasaron y en Steam son de la cuenta); campaña, historia, decisiones, finales, mejoras y desbloqueos van por ranura, para que una
  campaña nueva empiece de cero.
- **Queda para Juan**: ver y oír la intro nueva y la pantalla de ranuras con el DualSense físico; no se abrió el juego con ventana en esta pasada.

## V2.4 · Avance en curso (26 nov, Antigravity Gemini 4 Neon)

- **Prioridad 1 + Puertas y rotación sin solapes**:
  - Reglas en `DatosZonas` (`PUERTA_SEPARACION_MIN = 5`, `PUERTA_MARGEN_DECO = 2`, `PUERTA_BORDE_X = 3`, `PUERTA_BORDE_Y = 2`) y `GeneradorSala`: salidas en `y = 2`, `y = cy` (`reserva`) y `y = h - 3` (separación mínima ≥ 5 casillas), arquetipos 1, 3 y 4 despejados de entrada y puertas, anillos transitables y exclusión de `DECORACION` y `PELIGRO` en torno a puertas y salas ocultas (incluida `sala_arena`).
  - `Exploracion.celda_libre` evita también el margen de puertas y entradas en primera pasada y reubica los rótulos tras `poblar()`.
  - `Puerta`: alineación interior horizontal de `_etiqueta` y `_prevision` dentro de `RotulosMundo.limites_interiores` y `caja_lado` unificada para que la previsión (`Antena`) no se corte en paredes ni tape otras puertas o la HUD.
- **Capa general de rótulos y UI sin solapes**:
  - `RotulosMundo` (`src/arte/rotulos_mundo.gd`, capa `DatosArte.Z_ROTULOS = 12`): fondo oscuro con borde y contorno legible, evasión automática de obstáculos y paredes para `Puerta`, `Hub` (cartel de bienvenida movido a `(39, 21)`, `PuestoHub`, `EntradaSellada`, `_pista`, `NUEVO`, `medidor`), `Interactuable`, tutoriales de entrada (`Partida`) y tutorial de armas (`Armeria`).
  - `Hud`: sinergias debajo de `_estado` (sin altura fija `250.0`), tarjeta de arma debajo de `_acciones`/minimapa, tope simultáneo de carteles (`CARTEL_MAX_SIMULTANEOS = 3`) y `actualizar_zonas()` ampliado; contraste de rareza `RARA`/`EPICA` subido (`#4d8dff` / `#b482ff`).
  - Prueba automática nueva en `tests/test_solapes_textos.gd` (puertas y márgenes en 3 zonas × 10 tipos de sala × 12 semillas × 2/3 puertas con navegabilidad real; rótulos del hub y tutoriales en `es`/`en`; HUD 1280×720).
- **Rendimiento en dash con muchos enemigos (`estres_dash`)**:
  - Escenario `estres_dash` (`ControlBot.modo_estres_dash`, `ModoPerf`, `DatosArte.ESTRES_*`) con ~30 enemigos vivos, dash continuo, estelas, ondas y `resumen()` ampliado (`frame_medio_ms`, `tirones_33ms`); integrado como paso fijo en `tools/qa.sh`.
  - Pools idempotentes con guarda `&"en_pool"` en `Particulas`, `Fx`, `Luces`, `Figura` (`estela`) y `Sonido` (+ enfriamiento `SFX_MIN_MS = 35`), hit-stop acotado (`HIT_STOP_TOPE_MS = 95`, `HIT_STOP_ENFRIAMIENTO_MS = 160`) y guarda en `Efectos.onda()`, reutilización de `PhysicsRayQueryParameters2D` (`AreaDano.visible_entre` y `Enemigo._marcar_disparo`), redibujado condicional en `Enemigo` + `&"periodico"` en estelas y eliminación de cierres `.filter()` por fotograma en `EstelaPing`, más precalentado de las 9 clases. Pruebas unitarias en `tests/test_rendimiento.gd`.
- **Versión y exportación**: subida a `2.4.0` en `project.godot`, `export_presets.cfg`, `src/ui/creditos.gd` y `tests/test_creditos.gd`; `tools/exportar.sh` adaptado a la regla `< 5 GB` libres en `C:` (`D:\juegos-builds\null-runner\NULL-RUNNER.exe` + `.bat` + actualización de `OneDrive\Escritorio\NULL-RUNNER.lnk`).
- **Auditoría estática y revisión de otra familia (`docs/tareas/revision-v2-4.md`)**: corregidos 9 bugs detectados en lectura estática (`modo_perf.gd`: reposición continua en `_process`, `dash_recarga` ×0.25, `gestor.aplicar`, lote inicial 30 enemigos; `hub.gd`: `colocar_cartel()` tras `_decorar()`, inicialización y separación de `medidor`; `armeria.gd`: `recolocar()` al crear armas/cofres; `test_capturas.gd`: `estres_dash`; `test_accesibilidad.gd`: color `RARA` desde datos; `test_solapes_textos.gd`: `Array[StringName]` tipado, reinicio de `Juego.meta`, `forzar_minimapa = true`, `choque_termico`, búsqueda de `PanelContainer`; `exportar.sh`: `cygpath -wa`). `ia revisa` Ronda 3 (`nvidia/nemotron-3-ultra-550b-a55b:free`): **VEREDICTO: APROBADO** (0 P1, 0 P2).
## V2.4 · Cierre (2026-11-27)
- **Puertas y rótulos sin solapes (`RotulosMundo`):** separación mínima reforzada (`PUERTA_SEPARACION_MIN = 5`, `PUERTA_MARGEN_DECO = 2`, `PUERTA_ROTULO_ALTO = 30.4`), previsión de Antena reubicada sobre iconos en `puerta.gd` (`pos_prevision`) y eliminación de iconos parciales superpuestos a `_etiqueta` (`_poner_iconos()`, comprobado en captura `sala_zona3`).
- **Correcciones de estabilidad (`sonido.gd`, `control_bot.gd`, `jefe.gd`):** subtítulos emitidos solo tras validar pool/cooldown, steering en ventana de reacción acotado a `!visible` + sin esquiva (`qa21` y `bot-explorar` resueltos), y resguardo de reentrancia en `_avanzar_cargas()`/`_avanzar()` al cambiar de fase (`infinito` 22 oleadas limpio).
- **Verificación completa:** `bash tools/check.sh` → `CHECK OK` (`667/667` pruebas unitarias, `36/36` bots sin bloqueos ni errores, perf headless `144.9 fps` medio); `bash tools/qa.sh` → `QA OK: 60/60 partidas limpias y estrés sin errores` (`45` victorias, `1096.9 min` simulados); mediciones en ventana 1080p sin VSync (`--escena=estres_dash`, `NVIDIA GeForce RTX 4060 Laptop GPU`): `--preset=medio` **`234.6 fps`** medio (`65.8 fps` 1 %, GPU `0.93 ms` medio, `3` tirones >33 ms incluyendo carga) y `--preset=alto` **`241.4 fps`** medio (`66.2 fps` 1 %, GPU `0.99 ms` medio, `7` tirones >33 ms); `bash tools/check.sh --rapido` + recaptura `sala:3` OK tras el último ajuste visual.
- **Revisión y entrega:** revisión final de código y capturas por Gemini 4 Neon (`APROBADO`, `docs/tareas/revision-v2-4.md` Ronda 4); build `2.4.0` exportado y acceso directo verificado.

## V2.5 · Auditoría y corrección de lo que dejó v2.4 (29–30 nov, Claude Code; relevo OpenRouter)

Base: `main` 36d40cb (v2.4 de Antigravity, sin revisión fuerte). Build que probó Juan: `build\NULL-RUNNER.exe` del 27 nov
(guardada antes de tocar nada en `build\anteriores\v2.4-36d40cb\`, y su guardado en `NULL--RUNNER-copias\2026-11-29-antes-auditoria`).

### Bloques (uno por commit en `main`, con su check verde)
| Bloque | Commit | Bugs | Qué quedó |
|---|---|---|---|
| 1. Jugar y Continuar | integrado | B-059..B-061 | «Continuar» carga directo la historia guardada más reciente; «Jugar» abre las ranuras; una ranura ilegible se ve como tal y no ofrece crear encima; doble pulsación de un botón saliente no repite la acción. |
| 2-3. Armas y tienda de PROXY | integrado | B-062..B-066 | Un arma recogida entra una vez y desaparece del mundo; la soltada no vuelve sola a la mano; Atrás sale de la tienda; pausa/Opciones encima y vuelta con foco; una pulsación no cobra dos veces. |
| 4-5. Puertas y llaves | 0af15df / 6e2abdd | B-069, B-070 | La puerta de arriba nace bajo el panel de la HUD en 5 resoluciones y 2 escalas (panel atenuado si tapa); llaves escasas (tope 2 en mano, 1 por sector), ≥2 cerraduras por sector y ruta al jefe sin cerraduras. |
| 6. Jefes | fb08acb / 4c0477e + 2.ª vuelta en 27079b6 | B-081, B-082 (tabla en BALANCE) | Movimiento propio por fase en datos, un patrón con movimiento en cada F2/F3, todos los avisos con sonido y telegrafía; tope de ritmo («blindaje») + presión y vida de CERBERO 19000 → 7000 para cerrar la brecha entre builds. CERBERO FUERTE 87 s con 97 de daño, NORMAL 141 s y 11/12 (tabla en `docs/BALANCE.md`, «V2.5 · Jefes»). |
| 7. Mando y teclado | integrado | B-067, B-068 | Navegador de stick corregido (rebote, diagonales, desconexión, cruceta con repetición); un solo mecanismo de pulsaciones consumidas al cerrar un panel; aceptar mantenido no activa el botón al que se llega. |
| 8. Armas por rareza | integrado | B-055..B-058 | Regla «una común no supera el daño base de una legendaria» con prueba automática (`test_regla_rareza.gd`); ataques repetidos (fork fantasma, eco, script_auto) sin efectos de más. |
| 9. Barrido | ecf2c42 | B-058, B-071..B-074 | Ataques repetidos de dagas/módem/bujía/riel, música de la radio pirata, diálogo de cerradura dentro de la pantalla, 35 claves de texto sin uso, pruebas de textos y recursos referenciados. |

### Revisión de otra familia (Codex, 20261130-011103-codex-9715: BLOQUEADO con 4 P2 + 2 P3)
Arreglados en esta pasada, cada uno con prueba en `tests/test_revision_codex_v25.gd`:
- **B-075 (P2)**: guardar con la historia ilegible ya no pierde el hueco Arcade válido.
- **B-076 (P2)**: un `.bak` válido previo no se pisa con el archivo dañado.
- **B-077 (P2)**: `DatosMapa.VERSION` 2 → 3: una partida de antes del cambio de puertas se recoloca al inicio de su sector y
  no revive objetos en coordenadas viejas (armas del suelo, cofres, PROXY).
- **B-078 (P2)**: cerrar un panel no se traga un dash/pulsación nueva del jugador al reanudar.
- **B-079 (P3)**: Atrás cierra la lista de opciones de una cerradura.
- **B-080 (P3)**: «Probar mando» dice «sin mando» si se desconecta el único.

Segunda ronda (Codex, sobre el diff sin commit): confirma los 6 arreglos y encuentra 2 P2 nuevos en ellos, arreglados con
prueba en el mismo archivo:
- **B-084 (P2)**: la recolocación por versión de mapa ya no devuelve a la entrada una partida de Sprint o Infinito (usan su
  propio mapa). Tercera ronda: el Infinito no cambia nada (ni el PROXY del descanso) y en el Sprint las armas, cofres y
  PROXY se recolocan en una casilla libre de la sala regenerada.
- **B-085 (P2)**: la historia rescatada de un archivo dañado conserva su `guardada_en` (si no, «Continuar» podía elegir una
  campaña antigua).

Cuarta ronda (Codex, sobre el diff con B-083..B-085): **VEREDICTO: APROBADO** (sin P1 ni P2).

Tanda de balance: un lote (rootkit 0,95, semilla 25000) se atascaba de forma determinista con el bot pegado al escudo de un
Cortafuegos: **B-083 (P3, solo el bot)**, arreglado en `control_bot.gd` con `tests/test_bot_cortafuegos.gd`; el lote repetido
sale 10/10 sin atascos y entra en `docs/BALANCE.md`.

### Verificación (30 nov, sobre el árbol final con B-083..B-085; APPDATA aislado en `logs/appdata`)
- `bash tools/check.sh` completo: **CHECK OK**, `Pruebas: 764/764 | fallos: 0`, bots sin atascos ni errores, perf headless
  144,9 fps medio (132,1 fps 1 %), sin ERROR/SCRIPT ERROR/WARNING (`logs/check-v25-cierre.txt`).
- `bash tools/qa.sh`: **QA OK: 60/60 partidas limpias y estrés sin errores** (38 victorias, 963,4 min simulados;
  `logs/qa-v25-cierre.txt`).
- `tools/balance_jefes.gd` (peleas aisladas del bot): tabla en `docs/BALANCE.md` («V2.5 · Jefes»). Tanda completa de
  `tools/balance.sh --solo=base` (300 partidas): «V2.5 · Tanda base» en `docs/BALANCE.md`.
- Protección: la v2.4 está en `build\anteriores\v2.4-36d40cb\` y la partida de Juan en `NULL--RUNNER-copias\2026-11-29-antes-auditoria`.

### Build entregada
- `build\NULL-RUNNER.exe` **2.5.0**, del commit `27079b6` (30 nov, 04:31): 123 607 880 bytes, SHA-256
  `c9d1be16c8d060799e944f840fe2f149f3a7f79a1c85253959a0a8c4f9e066e3`; `bash tools/exportar.sh` → **EXPORTAR OK**, prueba de humo
  con una copia fuera del proyecto 2/2 partidas, 0 atascadas, 0 errores, sin ERROR ni WARNING en el log (`logs/exportar-v25.txt`).
- El acceso directo `OneDrive\Escritorio\NULL-RUNNER.lnk` apunta a ese .exe. La v2.4 sigue en `build\anteriores\v2.4-36d40cb\`.

### Fallos de la v2.5 y su prueba
Todos en `docs/BUGS.md` con reproducción, desde cuándo, causa y arreglo: B-055..B-058 (rareza y ataques repetidos),
B-059..B-061 (Jugar/Continuar), B-062..B-066 (armas recogidas y tienda), B-067..B-068 (mando), B-069..B-070 (puertas y
llaves), B-071..B-074 (barrido), B-075..B-080 y B-084..B-085 (revisión Codex), B-081..B-082 (jefes), B-083 (bot).

### Pendiente de Juan
`docs/PRUEBAS-JUAN.md`: 6 pruebas de máx. 5 min con mando físico y sonido (antes del viaje del 5 dic).


## v2.6 · VOCES CON ELEVENLABS (1 dic 2026)
- Plan Creator de Juan (131.000 créditos/mes, renueva 2027-01-01; nada comprado ni cambiado). Casting de 16 voces con Voice
  Design (2 descripciones reformuladas por el filtro de seguridad de ElevenLabs), ranuras de la cuenta 29/30 con las de VECTOR ZERO.
- Lote: 225 de 226 líneas habladas (CUATRO_1 es solo «…», sin voz), 291 tomas (2 en cine y jefes), mezcla a −18 LUFS, Ogg mono
  32 kHz en `assets/voces/es/`. TERMINAL y SISTEMA siguen sin voz (texto de consola, estilo del juego). Solo español.
- Juego: un reproductor de voz en el bus «Voces», ducking de música y efectos mientras alguien habla, letra a letra y avance de
  diálogos/cinemáticas sincronizados con la voz (también con Accesibilidad › velocidad del juego), ajuste «Voces habladas» en
  Opciones › Sonido (de serie sí) y guardado aditivo (`voces_habladas`). Detalle en `docs/VOCES.md`.
- Revisión de Codex: 2.ª ronda (generador y cinemática) arreglada; 3 rondas más sobre el juego (voz con la velocidad del juego,
  identificador por reproducción, reposo del susurro, voz simulada en segundos reales).
- Muestra para Juan: `docs/muestra-voces/muestra_v26_elevenlabs.ogg` (93 s, 28 líneas en orden) y `MUESTRA_V26.md` con los
  textos; prueba en el juego en `docs/PRUEBAS-JUAN.md` §7.
- QA: `bash tools/qa.sh` → 60/60 partidas limpias (corrió antes de los últimos arreglos de sincronía de la revisión, que son
  pequeños y quedan cubiertos por el `check.sh` completo de después).
- Cierre: `logs/check-v26-cierre.txt` 777/777 CHECK OK (0 ERROR/WARNING). Build v2.6.0.0 exportado (`logs/exportar-v26.txt`): 133.586.768 bytes, SHA-256 708595b2f505d1b6cb550ccb42cfda4ebd148789e1612d70f3f762dd3ea7a22b, humo 2/2 (cerbero + bot). v2.5.0 respaldada en `build/anteriores/v2.5.0-3babcee/`; el acceso directo apunta a `build\NULL-RUNNER.exe`.
- Revisión de oído de la muestra: actuación, voces, susurro de gc y jefes bien. Detalles menores de pronunciación: «Proceso 4.411» leído «cuatro, mil cuatrocientos once», «/dev/null» leído «dev dra nul», pequeño tropiezo en «en el Núcleo» y «¿Duele?». Se rehacen si Juan lo pide.
- Créditos de la cuenta al cierre: usados 30.837 entre los dos juegos (NULL//RUNNER ≈ 17.600: casting 4.420 + lote 13.206),
  libres 100.163, reserva 10 % = 13.100.

## v2.7 · Vida, contratos y mando (13 dic 2026)

- B-034, B-035, B-036 y B-043 cerrados con regresiones. Perder un exploit ajeno a la vida máxima deja intacta la vida actual. La prueba de contratos comprueba que el botón incompatible se deshabilita. El corredor de pruebas cuenta los errores de script como fallos. El desplazamiento respeta el eje reasignado y se detiene al desconectar el mando.
- B-038 medido en 160 partidas. Se conserva el balance del Phreaker. Las victorias por clase, las semillas y los resultados contra ARCONTE están en `docs/BALANCE.md`.
- `bash tools/check.sh` terminó con `CHECK OK`, 783/783 pruebas y 36 partidas del bot, sin atascos, errores ni avisos. Regresiones focalizadas 54/54. Nemotron 3 Ultra aprobó el diff sin P1 ni P2. Evidencias en `logs/v27-pruebas/`.
- Windows 2.7.0.0 instalado en `build/NULL-RUNNER.exe` y verificado como destino del acceso directo. Humo 2/2 sobre la exportación, 133.587.776 bytes, SHA-256 `df85b977804b5cefd4c5b312601fd3099a4adeb5dd9b98e28398622cfd1a80e5`. Respaldo 2.6.0 en `build/anteriores/v2.6.0-e78e223/`.
- Pendiente la prueba física con DualSense de `docs/PRUEBAS-JUAN.md` §8.
