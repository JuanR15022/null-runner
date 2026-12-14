class_name DatosEstados
extends RefCounted

## V2.2 (variedad de ataques): números de los estados que sufre NULL, sus contramedidas, los topes de control y cómo se
## ven (color, icono, sonido, pista de la primera vez). La lógica vive en Estados (src/combate/estados.gd); el dibujo en
## DibujoEstados. Los estados de siempre (quemado, lag, corrupto, aturdido) siguen con sus números en DatosCombate.

## Orden en que la HUD los muestra (los de control primero).
const VISIBLES: Array[StringName] = [&"invertido", &"aturdido", &"lag", &"silencio", &"sobrecarga", &"quemado", &"marcado", &"corrupto"]
## Estados de control (paran o tuercen el movimiento): tras cada uno, inmunidad breve y nunca una cadena más larga que CADENA_MAXIMA.
const CONTROL: Array[StringName] = [&"aturdido", &"congelado", &"invertido"]

## Corromper (invierte el movimiento). Preaviso propio antes de invertir; nunca encadenado (inmunidad larga).
const INVERSION_DURACION: float = 1.5
const INVERSION_PREAVISO: float = 0.45
const INVERSION_INMUNIDAD: float = 6.0
## Contramedida: quieto (sin mover el stick) la corrupción se gasta este múltiplo más rápido.
const INVERSION_QUIETO: float = 2.5
## Silenciar (habilidad bloqueada; el ataque básico sigue). Contramedida: golpear a quien te silenció lo corta.
const SILENCIO_DURACION: float = 3.0
## Sobrecarga: la primera descarga carga a NULL; una segunda dentro de la ventana lo aturde un instante.
## Contramedida: golpear a cualquier enemigo descarga a tierra.
const SOBRECARGA_VENTANA: float = 3.0
const SOBRECARGA_ATURDIDO: float = 0.4
## Escarcha (Lag de siempre; la 3.ª carga congela). Contramedida: moverse (forcejear) rompe el hielo este múltiplo más rápido.
const FORCEJEO: float = 2.0
## Marca de rastreo (zona 1): si dura entera, quien te marcó llama un refuerzo. Contramedida: golpearlo la borra.
const MARCA_DURACION: float = 3.5
const MARCA_REFUERZO: StringName = &"escaner"
const MARCA_REFUERZOS_MAX: int = 1
## Quemar: el dash apaga la quemadura (contramedida); duración del Quemado que ponen los ataques nuevos.
const QUEMADO_ATAQUE: float = 2.5

## Topes de control sobre NULL (justicia): duración máxima de un control, inmunidad tras cada uno y cadena máxima seguida.
const CONTROL_MAXIMO: float = 1.5
const INMUNIDAD_CONTROL: float = 1.5
const CADENA_MAXIMA: float = 2.0
## Accesibilidad: con el modo asistido o «reducir destellos» los estados duran esta fracción.
const ACCESIBLE_FACTOR: float = 0.6

## Color propio de cada estado (telegrafía, anillo sobre NULL y texto de la HUD). Nunca va solo: lleva forma e icono.
const COLORES: Dictionary[StringName, Color] = {
	&"quemado": Color("#ff9a3c"), &"lag": Color("#7cc4ff"), &"corrupto": Color("#c77dff"), &"aturdido": Color("#ffd23c"),
	&"invertido": Color("#ff4fd8"), &"silencio": Color("#b8c4e0"), &"sobrecarga": Color("#fff36b"), &"marcado": Color("#ff3b5c"),
	&"congelado": Color("#aee2ff"),
}
## Icono de la HUD (los nuevos reutilizan los de siempre; el nombre y la forma los distinguen).
const ICONOS: Dictionary[StringName, StringName] = {
	&"quemado": &"quemado", &"lag": &"lag", &"corrupto": &"corrupto", &"aturdido": &"aturdido",
	&"invertido": &"corrupto", &"silencio": &"aturdido", &"sobrecarga": &"aturdido", &"marcado": &"corrupto",
	&"congelado": &"lag",
}
## Sonido del aviso de un ataque que aplica el estado (se oye al empezar la telegrafía).
const SONIDOS: Dictionary[StringName, StringName] = {
	&"quemado": &"fuego", &"lag": &"hielo", &"invertido": &"corrupcion", &"silencio": &"sello", &"sobrecarga": &"rayo",
	&"marcado": &"enemigo_aviso", &"corrupto": &"corrupcion", &"aturdido": &"golpe_critico",
}
## Pista que sale la primera vez que te lo aplican (cartel de la HUD; se recuerda en la historia).
const PISTAS: Dictionary[StringName, String] = {
	&"quemado": "PISTA_ESTADO_QUEMADO", &"lag": "PISTA_ESTADO_LAG", &"invertido": "PISTA_ESTADO_INVERTIDO",
	&"silencio": "PISTA_ESTADO_SILENCIO", &"sobrecarga": "PISTA_ESTADO_SOBRECARGA", &"marcado": "PISTA_ESTADO_MARCADO",
}
## Clave de la historia donde se guardan las pistas ya vistas (aditiva: si falta, ninguna vista).
const HISTORIA_PISTAS: String = "pistas_estado"
## Dibujo sobre NULL: radio del anillo y grosor.
const ANILLO_RADIO: float = 12.0
const ANILLO_GROSOR: float = 1.5
## Glifo de estado sobre la telegrafía (px).
const GLIFO: float = 5.0
