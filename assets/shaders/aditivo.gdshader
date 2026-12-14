shader_type canvas_item;
render_mode blend_add;

// Balas y chispas: mezcla aditiva con color HDR (brillan con el glow sin gastar una luz real).

uniform float brillo = 1.8;

void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(color.rgb * brillo, color.a);
}
