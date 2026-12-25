shader_type spatial;
// Mặt đường và vỉa hè thành phố: nửa sa mạc bị cát phủ, nửa đồng bằng mọc cỏ rêu. Màu nền lấy từ đỉnh.
render_mode cull_back, specular_disabled;

// Hướng (x, z) từ tâm bản đồ về phía sa mạc; City đặt lúc vào game.
uniform vec2 desert = vec2(0.0);
uniform vec3 sand = vec3(0.68, 0.55, 0.36);
uniform vec3 moss = vec3(0.33, 0.41, 0.19);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 part = smoothstep(0.0, 1.0, fract(point));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	float wide = noise(world.xz * 0.16);
	float fine = noise(world.xz * 0.9);
	float dry = smoothstep(-14.0, 14.0, dot(world.xz, desert) + (wide - 0.5) * 30.0);
	vec3 earth = mix(moss, sand, dry) * (0.88 + 0.2 * fine);
	if (!OUTPUT_IS_SRGB) {
		earth = pow(earth, vec3(2.2));
	}
	float amount = wide * 0.7 + fine * 0.3;
	ALBEDO = mix(COLOR.rgb, earth, smoothstep(mix(0.56, 0.4, dry), mix(0.72, 0.66, dry), amount));
	ROUGHNESS = 1.0;
}
