shader_type spatial;
render_mode cull_disabled, specular_disabled;

void fragment() {
	// Bind the sides and bottom with a folded hem and a running stitch.
	float edge = min(min(UV.x, 1.0 - UV.x) * 0.7, 1.0 - UV.y);
	float aa = max(fwidth(edge), 0.001);
	float hem = 1.0 - smoothstep(0.035 - aa, 0.035 + aa, edge);
	float seam = 1.0 - smoothstep(0.003, 0.003 + aa, abs(edge - 0.026));
	float thread = step(0.42, fract(UV.x * 18.0 + UV.y * 28.0));
	thread *= 1.0 - smoothstep(0.005, 0.018, aa);
	ALBEDO = mix(COLOR.rgb * (1.0 - 0.34 * hem), vec3(0.78, 0.64, 0.42), seam * thread);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#include "res://game/cel.gdshaderinc"
