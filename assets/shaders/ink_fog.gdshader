shader_type canvas_item;

uniform sampler2D fog_mask : filter_linear, repeat_disable;
uniform vec2 grid_size = vec2(24.0, 24.0);
uniform vec2 inv_x = vec2(0.015625, 0.03125);
uniform vec2 inv_y = vec2(-0.015625, 0.03125);
uniform vec2 map_origin_offset = vec2(0.0, 0.0);
uniform vec4 unexplored_color : source_color = vec4(0.067, 0.063, 0.082, 1.0);
uniform vec4 explored_color : source_color = vec4(0.16, 0.155, 0.19, 0.50);

varying vec2 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p *= 2.07;
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 rel = world_pos - map_origin_offset;
	float gx = dot(rel, inv_x);
	float gy = dot(rel, inv_y);

	float wash = fbm(world_pos * 0.014);
	float grain = value_noise(world_pos * 0.08);
	vec2 warp = vec2(wash - 0.5, fbm(world_pos * 0.014 + vec2(7.3, 2.9)) - 0.5) * 0.55;
	vec2 uv = (vec2(gx, gy) + vec2(0.5, 0.5) + warp) / grid_size;

	float mask_val = 0.0;
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		mask_val = texture(fog_mask, uv).r;
	}

	float explored_factor = smoothstep(0.14, 0.44, mask_val);
	float visible_factor = smoothstep(0.62, 0.92, mask_val);

	vec4 col = mix(unexplored_color, explored_color, explored_factor);
	col.rgb = max(vec3(0.0), col.rgb + (wash - 0.5) * 0.032 + (grain - 0.5) * 0.014);
	col.a *= (1.0 - visible_factor);
	COLOR = col;
}
