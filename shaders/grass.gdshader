shader_type spatial;
// Cỏ đung đưa theo gió: đỉnh càng cao càng lệch nhiều. Màu lấy từ đỉnh.
render_mode cull_back, specular_disabled, shadows_disabled;

uniform float strength = 0.16;
// Hướng (x, z) từ tâm bản đồ về phía sa mạc; City đặt lúc vào game. Chỉ đổi màu cỏ trong thành phố,
// cỏ các vùng ngoài đã có màu riêng.
uniform vec2 desert = vec2(0.0);
const float CITY_EDGE = 86.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 1.7 + world.x * 0.6 + world.z * 0.4) + 0.4 * sin(TIME * 4.1 + world.x * 2.3);
	VERTEX.xz += vec2(wave, wave * 0.5) * strength * max(VERTEX.y - 0.05, 0.0);
	if (max(abs(world.x), abs(world.z)) < CITY_EDGE) {
		float dry = smoothstep(-14.0, 14.0, dot(world.xz, desert));
		float light = dot(COLOR.rgb, vec3(0.3, 0.6, 0.1));
		COLOR.rgb = mix(COLOR.rgb * vec3(0.82, 1.06, 0.8), light * vec3(1.65, 1.32, 0.72), dry);
		VERTEX.y *= mix(1.15, 0.75, dry);
	}
	// Giống vertex_color_is_srgb của vật liệu chuẩn; đổi thừa thì cỏ tối đen so với mặt đất.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
