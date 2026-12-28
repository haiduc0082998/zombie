shader_type spatial;
// Như solid.gdshader, thêm: đỉnh có UV.x = 1 là mắt, con trăng máu đổi màu mắt và ám đỏ cả người.
render_mode cull_back;

uniform vec4 eye_color : source_color = vec4(0.0);
uniform vec4 stain : source_color = vec4(0.0);

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
}

void fragment() {
	float is_eye = step(0.5, UV.x);
	vec3 color = mix(COLOR.rgb, eye_color.rgb, is_eye * eye_color.a);
	color = mix(color, color * stain.rgb * 2.0, stain.a * (1.0 - is_eye));
	float glow = 1.0 - smoothstep(0.1, 0.3, COLOR.a);
	float shine = clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0) * (1.0 - glow);
	ALBEDO = color * (1.0 - glow);
	EMISSION = color * glow * (1.0 + is_eye * eye_color.a);
	METALLIC = shine * 0.35;
	ROUGHNESS = mix(0.9, 0.42, shine);
}
