shader_type canvas_item;
// Sặc khói độc: khói vàng xanh cuộn quanh màn hình, dày ở rìa, giữa vẫn mờ để mặt nạ có ích.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform float level : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 side = abs(UV - 0.5) * 2.0;
	side *= side;
	float border = sqrt(sqrt(dot(side * side, vec2(1.0))));
	vec2 warp = vec2(texture(noise, at * 0.4 + vec2(TIME * 0.03, 0.0)).r, texture(noise, at * 0.4 + vec2(0.4, TIME * 0.025)).r) - 0.5;
	float big = texture(noise, at * 0.45 + warp * 0.5 + vec2(0.0, TIME * 0.03)).r;
	float small = texture(noise, at * 1.3 + warp * 0.7 - vec2(TIME * 0.04, 0.0)).r;
	float smoke = big * 0.7 + small * 0.3;
	// Khói bò từ rìa vào khi level tăng.
	float thick = smoothstep(0.15, 1.0, border * 0.75 + (smoke - 0.5) * 1.1 + level * 0.55 - 0.3);
	vec3 color = mix(vec3(0.2, 0.25, 0.07), vec3(0.68, 0.72, 0.36), smoothstep(0.25, 0.75, smoke));
	COLOR = vec4(color, mix(0.22, 0.9, thick) * level);
}
