shader_type canvas_item;

// V2.2 (accesibilidad): filtro de corrección para daltonismo (daltonización clásica, Fidaner y otros): simula cómo ve
// la pantalla una persona con protanopia, deuteranopia o tritanopia y pasa la información perdida a los canales que sí
// distingue. Solo corre con el ajuste encendido (la capa se oculta con modo 0).

uniform sampler2D pantalla : hint_screen_texture, filter_nearest, repeat_disable;
uniform int modo = 0;
uniform float fuerza : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 color = texture(pantalla, SCREEN_UV).rgb;
	if (modo == 0) {
		COLOR = vec4(color, 1.0);
	} else {
		float l = 17.8824 * color.r + 43.5161 * color.g + 4.11935 * color.b;
		float m = 3.45565 * color.r + 27.1554 * color.g + 3.86714 * color.b;
		float s = 0.0299566 * color.r + 0.184309 * color.g + 1.46709 * color.b;
		float l2 = l;
		float m2 = m;
		float s2 = s;
		if (modo == 1) {
			l2 = 2.02344 * m - 2.52581 * s;
		} else if (modo == 2) {
			m2 = 0.494207 * l + 1.24827 * s;
		} else {
			s2 = -0.395913 * l + 0.801109 * m;
		}
		vec3 simulado = vec3(
			0.0809444479 * l2 - 0.130504409 * m2 + 0.116721066 * s2,
			-0.0102485335 * l2 + 0.0540193266 * m2 - 0.113614708 * s2,
			-0.000365296938 * l2 - 0.00412161469 * m2 + 0.693511405 * s2);
		vec3 error = color - simulado;
		vec3 correccion = vec3(0.0, 0.7 * error.r + error.g, 0.7 * error.r + error.b);
		// Sin tope por arriba: el 2D va en HDR y los brillos por encima de 1 se conservan.
		COLOR = vec4(max(color + correccion * fuerza, vec3(0.0)), 1.0);
	}
}
