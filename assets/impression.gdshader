shader_type canvas_item;
// Impression lithographique sur tout l'écran : grain du papier partout ; dans
// l'image, encre qui bave, plaques légèrement décalées et manques d'encre.

uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
/// Zone illustrée, en fraction de l'écran : début puis fin.
uniform vec4 picture = vec4(0.0);
/// Hauteur de l'écran en pixels du jeu : le grain garde sa taille sur un téléphone.
uniform float lines = 720.0;
uniform vec3 paper : source_color = vec3(0.95, 0.88, 0.74);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float unit = 1.0 / (SCREEN_PIXEL_SIZE.y * lines);
	vec2 f = FRAGCOORD.xy / unit;
	vec3 col;
	vec2 uv = SCREEN_UV;
	bool inside = uv.x > picture.x && uv.y > picture.y && uv.x < picture.z && uv.y < picture.w;
	if (inside) {
		vec2 px = SCREEN_PIXEL_SIZE * unit;
		vec2 wob = (vec2(noise(f / 2.5), noise(f / 2.5 + 40.0)) - 0.5) * 1.1;
		vec3 a = texture(scr, uv + wob * px).rgb;
		vec3 b = texture(scr, uv + (wob + vec2(1.5, 1.0)) * px).rgb;
		col = vec3(a.r, mix(a.g, b.g, 0.6), b.b);
		float wear = noise(f / 1.5) * 0.6 + noise(f / 30.0) * 0.5;
		col = mix(col, paper, smoothstep(0.86, 0.98, wear) * 0.5);
	} else {
		col = texture(scr, uv).rgb;
	}
	col *= 1.0 - hash(floor(f)) * 0.07 - noise(f / vec2(20.0, 1.5)) * 0.05;
	COLOR = vec4(col, 1.0);
}
