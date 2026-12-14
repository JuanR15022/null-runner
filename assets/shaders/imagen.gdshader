shader_type canvas_item;

// V2.2: brillo y gamma de la imagen final (Opciones > Pantalla), por encima de todo (mundo, HUD y menús). Con los
// valores neutros la capa no existe: el aspecto de serie no cambia y no cuesta nada.

uniform sampler2D pantalla : hint_screen_texture, filter_nearest, repeat_disable;
uniform float brillo = 1.0;
uniform float gamma = 1.0;
// HDR 2D: la textura de pantalla llega en lineal y lo que escribe el shader se vuelve a linealizar; se trabaja en sRGB
// (igual que pantalla.gdshader). Sin HDR (lineal = false) la pantalla ya llega en sRGB.
uniform bool lineal = true;

void fragment() {
	vec3 color = texture(pantalla, SCREEN_UV).rgb;
	if (lineal) {
		color = mix(color * 12.92, 1.055 * pow(max(color, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, color));
	}
	color = pow(max(color, vec3(0.0)), vec3(1.0 / max(gamma, 0.01))) * brillo;
	if (lineal) {
		// Pulido v2.2: esta capa va por encima de todo y lo que escribe ya no se vuelve a linealizar: se devuelve en
		// lineal (antes, con cualquier brillo o gamma no neutros, toda la imagen salía lavada).
		color = mix(color / 12.92, pow((max(color, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(0.04045, color));
	}
	COLOR = vec4(color, 1.0);
}
