shader_type canvas_item;
// Trame d'imprimerie : une couleur d'opacité 2 + densité devient des points.
// Les opacités ordinaires, bords lissés compris, passent sans changement.

varying float dens;

void vertex() {
	dens = COLOR.a - 2.0;
}

void fragment() {
	if (dens > -0.5) {
		float cell = 5.5 / (SCREEN_PIXEL_SIZE.y * 720.0);
		vec2 p = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * (FRAGCOORD.xy / cell);
		float r = sqrt(clamp(dens, 0.0, 1.0) / 3.1416) * 1.08;
		float soft = 0.6 / cell;
		COLOR.a = 1.0 - smoothstep(r - soft, r + soft, length(fract(p) - 0.5));
	}
}
