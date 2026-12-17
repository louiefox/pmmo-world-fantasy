shader_type spatial;
render_mode specular_disabled;

uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform sampler2D fire_centers : repeat_disable, filter_nearest;
uniform int fire_count;
varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	float broad = texture(patches, ground / 90.0).r;
	float detail = texture(patches, ground / 15.0).r;
	float grit = texture(patches, ground / 1.6).r;
	float dry = smoothstep(0.25, 0.73, 0.71 * broad + 0.29 * detail);
	vec3 grass = mix(vec3(0.21, 0.28, 0.17), vec3(0.64, 0.58, 0.32), dry);
	vec3 soil = mix(vec3(0.24, 0.18, 0.13), vec3(0.62, 0.49, 0.32), detail);
	float radius = 100.0;
	for (int i = 0; i < fire_count; i++) {
		vec2 center = texelFetch(fire_centers, ivec2(i, 0), 0).rg;
		radius = min(radius, distance(ground, center));
	}
	float clearing = radius + (broad - 0.5) * 3.0 + (detail - 0.5) * 2.4 + (grit - 0.5) * 0.8;
	float bare = smoothstep(0.59, 0.74, detail * 0.75 + grit * 0.25);
	vec3 field = mix(soil, grass, smoothstep(5.2, 6.1, clearing) * (1.0 - bare));
	float ash = radius + 0.51 * (grit - 0.5);
	field *= 0.27 + 0.73 * smoothstep(0.91, 1.95, ash);
	ALBEDO = field * (0.91 + 0.18 * grit);
}

#include "res://game/cel.gdshaderinc"
