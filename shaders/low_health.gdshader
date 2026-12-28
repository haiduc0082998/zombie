shader_type canvas_item;
// Sắp chết: cảnh mờ và nhạt màu, rìa đỏ sẫm. Giữa màn hình rõ hơn rìa để vẫn ngắm được.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// Nhịp tim, 1 ngay lúc đập rồi tắt dần.
uniform float beat : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = smoothstep(0.1, 0.75, length(SCREEN_UV - 0.5));
	float radius = strength * mix(0.0035, 0.014, edge) * (1.0 + beat * 0.35);
	vec2 stretch = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) * radius;
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb;
	for (int i = 0; i < 16; i++) {
		// Rải theo góc vàng để không thấy từng ảnh chồng.
		float angle = float(i) * 2.39996;
		color += textureLod(screen, SCREEN_UV + vec2(cos(angle), sin(angle)) * stretch * sqrt((float(i) + 1.0) / 16.0), 0.0).rgb;
	}
	color /= 17.0;
	color = mix(color, vec3(dot(color, vec3(0.3, 0.59, 0.11))), strength * 0.65);
	color = mix(color, vec3(0.32, 0.0, 0.0), edge * strength * (0.6 + 0.25 * beat));
	COLOR = vec4(color, 1.0);
}
