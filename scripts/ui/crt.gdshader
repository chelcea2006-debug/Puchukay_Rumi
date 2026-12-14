shader_type canvas_item;
render_mode unshaded;

uniform float encendido : hint_range(0.0, 1.0) = 0.0;
uniform float estatica : hint_range(0.0, 1.0) = 0.0;
uniform float curvatura : hint_range(0.0, 0.12) = 0.026;
uniform float mascara_fosforo : hint_range(0.0, 0.35) = 0.095;
uniform float fuerza_barrido : hint_range(0.0, 0.3) = 0.10;

uniform float brillo : hint_range(0.65, 1.45) = 1.0;
uniform float contraste : hint_range(0.7, 1.5) = 1.0;
uniform float saturacion : hint_range(0.0, 1.65) = 1.0;
uniform float temperatura : hint_range(-0.25, 0.25) = 0.0;
uniform float vineta : hint_range(0.0, 0.5) = 0.18;

float grano(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	// La muestra usa las coordenadas originales. La curvatura solo interviene en la máscara.
	vec3 juego = texture(TEXTURE, UV).rgb;
	vec2 punto = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 centro = UV * 2.0 - 1.0;
	vec2 tubo = centro * (1.0 + curvatura * dot(centro, centro));

	vec3 pesos = vec3(0.2126, 0.7152, 0.0722);
	float luminosidad = dot(juego, pesos);
	vec3 haz = juego * (1.0 + luminosidad * 0.09);
	haz = pow(max(haz, vec3(0.0)), vec3(1.04, 1.015, 0.99));
	haz *= vec3(0.99, 1.025, 1.04);

	float fase = mod(punto.x + mod(punto.y, 2.0), 3.0);
	vec3 fosforo = 1.0 - mascara_fosforo * (vec3(1.0) - vec3(
		1.0 - step(0.5, fase),
		step(0.5, fase) * (1.0 - step(1.5, fase)),
		step(1.5, fase)
	));
	float alterna = mod(punto.y, 2.0);
	float barrido = 1.0 - alterna * fuerza_barrido * (1.0 - luminosidad * 0.65);

	float fotograma = floor(TIME * 36.0);
	vec2 semilla = vec2(fotograma * 37.61, fotograma * 61.37);
	vec2 celda_ruido = floor(punto / 2.0);
	float fila_ruido = (celda_ruido.y + 0.5) * TEXTURE_PIXEL_SIZE.y * 2.0;
	float fino = grano(celda_ruido + semilla);
	float grueso = grano(floor(celda_ruido / vec2(5.0, 2.0)) + semilla.yx * 0.57);
	float franja = grano(vec2(celda_ruido.y, fotograma * 1.47));
	float barrido_ruido = exp(-abs(fract(fila_ruido + fotograma / 131.0) - 0.24) * 24.0);
	vec3 nieve = vec3(fino * 0.61 + grueso * 0.19 + franja * 0.13 + barrido_ruido * 0.12);
	nieve *= vec3(0.94, 1.02, 1.10);

	vec3 imagen = mix(haz, nieve, estatica) * fosforo * barrido;
	imagen = mix(vec3(dot(imagen, pesos)), imagen, saturacion);
	imagen = (imagen - 0.5) * contraste + 0.5;
	imagen *= brillo * vec3(1.0 + temperatura, 1.0, 1.0 - temperatura);
	imagen *= 1.0 - smoothstep(0.35, 1.45, length(centro)) * vineta;

	float ancho = mix(0.007, 1.03, smoothstep(0.0, 0.27, encendido));
	float alto = mix(0.007, 1.03, smoothstep(0.24, 1.0, encendido));
	float mascara = step(abs(tubo.x), 1.0) * step(abs(tubo.y), 1.0);
	mascara *= step(abs(centro.x), ancho) * step(abs(centro.y), alto);
	mascara *= smoothstep(0.0, 0.037, encendido);
	float destello = (1.0 - smoothstep(0.24, 0.67, encendido)) * 0.40;
	COLOR = vec4(clamp(imagen + vec3(destello), 0.0, 1.0) * mascara, 1.0);
}
