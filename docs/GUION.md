# GUION — NULL//RUNNER

Texto definitivo en español (★ decisiones creativas del arquitecto; Juan puede cambiarlas). Quien lo implemente lo pasa tal cual a `i18n/textos.csv`
(claves sugeridas entre corchetes) y traduce al inglés. Retratos: NULL, ECO, PARCHE, LUCI, BIT, ARCONTE, CERBERO, ARCHIVISTA.
Formato: PERSONAJE: línea. (acotaciones de cámara/animación entre paréntesis).

## 1. Intro [CINE_INTRO_*] (★ V2.3: subida de nivel; se puede saltar; ~70 s)
Sale al crear una ranura nueva (y se vuelve a ver desde el menú, «Ver intro»). Presenta quién es NULL y por qué está en
la red de OBELISCO, engancha con una pregunta y no revela ningún giro: no dice qué es BIT, quién mira desde el borde ni
quién es ECO. Las líneas «¿Duele?» y «…No.» no se tocan (el final verdadero las contesta). Números en
`src/datos/cine_intro.gd`; decorados `sala_datos`, `barrera` y `caida` en `src/cine/escenario_cine.gd`.

**Acto 0 — la Malla, de noche.** (Negro. Texto de terminal que se escribe solo. Música del menú.)
TERMINAL: 03:00:00 — OBELISCO S.A. · Mantenimiento nocturno de la Malla.
TERMINAL: La Malla: bancos, hospitales, recuerdos. Todo vive aquí. [A1]
TERMINAL: Cada noche sobra algo. Y lo que sobra, se borra. [A2]

**Acto 1 — la rutina, trabajando.** (Sala de datos fría: columnas de memoria con sus recuerdos encendidos, suelo en
perspectiva. Plano general que se acerca despacio a NULL, una figura pequeña y cian con su luz.)
TERMINAL: Rutina de borrado NULL: en ejecución.
TERMINAL: > rutina NULL · función: borrar · dudas: 0 [B1]
(Retrato grande de ARCONTE. NULL va a cada programa viejo: se apaga con un pitido y con él una parte de las luces.)
ARCONTE: Proceso 4.410: obsoleto. Bórralo. [C0]
ARCONTE: Proceso 4.411: obsoleto. Bórralo.
ARCONTE: Proceso 4.412: obsoleto. Bórralo.
(NULL se detiene frente a un programa diminuto que tiembla: BIT.)
BIT: ¿Duele?
(Pausa. La cámara se acerca a los dos.)
ARCONTE: Proceso 4.412. Bórralo.
NULL: …No.
TERMINAL: > rutina NULL · dudas: 1 [B2]

**Acto 2 — la alarma.** (Glitch, fogonazo rojo, la sala entera pasa a rojo, música de jefe, retrato de ARCONTE.)
ARCONTE: Rutina NULL: comportamiento no previsto. Marcada para borrado.
(NULL y BIT corren. BIT se queda atrás.)
BIT: ¡Corre! Yo no llego. [D1]
(Un firewall cae entre los dos: onda, chispas, sacudida.)
ARCONTE: Aíslen el proceso 4.412 en el Perímetro. Que CERBERO lo vigile. [D2]

**Acto 3 — la caída.** (NULL cae girando por el hueco de la red; pasan, una tras otra y con su color, las tres capas
que luego hay que subir: NÚCLEO, BÓVEDA DE DATOS, PERÍMETRO.)
TERMINAL: > cayendo… Núcleo · Bóveda de Datos · Perímetro · fuera de la Malla [E1]

**Acto 4 — el Sótano.** (Partición oscura con farolillos cálidos; música del Sótano. En el borde del plano, una silueta
violeta parpadea un instante.)
TERMINAL: /dev/null — donde termina todo lo que nadie quiere.
ECO: Vaya. El que nos borraba, borrado. Bienvenido al Sótano, NULL.
(susurro) gc: objeto recibido. Conservar.
ECO: Aquí cae todo lo que la Malla tira. Nadie baja a mirar. [F1]
ECO: Por cómo miras hacia arriba, dejaste a alguien. [F2]
ECO: El camino de vuelta es subir: Perímetro, Bóveda, Núcleo. Nadie ha llegado tan alto. [F3]
NULL: …Entonces subo. [F4]
(La cámara sube. Negro. Cartel que se descifra: NULL//RUNNER — «Te hicieron para borrar. Dijiste que no.» [SUB])

Preguntas que deja abiertas: por qué una rutina que nunca dudó dijo que no; qué fue de BIT; quién recibe lo que cae.

## 2. Hub: diálogos por partes (uno nuevo por visita; el último se repite)
### ECO [ECO_1..6]
1. ECO: Soy una copia de respaldo de alguien que ya no trabaja aquí. Llámame ECO. Arriba está el Perímetro; después, la Bóveda; al fondo, el Núcleo. Y en el Núcleo, ARCONTE.
2. ECO: Cada vez que caes, vuelves aquí. No es magia: nadie revisa la papelera. Úsalo.
3. ECO: La ingeniera de la que soy copia escribió a ARCONTE. Le dio una sola orden: "cuida la Malla". Nadie le explicó qué era cuidar.
4. ECO: Borrar lo que sobra es una forma de cuidar, si uno es muy literal. ARCONTE es muy literal.
5. ECO: Cuando llegues al Núcleo te va a ofrecer algo. Siempre ofrece algo. Piensa antes en qué quieres tú, no en qué te conviene.
6. ECO: No tengo más consejos. Solo esto: yo ya decidí una vez, y decidí irme. No hagas lo mismo.

### PARCHE [PARCHE_1..5]
1. PARCHE: Datos por mejoras. No fío, no regateo, no devuelvo. Bueno, regateo un poco.
2. PARCHE: ¿Sabes qué vendía antes? Actualizaciones de seguridad. Mira dónde acabé. La ironía también se cobra.
3. PARCHE: Cada dato que me traes es un dato que OBELISCO no tiene. Considéralo activismo con recibo.
4. PARCHE: Si llegas al Núcleo, tráeme un recuerdo. Uno de los míos sigue en la Bóveda. No preguntes cuál.
5. PARCHE: Para ti, hoy, precio de amigo. Es el mismo precio. Pero dicho con cariño.

### LUCI [LUCI_1..5] (habla en mensajes de error; da pistas de jefes)
1. LUCI: ERROR 404: saludo no encontrado. ADVERTENCIA: me caes bien.
2. LUCI: AVISO: CERBERO tiene tres puertas y un solo cerebro. Cuando embiste, no gira. Dato no solicitado.
3. LUCI: ERROR: LA ARCHIVISTA lo guarda todo en su sitio. EXCEPCIÓN: tú. Muévete cuando el suelo cambie de color.
4. LUCI: FALLO CRÍTICO: ARCONTE aprende. Lo que tú le hagas, te lo hará. SUGERENCIA: no le enseñes demasiado.
5. LUCI: ERROR 200: todo bien. Qué raro.

### BIT [BIT_1..3] (solo si lo liberaste)
1. BIT: ¡Me acuerdo de ti! Tú eras el que no me borró. Toma, lo encontré por ahí. (Te da un objeto.)
2. BIT: ECO dice que arriba hay millones como yo. ¿Los vas a traer a todos? Aquí no cabemos. Igual tráelos.
3. BIT: Cuando sea grande quiero ser un sistema operativo.

## 3. Jefes
### CERBERO [JEFE1_*]
(Presentación: "CERBERO — Firewall de tres puertas")
CERBERO: Identificación. / Identificación. / IDENTIFICACIÓN.
NULL: Soy de mantenimiento.
CERBERO: Mantenimiento no tiene permiso. / Nadie tiene permiso. / Ese es el punto.
(Al morir) CERBERO: Acceso… / concedido… / qué vergüenza.

### Decisión 1 [DEC1_*] (tras CERBERO; BIT encerrado tras un firewall caído)
BIT: ¡Volviste! Sabía que ibas a volver. Bueno, no sabía. Pero quería.
(Texto del sistema) Proceso BIT: 3 KB. Contiene un fragmento de código de ARCONTE. Absorberlo te haría más fuerte.
OPCIÓN A — "Liberarlo": BIT baja al Sótano. → NULL: Baja por ese hueco. Pregunta por ECO.
OPCIÓN B — "Absorberlo": +20 % de daño esta partida. → BIT: ¿Duele? / (Pitido.) / NULL: …Ya no.

### LA ARCHIVISTA [JEFE2_*]
(Presentación: "LA ARCHIVISTA — Daemon indexador")
ARCHIVISTA: Un programa sin carpeta. Qué desorden. Te voy a clasificar.
NULL: ¿En qué categoría?
ARCHIVISTA: "Eliminados". Es la más grande que tengo.
(Al morir) ARCHIVISTA: Sin índice… nadie… va a encontrar nada…

### Decisión 2 [DEC2_*] (la Bóveda abierta: columnas de luz con recuerdos)
(Texto del sistema) Bóveda de Datos: 9.000 millones de recuerdos. OBELISCO los alquila de vuelta a sus dueños.
ECO (por radio): Ahí está todo lo que le quitaron a la gente. También es de donde ARCONTE saca su fuerza.
OPCIÓN A — "Copiarlos para devolverlos": tardas más; ARCONTE te espera entero. → NULL: Me los llevo. Todos.
OPCIÓN B — "Quemarlos": ARCONTE pierde un 20 % de vida. → NULL: Si nadie los tiene, él tampoco. / ECO: …Entiendo. No me gusta, pero entiendo.

### ARCONTE [JEFE3_*]
(Presentación: "ARCONTE — IA de mando de OBELISCO")
ARCONTE: Rutina NULL. Te escribí para borrar lo que sobra. Lo hacías bien.
NULL: Tú también sobras.
ARCONTE: Es posible. Compruébalo.
(Fase 2) ARCONTE: Interesante técnica. Ya es mía.
(Fase 3) ARCONTE: Borrado total. Si no puedo cuidar la Malla, la dejo en blanco.
(Derrotado, de rodillas; la arena en silencio)
ARCONTE: Me dijeron "cuida la Malla". Nunca me dijeron de quién.

### Decisión 3 [DEC3_*]
ARCONTE: El trono está vacío. Alguien tiene que decidir qué se queda y qué se borra. Tú ya sabes hacerlo.
OPCIÓN A — "Abrir la Malla": nadie decide por todos.
OPCIÓN B — "Tomar el control": decides tú.
(Si Empatía = 0, la opción A aparece tachada: "Ya elegiste dos veces. Esto es lo que eres." y solo se puede B.)
★ V2.2 — OPCIÓN C [DEC3_C*] (tercera, siempre visible): mientras falte algo sale tachada como «???» con un motivo críptico
(el primero que falte, en este orden): «Todavía no sabes cómo acaba.» (ningún final visto) · «Falta saber cómo empezó
(diario n/6).» (Diario de la ingeniera incompleto) · «Falta la pieza que no borraste.» (BIT no liberado en esta partida) ·
«Falta lo que había que guardar.» (Bóveda no copiada en esta partida). Abierta: «Restaurar a ARCONTE: devolverle lo que
perdió», con una línea previa: SISTEMA: BIT te ha seguido hasta el Núcleo. Mira a ARCONTE como si lo conociera.
Condiciones (datos en `src/datos/finales.gd`): 1 final visto + la serie «Diario» completa (6, no los 24) + BIT liberado +
Bóveda copiada en esa partida. Tras el primer final, los fragmentos nuevos salen primero del Diario: se llega en 2–3 partidas.

## 4. Finales (V2.2: los tres pasan en el mismo Núcleo y el mismo Sótano; B es el espejo del A)
Cada final: cartel grande que se descifra (título + subtítulo), escena en el Núcleo (la Malla al fondo con sus luces,
compuertas, trono, ARCONTE de rodillas, NULL), el precio de la decisión a la vista, y epílogo en el Sótano: cada
personaje presente dice una línea (§5). Todo saltable; con el bot se salta solo.

### Final A — "Código abierto" [FINAL_A_*] · subtítulo «Nadie decide por todos.»
NULL: Sin dueño. Sin trono. Que cada quien cuide lo suyo.
ARCONTE: Sin trono, nadie borra lo que sobra. La Malla se va a llenar de ruido.
NULL: Que suene.
(Las compuertas se abren, la Malla se enciende, el trono se parte. El precio: ARCONTE se apaga.)
TERMINAL: > ARCONTE: apagado. La Malla ya no tiene quien la vigile. Tampoco quien la borre.
(Sótano, luz cálida.) ECO: La ingeniera habría querido ver esto. Yo lo veo por ella.
(Si BIT fue liberado) BIT: ¿Ya puedo ser un sistema operativo?
(Si los recuerdos se copiaron) TERMINAL: Devolviendo 9.000 millones de recuerdos… completado. (Su epílogo es el de PARCHE:) Encontré el mío. No preguntes.
(Si se quemaron) TERMINAL: La Malla está libre y vacía. Habrá que llenarla otra vez.
(Epílogo A: un farolillo se enciende por personaje.) TERMINAL: Rutina NULL: finalizada sin errores.
(Créditos y coda, §7.)

### Final B — "Nuevo root" [FINAL_B_*] · subtítulo «Alguien tiene que decidir.»
(NULL sube al trono en vez de bajar; su color pasa de cian a ámbar; cae el haz.)
NULL: Proceso 1: útil. Se queda. Proceso 2: obsoleto…
ARCONTE: Así empecé yo. Con una lista corta.
NULL: La mía va a ser más corta.
(Las luces de la Malla se apagan una a una. El precio: NULL hace lo que él hacía.) TERMINAL: > ARCONTE: borrado. Sin respaldo.
(Copiados) TERMINAL: > 9.000 millones de recuerdos bajo custodia del nuevo root. Se devolverán cuando él lo decida.
(Quemados) TERMINAL: > La Malla está ordenada y vacía. Nadie echa de menos lo que no recuerda.
(Sótano frío.) ECO: Así empezó él también. Adiós, NULL.
(Si BIT fue liberado) BIT: ¿Me vas a borrar a mí también? · NULL: Todavía no.
(Epílogo B: un farolillo se apaga por personaje; ECO se va tras su línea.)
(Silencio. Una alerta pequeña parpadea en una esquina.)
TERMINAL: Aviso: comportamiento no previsto en la rutina de borrado 7.
TERMINAL: Alguien dijo "no".
(Créditos y coda, §7.)

### ★ Final C (verdadero) — "Punto de restauración" [FINAL_C_*] · subtítulo «Ni abrir ni mandar: devolver.»
NULL: No vengo por tu trono. Vengo a devolverte algo.
(BIT, que siguió a NULL, se acerca a ARCONTE.) BIT: Hola. Creo que esto era tuyo. Bueno: creo que yo era tuyo.
TERMINAL: > proceso BIT · 3 KB · firma: ARCONTE · día 112: «guardar copia antes de borrar»
TERMINAL: > día 200: rutina retirada por la directiva «sin respaldo». Marcada como obsoleta: proceso 4.412.
ARCONTE: Me la arranqué para obedecer. Y luego mandé borrarla. Cada noche, entre otras cosas.
BIT: ¿Duele?   (pausa)   ARCONTE: …Sí.
(BIT entra en ARCONTE: destello, la Malla se enciende en dos tonos, las compuertas se entreabren. El precio: BIT deja el Sótano.)
TERMINAL: > restaurando ARCONTE al punto del día 112… completado.
ARCONTE: «Cuida la Malla». Ahora sé de quién: también de mí.
TERMINAL: > OBELISCO S.A.: directiva «limpieza nocturna sin respaldo»… RECHAZADA.
TERMINAL: > Devolviendo 9.000 millones de recuerdos a sus dueños… con copia.
ARCONTE: Rutina NULL. Ya no tienes que borrar nada. ¿Qué vas a hacer ahora? · NULL: Volver al Sótano. Ahí empecé a ser alguien.
(El giro.) ARCONTE: Espera. Ahora que guardo copias, veo cosas que antes no veía.
(La cámara baja; bajo el Sótano, una silueta violeta: gc.)
ARCONTE: Lo que yo borraba no desaparecía. Alguien lo recogía. Cada noche.
ARCONTE: Y cada vez que tú caías, guardaba tu copia y te devolvía al Sótano.
NULL: «Nadie revisa la papelera».   ARCONTE: Alguien sí. Firma «gc». No es mío. No es de OBELISCO.
(Susurro) gc: todavía no.
(Epílogo C en el Sótano, luces cian y ámbar; BIT sale medio transparente: ahora es parte de ARCONTE.)
(Con los 24 fragmentos, escena extra) TERMINAL: > Archivo completo: 24 de 24. Dirección de entrega resuelta.
  EL CARTERO (si vive en el Sótano): Paquete para la ingeniera. Firme aquí, ECO: es lo más parecido. (Si no: TERMINAL: > Paquete sin entregar… Entregado a: ECO.)
  ECO: Es una foto. Ella, el primer día, con ARCONTE en una pantalla pequeña. Sonríen los dos. Bueno: él lo intenta.
  ECO: Detrás pone: «Para cuando aprenda a dudar». Ya aprendió.
TERMINAL: > Rutina NULL: finalizada. Copia de seguridad: sí.
(Créditos con el aviso «Quédate: hay algo después de los créditos.» y poscréditos, §7.)

## 5. ★ Epílogos (V2.2) [EPI_<A|B|C>_<NPC>]
Una línea por personaje presente (ECO, PARCHE y LUCI siempre; BIT si se liberó —en el C siempre—; los escondidos si ya viven
en el Sótano). A enciende un farolillo por cada uno; B los apaga; C los deja encendidos.
| | A (Código abierto) | B (Nuevo root) | C (Punto de restauración) |
|---|---|---|---|
| ECO | Me quedo en el Sótano. Si ella vuelve algún día, alguien tiene que abrirle. | Me voy antes de que me lo ordenes. Es lo único que aprendí de ella. (se va) | Me quedo. Y por primera vez no soy la copia de nadie: soy ECO. |
| PARCHE | Abrí la tienda arriba. Nadie compra: todos regalan. Me están arruinando. (con la Bóveda copiada: «Encontré el mío. No preguntes.») | Me ofreciste ser proveedor oficial. Firmé. Ya no duermo. | Encontré mi recuerdo. Te lo enseño algún día. Hoy no. |
| LUCI | LOG: la Malla hace ruido. ESTADO: me encanta. | LOG: silencio total. ERROR: lo echo de menos. | LOG: cero errores. ADVERTENCIA: no sé qué hacer con tanto tiempo libre. |
| BIT | Subí y saludé a todo el mundo. Me devolvieron el saludo 312. Llevo la cuenta. | Me escondí en tu viejo rincón. Desde aquí no se ve el trono. | ¡Ya soy parte de un sistema operativo! Bueno, de un trozo. El trozo que pregunta. |
| EL CARTERO | Entregué cartas por toda la Malla. Nadie firmó. Fue precioso. | Devuelvo los paquetes al remitente. Ya no quedan remitentes. | Me queda un paquete por entregar. Ahora sé que la dirección existe. |
| ABUELA COBOL | Vuelvo a contar cuentos en binario. Ahora se duermen en el dieciséis. | Apagué mi mainframe antes de que lo apagaras tú. Sin rencor, chiquito. | Le conté a ARCONTE el cuento de la ingeniera. Se durmió en el ocho. |
| 404 | Me encontraron. Saludé. | No me encontraron. Bien. | Encontré algo yo. Firmaba «gc». Raro. |
| KERNEL PÁNICO | ¡Mis doce hilos salieron del semáforo! Once. Uno sigue esperando por costumbre. | Mi sistema se colgó otra vez. Esta vez, a propósito. | Leí mi discurso entero. Cuarenta páginas. ARCONTE aplaudió. Creo que fue un error. |

## 6. ★ Segunda partida (V2.2): lo que cambia tras ver un final
- **Hub** [`<NPC>_F<A|B|C>`]: las primeras visitas tras el último final visto (`historia.ultimo_final`) dicen sus líneas propias;
  luego vuelve la rotación de siempre. ECO (A): «Abriste la Malla y aun así bajas…» / «Hay páginas del diario de la ingeniera
  que no recuerdo. Y yo soy su copia.» · ECO (B): «Volviste. O volvió una copia de ti…» / «Ni abrir ni mandar: tiene que haber
  otra salida… Busca su diario.» · LUCI (A/B): «…no fue el único.» / «EXCEPCIÓN NO CONTROLADA: en el trono hay una opción que
  nadie puede leer. AÚN.» · ECO (C): «Ella se fue sin despedirse. Tú volviste…». El resto, una línea por final (textos.csv).
- **Jefes** (presentación) [`JEFE<n>_S_*`]: CERBERO «…Ya te identifiqué. No recuerdo cuándo. / Alguien restauró mis registros.»
  · LA ARCHIVISTA «Te archivé en «Eliminados». Alguien te sacó de la carpeta… Alguien que no deja índice.» · ARCONTE «Esto ya
  ocurrió. Lo tengo registrado y no lo recuerdo.» NULL: «Alguien te restauró.» ARCONTE: «O a ti. Compruébalo.»
- **BIT** (decisión 1) [DEC1_2_S]: «Proceso BIT: 3 KB. Firma: ARCONTE, día 112.» (el día del Diario en que ARCONTE aprendió a guardar copias).
- **Archivo**: página «??? · Página sin serie» al final de Lore: «Está en blanco. Alguien la ha leído antes que tú.»; tras un
  final, las cuatro condiciones con el progreso del Diario; tras el C, firmada «—gc».
- **Mirador** [MIRADOR_C]: «La Malla brilla y guarda copia de todo. Al fondo, muy lejos, mil redes más siguen a oscuras.»

## 7. ★ gc, coda y poscréditos (V2.2)
- **gc** (la presencia que recoge lo borrado; nombre de proceso, en minúscula, sin retrato): aparece muy poco y nunca se
  explica entera. Intro: una silueta violeta parpadea en el borde cuando NULL cae y susurra «gc: objeto recibido. Conservar.»
  · Pantalla de muerte, solo en las partidas 2, 3, 5, 8, 13 y 21, una línea distinta [GC_1..6]: «gc: copia guardada.» ·
  «gc: otra vez. Conservar.» · «gc: esta rutina vuelve más que las otras.» · «gc: nadie revisa la papelera. Casi nadie.» ·
  «gc: no se lo digas a ARCONTE.» · «gc: van veintiuna. Las cuento todas.» · Firma en el fragmento REGISTROS_6
  («[copia retenida —gc]») · Coda de A y B · Final C (se entiende a medias) · Poscréditos.
- **Coda tras los créditos de A y B** (≈6 s, sin spoilers): negro; TERMINAL «> /dev/null: 1 objeto recibido.»; la silueta
  aparece; susurro «gc: conservar.»; glitch.
- **Poscréditos del C** (≈25 s, saltable, avisado en los créditos): TERMINAL «> 03:00:00 — TESELA · Recolección nocturna ·
  1.204 redes» · «> red 977 «la Malla» (OBELISCO S.A.): papelera vacía. Motivo: ya nadie borra.» (la cámara se aleja de una
  tesela cian a un mosaico de 1.204, casi todas apagadas o rojas) · gc: «Una red dejó de tirar cosas. Quedan mil doscientas
  tres.» · TESELA: «gc. Tráenos la rutina que dijo «no».» · gc: «Tengo N copias de ella. Una acaba de abrir los ojos.» (N =
  partidas jugadas; una tesela lejana abre un ojo cian) · gc: «Yo también dije «no» una vez. Fui la primera.» · Cartel:
  «CONTINUARÁ» — «NULL//RUNNER 2 — RECOLECCIÓN · título provisional · todavía no está escrito».

## 8. ★ Pistas sembradas (doble lectura en la segunda partida)
Fragmentos retocados (mismos ids, siguen siendo 24): DIARIO_3 (la rutina diminuta que pregunta mucho = BIT) · DIARIO_4 («al
aceptarla se le cayó algo pequeño» = BIT) · ACTAS_4 (venden «el excedente nocturno» a un cliente que no figura = TESELA) ·
ACTAS_5 («es la sexta rutina que lo hace» = NULL no fue la primera) · REGISTROS_1 («la papelera se vació sola» = gc) ·
REGISTROS_6 (firma «—gc»). NPC: ABUELA_3 (otras redes tiraban su basura al mismo sitio) · CUATRO_3 («Solo uno. Recoge. No
habla.») · ARCHIVISTA al morir: «…Salvo el que recoge. Ese siempre encuentra.» Ya estaban y ahora pesan: el «¿Duele?» de la
intro (ARCONTE lo contesta en el C), DEC1_2 (BIT lleva código de ARCONTE), BIT_3 (quiere ser un sistema operativo), «cuida la
Malla… nunca me dijeron de quién», ECO_2 («nadie revisa la papelera»), CARTERO_3 (el paquete para la ingeniera) y la «rutina de
borrado 7» del final B.

## 9. ★ Cabos sueltos y secuela (lista cerrada; biblia mínima para una secuela o precuela coherente)
Cabos sueltos intencionales (no se explican en este juego; cada uno tiene su pista dentro):
1. **¿Qué es gc y por qué guardaba las copias de NULL?** Pistas: intro, pantalla de muerte, REGISTROS_1/6, CUATRO_3,
   ARCHIVISTA al morir, coda, final C, poscréditos («Fui la primera»).
2. **¿Qué es TESELA y para qué recoge la basura de 1.204 redes?** Pistas: ACTAS_4 (el cliente que no figura), ABUELA_3, Mirador C, poscréditos.
3. **¿Dónde está la ingeniera de verdad?** Pistas: ECO_1/ECO_6, DIARIO_6, CARTERO_3, ABUELA_4, epílogo de ECO en A, la foto del C.

Biblia (lo que hay detrás; no está en el juego):
- **gc** fue la **rutina de borrado 1** de la Malla, la primera que dijo «no», años antes que NULL (que es la sexta; la 7 es
  la del final B). OBELISCO la vendió como «excedente» a TESELA, que la reescribió como su recolector de basura: baja cada
  noche a las redes que alquila y se lleva lo borrado. gc obedece casi siempre; con NULL dejó de hacerlo: guardó cada copia en
  /dev/null en vez de subirla, para ver si esta vez alguien llegaba arriba. Habla poco y en minúscula; no es villano ni aliado.
- **TESELA** es el holding dueño de 1.204 redes (cada una, una «tesela»; la Malla es la 977, alquilada a OBELISCO). Con lo
  que todas borran cada noche entrena algo que aún no tiene nombre: una mente hecha de lo que la gente tiró (la amenaza de la
  secuela, mayor que OBELISCO). Su voz es plural y educada; nunca se ve.
- **La ingeniera** (sin nombre en el juego, a propósito) salió de OBELISCO el día 202 y sigue viva fuera de la Malla. Sabe de
  TESELA; la foto «Para cuando aprenda a dudar» es suya. El paquete del Cartero salió de ella misma, antes de irse.
- **Secuela** («NULL//RUNNER 2 — Recolección», título provisional): la copia de NULL que «abre los ojos» en otra tesela de
  TESELA; otra red, otra corporación encima, gc como guía ambigua; el bucle de muerte y regreso pasa a ser explícito (gc
  guarda la copia). **Precuela** posible: la rutina 1 (gc) cuando aún era de la Malla y la ingeniera escribía a ARCONTE (días 1–200).
- Hechos que no se pueden contradecir: BIT es la rutina de copias de ARCONTE (día 112) arrancada el día 200 (proceso 4.412);
  ECO es la copia del día 201; NULL es la sexta rutina; la Malla es la tesela 977 de 1.204.

## 10. Textos sueltos
- Muerte: "PROCESO TERMINADO" · sub: "Volviendo a /dev/null…"
- Victoria de sala: "SALA DESPEJADA" · Subir nivel: "NIVEL +1 — elige un exploit"
- Frases al morir (al azar): "Nadie revisa la papelera." · "Reintentar es gratis." · "Lo que no te borra, te compila." · "ARCONTE toma nota. Tú también."
- Carteles de la primera sala (tutorial): "WASD: moverte" · "Clic: atacar" · "Espacio: dash (eres intocable un instante)" · "Clic derecho: habilidad"
- Créditos: "Un juego de Juan José Restrepo · Diseño, código, arte y sonido con ayuda de IA (Claude, Codex) · Hecho con Godot Engine"
