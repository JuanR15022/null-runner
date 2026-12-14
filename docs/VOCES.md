# Voces habladas (V2.6)

El juego reproduce voces pregrabadas en español (v2.6: 225 líneas generadas con ElevenLabs, ver abajo). Una línea sin archivo sigue
funcionando como antes (texto y blip); en inglés no hay voz.

## Dónde van los archivos
`res://assets/voces/<idioma>/<clave en minúsculas>.ogg`, donde la clave es la **clave de texto de la línea** (`i18n/textos.csv`) y el idioma es el
de la interfaz (`es`, `en`). Ejemplos: `assets/voces/es/cine_intro_10.ogg`, `jefe1_1.ogg`, `final_a_1.ogg`, `eco_1.ogg`, `gc_3.ogg`.
Si existe el archivo, esa línea suena con voz; si no, no pasa nada. Las líneas con formato (`%d`, `%s`, `{n}`, p. ej. `POS_5`) nunca tienen voz.

## Cómo funciona
- `Sonido` (autoload): `reproducir_voz(clave) -> float` (duración en s; 0.0 si no hay archivo, el ajuste está apagado o no aplica),
  `detener_voz()`, `voz_sonando()`, `duracion_voz(clave)`, `tiene_voz(clave)`. Un solo reproductor, en el bus «Voces» (volumen `vol_voces`);
  una línea nueva corta la anterior con un fundido de `DatosVoces.FUNDIDO_CORTE`. La existencia de cada archivo se cachea (no hay disco por fotograma).
  En headless no carga audio.
- Regla única: `DatosVoces.clave_de_paso(paso, texto)` decide qué clave se habla (paso `linea`, `terminal` o `susurro`, sin `args` ni formato).
  La usan `Dialogo`, `Cinematica`, la pantalla de muerte (`main.gd`) y el inventario.
- Al empezar a mostrarse una línea se pide su voz. Si suena: no suena el blip `dialogo_letra`; el letra a letra se reparte para acabar
  `DatosVoces.ANTICIPO` s antes que el audio (ritmo acotado por `LETRA_MIN`/`LETRA_MAX`); si la línea o el plano avanza solo, espera a que
  acabe la voz más `DatosVoces.COLA` y nunca dura menos que hoy. Avanzar o saltar corta la voz; cerrar el diálogo o la cinemática (o salir del árbol)
  la corta y suelta el ducking siempre. El bot (`instantaneo`/`bot`) no habla.
- Ajuste **«Voces habladas»** (`voces_habladas`, de serie sí; Opciones › Sonido). Apagado: nunca suena una voz. El deslizador «Volumen de las voces» controla
  también la voz hablada.
- **Ducking** mientras suena una voz (`src/datos/voces.gd`): la música baja `DUCKING_MUSICA_DB` y el bus SFX `DUCKING_SFX_DB`, con rampas de bajada/subida.
  La música usa el más fuerte entre el ducking y `Sonido.atenuar()` (diálogo, pausa, `cine_jefe`): no se suman. El bus SFX baja con un `AudioEffectAmplify`
  propio, no con su volumen: el ajuste del usuario no se pisa aunque lo cambie durante una voz. El bus Interfaz no se toca.

## Inventario para el generador de voces
`./tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tools/voces/inventario.gd` escribe `logs/voces_inventario.json`
(`{clave, personaje, contexto, texto_es, caracteres}` por línea, más `con_formato` aparte y un resumen) e imprime el resumen por contexto y personaje.
Sale de los datos reales (`src/datos/inventario_voces.gd`). No incluye los avisos de exploración («sistema»/«terminal»/«archivo»), el lore, el mirador,
el rescate de personajes ni `NPC_MUDANZA`; si se quieren voces para ellos, añadirlos ahí.

## Probar sin archivos
`Sonido.voces_simuladas = {"ECO_1": 3.0}` (clave -> duración) hace que `tiene_voz`/`duracion_voz`/`reproducir_voz` respondan como si el archivo existiera, sin sonar.
`Sonido.registrar_voces = true` anota en `Sonido.voces_pedidas` cada voz pedida. Pruebas: `tests/test_voces.gd`.

## Generar las voces con ElevenLabs (v2.6, 1 dic 2026)
Juan contrató ElevenLabs (plan de pago: uso comercial permitido). Mismo cliente y mismas reglas que VECTOR ZERO v1.6.

- **Clave:** la crea y la guarda solo Juan (`setx ELEVENLABS_API_KEY "..."`). Se lee del entorno de usuario de Windows
  (registro) en cada ejecución; **nunca se escribe, se imprime ni se guarda** (lo comprueba `prueba_elevenlabs.py`).
- **Licencia:** solo voces **diseñadas para el juego** (Voice Design) o predeterminadas de ElevenLabs. Nada clonado, nada de la
  Voice Library, ninguna grabación subida. Atribución en `CREDITS.md` cuando haya audio.
- **Archivos** (`tools/voces/`): `elevenlabs.py` (cliente: caché por hash, reintentos ante 429/5xx, presupuesto con 10 % de
  reserva, registro), `generar_voces.py` (casting y lote), `elevenlabs_voces.json` (voces, modelo, ajustes, prioridades, tomas y
  dirección; sin secretos), `elevenlabs_tomas.json` (toma elegida a mano), `indice_voces.json` (qué se generó, con duración),
  `elevenlabs_creditos.jsonl` (créditos por lote) y `cache_elevenlabs/` (audio ya pagado, fuera de git).
- Cerrojo: un solo lote de pago a la vez por PC y cuenta (`%LOCALAPPDATA%\elevenlabs-voces\lote.lock`), el mismo que usa
  VECTOR ZERO. En el registro, `creditos_reales` es lo que cobraron las peticiones del lote (cabecera `character-cost`; queda
  `null`, desconocido, si alguna petición no trajo esa cabecera o un POST falló con 5xx y pudo cobrar) y `movimiento_saldo_cuenta` lo que bajó el saldo de la cuenta en ese intervalo (incluye otros usos simultáneos).
  Las filas del 1 dic se corrigieron el 2 dic con ese criterio: su importe pasó a `movimiento_saldo_cuenta` y
  `creditos_reales` quedó `null`.
- Si un diseño de casting falla sin saber si cobró (5xx o corte), queda `logs/voces_casting/<personaje>.disenar.incierto` y el
  casting no se repite solo (ni consulta la API): se revisa el saldo y, si no se cobró, se borra esa marca. La marca también
  queda si la respuesta cobrada no trae ninguna candidata válida; las candidatas rotas se descartan sin perder las buenas.
- `crear <personaje> <n>` deja `logs/voces_casting/<personaje>_<n>.crear.incierto` antes del POST y la borra al guardar el
  `voice_id` (o ante un 4xx/429). Si la respuesta falla, no se repite a ciegas: se mira en ElevenLabs si la voz existe y se
  fija con `fijar`, o se borra la marca.
- **Qué habla:** todos los personajes del inventario menos **TERMINAL y SISTEMA**, que son texto de consola que se escribe solo
  (es el estilo del juego). gc susurra y sin el prefijo «gc:» de pantalla. Solo español: en inglés el juego sigue sin voz.
- **Prioridades** (por si el presupuesto no alcanza): 1 = cinemáticas, jefes, decisiones, finales, coda, poscréditos y muerte;
  2 = epílogos, escena extra y PROXY; 3 = hub y eventos. Hoy: 305 líneas en el inventario bruto, 226 tras quitar TERMINAL y SISTEMA y 225 habladas (`CUATRO_1` es solo «…» y no lleva voz); prioridad 1 ≈ 6.300 créditos (con 2 tomas en
  cine y jefes de ARCONTE, NULL, ECO, BIT, gc y TESELA), 2 ≈ 1.600, 3 ≈ 7.900; casting de 16 voces ≈ 7.600 (3 candidatas cada una).
- **Ranuras de voz:** cada voz diseñada ocupa una ranura de la cuenta (Starter 10, Creator 30) y VECTOR ZERO usa 10. Si no caben,
  los secundarios (AUDITOR, PROXY, 404, CARTERO…) van con voces predeterminadas (`fijar`).
- **Mezcla:** paso alto 70 Hz, loudnorm a −18 LUFS con pico −1,5 dB, silencios de los bordes recortados y Ogg Vorbis mono a 32 kHz.
  Salida en `assets/voces/es/<clave en minúsculas>.ogg`, que el juego ya reproduce con su ducking y subtítulos.

## Cómo regenerar las voces

Desde la raíz del juego, con Python y `ffmpeg` y `ffprobe` en el PATH. La prueba simulada usa directorios
temporales, audio sintético y un sustituto de la API. `--sin-red` usa tu caché local y puede reconstruir
archivos Ogg con lo ya descargado. Si falta una toma devuelve error.

Si `py -3.13` no encuentra Python en el PC de Juan, sustituye `py -3.13` por
`& "$env:USERPROFILE\claude-code\.venv\Scripts\python.exe"` en los comandos de PowerShell.

```powershell
# Probar el generador de punta a punta con la API simulada
py -3.13 -X utf8 tools/voces/prueba_elevenlabs.py

# Actualizar el inventario desde el juego sin abrir ventana
./tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tools/voces/inventario.gd

# Estimar todo el lote y probar una línea con lo que haya en caché
py -3.13 -X utf8 tools/voces/generar_voces.py --presupuesto --sin-red
py -3.13 -X utf8 tools/voces/generar_voces.py --solo=GC_1 --sin-red

# Consultar el saldo real antes de generar
py -3.13 -X utf8 tools/voces/generar_voces.py --suscripcion

# Generar solo una línea, con un tope de 100 créditos
py -3.13 -X utf8 tools/voces/generar_voces.py --solo=GC_1 --tope=100

# Generar el lote completo, con un tope de ejemplo de 16000 créditos
py -3.13 -X utf8 tools/voces/generar_voces.py --tope=16000
```

Fija el tope según el presupuesto de esa corrida. La herramienta compara la estimación con el tope y mantiene
una reserva del 10 % de la cuota. Para empezar por cinemáticas y jefes, añade `--prioridad=1`.

Para **reanudar tras una interrupción**, repite el mismo comando del lote con el mismo tope. Las tomas guardadas
se recuperan por hash y los Ogg que ya están al día se reutilizan. Si la API rechazó la operación con un 401 o
429, revisa la clave o espera a que pase el límite, respectivamente. Un 408, 409, 5xx o corte durante un POST
deja una marca `.incierto`. Comprueba en ElevenLabs si se cobró o si se creó la voz. Si hubo un cobro o se creó
la voz, reconcilia ese resultado antes de pedirla de nuevo. Si descartas ambos, retira la marca indicada y
repite el comando.

El casting habitual conserva las voces ya asignadas y las candidatas guardadas. Para diseñar nuevas candidatas
para un personaje con voz, nómbralo explícitamente con `--rehacer` también al estimar el coste.

```powershell
py -3.13 -X utf8 tools/voces/generar_voces.py casting arconte --rehacer --presupuesto
py -3.13 -X utf8 tools/voces/generar_voces.py casting arconte --rehacer --tope=1000
py -3.13 -X utf8 tools/voces/generar_voces.py crear arconte 2
```

Si se interrumpe un casting de varios personajes con `--rehacer`, reanuda solo con los nombres que falten.
Los MP3 de castings anteriores se conservan en `logs/voces_casting/`.
