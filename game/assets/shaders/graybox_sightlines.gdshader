shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, shadows_disabled, fog_disabled;

// Second pass on the actor only. Compare linear view-space depths so that
// neither zoom nor the clear value of the depth buffer changes the cutoff.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;

void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec4 scene = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float gap = scene.z / scene.w - VERTEX.z;
	if (gap < 0.045) {
		discard;
	}
	// A pale rim and a lightly tinted interior leave the wall underneath intact.
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float rim = 1.0 - smoothstep(0.39, 0.57, facing);
	ALBEDO = mix(vec3(0.08, 0.23, 0.32), vec3(0.76, 1.0, 1.0), rim);
	ALPHA = mix(0.28, 0.97, rim) * smoothstep(0.045, 0.12, gap);
}
