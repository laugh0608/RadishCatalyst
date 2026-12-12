shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back;

// One texel per actual belt cell. Each graybox in the world shares this map.
uniform sampler2D belts : filter_linear, repeat_disable;
uniform float grid_min;
uniform float belt_height;
uniform vec3 actor;
uniform vec4 site;
uniform vec4 lane;
instance uniform vec3 body_tint;
varying vec3 surface;

void vertex() {
	surface = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Closest distance between the continuation of the eye ray and the upright
// capsule. The ray starts at the shell, so equipment behind the actor is solid.
float actor_cover(vec3 ray) {
	vec3 relative = actor - surface;
	float along = dot(relative.xz, ray.xz) / max(dot(ray.xz, ray.xz), 0.0001);
	float height = clamp(along * ray.y - relative.y, 0.34, 1.16);
	relative.y += height;
	float distance_to_body = length(relative - ray * max(0.0, dot(relative, ray)));
	return 1.0 - smoothstep(0.40, 0.71, distance_to_body);
}

float preview_cover(vec2 point, vec4 bounds) {
	vec2 edge = abs(point - bounds.xy) - bounds.zw;
	return 1.0 - smoothstep(0.0, 0.16, max(edge.x, edge.y));
}

void fragment() {
	vec3 ray = normalize(surface - CAMERA_POSITION_WORLD);
	float reveal = 0.96 * actor_cover(ray);
	if (surface.y > belt_height && ray.y < -0.001) {
		// Continue the camera ray down to the belt plane. Only a fragment
		// between the camera and a protected footprint can fade.
		vec2 point = surface.xz + ray.xz * ((belt_height - surface.y) / ray.y);
		vec2 uv = (point - vec2(grid_min)) / vec2(textureSize(belts, 0));
		float track = smoothstep(0.30, 0.56, texture(belts, uv).r);
		float nearby = 1.0 - smoothstep(5.5, 8.0, distance(point, actor.xz));
		reveal = max(reveal, 0.83 * track * nearby);
		if (site.z > 0.0) {
			reveal = max(reveal, 0.9 * max(preview_cover(point, site), preview_cover(point, lane)));
		}
	}
	ALBEDO = body_tint;
	ROUGHNESS = 0.85;
	ALPHA = 1.0 - reveal;
}
