shader_type spatial;
render_mode specular_disabled;

uniform vec4 tint : source_color;
uniform vec4 cut_edge : source_color = vec4(0.96, 0.17, 0.19, 1.0);
uniform vec4 cut_core : source_color = vec4(0.28, 0.02, 0.09, 1.0);
uniform mat4 part_to_anchor;
uniform int cut_count = 0;
uniform vec3 centers[8];
uniform vec3 axes[8];
uniform vec3 normals[8];
varying vec3 anchor_position;

void vertex() {
	anchor_position = (part_to_anchor * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = tint.rgb * COLOR.rgb;
	for (int i = 0; i < cut_count; i++) {
		// Project onto the coat across adjacent facets, stopping short of the far side.
		vec3 offset = anchor_position - centers[i];
		if (abs(dot(offset, normals[i])) > 0.19) {
			continue;
		}
		if (dot(axes[i], axes[i]) < 0.5) {
			float radius = length(cross(offset, normals[i])) / 0.045;
			if (radius < 1.0) {
				ALBEDO = mix(cut_core.rgb, cut_edge.rgb, smoothstep(0.55, 0.95, radius));
			}
			continue;
		}
		float along = dot(offset, axes[i]) / 0.205;
		float across = dot(offset, cross(normals[i], axes[i])) / 0.038;
		float taper = 1.0 - abs(along);
		if (abs(across) < taper) {
			ALBEDO = mix(cut_core.rgb, cut_edge.rgb, smoothstep(0.32, 0.83, abs(across) / taper));
		}
	}
}

#include "res://game/cel.gdshaderinc"
