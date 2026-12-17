shader_type canvas_item;
// Acabamento do quadro: aberração leve nas bordas, saturação e contraste, luz no jogador e vinheta.

uniform sampler2D quadro : hint_screen_texture, filter_nearest;
uniform vec2 luz = vec2(0.5);

void fragment() {
	vec2 d = UV - 0.5;
	vec2 desvio = d * dot(d, d) * 0.0045;
	vec3 cor;
	cor.r = texture(quadro, SCREEN_UV - desvio).r;
	cor.g = texture(quadro, SCREEN_UV).g;
	cor.b = texture(quadro, SCREEN_UV + desvio).b;
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(cinza), cor, 1.2);
	cor = pow(max(cor, vec3(0.0)), vec3(0.92));
	cor = (cor - 0.5) * 1.08 + 0.5;
	vec2 q = (UV - luz) * vec2(1.778, 1.0);
	cor *= 1.0 + exp(-dot(q, q) * 8.0) * vec3(0.24, 0.21, 0.16);
	float borda = smoothstep(0.32, 0.82, length(d * vec2(1.15, 1.0)));
	cor = mix(cor, cor * vec3(0.3, 0.2, 0.42), borda * 0.85);
	COLOR = vec4(cor, 1.0);
}
