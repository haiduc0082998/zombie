shader_type spatial;
// Bề mặt nhà cửa và đồ đạc: gạch lộ sau vữa bong, tôn sóng, ván gỗ, ngói, kính. Vẽ bằng công thức nên không cần ảnh.
// Alpha của màu đỉnh nói chất liệu (xem Kit.LOOK_*): 1 trơn, 0.9 vân gỗ, 0.8 vữa gạch, 0.7 thép sơn, 0.6 tôn,
// 0.5 vải, 0.4 ván, 0.2 ngói, 0 kính.
render_mode cull_back;

varying vec3 spot;
varying flat vec3 face;
varying flat float look;

void vertex() {
	spot = VERTEX;
	face = NORMAL;
	look = COLOR.a;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec3 color = COLOR.rgb;
	float rough = 0.95;
	float metal = 0.0;
	if (look < 0.95) {
		vec3 side = abs(face);
		vec2 uv = side.x > side.z ? spot.zy : spot.xy;
		bool is_flat = side.y > 0.9;
		// Chi tiết nhỏ mờ dần theo khoảng cách và góc nhìn xiên để không lấp lánh.
		float near = (1.0 - smoothstep(9.0, 32.0, -VERTEX.z)) * smoothstep(0.04, 0.22, abs(dot(NORMAL, VIEW)));
		if (look > 0.85) {
			// Vân gỗ chạy dọc mặt đứng và dọc bề dài mặt bàn.
			vec2 grain = is_flat ? spot.zx : uv;
			float bend = noise(grain * vec2(3.0, 1.1)) * 0.5;
			float line = noise(vec2((grain.x + bend * 0.12) * 46.0, grain.y * 2.2));
			color *= 1.0 + near * (0.26 * (line - 0.5) + 0.18 * (bend - 0.25));
			rough = 0.72;
		} else if (look > 0.75) {
			if (!is_flat) {
				vec2 grid = uv / vec2(0.26, 0.09);
				float shift = 0.5 * mod(floor(grid.y), 2.0);
				grid.x += shift;
				// Lớp vữa bong theo từng viên gạch nên mép mảng lởm chởm, không tròn như vết loang.
				vec2 at = mix(uv, (floor(grid) + 0.5 - vec2(shift, 0.0)) * vec2(0.26, 0.09), near);
				float big = noise(at * 0.45 + 7.0) * 0.55 + noise(at * 1.3) * 0.3 + noise(at * 4.3 + 3.0) * 0.15
						+ 0.1 * (1.0 - smoothstep(0.0, 0.9, spot.y));
				float bare = smoothstep(0.68, 0.69, big);
				vec2 inside = fract(grid);
				float mortar = max(step(inside.x, 0.06), step(inside.y, 0.14)) * near;
				vec3 brick = vec3(0.27, 0.115, 0.075) * (0.75 + 0.5 * hash(floor(grid)) * near + 0.25 * (1.0 - near));
				brick = mix(brick, vec3(0.27, 0.25, 0.21), mortar);
				float edge = smoothstep(0.645, 0.68, big) * (1.0 - bare);
				color *= 0.9 + 0.16 * noise(uv * 3.1) - 0.2 * edge;
				// Vệt nước mưa chảy dọc và chân tường ẩm.
				color *= 1.0 - 0.22 * smoothstep(0.55, 0.9, noise(vec2(uv.x * 4.0, uv.y * 0.35)));
				color *= mix(0.72, 1.0, smoothstep(0.0, 0.8, spot.y));
				color = mix(color, brick, bare);
			}
		} else if (look > 0.65) {
			// Thép sơn: loang nhẹ, trầy ở vài chỗ.
			vec2 flat_uv = is_flat ? spot.xz : uv;
			float worn = smoothstep(0.76, 0.84, noise(flat_uv * 9.0) * 0.6 + noise(flat_uv * vec2(70.0, 26.0)) * 0.4);
			color *= 0.93 + 0.14 * noise(flat_uv * 4.0);
			color = mix(color, color * 0.72, worn * near);
			rough = 0.42;
			metal = 0.35;
		} else if (look > 0.55) {
			float wave = sin(uv.x * TAU / 0.24);
			color *= 1.0 + 0.2 * wave * near;
			float rust = smoothstep(0.6, 0.78, noise(uv * vec2(1.6, 0.5)) * 0.7 + noise(uv * 5.0) * 0.3);
			color = mix(color, vec3(0.16, 0.06, 0.025), rust * 0.75);
			rough = 0.6;
			metal = 0.25 * (1.0 - rust);
		} else if (look > 0.45) {
			// Vải: sợi dệt mảnh, sờn không đều.
			vec2 thread = (is_flat ? spot.xz : uv) * 420.0;
			float close = near * (1.0 - smoothstep(1.2, 4.0, -VERTEX.z));
			color *= 0.9 + 0.2 * noise((is_flat ? spot.xz : uv) * 6.0) + 0.09 * close * sin(thread.x) * sin(thread.y);
			rough = 1.0;
		} else if (look > 0.3) {
			float board = floor(uv.y / 0.19);
			float seam = step(fract(uv.y / 0.19), 0.09) * near;
			color *= (0.82 + 0.34 * hash(vec2(board, floor(uv.x / 2.3 + hash(vec2(board, 3.0)) * 5.0)))) * (1.0 - 0.6 * seam);
			color *= 0.92 + 0.16 * noise(vec2(uv.x * 2.0, uv.y * 40.0)) * near;
		} else if (look > 0.1) {
			// Ngói xếp hàng so le theo chiều dốc.
			vec2 tile = side.x > side.z ? vec2(spot.z, spot.x / max(side.y, 0.3)) : vec2(spot.x, spot.z / max(side.y, 0.3));
			tile.y = abs(tile.y);
			tile /= vec2(0.3, 0.34);
			tile.x += 0.5 * mod(floor(tile.y), 2.0);
			float tone = hash(floor(tile));
			color *= 0.8 + 0.4 * tone * near + 0.2 * (1.0 - near);
			color *= 1.0 - 0.45 * near * max(smoothstep(0.86, 1.0, fract(tile.y)), step(fract(tile.x), 0.06));
			color = mix(color, vec3(0.06, 0.1, 0.03), 0.6 * smoothstep(0.62, 0.8, noise(tile * 0.35)));
		} else if (!is_flat) {
			// Kính: mỗi ô một sắc, vài ô vỡ tối om, nhìn xiên thì ánh màu trời.
			vec2 pane = vec2(floor(uv.x / 1.35), floor(uv.y / 1.6));
			float chance = hash(pane + face.xz * 17.0);
			color *= 0.7 + 0.65 * hash(pane * 1.7 + 4.0);
			float broken = step(0.88, chance);
			float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
			vec3 sky = mix(vec3(0.42, 0.34, 0.27), vec3(0.2, 0.3, 0.42), clamp(uv.y * 0.03, 0.0, 1.0));
			color = mix(mix(color, sky, 0.12 + 0.45 * slant), vec3(0.012), broken * 0.85);
			rough = mix(0.16, 0.9, broken);
			metal = 0.35 * (1.0 - broken);
		}
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metal;
}
