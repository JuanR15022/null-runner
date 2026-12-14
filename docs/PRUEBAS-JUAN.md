# Pruebas para Juan · NULL//RUNNER

El acceso directo del escritorio abre `build\NULL-RUNNER.exe` (v2.7.0). La v2.6 quedó respaldada en `build\anteriores\v2.6.0-e78e223\`.
Tu guardado está copiado en `%APPDATA%\Godot\app_userdata\NULL--RUNNER-copias\2026-11-29-antes-auditoria`. Si algo se ve raro, para y avisa.
Cada prueba: máximo 5 minutos. Marca ✅ o ❌ y, si falla, una línea de qué pasó.

Lo comprobado en esta versión se hizo con pruebas automáticas y eventos de mando **emulados**. Nada se probó con tu DualSense físico ni con pantalla y sonido: eso es lo que falta aquí.

## 1. Jugar y Continuar (3 min, mando o teclado)
1. Abre el juego. En el menú pulsa **Continuar**: debe entrar directo a tu partida más reciente (Rootkit, sector 2), sin pasar por la pantalla de ranuras.
2. Pausa → Salir al menú. Pulsa **Jugar**: ahora sí sale la pantalla de ranuras.
3. Elige tu ranura ocupada → «Nueva partida»: el foco empieza en «Volver» y el texto avisa que se reemplaza. Pulsa Atrás (Círculo/Esc). Vuelve a Continuar: sigue llevando a tu partida.

## 2. Mando en menús (5 min, DualSense)
1. Opciones → Mando → **Probar mando**: ¿sale tu DualSense con nombre y tipo «playstation»? Mueve sticks y gatillos: van de −1 a 1 (gatillos 0 a 1) y vuelven a ~0 al soltar.
2. Ahí mismo empuja el stick izquierdo abajo y suéltalo de golpe 5 veces: el contador sube 5 (no 10) y el foco baja y se queda.
3. Arriba en diagonal (un poco a la derecha): el foco sube. Mantén abajo: repite rápido y para al soltar. Igual con la cruceta.
4. Pausa con Options, «Seguir» con la Cruz: NULL no hace dash al volver.
5. Con el stick inclinado, apaga el mando: el menú no sigue moviéndose solo; enciéndelo y navega a la primera.
6. Si algo falla, manda el archivo `mando.log` (la ruta sale en la propia pantalla «Probar mando»).

## 3. Tienda de PROXY y armas (4 min, DualSense)
1. Entra a la tienda, compra algo con la Cruz manteniéndola un rato: cobra **una** vez y el foco se queda en lo comprado.
2. Dentro de la tienda pulsa Options: se abre la pausa encima; «Seguir» vuelve a la tienda con el foco puesto. Sal con Círculo: NULL no ataca al salir.
3. Recoge un arma de un cofre o del piso: desaparece del mundo. Con las dos ranuras llenas, cambia de arma: la de tu mano queda en el piso (una sola) y no vuelve sola a tu mano si pulsas dos veces rápido.

## 4. Puertas y llaves (4 min)
1. En una sala con puerta arriba a la derecha, abre el minimapa grande: la puerta y su rótulo se ven (el panel se vuelve transparente si tapa algo). Si juegas en pantalla ancha, mira lo mismo.
2. Llega a un cofre o bóveda con cerradura: el cuadro ofrece llave, sudo, pagar bits o pagar vida; cabe en pantalla. ¿Se siente como una decisión? (las llaves ahora son 1 por sector, tope 2).
3. Con ese cuadro abierto, pulsa **Atrás** (Círculo o Esc): se cierra como «Dejarla cerrada», sin tener que bajar hasta esa opción.

## 5. Jefes (5 min, con sonido)
1. Pelea contra CERBERO con una build decente: en cada fase se mueve distinto y antes de cada ataque fuerte hay aviso visual **y sonido**. ¿Se oye el aviso? ¿Se siente justo?
2. Con una build fuerte, debajo de la barra del jefe debe aparecer **«· BLINDAJE»** y la barra se tiñe de azul cuando le metes más daño del que aguanta por segundo; los números de daño salen apagados. Es a propósito (para que no caiga en 5 s). ¿Se entiende?
3. Una ráfaga fuerte no debe saltarse una fase entera.
4. Dinos cuánto tardaste aprox. y si estuviste en peligro.

## 6. Radio pirata (1 min, si aparece el evento)
- Al aceptar la radio pirata cambia la música del resto de la zona (por ahora usa la pista de un final; dinos si quieres otra).

## 7. Voces con ElevenLabs · desde v2.6 (5 min, con audífonos)
La v2.6 añadió 225 líneas con 16 voces diseñadas para el juego. TERMINAL y SISTEMA conservan el texto de consola.
1. Escucha `docs\muestra-voces\muestra_v26_elevenlabs.ogg` (93 s): cinemática de entrada, primer jefe, PROXY, gc, ECO, jefe final y
   finales. Los textos están en `MUESTRA_V26.md` por número.
2. En el juego: empieza una partida nueva en una ranura libre (no la tuya) y mira la cinemática de entrada. La voz suena, el texto se
   escribe al ritmo de la voz y la música baja mientras hablan.
3. Opciones › Sonido: baja «Volumen de las voces» y apaga «Voces habladas». Al apagarlas vuelve el texto con su blip, como antes.
4. Detalles que ya detecté al oír la muestra (se rehacen si te molestan): «Proceso 4.411» suena «cuatro, mil cuatrocientos once», «/dev/null» suena «dev dra nul», y hay un pequeño tropiezo en «en el Núcleo» y «¿Duele?».
5. Responde: **(a)** me quedan bien; **(b)** alguna voz no convence (personaje y línea: se rehace solo esa con el saldo que sobra) o
   **(c)** quitar las voces (el ajuste ya las apaga; también se pueden sacar del build sin costo).

## 8. Desplazamiento reasignado con DualSense · v2.7 (3 min)

1. En **Opciones → Controles: mando**, apunta el ajuste actual de **Apuntar abajo** y asígnalo a stick izquierdo hacia arriba.
2. Desde el menú principal, abre **Créditos → Licencias**. El stick izquierdo hacia arriba debe desplazar el texto hacia abajo. Al soltarlo, el texto se queda quieto.
3. Mientras desplazas, apaga el mando. El texto se debe quedar quieto. Vuelve a conectarlo y prueba el gesto otra vez.
4. Vuelve a **Controles: mando** y repón la asignación que anotaste. Si falló, indica en qué paso y si el mando iba por USB o Bluetooth.
