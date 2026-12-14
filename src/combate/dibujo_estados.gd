class_name DibujoEstados
extends RefCounted

## V2.2 (variedad de ataques): forma propia de cada estado (nunca solo color). La usan el anillo sobre NULL, las
## telegrafías de enemigos y jefes y los peligros. Todo es dibujo de CanvasItem: en headless no hace nada visible.


## ¿Hay que evitar parpadeos? (Accesibilidad: reducir destellos).
static func sin_parpadeo() -> bool:
	return bool(Ajustes.valores.get("reducir_destellos", false))


## Alfa de un aviso que late (fijo con reducir destellos; por debajo de 3 Hz en cualquier caso).
static func latido(reloj: float) -> float:
	if sin_parpadeo():
		return 0.9
	return 0.55 + 0.4 * absf(sin(reloj * PI * 2.0))


static func color(id: StringName) -> Color:
	return DatosEstados.COLORES.get(id, Paleta.ENEMIGO)


## Glifo del estado `id` centrado en `centro` (lado ~2·tam).
static func glifo(nodo: CanvasItem, id: StringName, centro: Vector2, tam: float, tinta: Color) -> void:
	match id:
		&"lag", &"congelado":
			# Copo: tres trazos cruzados.
			for i: int in range(3):
				var eje: Vector2 = Vector2.from_angle(PI * i / 3.0) * tam
				nodo.draw_line(centro - eje, centro + eje, tinta, 1.2)
		&"quemado":
			# Llama: triángulo con la punta arriba.
			nodo.draw_polyline(PackedVector2Array([centro + Vector2(-tam * 0.7, tam), centro + Vector2(0, -tam), centro + Vector2(tam * 0.7, tam), centro + Vector2(-tam * 0.7, tam)]), tinta, 1.2)
		&"invertido":
			# Dos flechas opuestas (⇄).
			var arriba: float = -tam * 0.4
			var abajo: float = tam * 0.4
			nodo.draw_line(centro + Vector2(-tam, arriba), centro + Vector2(tam, arriba), tinta, 1.2)
			nodo.draw_line(centro + Vector2(tam, arriba), centro + Vector2(tam * 0.5, arriba - tam * 0.4), tinta, 1.2)
			nodo.draw_line(centro + Vector2(tam, abajo), centro + Vector2(-tam, abajo), tinta, 1.2)
			nodo.draw_line(centro + Vector2(-tam, abajo), centro + Vector2(-tam * 0.5, abajo + tam * 0.4), tinta, 1.2)
		&"silencio":
			# Círculo tachado.
			nodo.draw_arc(centro, tam, 0.0, TAU, 16, tinta, 1.2)
			nodo.draw_line(centro + Vector2(-tam, tam) * 0.7, centro + Vector2(tam, -tam) * 0.7, tinta, 1.2)
		&"sobrecarga":
			# Rayo en zigzag.
			nodo.draw_polyline(PackedVector2Array([centro + Vector2(tam * 0.3, -tam), centro + Vector2(-tam * 0.4, 0), centro + Vector2(tam * 0.4, 0), centro + Vector2(-tam * 0.3, tam)]), tinta, 1.4)
		&"marcado":
			# Mira: círculo y cuatro marcas.
			nodo.draw_arc(centro, tam * 0.7, 0.0, TAU, 16, tinta, 1.0)
			for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				nodo.draw_line(centro + eje * tam * 0.4, centro + eje * tam * 1.1, tinta, 1.0)
		_:
			nodo.draw_circle(centro, tam * 0.5, tinta)


## Sobre NULL: un anillo con el glifo de cada estado nuevo activo (los de siempre ya tiñen la Figura) y, durante el
## preaviso de la corrupción, un anillo que late (fijo con reducir destellos).
static func sobre_jugador(nodo: CanvasItem, estados: Estados) -> void:
	var activos: Array[StringName] = estados.activos()
	if activos.is_empty():
		return
	var reloj: float = Time.get_ticks_msec() / 1000.0
	if estados.previo_inversion():
		nodo.draw_arc(Vector2.ZERO, DatosEstados.ANILLO_RADIO + 3.0, 0.0, TAU, 24, Color(color(&"invertido"), latido(reloj)), 2.0)
	var dibujados: int = 0
	for id: StringName in activos:
		if id in [&"corrupto", &"aturdido"]:
			continue
		var tinta: Color = color(id)
		var angulo: float = -PI * 0.5 + (dibujados - (activos.size() - 1) * 0.5) * 0.7
		var punto: Vector2 = Vector2.from_angle(angulo) * (DatosEstados.ANILLO_RADIO + 6.0)
		glifo(nodo, id, punto, 3.5, tinta)
		dibujados += 1
	if estados.invertido() or estados.congelado():
		nodo.draw_arc(Vector2.ZERO, DatosEstados.ANILLO_RADIO, 0.0, TAU, 24, Color(color(&"invertido" if estados.invertido() else &"congelado"), 0.8), DatosEstados.ANILLO_GROSOR)


## Marca del estado sobre una telegrafía (en el punto dado), en su color.
static func sello(nodo: CanvasItem, id: StringName, centro: Vector2, alfa: float) -> void:
	if id == &"":
		return
	glifo(nodo, id, centro, DatosEstados.GLIFO, Color(color(id), alfa))
