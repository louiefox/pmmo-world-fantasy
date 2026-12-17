shader_type sky;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 dusk = mix(vec3(0.83, 0.72, 0.55), vec3(0.38, 0.48, 0.52), smoothstep(0.0, 0.43, h));
	dusk = mix(dusk, vec3(0.16, 0.23, 0.28), smoothstep(0.38, 1.0, h));
	vec2 uv = EYEDIR.xz * vec2(0.13, 0.22) / (h + 0.16);
	float cover = texture(clouds, uv).r * 0.71 + texture(clouds, uv * 3.4).r * 0.29;
	vec3 bank = mix(vec3(0.77, 0.73, 0.62), vec3(0.28, 0.31, 0.32), smoothstep(0.42, 0.81, cover));
	dusk = mix(dusk, bank, smoothstep(0.37, 0.56, cover) * smoothstep(0.0, 0.19, h));
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		dusk = mix(dusk, vec3(1.0, 0.71, 0.4), 0.46 * smoothstep(0.87, 1.0, sun));
		dusk = mix(dusk, vec3(1.0, 0.91, 0.68), smoothstep(0.997, 0.998, sun) * (1.0 - 0.55 * cover));
	}
	COLOR = dusk;
}
