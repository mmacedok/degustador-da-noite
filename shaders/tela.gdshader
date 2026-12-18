shader_type canvas_item;
// Acabamento do quadro: aberração leve nas bordas, saturação e contraste, luz no jogador e vinheta.
// No coop, "veias" (0..1) avermelha a tela e faz veias crescerem das bordas enquanto o parceiro está caído.

uniform sampler2D quadro : hint_screen_texture, filter_nearest;
uniform vec2 luz = vec2(0.5);
uniform float veias = 0.0;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), u.x),
		mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), u.x), u.y);
}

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
	if (veias > 0.0) {
		vec2 e = d * vec2(1.778, 1.0);
		float n = ruido(e * 6.0) * 0.6 + ruido(e * 13.0) * 0.3 + ruido(e * 29.0) * 0.1;
		float fio = 1.0 - smoothstep(0.0, 0.02 + 0.025 * veias, abs(n - 0.5));
		float alcance = smoothstep(1.0 - veias * 0.8, 1.15 - veias * 0.6, length(e) + n * 0.25);
		float pulso = 0.8 + 0.2 * pow(abs(sin(TIME * (2.5 + veias * 3.5))), 6.0);
		cor = mix(cor, cor * vec3(1.2, 0.35, 0.35) + vec3(0.1, 0.0, 0.0), veias * 0.6 * pulso);
		cor = mix(cor, vec3(0.4, 0.0, 0.03), fio * alcance * pulso);
	}
	COLOR = vec4(cor, 1.0);
}
