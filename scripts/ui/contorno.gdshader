shader_type canvas_item;
render_mode unshaded;
// Contorno de un texel para personajes y objetos.
uniform vec4 color : source_color = vec4(0.95, 0.85, 0.65, 1.0);
// En un Sprite2D con textura completa, añade espacio si el arte toca el borde.
uniform bool ampliar_bordes = false;

void vertex() {
	if (ampliar_bordes) {
		VERTEX += UV * 2.0 - 1.0;
	}
}

// 0 fuera de la textura cuando se amplían los bordes (TEXTURE no puede pasarse a funciones en web).
float dentro(vec2 uv) {
	if (ampliar_bordes && (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0))))) {
		return 0.0;
	}
	return 1.0;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 uv = ampliar_bordes ? UV * (1.0 + 2.0 * px) - px : UV;
	vec4 c = texture(TEXTURE, uv) * dentro(uv);
	float a = texture(TEXTURE, uv + vec2(px.x, 0.0)).a * dentro(uv + vec2(px.x, 0.0));
	a = max(a, texture(TEXTURE, uv - vec2(px.x, 0.0)).a * dentro(uv - vec2(px.x, 0.0)));
	a = max(a, texture(TEXTURE, uv + vec2(0.0, px.y)).a * dentro(uv + vec2(0.0, px.y)));
	a = max(a, texture(TEXTURE, uv - vec2(0.0, px.y)).a * dentro(uv - vec2(0.0, px.y)));
	if (c.a < 0.1 && a > 0.1) {
		COLOR = color;
	} else {
		COLOR = c;
	}
}
