shader_type canvas_item;
// Turns the one green original into every colour, and paints stripes or stars on the skin.
uniform float hue = 0.36;
uniform float sat = 1.0;
uniform float val = 1.0;
uniform int mark = 0;
// Head and tail sway a little. 0 stands still.
uniform float sway;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 0.0001)), d / (q.x + 0.0001), q.x);
}

vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

float star(vec2 p, vec2 at, float r) {
	vec2 d = abs(p - at);
	return smoothstep(r, r * 0.35, d.x + d.y + 2.5 * min(d.x, d.y) * 0.6);
}

void fragment() {
	float up = 1.0 - UV.y;
	vec2 at_uv = UV + vec2(sin(TIME * 2.1 + UV.y * 3.5) * 0.022 * up * up, sin(TIME * 2.9 + UV.x * 6.0) * 0.012 * up) * sway;
	vec4 t = texture(TEXTURE, at_uv);
	vec3 h = to_hsv(t.rgb);
	// Only the green skin changes. Eyes, teeth and dark lines stay.
	float skin = smoothstep(0.16, 0.22, h.x) * (1.0 - smoothstep(0.46, 0.55, h.x)) * smoothstep(0.18, 0.4, h.y);
	vec3 c = to_rgb(vec3(fract(hue + (h.x - 0.34) * 0.35), clamp(h.y * sat, 0.0, 1.0), clamp(h.z * val, 0.0, 1.0)));
	if (mark == 1) {
		float w = sin((UV.x * 0.9 + UV.y * 0.75 + 0.02 * sin(UV.y * 40.0)) * 52.0);
		c = mix(c, c * vec3(0.34, 0.3, 0.38), smoothstep(0.35, 0.7, w) * 0.8);
	} else if (mark == 2) {
		float s = 0.0;
		for (int i = 0; i < 26; i++) {
			float n = float(i);
			vec2 at = vec2(fract(n * 0.6180 + 0.11), fract(n * 0.3819 * 1.7 + 0.07));
			s = max(s, star(UV, at, 0.022 + 0.018 * fract(n * 0.37)));
		}
		c = mix(c * 0.86, vec3(1.0, 0.98, 0.82), s);
	}
	COLOR = vec4(mix(t.rgb, c, skin), t.a) * tint;
}
