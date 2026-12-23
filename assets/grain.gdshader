shader_type canvas_item;
render_mode blend_mul;
// Grain papier : fibres fines, plus quelques manques d'encre, immobiles.

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / 1.5);
	float fine = hash(cell);
	float fibre = hash(floor(cell / vec2(7.0, 1.0)) + 91.0);
	float speck = step(0.9985, hash(floor(cell / 2.0) + 17.0));
	COLOR = vec4(vec3(1.0 - fine * 0.09 - fibre * 0.05 - speck * 0.22), 1.0);
}
