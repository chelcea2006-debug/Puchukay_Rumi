shader_type canvas_item;
// Las letras de "INICIAR" brillan como el LED de reposo de las TV de la época:
// encendidas mientras la TV está apagada, se apagan al prenderla.

uniform float led = 1.0;                         // 1 = TV apagada (letras encendidas)
uniform vec4 color_led : source_color = vec4(1.0, 0.82, 0.22, 1.0);  // amarillo
uniform vec4 color_letras = vec4(0.0706, 0.0706, 0.1176, 1.0);    // (18,18,30), sin conversión

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float pulso = 0.9 + 0.1 * sin(TIME * 2.2);    // respira muy suave
	bool letra = base.a > 0.5 && distance(base.rgb, color_letras.rgb) < 0.08;
	if (led > 0.001 && base.a > 0.0) {
		if (letra) {
			COLOR = vec4(mix(base.rgb, color_led.rgb * 1.25 * pulso, led), base.a);
		} else {
			// halo: el plástico alrededor de las letras se tiñe un poco
			float cerca = 0.0;
			for (int x = -2; x <= 2; x++) {
				for (int y = -2; y <= 2; y++) {
					vec4 v = texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE);
					if (v.a > 0.5 && distance(v.rgb, color_letras.rgb) < 0.08) {
						cerca += 1.0 / (1.0 + float(x * x + y * y));
					}
				}
			}
			COLOR = vec4(base.rgb + color_led.rgb * min(cerca * 0.16, 0.45) * led * pulso, base.a);
		}
	} else {
		COLOR = base;
	}
}
