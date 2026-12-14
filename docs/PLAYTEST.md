# PLAYTEST — NULL//RUNNER

Lista de diversión del pedido con la evidencia medida para cada punto (fase 7B). Lo que mide el bot está en
`docs/BALANCE.md` (generado por `bash tools/balance.sh`); lo de la primera experiencia, en `tests/test_primera_experiencia.gd`.
Un bot no siente nada: estas cifras dicen si el juego *permite* la diversión, no si la da. Para eso, la última sección.

## 1. De abrir el juego a estar peleando: ≤ 30 s

**Cumple: ~18 s.** `tests/test_primera_experiencia.gd / test_de_abrir_a_pelear_en_30_segundos` juega la pantalla de verdad sin ventana
con un guardado nuevo: "Nueva partida" → intro saltada manteniendo E (0,8 s) → el Sótano andando hasta el portal (1,2 s, el jugador lo
mueve el bot por la navegación) → clase, arma y habilidad aceptando lo marcado → sala de entrada con los carteles de controles y su puerta
(2,4 s) → primera sala de combate hasta ver el primer enemigo (1,25 s). Juego: **5,6 s**; persona que juega por primera vez (constantes
de la prueba: 1 s para reaccionar al aviso de saltar, 1,5 s por cada una de las 4 decisiones de menú y 3 s leyendo los carteles): **10 s**;
total **15,6 s**, más el arranque del motor hasta el menú: **~2 s** medidos en headless (`--quit-after 2`, tres veces: 1,9–2,0 s; con
ventana y la precarga de recursos será algo más). Intro saltable, menú directo y primera sala con carteles ya existían; no hizo falta cambiarlos.

## 2. Variedad de builds

**72 combinaciones distintas de exploits en 72 partidas** (todas distintas; tanda 5 del simulador, sin meta, las tres habilidades;
no se llegó a correr la tanda de 100). Ningún exploit se elige en < 3 % de las partidas de su clase ni en > 3× la media (27,7 %), y
las 8 sinergias aparecen en ≥ 5 % de las partidas ganadas (`docs/BALANCE.md`, objetivos). Ojo: la elección la hace la política del bot
(con un gusto al azar), no una persona.

## 3. Curva de dificultad

**Parcial.** Con los números finales de ritmo (tanda 6, bot 0,7 sin meta): combate normal 62 s, jefes 150–164 s, partida ganada
28,4 min (objetivos 45–90 s, 90–180 s y 25–40 min: cumplen); gana el 46 % (algo fácil: objetivo 15–35 %) y a 0,95 el 75 % (tanda 5). La mayoría de las muertes del bot 0,7 son en los jefes (CERBERO: espiral, embestida
doble, conos) y en las élites del sector 2–3. **No cumple** "sin saltos": el daño medio por sala salta entre la sala de presentación de
cada sector y la siguiente (ver la curva y las propuestas en `docs/BALANCE.md`).

## 4. Jefes "aprendibles"

**Sin medir todavía.** El simulador lo mide: `bash tools/balance.sh --solo=aprende` juega con `--aprende` (el bot empieza
anticipando los patrones de cada jefe al 40 % y gana 20 puntos por cada intento previo contra ese jefe) y `docs/BALANCE.md` saca la tasa
de victoria contra cada jefe por número de intento. No hubo tiempo de correr la tanda en esta fase. Lo que sí está medido: con la misma
build, el bot 0,95 vence a CERBERO el 89 % de las veces y el 0,7 el 67–78 %: anticipar mejor (lo que se aprende) cambia el resultado.

## 5. "Una más"

- **Reinicio tras morir: 1,5 s** (< 3 s). `test_reinicio_tras_morir_en_menos_de_3_segundos`: de la muerte a tener el control en el
  Sótano con la partida nueva preparada son 0 s de juego (la pantalla de muerte sale en el acto y "Volver al Sótano" carga sin espera) más
  1,5 s de la decisión de la persona. Volver a pelear desde ahí añade el portal y el selector (~1,2 s de caminata y 3 decisiones).
- **Los datos siempre compran algo en ≤ 2 partidas: sí.** El nodo más barato cuesta 15 datos; el bot 0,4 (el peor) gana 10–14 datos en sus
  peores partidas (mínimo 10, primer cuartil 14, media 32) y el 0,7, 137 de media (mínimo 40). Dos partidas flojas = ≥ 20 datos.
  `tests/test_balance.gd / test_objetivos_de_economia` fija que el nodo más barato se paga con dos partidas flojas.

## Para que Juan lo pruebe

Preguntas cortas sobre sensación, lo que un bot no puede juzgar. Una partida completa (unos 30 min) con la clase que quieras basta.

1. Al golpear, ¿el impacto se siente con peso (pausa, retroceso, sonido) o "flota"? ¿Con qué arma se siente mejor y con cuál peor?
2. Cuando te dan, ¿sientes que fue culpa tuya (viste venir el ataque) o del juego? ¿Algún ataque te pareció imposible de esquivar?
3. Las peleas de jefe duran ahora unos 2 minutos: ¿se hacen tensas o largas? ¿En qué fase te aburriste o te frustraste?
4. Al morir, ¿te dan ganas de otra partida enseguida? Si no, ¿qué te frenó (la pantalla, el Sótano, la caminata al portal, la pérdida)?
5. Al elegir un exploit, ¿entiendes qué hace y notas el cambio al cogerlo? ¿Hubo alguno que nunca quisiste coger?
6. Tras 20 minutos, ¿la música, la sacudida y el glitch de pantalla ayudan o cansan? ¿Bajarías alguno en Opciones?
