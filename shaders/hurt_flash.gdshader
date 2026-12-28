shader_type canvas_item;
// Bị đánh trúng: máu văng lên rìa màn hình, chảy xuống một chút rồi tan. Giữa màn hình luôn trống.

uniform sampler2D noise : repeat_enable, filter_linear;
// 0 lúc vừa trúng, 1 lúc tan hết.
uniform float age : hint_range(0.0, 1.0) = 1.0;
// Đổi mỗi cú đánh để vệt máu không lặp lại.
uniform vec2 seed = vec2(0.0);

vec3 hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

// Giọt máu rải theo ô lưới, càng gần rìa càng nhiều và càng to.
float drops(vec2 at, float scale, float border, float wobble) {
	vec2 grid = at * scale + seed * 91.0;
	vec3 dice = hash(floor(grid));
	float size = 0.3 * dice.z * smoothstep(0.55, 1.05, border + (dice.x - 0.5) * 0.3);
	vec2 off = fract(grid) - mix(vec2(0.35), vec2(0.65), dice.xy);
	return smoothstep(0.0, 0.05, size - length(off) - wobble * 0.12);
}

void fragment() {
	vec2 at = UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 side = abs(UV - 0.5) * 2.0;
	side *= side;
	float border = sqrt(sqrt(dot(side * side, vec2(1.0))));

	// Máu chảy: đọc nhiễu cao dần lên nên hình trôi xuống.
	vec2 run = at - vec2(0.0, age * 0.035);
	float grain = texture(noise, run * 1.9 + seed).r - 0.5;
	float blot = texture(noise, run * vec2(0.8, 0.6) + seed + grain * 0.06).r - 0.5;

	// Văng bung ra rất nhanh, sau đó co dần về rìa.
	float burst = smoothstep(0.0, 0.08, age);
	float reach = border - mix(1.2, 0.98, burst) - age * 0.12 + blot * 0.95 + grain * 0.15;
	float splash = smoothstep(0.0, 0.05, reach);
	float spots = max(drops(run, 7.0, border, grain), drops(run + 0.37, 17.0, border, grain)) * burst;
	float blood = max(splash, spots);

	float depth = smoothstep(0.0, 0.4, reach);
	vec3 color = mix(vec3(0.5, 0.02, 0.012), vec3(0.16, 0.0, 0.005), depth) * (1.0 + grain * 0.7);
	float fade = 1.0 - smoothstep(0.3, 1.0, age);
	// Quầng đỏ chớp nhanh ở rìa để vẫn cảm thấy cú đánh ngay lập tức.
	float glow = smoothstep(0.35, 1.2, border) * 0.55 * (1.0 - smoothstep(0.0, 0.45, age));
	COLOR = vec4(mix(vec3(0.55, 0.0, 0.0), color, blood), max(blood * 0.88 * fade, glow));
}
