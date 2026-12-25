shader_type spatial;
// Cỏ đung đưa theo gió: đỉnh càng cao càng lệch nhiều. Màu lấy từ đỉnh.
render_mode cull_back, specular_disabled, shadows_disabled;

uniform float strength = 0.16;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 1.7 + world.x * 0.6 + world.z * 0.4) + 0.4 * sin(TIME * 4.1 + world.x * 2.3);
	VERTEX.xz += vec2(wave, wave * 0.5) * strength * max(VERTEX.y - 0.05, 0.0);
	// Giống vertex_color_is_srgb của vật liệu chuẩn; đổi thừa thì cỏ tối đen so với mặt đất.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
