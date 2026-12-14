shader_type canvas_item;

// Efectos de pantalla (fase 4): glitch (daño, transiciones, fases de jefe; ≤ 0,25 s), aberración cromática breve
// en impactos fuertes y viñeta con líneas de escaneo suaves. Se desactiva entero con el ajuste efectos_pantalla.

uniform sampler2D pantalla : hint_screen_texture, filter_nearest, repeat_disable;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float aberracion = 0.0;
uniform float vineta : hint_range(0.0, 1.0) = 0.32;
uniform float lineas : hint_range(0.0, 1.0) = 0.06;
uniform float semilla = 0.0;
uniform float desaturacion : hint_range(0.0, 1.0) = 0.0;
uniform float desenfoque : hint_range(0.0, 1.0) = 0.0;
// V2.2: en el renderizador de compatibilidad no hay HDR 2D: la pantalla ya llega en sRGB y no se convierte (si no,
// la imagen salía lavada).
uniform bool codificar = true;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (glitch > 0.0) {
		float banda = floor(uv.y * 24.0);
		float salto = azar(vec2(banda, floor(semilla * 30.0)));
		if (salto < glitch * 0.6) {
			uv.x += (azar(vec2(banda, semilla)) - 0.5) * 0.06 * glitch;
		}
	}
	float separacion = aberracion + glitch * 0.006;
	vec3 color;
	color.r = texture(pantalla, uv + vec2(separacion, 0.0)).r;
	color.g = texture(pantalla, uv).g;
	color.b = texture(pantalla, uv - vec2(separacion, 0.0)).b;
	if (desenfoque > 0.0) {
		vec2 radio = SCREEN_PIXEL_SIZE * 2.5 * desenfoque;
		vec3 suma = color;
		suma += texture(pantalla, uv + vec2(radio.x, 0.0)).rgb;
		suma += texture(pantalla, uv - vec2(radio.x, 0.0)).rgb;
		suma += texture(pantalla, uv + vec2(0.0, radio.y)).rgb;
		suma += texture(pantalla, uv - vec2(0.0, radio.y)).rgb;
		color = mix(color, suma * 0.2, desenfoque) * mix(1.0, 0.72, desenfoque);
	}
	if (desaturacion > 0.0) {
		float gris = dot(color, vec3(0.299, 0.587, 0.114));
		vec3 frio = vec3(gris * 0.92, gris * 0.96, gris * 1.04);
		color = mix(color, frio, desaturacion);
	}
	// Con HDR 2D la textura de pantalla llega en lineal y el motor vuelve a linealizar lo que escribe este shader:
	// sin esta conversión a sRGB todo el mundo salía oscuro y saturado (visto en capturas reales, 23 nov).
	if (codificar) {
		color = mix(color * 12.92, 1.055 * pow(max(color, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, color));
	}
	float linea = 1.0 - lineas * (0.5 + 0.5 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 3.14159));
	vec2 centro = SCREEN_UV - 0.5;
	float sombra = 1.0 - vineta * smoothstep(0.35, 0.85, length(centro) * 1.25);
	COLOR = vec4(color * linea * sombra, 1.0);
}
