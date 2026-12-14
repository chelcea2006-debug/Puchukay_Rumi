shader_type canvas_item;
// Brillo de la pantalla sobre la carcasa de la TV: un resplandor suave y difuminado, sin
// líneas ni forma. Su color sale de 4 zonas grandes de la pantalla (cuadrantes muy
// desenfocados) que se mezclan suavemente; su fuerza la controla la perilla de brillo.

uniform sampler2D pantalla : filter_linear, repeat_disable;   // textura del SubViewport del juego
uniform vec4 rect_pantalla = vec4(0.07, 0.0963, 0.6425, 0.8222); // x, y, ancho, alto (UV de la TV)
uniform vec2 tam_textura = vec2(400.0, 270.0);
uniform float encendido = 0.0;       // 0 = TV apagada, 1 = encendida
uniform float intensidad = 1.0;      // lo mueve la perilla de brillo
uniform float alcance = 70.0;        // en píxeles de la textura
uniform float redondeo = 60.0;       // esquinas muy redondeadas: sin bordes marcados

vec3 zona(vec2 centro) {
	vec3 suma = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int k = -1; k <= 1; k++) {
			suma += texture(pantalla, clamp(centro + vec2(float(i), float(k)) * 0.15, 0.02, 0.98)).rgb;
		}
	}
	return suma / 9.0;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a < 0.01 || encendido <= 0.001) {
		COLOR = base;
	} else {
		vec2 px = UV * tam_textura;
		vec2 mn = rect_pantalla.xy * tam_textura;
		vec2 tam = rect_pantalla.zw * tam_textura;
		vec2 c = mn + tam * 0.5;
		vec2 q = abs(px - c) - (tam * 0.5 - vec2(redondeo));
		float d = max(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - redondeo, 0.0);
		// 4 zonas (cuadrantes) y mezcla bilineal suave según dónde está el píxel
		vec3 z00 = zona(vec2(0.25, 0.25));
		vec3 z10 = zona(vec2(0.75, 0.25));
		vec3 z01 = zona(vec2(0.25, 0.75));
		vec3 z11 = zona(vec2(0.75, 0.75));
		vec2 rel = smoothstep(vec2(0.0), vec2(1.0), clamp((px - mn) / tam, 0.0, 1.0));
		vec3 luz = mix(mix(z00, z10, rel.x), mix(z01, z11, rel.x), rel.y);
		float caida = exp(-d / alcance);
		caida = caida * caida * (3.0 - 2.0 * caida);
		// luz que se suma (no realza los detalles de la carcasa)
		vec3 suma = luz * caida * 0.45 * intensidad * encendido;
		COLOR = vec4(base.rgb + suma * (0.55 + 0.45 * base.rgb), base.a);
	}
}
