shader_type canvas_item;
// Đang cháy: lưỡi lửa liếm lên từ đáy và hai bên màn hình, rìa hầm nóng.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform float level : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float height = 1.0 - UV.y;
	float side = abs(UV.x - 0.5) * 2.0;
	// Nhiễu kéo dọc và trôi lên thành lưỡi lửa.
	float sway = texture(noise, at * 0.8 + vec2(0.0, TIME * 0.25)).r - 0.5;
	float tongue = texture(noise, vec2(at.x * 1.5 + sway * 0.18, at.y * 0.55 + TIME * 0.5)).r - 0.5;
	float lick = texture(noise, vec2(at.x * 3.5 + sway * 0.3, at.y * 1.4 + TIME * 0.95)).r - 0.5;
	float fuel = max(0.62 - height * 2.6, (side - 0.86) * 3.2 - height * 0.55);
	float heat = fuel + tongue * 1.0 + lick * 0.45 - (1.0 - level) * 0.9;

	float flame = smoothstep(0.0, 0.16, heat);
	vec3 color = mix(vec3(0.75, 0.1, 0.01), vec3(1.0, 0.45, 0.05), smoothstep(0.05, 0.35, heat));
	color = mix(color, vec3(1.0, 0.86, 0.42), smoothstep(0.35, 0.8, heat));
	float glow = smoothstep(0.45, 1.3, length(vec2(side, UV.y * 1.1))) * (0.42 + sway * 0.3) * level;
	COLOR = vec4(mix(vec3(0.8, 0.22, 0.03), color, flame), max(flame * 0.9 * smoothstep(0.0, 0.25, level), glow));
}
