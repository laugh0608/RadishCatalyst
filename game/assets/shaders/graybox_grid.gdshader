shader_type spatial;
render_mode unshaded;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 grid = abs(fract(world_pos.xz) - 0.5);
	float line = step(0.47, max(grid.x, grid.y));
	ALBEDO = mix(vec3(0.09, 0.10, 0.12), vec3(0.17, 0.19, 0.22), line);
}
