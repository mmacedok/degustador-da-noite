shader_type canvas_item;
// Fundo fora do mapa: gradiente escuro que troca de cor devagar, com faixas diagonais.

void fragment() {
	float t = TIME * 0.12;
	vec3 claro = mix(vec3(0.24, 0.05, 0.36), vec3(0.03, 0.2, 0.31), 0.5 + 0.5 * sin(t * 1.7));
	vec3 escuro = mix(vec3(0.05, 0.01, 0.11), vec3(0.2, 0.01, 0.15), 0.5 + 0.5 * sin(t * 1.1 + 2.0));
	float g = clamp(UV.y + 0.22 * sin(UV.x * 3.0 + t * 3.0), 0.0, 1.0);
	vec3 cor = mix(claro, escuro, g);
	float faixa = step(0.5, fract((UV.x * 1.778 + UV.y) * 11.0 - TIME * 0.12));
	cor *= 1.0 + faixa * 0.11;
	COLOR = vec4(cor, 1.0);
}
