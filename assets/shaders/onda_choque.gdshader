shader_type canvas_item;

// Distorsión de onda de choque (fase 4): un anillo que se expande desde `centro` (UV de pantalla) y desplaza la imagen.

uniform sampler2D pantalla : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 centro = vec2(0.5, 0.5);
uniform float progreso : hint_range(0.0, 1.0) = 0.0;
uniform float fuerza = 0.035;
uniform float radio = 0.35;
uniform float grosor = 0.06;
uniform float aspecto = 1.7778;
// V2.2: solo con HDR 2D (Forward+) la pantalla llega en lineal; en el renderizador de compatibilidad ya llega en sRGB.
uniform bool codificar = true;

void fragment() {
	vec2 diferencia = SCREEN_UV - centro;
	diferencia.x *= aspecto;
	float distancia = length(diferencia);
	float borde = progreso * radio;
	float anillo = 1.0 - smoothstep(0.0, grosor, abs(distancia - borde));
	vec2 desplazamiento = distancia > 0.0 ? normalize(diferencia) * anillo * fuerza * (1.0 - progreso) : vec2(0.0);
	desplazamiento.x /= aspecto;
	vec4 leido = texture(pantalla, SCREEN_UV - desplazamiento);
	// HDR 2D: la pantalla llega en lineal y la salida se vuelve a linealizar; se devuelve en sRGB (igual que pantalla.gdshader).
	if (codificar) {
		leido.rgb = mix(leido.rgb * 12.92, 1.055 * pow(max(leido.rgb, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, leido.rgb));
	}
	COLOR = leido;
}
