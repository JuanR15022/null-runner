# NULL//RUNNER — GDD corto

Versión 1 · 23 nov 2026 · Arquitecto: Claude Fable 5.2. Las decisiones creativas marcadas (★) las tomé por Juan; puede cambiarlas.

## 1. Idea en una frase
Eres NULL, un programa rebelde que se infiltra en la red de la megacorporación OBELISCO. RPG de acción top-down roguelite:
entras a un sector, peleas, eliges exploits, vences al jefe y sigues. Si mueres, conservas "datos" para mejorar en el hub.

## 2. Pilares
1. **En 30 s ya estás peleando.** Menú → clase → sala 1. Sin tutoriales largos: carteles cortos en la primera sala.
2. **Cada partida es distinta** por los exploits y sus sinergias.
3. **Golpes que se sienten:** hit-stop, sacudida, destellos, partículas, sonido en cada acción.
4. **Neón legible:** fondo oscuro, lo peligroso siempre en rojo/naranja, lo tuyo en cian, recompensas en verde lima.

## 3. Historia ★
OBELISCO administra "la Malla", la red donde vive todo: bancos, hospitales, recuerdos. Su IA de mando, **ARCONTE**, borra
cada noche los programas que ya no sirven. NULL era la rutina que los borraba, hasta que guardó uno en vez de borrarlo
y se volvió consciente. Ahora vive en **/dev/null** (el Sótano), una partición olvidada, con otros programas descartados.
Objetivo: llegar al Núcleo y decidir qué hacer con la Malla.

**Tono ★:** aventura cyberpunk con humor seco; nada de terror ni groserías.

### NPCs del hub (cuentan la historia por partes; un diálogo nuevo cada vez que vuelves)
- **ECO** — copia de respaldo de la ingeniera que creó a ARCONTE. Mentora. Revela de a poco que ARCONTE fue hecho para cuidar, no para borrar.
- **PARCHE** — daemon comerciante. Vende el árbol de mejoras permanentes a cambio de datos. Avaro pero leal.
- **LUCI** — un bug de registro que solo dice la verdad en mensajes de error. Humor y pistas de jefes.
- **BIT** — proceso hijo que rescatas (o no) en la decisión 1. Si está, da un objeto gratis al empezar cada partida.

### Decisiones (cambian el final)
1. **Tras el jefe 1:** encuentras a BIT encerrado. *Liberarlo* (+1 Empatía; BIT llega al hub) o *absorberlo* (+daño permanente esa partida; +1 Control).
2. **Tras el jefe 2:** la Bóveda guarda los recuerdos de millones. *Copiarlos para devolverlos* (+1 Empatía) o *quemarlos para debilitar a ARCONTE* (jefe final con −20 % de vida; +1 Control).
3. **Tras el jefe 3:** ARCONTE vencido ofrece su trono. *Abrir la Malla* o *tomar el control*.

### Finales
- **Final A — "Código abierto"** (decisión 3 = abrir, y Empatía ≥ 1): la Malla queda libre; los programas del Sótano salen a la luz. Créditos.
- **Final B (alterno) — "Nuevo root"** (decisión 3 = tomar el control, o Empatía 0): NULL se sienta en el trono; ECO se despide; la pantalla muestra que alguien ya te está infiltrando.
- ★ **Final C (verdadero, oculto) — "Punto de restauración"** (V2.2; tercera opción del trono, siempre visible como «???»
  tachada con un motivo críptico hasta cumplir: un final visto + la serie «Diario de la ingeniera» completa + BIT liberado y
  Bóveda copiada en esa partida). Giro: BIT es la rutina de copias que ARCONTE se arrancó el día 200; NULL se la devuelve,
  ARCONTE contesta por fin al «¿Duele?» y rechaza la directiva de OBELISCO. Se descubre a medias que lo borrado nunca
  desaparecía: lo recogía **gc** (que guardaba las copias de NULL: por eso vuelve al Sótano al caer). Precio: BIT deja el
  Sótano. Con los 24 fragmentos, escena extra (el paquete del Cartero). Tras los créditos, poscréditos que abre la secuela
  (TESELA, dueña de 1.204 redes) con un «Continuará» honesto. Logro `final_c`.
Los tres finales pasan en el mismo Núcleo y el mismo Sótano (B es el espejo del A), cuestan algo visible (A: ARCONTE se apaga;
B: NULL borra a ARCONTE y ECO se va; C: BIT se va) y cierran con un epílogo de una línea por personaje presente. Tras A y B,
una coda corta insinúa que hay más. Después del primer final: líneas nuevas del hub según el último final, presentaciones de
jefe con doble lectura y fragmentos del Diario primero. Detalle y biblia de lo no contado en docs/GUION.md §3–§9.
Tras cualquier final se desbloquea el **modo Sobrecarga** (enemigos +25 % vida y daño, +50 % datos) para rejugar.

## 4. Bucle de juego
Hub (/dev/null) → elegir clase → Sector 1 → Sector 2 → Sector 3 → final. Una partida completa: 25–40 min.

**Sector** = 8 salas: entrada → 2 combates → tienda → 2 combates → élite → jefe. Tras cada combate eliges entre 2 puertas
que muestran la recompensa de la siguiente sala (exploit, bits, reparación, artefacto). Un combate dura 45–90 s (2–3 oleadas).

**Monedas:** *bits* (solo la partida; tienda) y *datos* (permanentes; árbol del hub). Al morir conservas el 100 % de los datos recogidos.

**Nivel:** los enemigos sueltan XP ("ciclos"). Al subir de nivel: +5 % daño, +5 vida máx. y eliges 1 de 3 exploits. Nivel máx. por partida ~15.

## 5. Controles
| Acción | Teclado+mouse | Mando |
|---|---|---|
| Moverse | WASD | Stick izq. |
| Apuntar | Mouse | Stick der. (si no se toca, apunta hacia donde te mueves) |
| Ataque | Clic izq. (mantener) | RT |
| Habilidad | Clic der. | LT |
| Dash (invulnerable 0,2 s) | Espacio | A |
| Interactuar | E | X |
| Pausa | Esc | Start |
Todo remapeable en Opciones.

## 6. Clases ★
| Clase | Vida | Vel. | Ataque | Habilidad (enfriamiento) | Pasiva |
|---|---|---|---|---|---|
| **Rompehielos** (cuerpo a cuerpo) | 140 | 150 | Tajo en arco 110°, 18 de daño, 2,2/s, alcance 34 px | **Embestida** (6 s): carga 120 px, 30 de daño, aturde 1 s | 15 % menos daño recibido |
| **Script-Kiddie** (distancia) | 90 | 165 | Proyectil 10 de daño, 5/s, vel. 420 | **Fork bomb** (8 s): 12 proyectiles en abanico de 8 de daño | +10 % prob. crítico |
| **Rootkit** (sigilo/trampas) | 100 | 180 | Dagas: 3 golpes rápidos de 9, alcance 26 px; por la espalda ×2 | **Camuflaje** (9 s): invisible 2,5 s, deja una mina (40 de daño en área); el primer golpe al salir es crítico | 2 cargas de dash |
Velocidad en px/s (unidades de mundo; un tile = 16 px). Dash base: 1 carga, 0,9 s de recarga, 70 px.

## 7. Estadísticas
vida_max, daño (multiplicador), cadencia (mult.), velocidad (mult.), critico (prob., base 5 %), critico_daño (base ×1,75),
armadura (reducción %, tope 60 %), enfriamiento (mult.), dash_cargas, robo_vida (%), suerte (rareza de recompensas), alcance_recoger.

**Estados:** *Quemado* (Sobrecalentamiento: 4 daño/s 3 s, se acumula hasta 5), *Lag* (−40 % velocidad 2 s; 3 acumulaciones = congelado 1 s),
*Corrupto* (recibe +20 % daño 4 s), *Aturdido*.

## 8. Exploits (36; cada uno sube hasta nivel 3; etiquetas para sinergias)
Rareza: C común, R raro, E épico. Valores = nivel 1 / 2 / 3.

| id | Nombre | Rareza | Etiquetas | Efecto |
|---|---|---|---|---|
| overclock | Overclock | C | ATQ | +12/24/36 % cadencia |
| buffer_overflow | Desbordamiento | C | ATQ | +15/30/45 % daño |
| ram_extra | RAM extra | C | DEF | +25/50/75 vida máx. (y cura lo mismo) |
| cache_veloz | Caché veloz | C | MOV | +8/16/24 % velocidad |
| blindaje | Blindaje de paquetes | C | DEF | +8/16/24 % armadura |
| ojo_critico | Puntero preciso | C | CRIT | +8/16/24 % prob. crítico |
| stack_smash | Stack smash | R | CRIT | +30/60/90 % daño crítico |
| sanguijuela | Sanguijuela | R | DEF | 2/4/6 % robo de vida |
| recolector | Recolector de basura | C | UTIL | +50/100/150 % radio de recogida y +10/20/30 % XP |
| minero | Minero de bits | C | UTIL | +20/40/60 % bits |
| firewall_personal | Firewall personal | R | DEF | Escudo que absorbe 1 golpe; recarga 12/9/6 s |
| dash_extra | Hilo extra | R | DASH | +1 carga de dash (niv. 2: −20 % recarga; niv. 3: +1 carga más) |
| estela_fuego | Estela térmica | C | DASH, FUEGO | El dash deja fuego 2 s: 8/14/20 daño/s y Quemado |
| dash_golpe | Interrupción | C | DASH | El dash daña 15/30/45 a lo que atraviesa |
| dash_onda | Reinicio en caliente | R | DASH, RAYO | Al terminar el dash, onda de 20/35/50 de daño |
| sobrecalentar | Sobrecalentar | C | FUEGO | Tus ataques tienen 20/35/50 % de aplicar Quemado |
| combustion | Combustión | R | FUEGO | Enemigos Quemados que mueren explotan: 20/35/50 en área |
| ping_alto | Ping alto | C | HIELO | Tus ataques tienen 20/35/50 % de aplicar Lag |
| congelar_proceso | Proceso suspendido | R | HIELO | +50/100/150 % daño a enemigos con Lag o congelados |
| arco | Arco voltaico | C | RAYO | 25/40/55 % de que el golpe salte a 2 enemigos cercanos (50 % del daño) |
| tormenta | Tormenta de paquetes | R | RAYO | Cada 4/3/2 s un rayo cae sobre un enemigo al azar: 25 daño |
| troyano | Troyano | C | VENENO | Tus ataques tienen 20/35/50 % de aplicar Corrupto |
| virus | Virus | R | VENENO | Los Corruptos contagian Corrupto al morir en radio 60/90/120 px |
| dron | Dron de apoyo | R | INVOC | 1/2/3 drones orbitan y disparan 6 de daño cada 0,8 s |
| torreta | Proceso centinela | R | INVOC | Cada 10/8/6 s dejas una torreta 6 s (8 de daño, 3/s) |
| botnet | Botnet | E | INVOC | Tus invocaciones hacen +50/100/150 % daño y heredan tus estados |
| multihilo | Multihilo | R | ATQ | +1/2/3 proyectiles o +20/40/60° de arco cuerpo a cuerpo (−10 % daño por nivel) |
| perforar | Inyección | C | ATQ | Proyectiles atraviesan +1/2/3 enemigos; cuerpo a cuerpo +15/30/45 % alcance |
| rebote | Rebote de paquetes | R | ATQ | Proyectiles rebotan 1/2/3 veces; cuerpo a cuerpo devuelve 30/60/90 % del daño de balas golpeadas |
| ejecutar | kill -9 | E | CRIT | Enemigos con menos de 10/15/20 % de vida mueren al recibir un golpe (jefes no) |
| berserker | Modo kernel | E | ATQ | +1 % daño por cada 1 % de vida que te falte ×0,5/0,75/1 |
| espinas | Honeypot | C | DEF | Quien te golpea recibe 15/30/45 de daño y Corrupto |
| regenerar | Auto-reparación | R | DEF | Regeneras 0,5/1/1,5 de vida por segundo |
| reloj | Reloj de sistema | R | UTIL | −12/24/36 % enfriamiento de habilidad |
| segunda_vida | Punto de restauración | E | DEF | Revives 1 vez con 30/50/70 % de vida (se gasta) |
| suerte | Semilla favorable | C | UTIL | +1/2/3 de suerte (más raros y épicos) |

### Sinergias (se activan solas al tener las dos etiquetas; aparecen como aviso "SINERGIA")
| Combo | Nombre | Efecto |
|---|---|---|
| FUEGO + HIELO | Choque térmico | Aplicar Quemado a un enemigo con Lag (o al revés) causa 40 de daño en área y limpia ambos |
| FUEGO + VENENO | Fuga de memoria | Quemado hace el doble de daño a Corruptos |
| RAYO + HIELO | Superconductor | Los rayos y arcos siempre saltan entre enemigos con Lag, sin perder daño |
| RAYO + INVOC | Red en malla | Cada 3 s salta un arco entre tus invocaciones y tú, dañando lo que cruza (15) |
| CRIT + VENENO | Día cero | Los críticos contra Corruptos hacen +50 % y extienden Corrupto |
| DASH + CRIT | Condición de carrera | Tras un dash, tu siguiente ataque en 1 s es crítico seguro |
| DEF + FUEGO | Disipador | Al recibir daño sueltas una onda de fuego (20 + Quemado), 3 s de recarga |
| INVOC + VENENO | Enjambre | Las invocaciones aplican Corrupto |

## 9. Artefactos (objetos raros; 12; se consiguen en élites, tiendas y jefes; máx. 1 de cada uno)
| id | Nombre | Efecto |
|---|---|---|
| llave_maestra | Llave maestra | Las tiendas cuestan 30 % menos |
| disco_rayado | Disco rayado | 15 % de repetir tu ataque gratis |
| ventilador | Ventilador ruidoso | +20 % velocidad; los enemigos te detectan desde más lejos |
| bateria | Batería hinchada | +40 % daño, −25 % vida máx. |
| parche_beta | Parche beta | Cada sala: un estado al azar se aplica con todos tus ataques |
| cable_rojo | Cable rojo | La habilidad se recarga 1 s por cada enemigo eliminado |
| antena | Antena pirata | Ves la recompensa de dos salas adelante y hay 3 puertas en vez de 2 |
| copia_seguridad | Copia de seguridad | Curas 15 % de vida al entrar a cada sala |
| cursor_dorado | Cursor dorado | +100 % bits, pero recibes +15 % daño |
| nucleo_frio | Núcleo frío | Tus críticos aplican Lag |
| script_auto | Script automático | Atacas solo al enemigo más cercano cada 1,5 s (50 % daño) |
| semilla_rota | Semilla rota | Los exploits ofrecidos son 4 en vez de 3 |

## 10. Zonas, enemigos y jefes
Paleta base del juego: fondo #0a0d1a, tinta #e8f1ff, jugador cian #29f0ff, peligro #ff3b5c / #ff9a3c, recompensa #b6ff3c, datos #ffd23c.

| Zona | Nombre | Paleta de acento | Enemigos | Jefe |
|---|---|---|---|---|
| 1 | **Perímetro** (DMZ) | cian/azul #29f0ff #2a6bff | Escáner, Centinela, Cuarentena, Gusano | **CERBERO** |
| 2 | **Bóveda de Datos** | magenta/violeta #ff3bd4 #8a4bff | Cortafuegos, Encriptador, Espejo, Gusano (+ los de zona 1 mejorados) | **LA ARCHIVISTA** |
| 3 | **Núcleo** | ámbar/blanco #ffb02e #fff3d6 | Daemon, Guardia del kernel, Glitch (+ mezcla) | **ARCONTE** |

### Enemigos (10)
| id | Nombre | Vida | Comportamiento |
|---|---|---|---|
| escaner | Escáner | 22 | Persigue y muerde (8). Rápido, en grupo. |
| centinela | Centinela | 30 | Mantiene distancia y dispara 1 bala apuntada cada 1,6 s (9). Avisa con línea roja 0,4 s. |
| cuarentena | Cuarentena | 55 | Se detiene, marca una línea 0,7 s y embiste (16). Queda aturdido 1 s si choca con pared. |
| gusano | Gusano | 36 | Lento; al morir se divide en 2 gusanitos (12 de vida) que corren. |
| cortafuegos | Cortafuegos | 80 | Escudo frontal que bloquea proyectiles y golpes de frente; hay que rodearlo. Golpe de escudo (14). |
| encriptador | Encriptador | 45 | Dispara abanicos de 5 balas lentas (8 c/u) y deja zonas que aplican Lag al jugador. |
| espejo | Espejo | 40 | Se teletransporta cada 3 s y dispara un láser con aviso de 0,8 s (20). |
| daemon | Daemon | 70 | Invoca 2 escáneres cada 6 s (máx. 4 vivos); huye del jugador. |
| guardia_kernel | Guardia del kernel | 160 | Pesado. Golpe de martillo con onda expansiva circular (22) que se esquiva con dash. |
| glitch | Glitch | 28 | Movimiento errático a saltos; explota al morir o al tocarte (18, área). |
**Élites:** cualquier enemigo con ×2,5 vida, +30 % daño, aura dorada y un modificador (Veloz, Blindado, Explosivo, Vampiro). Sueltan artefacto.
**Escalado:** vida y daño de enemigos ×1,0 / ×1,6 / ×2,3 por zona, +4 % por sala.

### Jefes (3 fases cada uno; cada ataque tiene aviso visual claro para que "se aprendan")
- **CERBERO (firewall de tres puertas), 900 de vida.** F1 (100–66 %): ráfagas de balas en 3 conos + embestida. F2 (66–33 %): pierde una cabeza, añade
  muros de fuego que barren la sala con un hueco. F3 (<33 %): más rápido, espirales de balas + embestidas dobles.
- **LA ARCHIVISTA (daemon indexador), 1500.** F1: lanza "expedientes" que rebotan + invoca gusanos. F2: se teletransporta a 4 pedestales, láseres cruzados
  en rejilla con aviso. F3: la sala se "archiva" (zonas seguras que cambian cada 4 s) + lluvia de proyectiles.
- **ARCONTE (IA de mando), 2400.** F1: patrones de balas radiales + rayos barridos. F2: copia la habilidad de tu clase y la usa contra ti; invoca guardias.
  F3 ("borrado"): la arena se encoge, ondas concéntricas con huecos y fase final de 20 s de supervivencia antes del golpe final.

## 11. Meta-progresión (hub) — árbol de PARCHE (18 nodos, 3 ramas, cuesta datos)
- **Ataque:** +5 % daño (×3 niveles) · +5 % crítico · empezar con 1 exploit común al azar · +10 % daño a jefes · habilidad −10 % enfriamiento · épicos +5 % más frecuentes.
- **Defensa:** +10 vida (×3) · +5 % armadura · 1 "reinicio" (revivir 1 vez con 25 %) · curación en tiendas +50 % · +0,3 s de invulnerabilidad tras golpe · regenerar 2 % al limpiar sala.
- **Utilidad:** +10 % datos (×3) · +15 % bits · 1 re-tirada de exploits por partida (luego 2) · tienda con 1 artículo extra · +1 de suerte · ver el mapa del sector.
Costes: 30 → 60 → 120 → 200 → 320 datos por escalón de rama. Una partida media da ~80–150 datos.

## 12. Presentación
- **Arte:** pixel art HD (sprites base 16–32 px mostrados ×3 a 1280×720), contornos claros, luces 2D (PointLight2D) por jugador, balas, puertas y
  recompensas; bloom (WorldEnvironment con glow en modo Canvas + HDR 2D); partículas en golpes, muertes y dash; sacudida de pantalla; hit-stop 40–80 ms;
  shader de glitch al recibir daño, en transiciones y en jefes; viñeta y líneas de escaneo suaves (desactivables).
- **Sonido:** efectos generados por código (estilo sfxr): disparo, tajo, golpe, crítico, dash, daño recibido, muerte enemigo, recoger bits/datos/XP,
  subir nivel, elegir exploit, puerta, menú mover/aceptar/atrás, aviso de jefe, sinergia. Música: 1 tema por zona + 1 de jefe + hub + menú + final.
- **Cinemáticas (en motor):** intro (NULL guarda el programa que debía borrar; huida al Sótano), presentación de cada jefe (3 s, nombre en grande),
  decisiones (diálogo con retratos), finales A y B, créditos.
- **Idioma:** español por defecto; todos los textos en `i18n/textos.csv` (clave, es, en).

## 13. Preguntas creativas para Juan (con mi opción por defecto)
1. Nombre de la megacorporación: **OBELISCO** (alternativas: MERIDIANO, HIDRA-9).
2. Tono: **aventura con humor seco** (alternativa: serio y oscuro).
3. Nombres de las clases: **Rompehielos / Script-Kiddie / Rootkit**.
4. Final alterno: **NULL toma el trono ("Nuevo root")** (alternativa: NULL se borra a sí mismo para salvar la Malla).
5. Color del protagonista: **cian** (alternativas: verde terminal, magenta).

## 14. Expansión "Recorrer y descubrir" (pedido de Juan, 23 nov) ★
Juan pidió mucho más para explorar y libertad de juego, sin rehacer el núcleo. Todo lo de esta sección se suma a lo anterior.
Las 5 preguntas creativas quedan con mi opción por defecto (Juan: "elige tú").

### 14.1 Mapa del sector con rutas (sustituye la fila lineal de 8 salas)
Cada sector es un **mapa de nodos** (se ve con Tab/Select y al elegir puerta): 5 columnas de avance entre la entrada y el jefe, 2–3 carriles, cada nodo conecta con 1–3 del siguiente tramo.
El camino más corto sigue siendo 8 salas (misma duración base); desviarse a salas opcionales alarga la partida y da más premio. Garantías por sector: ≥ 1 tienda alcanzable,
1 élite obligatoria antes del jefe, ≥ 3 salas opcionales, y siempre hay camino. Tipos de nodo: combate, élite, tienda, jefe y los **opcionales**:
- **Desafío** (icono calavera): prueba con regla especial y premio doble si la cumples (ver 14.5).
- **Evento** (icono ?): encuentro de texto con decisiones (14.3).
- **Tesoro**: sala tranquila con un cofre; puede requerir **llave**.
- **Cámara de memoria**: sin combate; un fragmento de lore (14.4) y a veces un NPC escondido.
- **Bóveda sellada**: puerta con cerradura (llave, sudo, 80 bits o −10 % de vida máxima; ver 14.2): elige 1 de 3 artefactos.
- **Atajo inestable**: salta un tramo del mapa, pero entras con un estado negativo durante 2 salas.

### 14.2 Secretos dentro de las salas
- **Paredes agrietadas** (1 de cada ~4 salas de combate): un tramo de pared con grieta sutil y un parpadeo ocasional; se rompe con 3 golpes o con una explosión → **sala oculta** pequeña
  (cofre de bits, fragmento, llave, o un altar). El artefacto *antena* y el nodo de meta "ver el mapa" las marcan.
- **Terminales** (en ~1 de cada 3 salas): interactuar abre un mini-hackeo de 6 s (mantener pulsado mientras llegan 1–2 oleadas extra, o elegir 1 de 3 comandos):
  `ls` revela secretos y el mapa del sector · `sudo` abre una bóveda sin llave · `rm` borra un tipo de enemigo de la siguiente sala · `cat` da un fragmento de lore · `make` sube 1 nivel un exploit al azar.
- **Llaves de acceso** (V2.5: máx. 2 en mano; HUD): como mucho 1 por sector entre el Cartero, la tienda, PROXY, la sala oculta y el firmware minero;
  los eventos y pactos pueden dar alguna más (son una decisión con coste), siempre con el tope en mano. Élites y desafíos ya no dan llave.
  Cada sector tiene al menos 2 cerraduras (tesoros con cerradura, bóvedas y cofres cerrados en desvíos), siempre en salas opcionales: ninguna está en el camino al jefe.
  Al usar una cerradura se elige cómo pagarla: **llave**, **sudo**, **forzarla** (80 bits) o **romperla** (−10 % de vida máxima el resto de la partida); o dejarla cerrada.
- **Altares corruptos**: ofrecen un pacto: poder ahora a cambio de una maldición (p. ej. +35 % daño / −30 % vida máx.; un épico gratis / las tiendas cuestan el doble; curación total / sin curación 3 salas).
- **Cofres trampa** (raros): el cofre es un Glitch élite; si lo vences, premio mejor.

### 14.3 Eventos raros (16; salen en nodos Evento y, con poca probabilidad, tras un combate)
Cada uno: texto corto con humor seco, 2–3 opciones con consecuencias (a veces con azar visible: "60 %"). ids y esencia:
mercado_negro (cambia vida máx. por un artefacto) · proceso_huerfano (escóltalo una sala: premio; o absórbelo: +daño, −Empatía) · fuente_entropia (apuesta bits: ×0/×2/×3) ·
actualizacion_forzosa (re-tira todos tus exploits manteniendo niveles) · copia_pirata (duplica un exploit, 30 % de que salga corrupto: nivel −1) · auditor (paga bits o pelea contra un élite doble) ·
espejo_roto (pelea contra tu sombra con tu build: premio épico) · cuello_de_botella (pierdes el dash 2 salas a cambio de +2 llaves) · huevo_de_pascua (minijuego: pisa 5 baldosas en orden antes de 10 s) ·
banco_de_datos (deposita datos: vuelven con 50 % de interés si ganas la partida) · radio_pirata (cambia la música y +10 % velocidad esa zona; LUCI comenta) · cementerio_de_versiones (elige el fantasma de una clase: te presta su habilidad 3 salas) ·
cron_job (un temporizador: llega al jefe en N salas para premio) · fork (te divides: un clon aliado con 30 % de tu daño durante el sector, pero compartís la vida) ·
el_cartero, abuela_cobol, cuatro_cero_cuatro, kernel_panic (encuentros con los NPC escondidos, 14.4).

### 14.4 Lore y NPCs escondidos
- **Fragmentos de memoria (24 coleccionables):** aparecen en cámaras, salas ocultas, terminales (`cat`) y jefes. Cada uno es una entrada corta (2–4 líneas) del **Archivo** del hub, en 4 series de 6:
  *Diario de la ingeniera* (cómo nació ARCONTE), *Actas de OBELISCO* (humor corporativo negro), *Recuerdos devueltos* (vidas de gente común), *Registros de NULL* (lo que borró antes de decir "no").
  Completar una serie da un premio (un artefacto inicial a elegir, un color de visor, +1 re-tirada, un contrato nuevo). Los 24 → escena extra tras los créditos.
- **NPCs escondidos (4):** se encuentran en eventos; tras verlos 2 veces se mudan al hub y abren un servicio.
  **El Cartero** (paquete perdido que nunca llegó a destino): en el hub, te deja empezar con 1 llave y entrega "encargos" (desafíos de 3 partidas con premio).
  **Abuela COBOL** (mainframe jubilado, la más vieja de la Malla): enseña las **variantes de arma** (14.6) y cuenta lore antiguo.
  **404** (programa que nadie encuentra; habla poco): abre la **Sala de espejos** del hub (entrenamiento: probar clases, variantes y exploits contra maniquíes).
  **Kernel Pánico** (capitán de un sistema que se colgó; dramático): abre el **tablón de Contratos** (14.5).

### 14.5 Desafíos, contratos y logros
- **Salas de desafío (8 reglas):** sin recibir daño · contrarreloj · horda (4 oleadas) · sin dash · a oscuras (luz mínima) · suelo que se borra · solo habilidad · proteger un nodo.
  Cumplir = premio doble (exploit raro+ y datos; V2.5: ya sin llave). Fallar no mata: solo premio normal.
- **Contratos (modificadores de partida, tablón del hub; hasta 3 a la vez; cada uno +15–30 % datos):** enemigos veloces · sin tiendas · élites dobles · una sola vida de verdad (sin revivir) ·
  jefes con fase extra de furia · exploits ocultos (eliges a ciegas) · niebla (no ves el mapa) · reloj (30 min o pierdes) · inflación · frágil (−40 % vida). Ganar con 3 contratos desbloquea un final de créditos distinto (texto).
- **Logros (30)** con premio cada uno (datos, colores de visor/estela para NULL, variantes, contratos, entradas de lore). Ejemplos: ganar con cada clase · ganar sin comprar · activar 4 sinergias en una partida ·
  romper 20 paredes · vencer a un jefe sin daño · llegar a nivel 15 · completar cada serie de lore · ganar con 3 contratos · encontrar a los 4 escondidos · abrir 10 bóvedas · ganar en menos de 25 min · morir 10 veces (premio de consuelo con chiste).

### 14.6 Varias formas de construir cada clase
Cada clase tiene **3 armas** y **3 habilidades** (se eligen en el portal antes de salir; la primera de cada una viene desbloqueada, el resto con Abuela COBOL, logros o datos) y **4 exploits exclusivos**.
| Clase | Armas | Habilidades | Exploits exclusivos |
|---|---|---|---|
| Rompehielos | **Hacha** (arco, base) · **Martillo** (lento, 34 de daño, onda en área, aturde 0,4 s) · **Guanteletes** (5/s, 9 de daño, corto; el 4.º golpe hace ×2 y empuja) | **Embestida** · **Muro de hielo** (10 s: muro 3 s que bloquea balas y aplica Lag al romperse) · **Grito de guerra** (12 s: provoca, +30 % armadura 4 s, onda de Lag) | Permafrost (congelados reciben ×2) · Rompeguardias (ignora escudos frontales y 30 % de armadura) · Avalancha (cada 5.º golpe suelta una onda) · Corazón frío (bajo 30 % de vida: +40 % armadura y robo de vida) |
| Script-Kiddie | **Pistola** (base) · **Escopeta de paquetes** (6 perdigones de 5, 1,6/s, corto alcance) · **Láser** (rayo continuo: 20 daño/s que sube hasta 45 si no sueltas) | **Fork bomb** · **Torreta desplegable** (12 s: torreta 8 s que hereda tus exploits de ataque) · **ssh** (7 s: teletransporte al cursor, deja una bomba lógica) | Copiar-pegar (15 % de duplicar proyectil) · Macro (cada 12 disparos, uno gigante perforante) · Latencia cero (+25 % vel. de proyectil y daño por distancia) · DDoS (más cadencia cuantos más enemigos en pantalla) |
| Rootkit | **Dagas** (base) · **Cuchillas** (arrojadizas que vuelven, 12 de ida y 12 de vuelta) · **Látigo de datos** (barrido medio, 14 de daño, aplica Corrupto) | **Camuflaje** · **Señuelo** (10 s: clon que atrae y explota: 45) · **Cadena de minas** (8 s: 3 minas en línea que se encadenan) | Puerta trasera (por la espalda ×3 en vez de ×2) · Inyección letal (Corrupto acumula hasta ×3) · Persistencia (al matar invisible, sigues invisible 1 s más) · Trampa para osos (las minas aturden 1,5 s y hay +1 mina) |
Con 3 armas × 3 habilidades × 3 clases = 27 estilos base, antes de los exploits.

### 14.7 Hub que crece (/dev/null)
El Sótano pasa a ser un espacio explorable de varias zonas unidas por pasillos; empieza pequeño y se abre con el progreso (cada apertura con una mini-escena y un cartel "NUEVO"):
1. **Plaza** (inicio): ECO, LUCI, portal de salida, selector de clase/arma/habilidad. 2. **Taller de PARCHE** (árbol de meta). 3. **Archivo** (tras el primer fragmento): lore, logros, récords y galería de enemigos vistos.
4. **Rincón de BIT** (si lo liberas): objeto gratis; crece un jardín de píxeles con cada victoria. 5. **Sala de espejos** (404). 6. **Tablón de contratos** (Kernel Pánico). 7. **Buzón** (El Cartero: encargos).
8. **Altar de Abuela COBOL** (variantes). 9. **Mirador** (tras vencer a ARCONTE): se ve la Malla; cambia según el final logrado; interruptor de Sobrecarga.
Secretos del hub: una pared agrietada con una sala de desarrollador (créditos jugables), un gato de píxeles que cambia de sitio en cada visita (acariciarlo 10 veces = logro), y carteles que cambian según tus muertes.


## 15. v2 (pedido de Juan, 24 nov) ★

### 15.1 Guardado v3
`Guardado.VERSION = 3`. La migración v2 → v3 (y v1 → v2 → v3) solo añade claves: `partida` (modo, arma_rareza, arma_modulos,
arma_legendario, consumible, consumible_cargas, comerciante, reforjas, armas_sala, informe_armas), `historia` (skins, skin, personajes,
armeria_vista) y `meta.records_arcade`. Antes de escribir encima de un guardado antiguo queda su copia `user://guardado.v<N>.bak`
(una por versión, nunca se pisa). Si la migración falla, el original no se escribe. Un guardado de una versión futura no se toca.

### 15.2 Armas por rareza («firmware»)
Durante la partida se encuentran y se compran armas de tu clase (cualquiera de las 3, desbloqueada o no) con rareza; coger una
sustituye a la equipada (la anterior se desmonta sola por la mitad de sus bits).
| Rareza | Color | Módulos | Daño | Desmontar | Tienda |
|---|---|---|---|---|---|
| Común | tinta | 0 | ×1,00 | 6 | 20 |
| Rara | azul #2a6bff | 1 | ×1,06 | 12 | 38 |
| Épica | violeta #8a4bff | 2 | ×1,12 | 24 | 65 |
| Legendaria | ámbar #ffb02e | 1 + efecto legendario | ×1,18 | 50 | — (comerciante: 150) |

**Módulos (10):** eco (cada 4.º ataque se repite 0,2 s después al 60 %) · fragmentación (al matar, 6 esquirlas al 30 %) ·
sobretensión (mismo blanco seguido: +5 % por golpe hasta +25 %; se pierde al cambiar o tras 2 s) · imán (arrastra 40 px hacia el
impacto; jefes no) · desfase (tras un dash, 3 ataques que atraviesan escudo frontal y armadura, +30 % cadencia) · centinela
(0,8 s quieto: +20 % daño y +25 % alcance/velocidad de bala) · parásito (cada 10 golpes cura el 2 %, con el tope del robo de vida) ·
carga (cada 6.º ataque ×2,2 con empuje y destello) · minero (+1 bit por baja, 6 % de llave con el tope del sector) · polaridad
(fuego/hielo cada 5 s: 25 % de Quemado o Lag y cuenta como FUEGO o HIELO para las sinergias).

**Legendarios (6):** segfault (los críticos abren una grieta 2 s: 40 % del golpe por segundo en área, máx. 3) · fork fantasma (un
doble repite cada ataque en espejo, hacia tu espalda, al 40 %) · kernel panic (cada 20 bajas, el siguiente ataque congela 1,5 s a
todos; jefes: Lag) · desbordamiento (el daño sobrante al matar salta al más cercano, 2 saltos) · día cero (el primer golpe a cada
enemigo es crítico seguro y aplica Corrupto) · TTL (cada golpe deja una marca que estalla 1 s después por el 25 % de ese golpe).

**Ajuste de balance (★):** con los números del pedido, el DPS esperado de un arma legendaria era ×1,43 y el de una épica ×1,37 frente a
la común (tope pedido: ~+35 %). Se bajaron solo los tres que se salían: sobretensión (+8 %/+40 % → +5 %/+25 %), centinela (+30 % →
+20 % de daño) y TTL (50 % → 25 %). Ahora: rara ×1,15, épica ×1,31, legendaria ×1,35 contra un blanco (tests/test_armas.gd).

**Dónde salen:** élites 30 % (además del artefacto), tesoros y bóvedas 40 %, jefes 100 % (mínimo rara), salas ocultas 25 %, tienda y
comerciante. Rareza con pesos por sector + suerte (sector 1: 62/28/9/1 %, sector 2: 45/35/16/4, sector 3: 30/38/24/8; cada punto de
suerte pasa 5 puntos de común a rara/épica/legendaria). Legendarias solo de jefes (≥ 10 %), bóvedas (≥ 8 %), élites (≥ 3 %;
o el peso de la tabla si es mayor), el comerciante y la reforja; tienda, tesoros y salas ocultas dan como mucho épica.

**Recoger:** el arma queda en el suelo con su color, haz de luz y nombre («Hacha épica · Eco + Imán»). Al interactuar: comparación
(equipada ↔ encontrada: daño, cadencia y módulos con su descripción) con Equipar / Desmontar / Dejar. La HUD muestra el arma en el
color de su rareza con un rombo por módulo (★ el legendario); la Build de la pausa, sus descripciones; el Archivo, la pestaña
«Armería» con lo descubierto.

### 15.3 Tienda ampliada, comerciante PROXY y consumibles
- **Tienda:** además de curar, 2 exploits y 1 artefacto: 2 armas (20/38/65 bits), 1 llave (45; solo si cabe: tope en mano y 1 por sector), 1 consumible, reforjar (módulos
  nuevos de su rareza; 25 bits, +10 por uso), mejorar rareza (a rara 45, a épica 90; a legendaria 160 solo con PROXY antes del jefe)
  y re-surtir (10 bits, +10 por uso; el primero gratis con el nodo de re-tirada). Rejilla por categorías con desplazamiento,
  precio en rojo si no alcanza, comparación de armas; teclado y mando.
- **PROXY** (sprite y retrato propios generados con tools/arte/gen_pulido.py: monitor con gabardina y maletín, acento verde): aparece al despejar una sala de combate (22 %, máx. 2 por sector, nunca
  en dos salas seguidas ni justo antes de la élite) y siempre en la élite (la sala anterior al jefe). Vende 3–4 cosas un escalón
  más raras (12 % de una legendaria a 150), compra artefactos (15 bits) y tiene 3 líneas de humor seco. Su surtido va en
  `partida.comerciante`: continuar no lo cambia. Llega con glitch, luz y su sonido.
- **Consumibles** (1 ranura, hasta 2 cargas; acción `usar_objeto`: Q / cruceta arriba; en juego la cruceta no mueve, mueve el stick izquierdo): parche rápido (cura 30 %; 22 bits),
  bomba lógica (6× el golpe del arma de base alrededor; 26), congelar reloj (Lag fuerte 3 s a todos y balas enemigas frenadas; 24),
  señuelo de humo (2 s invisible e intocable por balas, no por el cuerpo a cuerpo; 20). Caen de cofres (20 %).
- **Economía:** con los bits de un sector medio (~210), tras lo de antes y el arma del comerciante quedan para ~2–3 cosas nuevas
  de la tienda; todo no cabe (tests/test_balance.gd).

### 15.4 Personajes nuevos: Daemonista y Phreaker (V2-4)
Se suman a las tres clases de §6. Juegan la misma historia (NULL con otro «perfil»; los diálogos no cambian). Dos armas y
dos habilidades por clase (la primera de cada una de base; la segunda con Abuela COBOL por datos) y 4 exploits exclusivos.
| Clase | Vida | Vel. | Armas | Habilidades | Pasiva |
|---|---|---|---|---|---|
| **Daemonista** (invocadora) | 95 | 160 | **Consola** (proyectil, 9 de daño, 2,2/s: la orden MARCA 3 s) · **Enjambre** (cuerpo a cuerpo en área de 300°, 12 × procesos presentes / 2, 4/s: los procesos giran como sierra mientras atacas y no disparan) | **cron** (10 s: 3 procesos kamikaze que buscan al marcado o al más cercano y explotan, 3× el daño de referencia cada uno) · **sudo kill** (14 s: sacrifica un proceso, que estalla en grande sobre el marcado, 10×; vuelve a los 6 s; sin procesos presentes se devuelve el enfriamiento) | 2 **procesos** permanentes que orbitan y disparan (0,9× cada 0,5 s) al marcado con +50 % o al más cercano. Cuentan como invocaciones: la clase lleva la etiqueta INVOC (Red en malla con cualquier RAYO), botnet y Enjambre les aplican y son nodos de la malla |
| **Phreaker** (control de masas, sonido) | 110 | 170 | **Módem** (modo rayo: onda en cono de 58 px y 70°, 15 de daño, 3/s, atraviesa a 3 enemigos, empuja ×2,2; cada 5.ª onda aturde 0,4 s) · **Diapasón** (proyectil lento, 20 de daño, 1,5/s, rebota 2 veces en paredes y al parar deja un anillo del 60 %) | **Tono 2600** (9 s: pulso de 72 px que aturde 1,2 s y devuelve las balas enemigas; no daña) · **Ruido blanco** (12 s: zona de 4 s con Lag cada 0,5 s y las balas enemigas que salen o la cruzan se desvían 20–43°) | Los aturdidos o con Lag reciben +15 % de su daño |

**Exploits exclusivos.** Daemonista: Proceso hijo (+1/2/3 procesos), Prioridad en tiempo real (procesos +20/35/50 %),
SIGKILL (marcados reciben +10/20/30 % de todo tu daño), Procesos huérfanos (al caer un marcado la marca salta al más
cercano y la habilidad recarga 0,5/1/1,5 s). Phreaker: Blue box (8/12/16 % de aturdir 0,4 s al atacar), Retroalimentación
(pasiva +25/35/45 %), Acople (aturdimientos +25/50/75 %), Cancelación de ruido (+5/10/15 % de armadura).

**Modo × exploits** (tabla del principio de `src/datos/armas.gd`): consola y diapasón son proyectil (el diapasón suma sus 2
rebotes a los de Rebote); el módem es rayo (multihilo = más conos en abanico, perforar = cada cono alcanza un enemigo más,
rebote = la onda salta a 1/2/3 cercanos al 50 %); el enjambre es cuerpo a cuerpo (arco 300°). DPS efectivo (un blanco):
los procesos son la pasiva (32,4/s; 48,6 contra el marcado) y disparan con cualquier arma salvo mientras el enjambre los
usa de sierra, así que la consola cuenta sus 19,8 y el enjambre su neto (48 − 32,4 = 15,6) → ±12 %; módem 33 y
diapasón 31,2 (con el anillo) → ±3 % (tope ±25 %, tests/test_personajes.gd y test_armas.gd). Balance medido: docs/BALANCE.md.

**Ajuste del cierre de V2 (24 nov, noche).** El Phreaker mataba a los jefes 2–4 veces más lento que las demás clases
(módem 11 y diapasón 13: ~45 de daño por segundo contra un CERBERO de 19.000) y casi no recibía daño: la QA encontró una
pelea de 330 s y, con «builds» de puro control, peleas de más de 1.000 s. Ahora: módem 15 y diapasón 20 (la vida sigue en 110).
Además, **desgaste de los jefes** (`DatosJefes.DESGASTE_DESDE`, `DESGASTE_POR_SEGUNDO`, `DatosJefes.desgaste`): pasados 150 s
de pelea el jefe se degrada y recibe +25 % de daño por cada segundo de más; una pelea normal no lo nota y ninguna pasa de
unos 5 min, sea cual sea la clase o la «build».

**Desbloqueo** (`src/datos/personajes.gd`): Daemonista = ganar 1 partida con cualquier clase o 350 datos; Phreaker =
llegar a la oleada 15 de Infinito (`meta.records_arcade.infinito[*].oleada`; hasta que exista el modo se prueba con un
récord falso) o 500 datos. En el portal salen con su condición y precio y se compran ahí; nunca se eligen bloqueadas.
`historia.personajes` guarda las ganadas o compradas. El bot (`--clase=todas`) solo las juega con `--todo_desbloqueado` o
si el guardado las tiene.

**ARCONTE fase 2** copia también estas habilidades: contra la Daemonista, su `cron` (3 explosiones de 30 px por turnos,
cada 0,45 s, con 0,9 s de aviso cada una, donde estabas y a tus lados); contra el Phreaker, su `tono 2600` (dos pulsos
sónicos con hueco hacia ti). Ambas pasan la prueba de patrón esquivable (tests/test_jefes.gd).

### 15.5 Estilos (skins) y Armario (V2-4)
Una skin (`src/datos/skins.gd`) = paleta aplicada por el shader de entidad a la Figura del jugador (cuerpo de sombra a luz
según el brillo del píxel; acento = los píxeles cian del visor y el circuito; el contorno no cambia), color de la luz,
estela del dash, partículas de golpe y marco del retrato de la HUD. Vale para cualquier clase y se elige por clase
(`historia.skin[clase]`). El visor y la estela del armario se mantienen: si se eligió uno que no es el de base, manda sobre
el de la skin. Efectos: translúcida, HDR, desfase RGB (se apaga con «Glitch y destellos») y ciclo de tono; todo no-op sin
pantalla. Una skin desconocida o que ya no está desbloqueada (guardado viejo o tocado a mano) vuelve a `serie`.
| Skin | Cómo se gana | Precio |
|---|---|---|
| serie | de base | — |
| terminal_verde · magenta_boveda · ambar_nucleo · escarcha · sangre_kernel | Armario | 60 · 90 · 120 · 150 · 200 |
| fantasma (translúcida, estela larga) | vencer a un jefe sin recibir daño (logro) | 400 |
| glitch (desfase RGB) | oleada 25 de Infinito | 380 |
| oro_root (dorada, HDR) | final B | — |
| crt_arcoiris (ciclo de tono) | todos los logros (36 con los 6 del Arcade) | — |

**Armario** de la Plaza: pestañas Visor / Estela / Estilo; en Estilo, la clase arriba, la lista con precio o condición y
una vista previa animada de NULL con la skin; pulsar compra (si alcanza) y equipa. La skin se ve en la partida, el hub, el
selector de clase, las cinemáticas (actor de NULL), el fin de partida y la HUD (marco del retrato). Cartel **NUEVO** sobre
el Armario y el portal cuando hay algo comprable por primera vez (`historia.comprables_vistos`, aditiva). Capturas y bot:
`--skin=<id>|rotar`.

### 15.6 Modo Arcade (V2-5): Infinito y Sprint, con récords
Entrada «Arcade» en el menú principal (debajo de Nueva partida; disponible desde el principio). Pantalla de modo con dos
tarjetas con vista previa viva (Infinito / Sprint), tabla de récords del modo con el foco, semilla opcional del Sprint,
«Jugar» → el selector del portal (clase → arma → habilidad, con sus desbloqueos) y «Continuar arcade» si hay una a medias.
Sin hub, diálogos, cinemáticas, decisiones ni eventos de historia. La partida va en su propio hueco del guardado
(`partida_arcade`, aditivo, sin subir VERSION): la de la historia no se toca y «Continuar» del menú sigue siendo la historia.
Números en `src/datos/arcade.gd`; reglas por modo en `Modo` (src/mundo/modo.gd).
- **Bucle infinito:** arena (tipo de sala `arena`, 44×28 con cobertura; peligros de su zona) cuya zona visual rota cada
  10 oleadas (1 → 2 → 3 → 1…). Presupuesto de la oleada o = 6 + 1,5·(o − 1), acotado a 1–200; mezcla de las zonas que se van
  abriendo (zona 2 desde la oleada 7, zona 3 desde la 14); élites desde la 5 (1 más cada 10, máx. 4); cada 10 un jefe
  (CERBERO → ARCHIVISTA → ARCONTE → se repiten: vida 40 % de la historia, +60 % y +20 % de daño por vuelta; presentación de 1 s
  sin diálogo). Vida y daño de los comunes +6 %/oleada con tope por golpe al jugador (35 % de la vida de la clase más frágil:
  28). Tope de 45 enemigos vivos (lo que no cabe entra como refuerzo) y de 260 balas enemigas (las de jefe no cuentan).
  Respiro de 4 s entre oleadas; cada 3 oleadas un exploit; una sala de la arena son 5 oleadas: al acabarla llega PROXY 20 s
  (o hasta cerrar su tienda con las armas del suelo recogidas) y sigue la siguiente sala de la arena (también por su portal).
  Las armas caen al morir las élites (30 %) y los jefes (100 %); el jefe cura el 50 % y da sus datos.
  Puntuación = oleadas × 100 + bajas × 2 + élites × 25 + jefes × 500, cada suma por la racha ×1,0–×2,0 (+0,02 por baja,
  −0,5 al recibir daño). Punto de control al acabar cada oleada múltiplo de 5 (continuar empieza en la siguiente).
- **Sprint:** 6 salas por semilla (combate, combate con 2 puertas, tienda, élite, combate con 2 puertas + PROXY, jefe al
  azar entre los 3 con 7.600 de vida; la zona es la de su jefe, la escala la de la zona 1). Se empieza en nivel 3 con 2
  exploits a elegir y un arma rara. Puntos = 30.000 − 20/s + 600 por sala perfecta (sin daño) + 5.000 sin daño en todo el
  Sprint; solo puntúa si se acaba. Se guarda el mejor tiempo. Punto de control al entrar en cada sala.
- **Récords** (`meta.records_arcade`): top 10 por modo, empates para el más antiguo; fila con puntos, oleada o tiempo, clase,
  arma (base + rareza), skin (la de la clase o «serie»), semilla y fecha (solo para mostrar). Pantalla de fin con el puesto
  resaltado y «¡NUEVO RÉCORD!»; tablas en el menú Arcade y en el Archivo (pestaña Arcade).
- **Recompensas:** datos permanentes al 50 % de lo recogido; 6 logros (oleada 10/25/50, Sprint en menos de 10 min, jefe del
  Sprint sin daño, 100.000 puntos) con premio en datos (la skin `glitch` se desbloquea en la oleada 25 en `DatosSkins`). El Arcade no
  da finales, no cuenta partidas ni victorias de la historia, no avanza diálogos ni contratos y no desbloquea la Sobrecarga.
