shader_type canvas_item;

// Sprite de entidad (fase 4): destello de golpe, contorno de élite (dorado), disolución en píxeles al morir,
// camuflaje del Rootkit, tinte por estado (quemado / lag / corrupto) y emisión de los acentos rojo/naranja
// (fase 4B: multiplica esos píxeles para que pasen del umbral del glow). Todo a 0 = sprite sin tocar.
// V2-4: skin de NULL (paleta). El cuerpo (píxeles poco saturados) pasa de skin_sombra a skin_cuerpo según su brillo; el
// acento (cian del visor y el circuito) pasa a skin_acento ×skin_hdr; el contorno (casi negro) no cambia. skin_alfa la
// vuelve translúcida, skin_glitch desfasa los canales R y B a ratos (0 si «Glitch y destellos» está apagado) y skin_ciclo
// gira el tono despacio. Se aplica antes que el tinte, el destello, el camuflaje y la disolución (siguen funcionando).

uniform float destello : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_destello : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float contorno : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_contorno : source_color = vec4(1.0, 0.824, 0.235, 1.0);
uniform float disolver : hint_range(0.0, 1.0) = 0.0;
uniform float bloque = 2.0;
uniform vec4 color_borde : source_color = vec4(0.161, 0.941, 1.0, 1.0);
uniform float camuflaje : hint_range(0.0, 1.0) = 0.0;
uniform float camuflaje_alfa = 0.32;
uniform vec4 tinte : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tinte_fuerza : hint_range(0.0, 1.0) = 0.0;
uniform float emision = 0.0;
uniform float skin_activa = 0.0;
uniform float skin_cuerpo_activo = 0.0;
uniform vec4 skin_cuerpo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 skin_sombra : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 skin_acento : source_color = vec4(0.161, 0.941, 1.0, 1.0);
uniform float skin_alfa = 1.0;
uniform float skin_hdr = 1.0;
uniform float skin_glitch = 0.0;
uniform float skin_ciclo = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 rotar_tono(vec3 c, float angulo) {
	const vec3 k = vec3(0.57735);
	float coseno = cos(angulo);
	return c * coseno + cross(k, c) * sin(angulo) + k * dot(k, c) * (1.0 - coseno);
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	if (skin_glitch > 0.0) {
		float salto = step(0.82, fract(sin(floor(TIME * 7.0) * 12.9898) * 43758.5453));
		vec2 desfase = vec2(TEXTURE_PIXEL_SIZE.x * skin_glitch * salto, 0.0);
		vec4 rojo = texture(TEXTURE, UV + desfase);
		vec4 azul = texture(TEXTURE, UV - desfase);
		color = vec4(rojo.r, color.g, azul.b, max(color.a, max(rojo.a, azul.a) * 0.8));
	}
	if (skin_activa > 0.0 && color.a > 0.0) {
		float maximo = max(color.r, max(color.g, color.b));
		float minimo = min(color.r, min(color.g, color.b));
		float brillo = dot(color.rgb, vec3(0.299, 0.587, 0.114));
		vec3 nuevo = color.rgb;
		if (maximo > 0.09) {
			bool acento = (maximo - minimo) > 0.3 && color.b > color.r * 1.3 && color.g > color.r * 1.2;
			if (acento) {
				nuevo = skin_acento.rgb * (0.45 + brillo * 0.75) * skin_hdr;
			} else {
				nuevo = mix(color.rgb, mix(skin_sombra.rgb, skin_cuerpo.rgb, clamp(brillo * 1.7, 0.0, 1.0)), skin_cuerpo_activo);
			}
		}
		if (skin_ciclo > 0.0) {
			nuevo = rotar_tono(nuevo, TIME * skin_ciclo * 6.2831853);
		}
		color.rgb = mix(color.rgb, nuevo, skin_activa);
		color.a *= mix(1.0, skin_alfa, skin_activa);
	}
	if (contorno > 0.0 && color.a < 0.1) {
		float vecinos = texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a
			+ texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a
			+ texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		if (vecinos > 0.1) {
			color = vec4(color_contorno.rgb * 1.6, contorno);
		}
	}
	if (emision > 0.0) {
		float saturacion = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
		float acento = step(color.b * 1.6, color.r) * step(0.25, saturacion);
		color.rgb += color.rgb * emision * acento;
	}
	color.rgb = mix(color.rgb, tinte.rgb, tinte_fuerza * color.a);
	color.rgb = mix(color.rgb, color_destello.rgb * 2.0, destello);
	if (camuflaje > 0.0) {
		float onda = sin(UV.y / TEXTURE_PIXEL_SIZE.y * 0.8 + TIME * 9.0) * 0.5 + 0.5;
		color.a *= mix(1.0, camuflaje_alfa * (0.7 + 0.3 * onda), camuflaje);
		color.rgb = mix(color.rgb, vec3(0.16, 0.94, 1.0), camuflaje * 0.35);
	}
	if (disolver > 0.0) {
		float ruido = azar(floor(UV / TEXTURE_PIXEL_SIZE / bloque));
		if (ruido < disolver) {
			discard;
		}
		if (ruido < disolver + 0.08) {
			color.rgb = color_borde.rgb * 2.0;
		}
	}
	COLOR = color * COLOR;
}
