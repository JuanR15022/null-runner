# BALANCE — NULL//RUNNER

Generado por `bash tools/balance.sh` (simulador de la fase 7B) a partir de 300 partidas del bot en 30 tandas (`logs/balance/`).
Tiempos en segundos simulados. Sin meta = árbol de PARCHE vacío; mitad = la mitad del coste del árbol comprada de lo más barato a lo más caro.
Las partidas del bot no son de una persona: sirven para comparar entre sí, no como tasa real.

## Objetivos

| Objetivo | Medido | ¿Cumple? |
|---|---|---|
| Habilidad 0,7 sin meta gana 20–40 % | 68.0 % | **no** |
| Habilidad 0,7 con el árbol a la mitad gana 45–65 % | — | sin datos |
| Habilidad 0,4 sin meta llega al jefe 1 en ≥ 50 % | 71.0 % | sí |
| Habilidad 0,95 gana ≥ 70 % | 78.0 % | sí |
| Clases a ≤ 15 puntos entre sí (todas las habilidades sin meta) | 46.7 % – 63.3 % | **no** |
| Clases a ≤ 15 puntos entre sí (0,7 sin meta) | 60.0 % – 80.0 % | **no** |
| Clases a ≤ 15 puntos entre sí (0,95 sin meta) | 65.0 % – 90.0 % | **no** |
| Partida ganada 25–40 min (0,7) | 25.0 min | sí |
| Combate normal 45–90 s (0,7) | 61 s | sí |
| Jefes 90–180 s (peleas ganadas, 0,7) | cerbero 98 s, archivista 110 s, arconte 151 s | sí |
| Ninguna pelea de jefe > 300 s (todas las tandas) | la más larga 242 s (phreaker contra arconte) | sí |
| P90 de pelea 90–200 s por clase y jefe (0,7 sin meta) | fuera: phreaker/arconte 225 s | **no** |
| Curva: el daño por sala no sube > 35 % entre salas seguidas | peor subida 235.9 % | **no** |
| Exploits: ninguno < 3 % ni > 3× la media (30.2 %) | fuera: ninguno | sí |
| Toda sinergia en ≥ 5 % de las partidas ganadas | por debajo: ninguna | sí |
| Datos por partida media 80–150 (0,7 sin meta) | 206 | **no** |
| Árbol completo en 25–40 partidas (progresivo, 0,7) | — | sin datos |
| Las 9 armas a ± 12 puntos de la media | media —, mayor desvío — | sin datos |
| Explorar: +10–25 puntos de victoria frente a ruta corta | — | sin datos |
| Explorar: +5–10 min de partida | — | sin datos |
| Ningún contrato imposible (alguna victoria con cada uno, 0,95) | sin victorias: ninguno | sin datos |

## Tasa de victoria por clase y habilidad

| Grupo | Habilidad | Clase | Partidas | Victoria | Llega al jefe 1 | Duración media | Duración ganadas |
|---|---|---|---|---|---|---|---|
| base | 0.40 | rompehielos | 20 | 25.0 % | 75.0 % | 9.5 min | 23.2 min |
| base | 0.40 | script_kiddie | 20 | 5.0 % | 55.0 % | 6.6 min | 22.6 min |
| base | 0.40 | rootkit | 20 | 5.0 % | 85.0 % | 8.2 min | 25.0 min |
| base | 0.40 | daemonista | 20 | 15.0 % | 65.0 % | 8.0 min | 26.2 min |
| base | 0.40 | phreaker | 20 | 15.0 % | 75.0 % | 11.2 min | 35.2 min |
| base | 0.40 | artillera | 0 | — | — | — | — |
| base | 0.40 | ping | 0 | — | — | — | — |
| base | 0.40 | geometra | 0 | — | — | — | — |
| base | 0.40 | overflow | 0 | — | — | — | — |
| base | 0.40 | **todas** | 100 | **13.0 %** | 71.0 % | 8.7 min | 26.7 min |
| base | 0.70 | rompehielos | 20 | 80.0 % | 100.0 % | 19.7 min | 23.2 min |
| base | 0.70 | script_kiddie | 20 | 65.0 % | 95.0 % | 19.6 min | 25.4 min |
| base | 0.70 | rootkit | 20 | 70.0 % | 100.0 % | 19.6 min | 24.3 min |
| base | 0.70 | daemonista | 20 | 60.0 % | 100.0 % | 20.3 min | 24.0 min |
| base | 0.70 | phreaker | 20 | 65.0 % | 90.0 % | 20.9 min | 28.6 min |
| base | 0.70 | artillera | 0 | — | — | — | — |
| base | 0.70 | ping | 0 | — | — | — | — |
| base | 0.70 | geometra | 0 | — | — | — | — |
| base | 0.70 | overflow | 0 | — | — | — | — |
| base | 0.70 | **todas** | 100 | **68.0 %** | 97.0 % | 20.0 min | 25.0 min |
| base | 0.95 | rompehielos | 20 | 85.0 % | 100.0 % | 20.3 min | 22.9 min |
| base | 0.95 | script_kiddie | 20 | 75.0 % | 100.0 % | 20.7 min | 24.7 min |
| base | 0.95 | rootkit | 20 | 65.0 % | 100.0 % | 19.8 min | 23.0 min |
| base | 0.95 | daemonista | 20 | 75.0 % | 100.0 % | 20.7 min | 25.1 min |
| base | 0.95 | phreaker | 20 | 90.0 % | 100.0 % | 25.5 min | 27.6 min |
| base | 0.95 | artillera | 0 | — | — | — | — |
| base | 0.95 | ping | 0 | — | — | — | — |
| base | 0.95 | geometra | 0 | — | — | — | — |
| base | 0.95 | overflow | 0 | — | — | — | — |
| base | 0.95 | **todas** | 100 | **78.0 %** | 100.0 % | 21.4 min | 24.8 min |

## Tiempo de combate y de cada jefe

| Habilidad | Combate normal (media / mediana) | cerbero | archivista | arconte |
|---|---|---|---|---|
| 0.40 | 59 s / 55 s | 48 s (vence 28.2 %, 71 peleas) | 115 s (vence 88.9 %, 18 peleas) | 139 s (vence 86.7 %, 15 peleas) |
| 0.70 | 61 s / 57 s | 87 s (vence 77.3 %, 97 peleas) | 110 s (vence 98.7 %, 75 peleas) | 147 s (vence 94.4 %, 72 peleas) |
| 0.95 | 61 s / 58 s | 89 s (vence 83.0 %, 100 peleas) | 110 s (vence 98.8 %, 83 peleas) | 143 s (vence 98.7 %, 79 peleas) |

### Peleas de jefe por clase (0,7 sin meta; fase 8R: P90 90–200 s, ninguna > 300 s)

| Clase | Jefe | Peleas | Media | P90 | Máxima |
|---|---|---|---|---|---|
| rompehielos | cerbero | 20 | 85 s | 105 s | 108 s |
| rompehielos | archivista | 16 | 106 s | 141 s | 160 s |
| rompehielos | arconte | 16 | 142 s | 168 s | 173 s |
| script_kiddie | cerbero | 19 | 87 s | 111 s | 117 s |
| script_kiddie | archivista | 15 | 103 s | 135 s | 160 s |
| script_kiddie | arconte | 14 | 145 s | 165 s | 179 s |
| rootkit | cerbero | 20 | 85 s | 113 s | 127 s |
| rootkit | archivista | 15 | 124 s | 160 s | 166 s |
| rootkit | arconte | 15 | 130 s | 159 s | 178 s |
| daemonista | cerbero | 20 | 87 s | 103 s | 128 s |
| daemonista | archivista | 16 | 98 s | 131 s | 141 s |
| daemonista | arconte | 14 | 142 s | 163 s | 192 s |
| phreaker | cerbero | 18 | 91 s | 122 s | 126 s |
| phreaker | archivista | 13 | 120 s | 164 s | 165 s |
| phreaker | arconte | 13 | 180 s | 225 s | 242 s |
| artillera | cerbero | 0 | — | — | — |
| artillera | archivista | 0 | — | — | — |
| artillera | arconte | 0 | — | — | — |
| ping | cerbero | 0 | — | — | — |
| ping | archivista | 0 | — | — | — |
| ping | arconte | 0 | — | — | — |
| geometra | cerbero | 0 | — | — | — |
| geometra | archivista | 0 | — | — | — |
| geometra | arconte | 0 | — | — | — |
| overflow | cerbero | 0 | — | — | — |
| overflow | archivista | 0 | — | — | — |
| overflow | arconte | 0 | — | — | — |

## Dónde se muere (sin meta, todas las habilidades)

Muertes: 141. Por zona: 1 122, 3 13, 2 6. Por tipo de sala: jefe 101, combate 27, elite 13.

Salas (zona-columna) con más muertes: 1-7 90, 1-3 11, 1-6 7, 1-5 7, 3-7 7, 1-4 5, 3-6 5, 2-7 4, 1-2 2, 2-3 1.

Causa (enemigo o patrón del jefe): cerbero:conos 22, centinela 22, cerbero:carrera_ignea 13, cerbero:embestida 10, cerbero:mordiscos 9, cerbero:marca_perro 8, cuarentena 6, cerbero:aliento 6, cerbero:espiral 6, cerbero:embestida_rebote 5, cerbero:conos_dos 5, guardia_kernel 4, escaner 4, cerbero:embestida_doble 2, arconte:radial 2.

## Curva de daño recibido por sala (0,7 sin meta, salas de combate)

| Zona | Columna | Salas | Daño medio | Cambio |
|---|---|---|---|---|
| 1 | 1 | 100 | 7.3 | +0 % |
| 1 | 2 | 92 | 23.9 | +225 % **(salto)** |
| 1 | 3 | 71 | 20.5 | -14 % |
| 1 | 4 | 94 | 17.3 | -15 % |
| 1 | 5 | 99 | 13.0 | -25 % |
| 1 | 6 | 98 | 16.9 | +30 % |
| 2 | 1 | 75 | 4.9 | -71 % |
| 2 | 2 | 68 | 16.4 | +236 % **(salto)** |
| 2 | 3 | 54 | 13.6 | -17 % |
| 2 | 4 | 71 | 14.3 | +5 % |
| 2 | 5 | 75 | 15.3 | +7 % |
| 2 | 6 | 75 | 21.9 | +43 % **(salto)** |
| 3 | 1 | 74 | 12.4 | -43 % |
| 3 | 2 | 71 | 24.9 | +101 % **(salto)** |
| 3 | 3 | 55 | 24.5 | -2 % |
| 3 | 4 | 72 | 17.2 | -30 % |
| 3 | 5 | 73 | 19.1 | +11 % |
| 3 | 6 | 73 | 45.7 | +139 % **(salto)** |

## Exploits (sin meta, todas las habilidades)

Media de elección: 30.2 % (partidas de su clase en que se eligió al menos una vez).

| Exploit | Rareza | Elegido | Victoria cuando se elige |
|---|---|---|---|
| troyano | C | 60.7 % (182/300) | 56.6 % |
| estela_fuego | C | 60.3 % (181/300) | 55.2 % |
| ping_alto | C | 55.7 % (167/300) | 62.3 % |
| sobrecalentar | C | 55.3 % (166/300) | 56.0 % |
| arco | C | 52.3 % (157/300) | 54.1 % |
| ojo_critico | C | 51.0 % (153/300) | 64.1 % |
| ram_extra | C | 45.3 % (136/300) | 58.1 % |
| permafrost | R | 43.3 % (26/60) | 73.1 % |
| botnet | E | 43.3 % (130/300) | 68.5 % |
| ejecutar | E | 42.3 % (127/300) | 58.3 % |
| dash_onda | R | 41.7 % (125/300) | 64.8 % |
| segunda_vida | E | 39.7 % (119/300) | 65.5 % |
| overclock | C | 39.3 % (118/300) | 71.2 % |
| inyeccion_letal | R | 38.3 % (23/60) | 65.2 % |
| virus | R | 37.7 % (113/300) | 64.6 % |
| dron | R | 37.7 % (113/300) | 61.1 % |
| combustion | R | 37.3 % (112/300) | 63.4 % |
| puerta_trasera | R | 35.0 % (21/60) | 52.4 % |
| sigkill | R | 35.0 % (21/60) | 57.1 % |
| dash_golpe | C | 34.3 % (103/300) | 64.1 % |
| congelar_proceso | R | 34.0 % (102/300) | 64.7 % |
| stack_smash | R | 34.0 % (102/300) | 71.6 % |
| cancelacion | C | 33.3 % (20/60) | 65.0 % |
| torreta | R | 33.3 % (100/300) | 65.0 % |
| corazon_frio | E | 33.3 % (20/60) | 90.0 % |
| tormenta | R | 33.0 % (99/300) | 62.6 % |
| dash_extra | R | 33.0 % (99/300) | 66.7 % |
| buffer_overflow | C | 31.7 % (95/300) | 62.1 % |
| ddos | E | 30.0 % (18/60) | 33.3 % |
| regenerar | R | 29.7 % (89/300) | 68.5 % |
| sanguijuela | R | 28.3 % (85/300) | 76.5 % |
| firewall_personal | R | 27.3 % (82/300) | 69.5 % |
| blindaje | C | 26.3 % (79/300) | 69.6 % |
| berserker | E | 26.3 % (79/300) | 70.9 % |
| acople | R | 25.0 % (15/60) | 66.7 % |
| espinas | C | 24.3 % (73/300) | 60.3 % |
| multihilo | R | 23.3 % (70/300) | 72.9 % |
| prioridad_rt | C | 23.3 % (14/60) | 71.4 % |
| proceso_hijo | R | 23.3 % (14/60) | 64.3 % |
| blue_box | R | 20.0 % (12/60) | 75.0 % |
| rebote | R | 18.3 % (55/300) | 65.5 % |
| latencia_cero | C | 16.7 % (10/60) | 50.0 % |
| persistencia | C | 16.7 % (10/60) | 60.0 % |
| cache_veloz | C | 16.3 % (49/300) | 67.3 % |
| recolector | C | 16.3 % (49/300) | 69.4 % |
| reloj | R | 16.0 % (48/300) | 79.2 % |
| trampa_osos | C | 15.0 % (9/60) | 44.4 % |
| perforar | C | 15.0 % (45/300) | 68.9 % |
| macro | R | 15.0 % (9/60) | 66.7 % |
| avalancha | R | 15.0 % (9/60) | 66.7 % |
| minero | C | 13.7 % (41/300) | 68.3 % |
| copiar_pegar | R | 13.3 % (8/60) | 75.0 % |
| suerte | C | 12.0 % (36/300) | 72.2 % |
| rompeguardias | C | 11.7 % (7/60) | 71.4 % |
| retroalimentacion | C | 11.7 % (7/60) | 57.1 % |
| huerfanos | C | 8.3 % (5/60) | 40.0 % |
| carga_hueca | C | — (0/0) | — |
| fuego_cobertura | R | — (0/0) | — |
| estela_ionica | C | — (0/0) | — |
| jitter | R | — (0/0) | — |
| malla_densa | R | — (0/0) | — |
| permisos_777 | C | — (0/0) | — |
| all_in | R | — (0/0) | — |
| martingala | C | — (0/0) | — |

## Sinergias (sin meta y mitad)

| Sinergia | Partidas con ella | En partidas ganadas | Victoria con ella |
|---|---|---|---|
| choque_termico | 248 | 93.7 % | 60.1 % |
| fuga_memoria | 261 | 95.0 % | 57.9 % |
| superconductor | 242 | 92.5 % | 60.7 % |
| red_en_malla | 248 | 91.8 % | 58.9 % |
| dia_cero | 250 | 95.6 % | 60.8 % |
| condicion_carrera | 263 | 99.4 % | 60.1 % |
| disipador | 288 | 98.7 % | 54.5 % |
| enjambre | 240 | 90.6 % | 60.0 % |

## Economía

Coste del árbol completo: 7548 datos.

| Grupo | Habilidad | Datos por partida (media) | Mínimo | Máximo |
|---|---|---|---|---|
| base | 0.40 | 81 | 15 | 256 |
| base | 0.70 | 206 | 30 | 402 |
| base | 0.95 | 228 | 48 | 406 |

## Variedad de builds

Combinaciones distintas de exploits en las primeras 100 partidas sin meta: 100.

<!-- CAMBIOS -->
## Cambios de balance (fase 7B) y su porqué

Punto de partida medido con el simulador (15 partidas por habilidad, sin meta, antes de tocar nada): el bot ganaba el
**100 %** a 0,7 y a 0,95 y el 73 % a 0,4; partida ganada en 7 min, combate normal 18 s, CERBERO 9 s, Archivista 13 s,
ARCONTE 28 s y 315 datos por partida. Todo era demasiado corto y demasiado fácil. Se ajustó en 6 tandas cortas
(6–8 partidas por clase y nivel); los números finales:

| Número (archivo) | Antes | Después | Por qué |
|---|---|---|---|
| Vida de los enemigos (`enemigos.gd`) | escáner 22, centinela 30, cuarentena 55, gusano 36, cortafuegos 80, encriptador 45, espejo 40, daemon 70, guardia 160, glitch 28, gusanito 12 | 185, 265, 740, 490, 1080, 610, 540, 950, 1430, 380, 60 | El jugador vaciaba la sala con ~4 s de daño: el combate duraba 18 s. Con tiempo de sala ≈ oleadas × 5,8 s + daño necesario, hacía falta ~×8–13 la vida para 45–90 s. Escáner y centinela suben menos (salas 1-1/1-2, las de quien empieza). |
| Oleadas por sala (`zonas.gd` OLEADAS_MIN/MAX) | 2–3 | 4–5 | El presupuesto de la sala se reparte entre las oleadas: más oleadas alargan la pelea sin más enemigos (ni más XP ni más datos) y con menos a la vez. |
| PAUSA_OLEADA | 0,65 s | 1,5 s | Respiro entre oleadas; alarga la partida ganada hacia los 25 min sin subir el daño. |
| VIDA_JEFE | 900 / 1500 / 2400 | 21000 / 35500 / 66000 | Jefes de 9–28 s → objetivo 90–180 s (medido ~120–135 s con 0,7 en la tanda 5, con un 15 % menos de vida). |
| ESCALA / POR_SALA | [1,0, 1,6, 2,3] / 0,04 | [1,0, 1,65, 2,25] / 0,05 | Menos salto al cambiar de sector (la escala sube vida y daño a la vez) y algo más de subida por sala. |
| DANO_ELITE | 1,3 | 1,15 | Pico de daño en las salas de élite. |
| Guardia del kernel (vida/daño) | 160 / 22 | 1430 / 15 | Causa nº 1 de muerte del sector 3 (sala 3-2: +140 % de daño respecto a la anterior). |
| Escáner (aviso, daño) y centinela (aviso) | 0,27 s, 8 / 0,4 s | 0,4 s, 6 / 0,5 s | El bot 0,4 moría en 1-1/1-2: el aviso del escáner era más corto que su reacción. Más telegrafía = más justo. |
| Vida de los invocados (`DatosEnemigos.INVOCADO_VIDA`, nuevo, aplicado en `sala.gd`) | ×1 | ×0,35 | Con la vida nueva, los invocados de la Archivista hacían de esponja (una pelea de 440 s sin salir de la fase 1). |
| Dato de meta por unidad (`DatosCombate.ESTADISTICAS.datos`) | 1,0 | 0,7 | 174 datos por partida media (0,7) → objetivo 80–150 (medido 122–137). También escala los datos de jefe. |
| Clases y armas de base | hacha 18, dagas 9 (alcance 26), Rootkit 100 de vida, pistola 10, Script-Kiddie 90 de vida | hacha 21, dagas 13 (alcance 30), Rootkit 140, pistola 8, Script-Kiddie 80 | Con peleas más largas el cuerpo a cuerpo salía muy castigado (Rootkit 0 % y Script-Kiddie 83 % a 0,7). |
| Desafíos (`secretos.gd`): CONTRARRELOJ / HORDA_TIEMPO / SIN_DANO_TOLERANCIA (nuevo, en `desafio.gd`) | 45 s / 90 s / 0 | 80 s / 150 s / 10 % de la vida | Con combates de ~60 s el contrarreloj de 45 s era imposible y "sin daño" en 4–5 oleadas de enemigos más duros casi también (el bot explorador del check dejó de cumplir ninguno). "Sin daño" pasa a admitir un roce. |
| Bot: `BOT_BONO_PRIORIDAD` / `BOT_GUSTO_EXPLOIT` (nuevo) | 3 / — | 1 / 3 | El bot cogía siempre los mismos tres exploits y nunca minero, suerte ni trampa de osos (0 %). Con un gusto al azar ninguno queda < 3 % ni > 3× la media. Es la política del bot, no un número del juego. |

Lo que **no** se pudo ajustar en el tiempo de esta fase (queda para una tanda larga con `bash tools/balance.sh`):
- **Árbol a la mitad**: el bot 0,7 gana el ~89 % (objetivo 45–65 %): la meta pesa demasiado (sobre todo el reinicio y el +15 % de daño). Propuesta: `BONOS` de `ataque_dano` 0,05 → 0,03 y `defensa_reinicio` 0,25 → 0,15, y medir.
- **Habilidad 0,4 llega al jefe 1**: ~21–39 % (objetivo ≥ 50 %). Muere en 1-2/1-3 contra el centinela (disparo a distancia que no esquiva). Propuesta: 0,6 s de aviso o 7 de daño para el centinela.
- **Curva sin saltos (≤ 35 %)**: no se cumple; la primera sala de cada sector es de presentación (una oleada de un solo tipo) y la siguiente presenta un tipo a distancia: el daño medio salta (p. ej. 1-1 → 1-2). Con 6–8 partidas por celda el ruido también es grande.
- **Clases a ≤ 10 puntos**: en la tanda 5 quedaron a ~17 puntos (33–50 % juntando las tres habilidades).
- **Partida ganada 25–40 min**: 21 min en la tanda 5; con la última ronda (4–5 oleadas, pausa 1,5 s, jefes +15 %) la tanda 6 da **28,4 min** con 0,7 sin meta. La fila de objetivos de arriba (22,1 min) mezcla las victorias de "mitad", que son de la tanda 4 (números anteriores). Lo mismo con los jefes: con los números finales, 150–164 s.
- **Exploits**: en la tanda 6, `copiar_pegar` (exclusivo de Script-Kiddie, raro) no salió en 8 partidas de su clase; con tan pocas partidas no es concluyente.
- **Armas ±12, explorar frente a ruta corta, contratos, árbol completo en 25–40 partidas, jefes aprendibles**: el simulador ya lo mide (`--solo=armas,explorar,contratos,progresivo,aprende`) pero no hubo tiempo de correr esas tandas largas (≈2,5 h con 6 procesos y `--partidas=40`).
- Procedencia de las tablas: 0,7 = tanda 6 (números finales salvo el último retoque de clases); 0,4 y 0,95 = tanda 5 (antes de la última ronda de ritmo y de `ESCALA`); mitad = tanda 4. Son 6–8 partidas por clase y nivel: el ruido es de ±15 puntos por clase.
- **Tanda 6 (0,7, 24 partidas) con los números finales de ritmo**: gana el **46 %** (objetivo del pedido 15–35 %, del coordinador 10–40 %: **no cumple**), partida ganada **28,4 min** (sí), combate **62 s** (sí), CERBERO 150 s, Archivista 164 s, ARCONTE 153 s (sí), 147 datos por partida (sí). Clases: Rompehielos 38 %, Script-Kiddie 75 %, Rootkit 25 % (**no cumple**).
- **Último retoque sin medir** (tras la tanda 6, para acercar las clases): pistola 8 → 7 y dagas 13 → 15 (también el `dano` de base de sus clases). Es lo primero que hay que medir: `HABILIDADES=0.7 bash tools/balance.sh --solo=base --partidas=8`. Si 0,7 sigue por encima del 40 %, subir `POR_SALA` 0,05 → 0,07.
## Fase 8Q · Ajuste de clases y B-029 (24 nov)

Medido siempre con `HABILIDADES=0.7 bash tools/balance.sh --solo=base` (sin meta, ruta corta). Las tandas 1 y 2 con
`--partidas=8` (24 partidas); desde la 3 con `--partidas=20` (60 partidas, 6 procesos, mismo tiempo real) porque con 8
por clase el ruido era de ±15 puntos y dos tandas seguidas se contradecían.

| Tanda | Cambio (todo en `src/datos/`) | Rompehielos | Script-Kiddie | Rootkit | Global 0,7 |
|---|---|---|---|---|---|
| 1 | Estado de partida (pistola 7, dagas 15, sin medir) | 37,5 % | 50,0 % | 50,0 % | 45,8 % (24) |
| 2 | `POR_SALA` 0,05 → 0,07 | 37,5 % | 75,0 % | 50,0 % | 54,2 % (24) |
| 3 | `POR_SALA` vuelve a 0,05; `VIDA_JEFE` sectores 2–3 +10 % (39000 / 72600); hacha 21 → 23; pistola 7 → 6 | 45,0 % | 63,6 % (11) | 30,0 % | 43,1 % (51) |
| 4 | B-029 completo (ver abajo): daño de enemigos comunes con tope, armas igualadas, habilidades reescaladas, árbol ×2 | 65,0 % | 54,5 % (11) | 50,0 % | 56,9 % (51) |
| 5 | Vida: `ESCALA` [1; 1,65; 2,25] → [1; 1,7; 2,5] y `POR_SALA` 0,06; intervalo de ataque de los enemigos comunes ×0,8; Archivista +2 de daño por patrón (máx. 16) | 55,0 % | 54,5 % (11) | 50,0 % | 52,9 % (51) |

**Estado final (tanda 5):** las clases cumplen (a 5 puntos entre sí, pedido ≤ 15) pero la tasa global a 0,7 sigue en
52,9 % (pedido 20–40 %): **no se logró** en las tandas disponibles. Después de la tanda 5 solo se deshizo un número sin
volver a medir: el intervalo del centinela vuelve a 1,6 s (la prueba `test_centinela_cumple_intervalo_de_disparo` fija su
ritmo con el aviso incluido). Siguiente paso propuesto: más presión en las salas (oleadas o vida de los comunes) o en
CERBERO y ARCONTE, y medir 0,4 y 0,95, que no se midieron con los números finales.

En las tandas 3, 4 y 5 la tarea `base__h0.7__script_kiddie__0` se cortó en la partida 2 por un atasco contra la Archivista
(B-030): Script-Kiddie tiene 11 partidas en vez de 20.

Tras la tanda 4 casi todas las muertes eran ya en los jefes (20 de 22): al limitar el daño por golpe de los enemigos
comunes (B-029, punto 3) las salas normales dejaron de desgastar. La tanda 5 devuelve presión a las salas con ataques
más frecuentes (mismo daño por golpe, que es lo que limita la regla del arquitecto) y algo más de vida por sector, lo que
además alarga la partida ganada hacia los 25–40 min.

### B-029 (revisión de Gemini Neon sobre 7B): números cambiados

| Número | Antes | Después | Por qué |
|---|---|---|---|
| `DatosZonas.ESCALA_DANO` / `POR_SALA_DANO` (nuevos) | daño escalaba con la vida (×1,65 / ×2,25, +5 % por sala) | [1; 1,1; 1,2] y +2 % por sala | Ningún golpe común por encima del jefe de su sector ni del 25 % de la vida de Script-Kiddie (80), también élite y con Sobrecarga. |
| Daño de cuarentena / cortafuegos / espejo / guardia / glitch | 16 / 14 / 20 / 15 / 18 | 9 / 9 / 9 / 10 / 10 | Mismo motivo (el espejo del sector 3 pegaba 56–84). |
| Intervalo de ataque de esos cinco | 2,8 / 2,0 / 3,0 / 3,0 / 1,5 s | 2,2 / 1,6 / 2,2 / 2,4 / 1,2 s (y luego ×0,8 en la tanda 5) | Recuperar parte de la presión perdida con golpes más pequeños y más seguidos. |
| `EXPLOSION_ELITE` | 16 | 9 | Mismo tope. |
| `DatosEventos.SOMBRA_DANO_MAX` (nuevo) | sin tope | ×1,2 de tu daño como máximo | La sombra copiaba tu multiplicador sin límite. |
| «Enemigos duros» | +15 % vida y daño | +15 % solo vida | Mismo tope de daño. |
| Daño de habilidades (`DatosArmas.HABILIDAD_DANO`, múltiplo del arma de base de la clase) | embestida 30, muro 10, fork 8, torreta 8, ssh 35, mina 40, señuelo 45 | ×4, ×5, ×3, ×1,5, ×15, ×8 (camuflaje) / ×5 (cadena), ×9 | Con vidas ×8–13 las habilidades no hacían nada; «solo habilidad» era imposible. |
| «Solo habilidad» | recarga normal; salía con grito de guerra | recarga ×0,35; con grito de guerra el mapa pone «sin dash» | Que el desafío se pueda cumplir. |
| Horda | hasta 4 oleadas (las salas ya tenían 4–5) | oleadas de la sala + 2 | Que la horda sea horda. |
| «Sin daño» | ≤ 10 % de la vida | máx. 1 impacto (texto «máx. 1 golpe») | El 10 % no cubría ni un disparo. |
| Martillo / escopeta / cuchillas / látigo | 34 / 5 / 12 / 14 | 40 / 4 / 22 / 38 | Cada arma a ±25 % del DPS efectivo medio de su clase (`DatosArmas.dps_efectivo`). |
| Costes del árbol de PARCHE | 3774 en total | ×2 (7548) | Con los datos medidos (147 sin meta, 276 a la mitad) se completaba en ~16 partidas; el modelo de `test_objetivos_de_economia` da 25–40. **Sin medir con `--solo=progresivo`.** |
| `RELOJ_LIMITE` | 30 min | 45 min | La partida ganada dura 25–40 min. |
| Suelo de vida máxima (`DatosCombate.SUELOS_BASE`) | podía llegar a 0 | ≥ 25 % de la base de la clase (y ≥ 1) | División por cero. |
## Fase 8R · Coherencia de números tras el reescalado (24 nov)

Antes de medir (todo en `src/datos/`, ver docs/PROGRESO.md): daños planos de estados, exploits, sinergias e invocaciones
como múltiplos del golpe del arma de base de la clase (`DatosArmas.dano_relativo`, proporción del GDD frente al golpe de
18: Quemado 0,22/s, tormenta 1,39, dron 0,33, torreta 0,44, choque térmico 2,22, red en malla 0,83, disipador 1,11,
dash_golpe/espinas 0,83/1,67/2,5, dash_onda/combustión 1,11/1,94/2,78, estela 0,44/0,78/1,11 por s, avalancha
1,11/1,67/2,22); robo de vida con tope `ROBO_TOPE` = 2 % de la vida máxima por segundo y sin daño sobrante; furia
`FURIA_RITMO` 0,75; escopeta (abanico 24°, 0,4 s de vuelo, usada a 70 px: 4 perdigones de 6 en el blanco); invocados de
jefe con 2 golpes de vida, sin crías y como mucho `INVOCACIONES_PELEA` = 10 por pelea (B-030 / Archivista interminable).

Medido siempre con `HABILIDADES=0.7 bash tools/balance.sh --solo=base,mitad --partidas=20` (60 partidas sin meta y 60
con medio árbol por tanda, 6 procesos, ~13 min). Tope de 4 tandas (pedido).

| Tanda | Cambio | Rompehielos | Script-Kiddie | Rootkit | Global 0,7 | Mitad | Peleas de jefe |
|---|---|---|---|---|---|---|---|
| 1 | Estado tras los arreglos de arriba (sin tocar balance) | 60 % | 55 % | 35 % | **50,0 %** | 81,7 % | la más larga 466 s (SK/Archivista); P90 fuera en 6 de 9 (RH y SK 209–379 s) |
| 2 | Daño de armas igualado por clase: hacha 23 → 29 (martillo 40 → 50, guanteletes 9 → 11); pistola 6 → 10 (escopeta 5 → 8, láser 20/45 → 33/74); Rootkit armadura 0 → 0,1; Archivista 39000 → 29000; `DatosJefes.RITMO` nuevo 0,85 (pausa entre patrones en todas las fases); meta `ataque_dano` 0,05 → 0,03 y `defensa_reinicio` 0,25 → 0,15 | 60 % | 90 % | 40 % | **63,3 %** | 90,0 % | la más larga 265 s; P90 fuera: RH/Archivista 230, SK/CERBERO 217 |
| 3 | Daño de patrones al tope (16 con Sobrecarga): conos, conos_dos y espiral 10 → 14, embestidas 14 → 16, muro 12 → 15, expedientes/apuntado/lluvia 12–13 → 15, radial y ondas 14 → 16; `RITMO` 0,8; pistola 10 → 9 (escopeta 7, láser 30/66); Rootkit armadura 0,2; CERBERO 21000 → 19000, Archivista 29000 → 25500; meta `ataque_dano` 0,02, `ataque_dano_jefes` 0,10 → 0,05, `defensa_vida` 10 → 6, `defensa_reinicio` 0,10 | 65 % | 65 % | 50 % | **60,0 %** | 81,7 % | una de 313 s (SK/CERBERO en «mitad»); P90 fuera: SK/CERBERO 215, SK/ARCONTE 212 |
| 4 | Presupuesto de oleadas +30 % (`PRESUPUESTO_BASE` 13 → 17, `PRESUPUESTO_ZONA` 6 → 8); `RITMO` 0,7; pistola 9 → 10 (escopeta 8, láser 33/74); dagas 15 → 14; Rootkit armadura 0,25; meta `ataque_critico` y `defensa_armadura` 0,05 → 0,03 | 55 % | 75 % | 50 % | **60,0 %** | 81,7 % | **ninguna > 300 s** (la más larga 248 s); P90 en 95–169 s salvo SK/ARCONTE 200 s (en el borde) |

**Estado final (tanda 4, son los números que quedan):**
- Cumple: ninguna pelea de jefe pasa de 300 s (comprobación dura, también en la QA); combate normal 63 s; exploits y
  sinergias en rango; P90 de 8 de las 9 parejas clase/jefe en 90–200 s (Script-Kiddie contra ARCONTE da 200 s justos).
- **No cumple: tasa global a 0,7 sin meta 60 % (pedido 20–40 %)**. Ni el daño de los patrones al tope, ni un 30 % menos
  de pausa entre patrones, ni un 30 % más de enemigos por sala la movieron (63 → 60 → 60 %): el bot a 0,7 esquiva los
  patrones telegrafiados casi siempre y las salas normales casi no matan (2–3 muertes de 24 fuera de jefes). Lo
  siguiente que propondría (no se probó por el tope de 4 tandas): más balas por patrón (densidad: `balas`, `brazos`,
  `rafagas`, sin pasar del tope por golpe) y más enemigos a distancia en la composición de oleadas.
- **No cumple: medio árbol 81,7 % (pedido ≤ 65 %)** aunque el árbol se recortó tres veces (daño 5 → 2 %, crítico y
  armadura 5 → 3 %, vida 10 → 6, reinicio 25 → 10 %, daño a jefes 10 → 5 %). La diferencia con «sin meta» es de 22 puntos.
- **No cumple: clases a ≤ 15 puntos**: Script-Kiddie 75 %, Rompehielos 55 %, Rootkit 50 % (25 puntos). En la tanda 3
  (pistola 9) cumplía (50–65 %) pero Script-Kiddie tenía una pelea de 313 s; se prefirió cumplir el tope duro de 300 s.
- Partida ganada 24,1 min (pedido 25–40) y datos por partida 206 (pedido 80–150): fuera.

Después de la tanda 4, sin volver a medir: `PRESUPUESTO_ZONA` 8 → 7 (la prueba de la curva de presupuesto,
`test_zonas.gd / test_presupuesto_introduccion_y_escalado`, no admite saltos de más de 2 entre la última sala de un sector
y la primera del siguiente); son 1–2 puntos de presupuesto menos por sala en los sectores 2 y 3.
Y `DatosSecretos.DESAFIO_PRESUPUESTO` 0,75 (nuevo): las salas de desafío vuelven a su presupuesto de antes de la tanda 4
(su dificultad es la regla; con +30 % de enemigos el bot explorador del check dejaba de cumplir «sin daño»).

Escopeta frente a pistola (pedido 4): `--bot --partidas=6 --sectores=1 --clase=script_kiddie --todo_desbloqueado
--arma=escopeta|pistola --semilla=4100 --habilidad=0.7`, ver la tabla de docs/QA.md (fase 8R).
<!-- /CAMBIOS -->

## V2-4 · Clases nuevas (medido a mano, 24 nov)

Tandas propias del bot (no con `tools/balance.sh`, para no borrar los informes de `logs/balance`): habilidad 0,7, sin meta,
decisiones al azar, 12 partidas por clase (`logs/balance_v24b/`). Referencia de las clases de antes: la tabla «base 0,70»
de arriba (20 partidas por clase).

| Clase | Partidas | Victoria | Partida ganada | Cerbero / Archivista / ARCONTE (media) | Muertes |
|---|---|---|---|---|---|
| rompehielos (ref.) | 20 | 55,0 % | — | — | — |
| script_kiddie (ref.) | 20 | 75,0 % | — | — | — |
| rootkit (ref.) | 20 | 50,0 % | — | — | — |
| daemonista | 12 | 50,0 % | 29,7 min | 117 / 111 / 163 s | 5 Cerbero (espiral, conos, embestida), 1 ARCONTE |
| phreaker | 12 | 75,0 % | 33,3 min | 178 / 117 / 155 s | Cerbero, Archivista, centinela |

Media de las 5: 61 %; la más alejada, 14 puntos (objetivo ≤ 15). Primera medida (antes del ajuste): Daemonista 2/12 (17 %)
y Phreaker 6/7 (86 %, con una sala atascada contra la Archivista). Ajuste: procesos 0,7× cada 0,6 s → 0,9× cada 0,5 s;
módem 14 → 11 y diapasón 16 → 13. Con 12 partidas el margen de error es grande (±14 puntos): falta una tanda larga con
`bash tools/balance.sh --solo=base` (ya incluye las 5 clases) cuando haya tiempo.

## V2 cierre · Phreaker y peleas eternas (24 nov, noche; Claude Fable 5.2)

La QA de 60 partidas dio 59/60: Phreaker (módem → diapasón, habilidad 0,95) tardó 330 s contra CERBERO (tope 300 s).
Medido con trazas del bot (semilla 5100, `--clase=phreaker`): el bot ataca todo el rato y acierta, pero hace ~45 de daño
por segundo y casi no recibe daño; con exploits de control (Blue box, Ping alto, Acople, módulo Polaridad) el jefe pasa la
pelea parado y ARCONTE (72.600 de vida) duró hasta 1.267 s. No era un atasco: daño base bajo + control total.

Lote de control (14 partidas: las dos semillas de la QA a 0,95 y 12 a 0,7, módem y diapasón, tono 2600 y ruido blanco):

| Ajuste | CERBERO (más larga) | Peleas > 300 s | Victorias |
|---|---|---|---|
| Antes (módem 11, diapasón 13, vida 110) — solo QA | 330 s | 1 de 60 partidas | 9/12 en la QA |
| Módem 14, diapasón 16,5 | 331 s | 3 (una de 1.143 s) | 13/14 |
| Módem 15, diapasón 20 (y vida 100, de prueba) | 268 s | 3 (760, 896 y 555 s) | 14/14 |
| Lo anterior + desgaste de jefes (150 s, +25 %/s) | 179 s | **0** (la más larga, 249 s) | 14/14 |

La vida de prueba (100) no cambió las victorias y se devolvió a 110 (la fija `tests/test_personajes.gd`): queda módem 15,
diapasón 20 y el desgaste.

Se probó y se descartó dar «tenacidad» a los jefes (4 s sin poder volver a quedar aturdidos): no acortó las peleas.

**Queda abierto (para el playtest de Juan):** con el bot, el Phreaker gana casi siempre (14/14 en este lote; 75 % en la
medida de V2-4), por encima de las demás clases. El motivo es su control sobre los jefes, no su vida. No se tocó más
porque cada cambio pide una tanda larga (`bash tools/balance.sh --solo=base`) y una persona que lo juegue.

## V2.5 · Jefes: movimiento por fase, tope de ritmo («blindaje») y CERBERO (30 nov)
Queja de Juan: «el primero cae demasiado fácil con una build decente». Medido con `tools/balance_jefes.gd` (peleas aisladas
con el ControlBot de la historia, script_kiddie, habilidad 0,7 ± 0,05 y el jugador desplazado hasta 60 px según la
semilla; semillas 2501–2512; sin `--inmortal`). NORMAL: sin meta, ≈ 6/14/20 puntos de exploits y 0/3/6 artefactos, arma
de base. FUERTE: meta completa, arma legendaria `ttl` con `sobretension`, 20 puntos con sinergias (98–103 de vida).
«Antes» = 36d40cb (v2.4) con la misma herramienta; «después» = bloque 6 completo. Derrotas = peleas perdidas; muertes =
veces que se agotó la vida (con reinicio de meta puede haber más de una por pelea).

| Jefe | Build | Victorias | Derrotas | Tiempo medio s [mín–máx] | Daño recibido | Muertes (vida agotada) | F1 / F2 / F3 (s) | Ven las 3 fases |
|---|---|---|---|---|---|---|---|---|
| CERBERO | NORMAL | 4/12 → 11/12 | 8 → 1 | 185 [182–190] → 141 [125–153] | 102 → 76 | 8 → 1 | 131/9/4 → 48/44/49 | 4 → 12 |
| CERBERO | FUERTE | 12/12 → 12/12 | 0 → 0 | 58 [51–66] → 87 [82–96] | 31 → 97 | 0 → 0 | 25/17/16 → 28/28/32 | 12 → 12 |
| ARCHIVISTA | NORMAL | 8/12 → 12/12 | 4 → 0 | 109 [101–121] → 152 [130–163] | 74 → 67 | 4 → 0 | 32/34/43 → 41/41/69 | 12 → 12 |
| ARCHIVISTA | FUERTE | 12/12 → 12/12 | 0 → 0 | 61 [53–68] → 120 [108–136] | 55 → 117 | 0 → 0 | 18/19/24 → 30/46/43 | 12 → 12 |
| ARCONTE | NORMAL | 9/12 → 9/12 | 3 → 3 | 160 [156–167] → 165 [163–168] | 47 → 44 | 3 → 3 | 68/51/23 → 68/51/24 | 9 → 9 |
| ARCONTE | FUERTE | 12/12 → 12/12 | 0 → 0 | 131 [127–137] → 163 [161–170] | 153 → 264 | 0 → 1 | 50/50/31 → 54/74/34 | 12 → 12 |
Cuerpo a cuerpo (Rompehielos, NORMAL, misma herramienta con `--clase=rompehielos`): CERBERO 2/12 → 1/12 victorias (ya
perdía antes: en la zona 1 el bot cuerpo a cuerpo come los conos a bocajarro). La presión solo salta con un exceso
sostenido (más del doble del tope, `PRESION_UMBRAL`/`PRESION_TOLERANCIA`): con el primer diseño (presión en cualquier golpe
recortado y castigo a 2 s quieto) el Rompehielos caía 0/12 en menos de 60 s; por eso el castigo quedó en 3 s quieto
cada 12 s.

Qué cambió y por qué:
- **Tope de ritmo** (`DatosJefes.TOPE_RITMO`, `Salud.tope_ritmo`): cada jefe recibe entero, por segundo, como mucho
  0,9 % (CERBERO), 1,3 % (ARCHIVISTA) y 0,8 % (ARCONTE) de su vida máxima, con 2 s de cupo acumulable; lo que pase entra
  al 10 %. Crece con el desgaste (la red contra peleas eternas sigue). La build NORMAL no llega al tope (medido: con y sin
  tope da lo mismo); la FUERTE sí. Se ve: barra teñida, «· BLINDAJE» junto al nombre y números de daño atenuados. Con un
  exceso sostenido (más del doble del tope), 3 s de **presión**: pausas entre patrones ×0,5 y su daño ×1,6 (quien le saca más daño del que aguanta
  lo ve atacar más; con FUERTE el daño recibido en CERBERO pasa de 31 a 97 sobre ~100 de vida).
- **Vida de CERBERO 19000 → 7000** (`DatosZonas.VIDA_JEFE`): con el tope, la vida solo frena a las builds flojas. Antes la
  NORMAL tardaba 185 s y la pelea la acababa el desgaste (`DESGASTE_DESDE` 150 s): por eso bajar la vida a 14000 u 11000
  apenas acortaba (177 y 169 s). Con 7000: NORMAL 141 s.
- **CERBERO F2/F3 castiga quedarse quieto**: 3 s quieto → carrera ígnea (dos embestidas hacia ti y charcos), cada 12 s.
- Movimiento por fase (los tres jefes eran torretas) y patrones nuevos; el bot se aparta de lado de los conos estrechos
  que le apuntan (por eso CERBERO NORMAL gana más que antes con la misma presión).
- Objetivos: CERBERO FUERTE 80–110 s con daño real (87 s, 97 de daño); NORMAL 110–150 s con ≥ 7/12 (141 s, 11/12);
  ARCHIVISTA y ARCONTE dentro de `DatosBalance.JEFE` (90–180 s) con las dos builds. Pelea más larga: 170 s (tope 300 s).

## V2.5 · Tanda base (30 nov, `tools/balance.sh --solo=base`, 20 por clase y nivel; `logs/balance_v25/`)
Repetida tras el bloque de jefes v2.5 (B-081/B-082) y la revisión de Codex. Objetivos medidos sobre esta tanda:
- Habilidad 0,7 sin meta: **68,0 %** (objetivo 20–40 %: fuera, como en las tandas anteriores; el bot es más fuerte que una persona).
- Habilidad 0,95 sin meta: **78,0 %** (objetivo ≥ 70 %: cumple). Habilidad 0,4 llega al jefe 1: **71,0 %** (objetivo ≥ 50 %: cumple).
- Clases a ≤ 15 puntos: **no** (0,4: 46,7–63,3 %; 0,7: 60–80 %; 0,95: 65–90 %). Brecha conocida del bot (Phreaker/Rompehielos arriba), ya anotada en V2-4 y V2 (cierre); no se tocó aquí.
- Jefes (peleas ganadas, 0,7): cerbero **98 s**, archivista **110 s**, arconte **151 s** (objetivo 90–180 s: cumple). La pelea más larga de todas las tandas de esta corrida: **242 s** (phreaker contra arconte; tope duro 300 s: cumple).
- P90 por clase y jefe (0,7): fuera phreaker/arconte **225 s** (objetivo 90–200 s). Partida ganada 25,0 min y combate normal 61 s: cumplen.
- Datos por partida 206 (objetivo 80–150: fuera, igual que antes). Curva de daño por sala: peor subida 235,9 % (fuera; viene del reescalado, no de v2.5).
- **Una partida con sala atascada** (rootkit 0,95, semilla 25000, partida 6: zona 2, sala 4, oleada 4, un Cortafuegos pegado al jugador sin que nadie se haga daño). Reproducido de forma determinista y arreglado en el bot (B-083). Ese lote se repitió con el arreglo (`logs/repro/rk095-fix.log`: 10/10 partidas, 0 atascadas) y sustituye al fallido en `logs/balance_v25/`; las tablas de arriba (300 partidas en 30 tandas) ya lo incluyen. Los otros 29 lotes se jugaron antes del arreglo del bot (solo cambia su forma de rodear un escudo pegado).

Tablas completas de esta tanda en `logs/balance_v25/` (30 lotes; el de rootkit 0,95, repetido tras B-083).

## V2.7 · B-038, Phreaker (13 dic 2026)

160 partidas completas de historia, sin meta, contratos ni inmortalidad, con ruta corta y decisiones al azar.
A 0,7 se usaron las mismas 24 semillas para las cinco clases (8 consecutivas desde 27000, 28000 y 29000).
A 0,95 se compararon Phreaker y Rompehielos con las mismas 20 semillas (10 consecutivas desde 27000 y 28000).
Los 19 informes JSON están en `logs/v27-b038/`, con cero atascos, errores o avisos. La pelea más larga duró 250,5 s (tope de 300 s).

| Clase | Victorias a 0,7 | Victorias a 0,95 |
|---|---:|---:|
| Phreaker | 19/24 (79,2 %) | 17/20 (85,0 %) |
| Rompehielos | 16/24 (66,7 %) | 18/20 (90,0 %) |
| Daemonista | 15/24 (62,5 %) | |
| Script-Kiddie | 14/24 (58,3 %) | |
| Rootkit | 12/24 (50,0 %) | |

A 0,7, en 7 semillas ganó solo Phreaker y en 4 ganó solo Rompehielos. A 0,95 fueron 2 y 3, respectivamente.
Contra ARCONTE a 0,7, la mediana de las peleas ganadas del Phreaker fue de 162,1 s y 54,9 de daño recibido
por patrones (142,4 s y 180,1 para Rompehielos). El P90 del Phreaker fue de 203,0 s, por encima del objetivo de 200 s.

Se conservan los valores del Phreaker. La ventaja sobre la segunda clase es de 12,5 puntos a 0,7 y pasa a una desventaja
de 5 puntos frente a la misma clase a 0,95. La brecha total entre las cinco clases a 0,7 sigue por encima del objetivo
de 15 puntos. Para decidir un ajuste de control contra jefes falta un playtest humano, especialmente contra ARCONTE.
