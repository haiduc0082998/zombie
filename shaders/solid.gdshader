shader_type spatial;
// Vật liệu chung cho súng, đồ vật và nhân vật: màu lấy từ đỉnh nên cả món chỉ tốn một lượt vẽ.
// Alpha của màu đỉnh nói chất liệu: 1 = nhám, 0.5 = kim loại, 0 = tự phát sáng (xem MeshMerger).
render_mode cull_back;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	}
}

void fragment() {
	float glow = 1.0 - smoothstep(0.1, 0.3, COLOR.a);
	float shine = clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0) * (1.0 - glow);
	ALBEDO = COLOR.rgb * (1.0 - glow);
	EMISSION = COLOR.rgb * glow;
	METALLIC = shine * 0.35;
	ROUGHNESS = mix(0.95, 0.42, shine);
}
