shader_type canvas_item;
// Sắp chết: cảnh mờ và nhạt màu, máu loang từ mép màn hình vào, mép loang lổ có tia gân.
// Giữa màn hình luôn trống để vẫn ngắm được.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
// Nhiễu liền mép: chỉ đọc ảnh, không tính nhiễu từng điểm để card tích hợp chạy nổi.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// Máu đã loang tới đâu, chạy chậm hơn strength.
uniform float spread : hint_range(0.0, 1.0) = 0.0;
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

	// Tọa độ vuông theo tỉ lệ màn hình để vệt máu không bị kéo dẹt.
	vec2 at = SCREEN_UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 warp = vec2(texture(noise, at * 0.35 + TIME * 0.004).r, texture(noise, at * 0.35 + vec2(0.5, 0.2) - TIME * 0.003).r) - 0.5;
	float blot = texture(noise, at * 0.45 + warp * 0.25).r;
	float grain = texture(noise, at * 1.7 + warp * 0.4).r;
	// Gân: chỗ nhiễu cắt qua mức giữa tạo thành đường mảnh, ngoằn ngoèo.
	float vein = 1.0 - smoothstep(0.0, 0.05, abs(texture(noise, at * 0.7 + warp * 0.5 + 0.37).r - 0.5));

	// 0 ở giữa, 1 ở mép: khung bo góc nên máu bám cả bốn cạnh.
	vec2 side = abs(SCREEN_UV - 0.5) * 2.0;
	side *= side;
	float border = sqrt(sqrt(dot(side * side, vec2(1.0))));
	float reach = border - mix(1.25, 0.8, spread) + beat * 0.025 + (blot - 0.5) * 0.6 + (grain - 0.5) * 0.12;

	float shown = smoothstep(0.0, 0.3, strength);
	float stain = smoothstep(-0.22, 0.12, reach);
	float blood = smoothstep(0.0, 0.07, reach);
	float depth = smoothstep(0.0, 0.45, reach);
	// Quầng thấm nhạt đi trước, gân bò trong quầng, rồi tới lớp máu đặc sẫm dần ra mép.
	color = mix(color, color * vec3(0.75, 0.22, 0.2), stain * 0.75 * shown);
	color = mix(color, vec3(0.3, 0.01, 0.01), vein * stain * (0.55 + 0.35 * beat) * shown);
	vec3 wet = mix(vec3(0.42, 0.015, 0.01), vec3(0.1, 0.0, 0.004), depth);
	wet *= 0.75 + 0.5 * grain + 0.3 * beat;
	color = mix(color, wet, blood * mix(0.72, 0.95, depth) * shown);
	COLOR = vec4(color, 1.0);
}
