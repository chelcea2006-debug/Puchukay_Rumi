class_name Escenario
## Ajustes que se aplican a TODOS los niveles al cargarlos (lo llama nivel.gd):
##  1. Y-SORT: lo que está más abajo en pantalla se dibuja delante. Cantuña pasa por
##     detrás o por delante de muebles, paredes, decoración y enemigos según su altura.
##  2. OBSTÁCULOS: la decoración alta (retablos, calaveras apiladas, instrumentos grandes…)
##     tiene colisión en su base; lo pequeño del suelo hace caminar más lento.
##  3. SOMBRAS: paredes, muebles, decoración y enemigos tapan la luz del farol de Cantuña.
##  4. INSTRUMENTOS y objetos (arte del equipo) regados por el suelo de cada nivel.
##
## Capas de luz (light_mask):
##   1 = recibe sombras (suelo, Cantuña…)   2 = se ilumina pero NO se oscurece con sombras
##   (paredes, muebles y lo que proyecta la sombra, para que su cara iluminada no quede negra)

const LUZ_SIN_SOMBRA := 2
## Máscaras de los OCLUSORES (qué luz los "ve"):
##   SOMBRA_FUERTE = paredes y enemigos: tapan toda la luz.
##   SOMBRA_SUAVE  = objetos que no llegan al techo (muebles, adornos): solo tapan la mitad.
## Cantuña lleva dos luces juntas: una solo choca con paredes y enemigos y otra choca con todo,
## así detrás de un objeto queda media luz (sombra tenue) y detrás de una pared, oscuridad.
const SOMBRA_FUERTE := 1
const SOMBRA_SUAVE := 2
const ALTO_SOLIDO := 18.0   ## Desde esta altura (px) un adorno es sólido; si no, solo frena
const CONTENEDORES := ["Decoracion", "Restos", "Instrumentos"]
const NO_TOCAR := ["Fuego", "Cuerda1", "Cuerda2", "Cuerda3", "Piedra1", "Piedra2", "Piedra3",
	"Peldaños", "Sobre", "Planos", "PiedraEncima", "BaldosaVacia", "PiedraFalsa", "Base",
	"VelasEncendidas", "VelasApagadas"]

const INSTRUMENTOS := ["bombo", "matraca", "quena", "rondador"]  ## (la campana no va en el suelo)
## Objetos de "Extras" (arte del equipo) que se reparten por nivel, además de los instrumentos.
const EXTRAS_POR_NIVEL := {
	"nivel1_taller": [],
	"nivel2_cantera": ["picos", "pala", "barril", "escalera", "calavera", "picos"],
	"nivel3_criptas": ["calavera", "calavera", "cruz", "escoba", "barril", "calavera"],
	"nivel4_atrio": [],
}
const INSTRUMENTOS_POR_NIVEL := {"nivel1_taller": 2, "nivel2_cantera": 6, "nivel3_criptas": 6, "nivel4_atrio": 4}


static func preparar(nivel: Node2D) -> void:
	nivel.y_sort_enabled = true
	_capas_de_mapa(nivel)
	# Los instrumentos y objetos ya están como NODOS en cada escena (nodo "Instrumentos"),
	# colocados con herramientas/colocar_objetos.gd. Aquí solo se les da cuerpo y orden.
	for hijo in nivel.get_children():
		_preparar_nodo(nivel, hijo)
	for nombre in CONTENEDORES:
		var c := nivel.get_node_or_null(nombre)
		if c is Node2D:
			c.y_sort_enabled = true
			for h in c.get_children():
				_preparar_nodo(nivel, h)
	_luz_con_sombras(nivel)


# ---------------------------------------------------------------- mapas

## Suelo al fondo; paredes y muebles ordenados por fila y proyectando sombra.
static func _capas_de_mapa(nivel: Node2D) -> void:
	var fondo := -6
	for hijo in nivel.get_children():
		if hijo is TileMapLayer:
			var capa := hijo as TileMapLayer
			var solida := _tiene_colision(capa)
			var nombre := String(capa.name).to_lower()
			var solo_paredes := solida and ("pared" in nombre and not "suelo" in nombre or "borde" in nombre or "mueble" in nombre)
			if solo_paredes:
				capa.y_sort_enabled = true          # cada baldosa se ordena por su fila
				capa.light_mask = LUZ_SIN_SOMBRA
				_oclusores_de_baldosas(capa)
			else:
				capa.z_index = fondo                # el suelo siempre queda debajo
				fondo += 1
				if solida:
					capa.light_mask = 1 | LUZ_SIN_SOMBRA
					_oclusores_de_baldosas(capa)
		elif hijo is StaticBody2D:
			_oclusores_de_cuerpo(hijo)
			for nieto in hijo.get_children():
				if nieto is StaticBody2D:
					_oclusores_de_cuerpo(nieto)
		elif hijo is TextureRect or hijo is ColorRect:
			hijo.z_index = mini(hijo.z_index, fondo - 1)
		if hijo is TileMapLayer:
			for nieto in hijo.get_children():
				if nieto is StaticBody2D:
					_oclusores_de_cuerpo(nieto)


static func _tiene_colision(capa: TileMapLayer) -> bool:
	return capa.tile_set != null and capa.tile_set.get_physics_layers_count() > 0 and capa.collision_enabled


## Cada baldosa con colisión recibe un oclusor con la misma forma (en el TileSet, así es barato).
static func _oclusores_de_baldosas(capa: TileMapLayer) -> void:
	var ts := capa.tile_set
	if ts.get_occlusion_layers_count() == 0:
		ts.add_occlusion_layer()
	# Paredes: sombra fuerte. Muebles en mapa de baldosas: sombra suave.
	var nombre := String(capa.name).to_lower()
	ts.set_occlusion_layer_light_mask(0, SOMBRA_SUAVE if "mueble" in nombre else SOMBRA_FUERTE)
	for i in ts.get_source_count():
		var fuente := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
		if fuente == null:
			continue
		for t in fuente.get_tiles_count():
			var coord := fuente.get_tile_id(t)
			for alt in fuente.get_alternative_tiles_count(coord):
				var datos := fuente.get_tile_data(coord, fuente.get_alternative_tile_id(coord, alt))
				if datos == null or datos.get_collision_polygons_count(0) == 0:
					continue
				var occ := OccluderPolygon2D.new()
				occ.polygon = datos.get_collision_polygon_points(0, 0)
				datos.set_occluder(0, occ)


## Los StaticBody2D de bordes y muebles también tapan la luz.
static func _oclusores_de_cuerpo(cuerpo: Node) -> void:
	for c in cuerpo.get_children():
		if c is CollisionPolygon2D and c.polygon.size() >= 3:
			var o := LightOccluder2D.new()
			var occ := OccluderPolygon2D.new()
			occ.polygon = c.polygon
			occ.closed = c.build_mode == CollisionPolygon2D.BUILD_SOLIDS
			o.occluder = occ
			o.position = c.position
			# contornos de la sala = paredes (fuerte); polígonos sólidos = muebles (suave)
			o.occluder_light_mask = SOMBRA_SUAVE if occ.closed else SOMBRA_FUERTE
			cuerpo.add_child(o)
		elif c is CollisionShape2D and c.shape is RectangleShape2D:
			var r: Vector2 = c.shape.size / 2.0
			_oclusor_rect(cuerpo, c.position, r, SOMBRA_SUAVE)


static func _oclusor_rect(padre: Node, centro: Vector2, medio: Vector2, mascara := SOMBRA_SUAVE) -> void:
	var o := LightOccluder2D.new()
	o.occluder_light_mask = mascara
	var occ := OccluderPolygon2D.new()
	occ.polygon = PackedVector2Array([centro + Vector2(-medio.x, -medio.y), centro + Vector2(medio.x, -medio.y),
		centro + Vector2(medio.x, medio.y), centro + Vector2(-medio.x, medio.y)])
	o.occluder = occ
	padre.add_child(o)


## Enemigos y personajes tapan la luz con su SILUETA EXACTA (pixel perfect): el oclusor se
## arma con los píxeles opacos del fotograma que se está dibujando y se actualiza al animarse.
## (ancho e y se ignoran; quedan por compatibilidad.)
static func oclusor_de_pies(nodo: Node2D, _ancho := 10.0, _y := 0.0) -> void:
	var sprite := _buscar_sprite(nodo)
	if sprite == null or sprite.has_node("Silueta"):
		return
	var s := Silueta.new()
	s.name = "Silueta"
	sprite.add_child(s)
	for c in nodo.get_children():
		if c is CanvasItem and not c is LightOccluder2D:
			c.light_mask = LUZ_SIN_SOMBRA
	nodo.light_mask = LUZ_SIN_SOMBRA


static func _buscar_sprite(nodo: Node) -> Node2D:
	if nodo is AnimatedSprite2D or nodo is Sprite2D:
		return nodo
	for c in nodo.get_children():
		if (c is AnimatedSprite2D or c is Sprite2D) and c.visible:
			return c
	for c in nodo.get_children():
		if c is Node2D:
			var r := _buscar_sprite(c)
			if r:
				return r
	return null


## Oclusor con la forma exacta del fotograma actual del sprite padre.
class Silueta extends LightOccluder2D:
	static var _cache := {}   # (textura, voltear) -> Array[PackedVector2Array]
	var _clave := ""
	var _extra: Array[LightOccluder2D] = []

	func _process(_delta: float) -> void:
		var sp := get_parent()
		var tex: Texture2D = null
		var centrado := true
		var offset := Vector2.ZERO
		if sp is AnimatedSprite2D:
			if sp.sprite_frames == null:
				return
			tex = sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
			centrado = sp.centered
			offset = sp.offset
		elif sp is Sprite2D:
			tex = sp.texture
			centrado = sp.centered
			offset = sp.offset
		if tex == null:
			return
		var clave := "%d|%s|%s|%s" % [tex.get_instance_id(), sp.flip_h, sp.flip_v, offset]
		if clave == _clave:
			return
		_clave = clave
		var polis: Array = _poligonos(tex, sp.flip_h, sp.flip_v)
		var tam := tex.get_size()
		var origen := offset - (tam / 2.0 if centrado else Vector2.ZERO)
		for e in _extra:
			e.queue_free()
		_extra.clear()
		for i in polis.size():
			var occ := OccluderPolygon2D.new()
			var pts := PackedVector2Array()
			for p in polis[i]:
				pts.append(origen + p)
			occ.polygon = pts
			if i == 0:
				occluder = occ
			else:
				var o := LightOccluder2D.new()
				o.occluder = occ
				add_child(o)
				_extra.append(o)
		if polis.is_empty():
			occluder = null

	static func _poligonos(tex: Texture2D, fh: bool, fv: bool) -> Array:
		var k := "%d|%s|%s" % [tex.get_instance_id(), fh, fv]
		if _cache.has(k):
			return _cache[k]
		var img := tex.get_image()
		var res: Array = []
		if img != null:
			if img.is_compressed():
				img.decompress()
			if fh:
				img.flip_x()
			if fv:
				img.flip_y()
			var bm := BitMap.new()
			bm.create_from_image_alpha(img, 0.5)
			# epsilon pequeño: sigue el borde de los píxeles
			res = bm.opaque_to_polygons(Rect2i(Vector2i.ZERO, img.get_size()), 0.6)
		_cache[k] = res
		return res


# ---------------------------------------------------------------- decoración

static func _preparar_nodo(nivel: Node2D, n: Node) -> void:
	if String(n.name) in NO_TOCAR or n.is_in_group("jugador"):
		return
	if n is Sprite2D and n.get_script() == null and n.get_child_count() <= 1:
		_adorno(n as Sprite2D)
	elif n.is_in_group("enemigos") or n.has_method("volverse_hostil") or String(n.name) in ["Fraile", "Obrero", "Capataz", "HombreElegante"]:
		oclusor_de_pies(n as Node2D, 10.0, 6.0)


## Pone el punto de orden en la base del adorno (sin moverlo en pantalla) y le da cuerpo.
static func _adorno(s: Sprite2D) -> void:
	if s.texture == null or s.has_meta("adorno_listo"):
		return
	s.set_meta("adorno_listo", true)
	var tam := s.texture.get_size() * s.scale.abs()
	if s.region_enabled:
		tam = s.region_rect.size * s.scale.abs()
	var abajo := s.offset.y * s.scale.y + (tam.y / 2.0 if s.centered else tam.y)  # base visual, relativa a position
	var mover := abajo - 4.0
	if absf(mover) > 1.0:
		s.position.y += mover
		s.offset.y -= mover / s.scale.y
		for c in s.get_children():
			if c is Node2D:
				c.position.y -= mover / s.scale.y
	var ancho := maxf(tam.x * 0.7, 6.0)
	if tam.y >= ALTO_SOLIDO:
		var cuerpo := StaticBody2D.new()
		cuerpo.name = "Cuerpo"
		var forma := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(ancho, 6)
		forma.shape = r
		forma.position = Vector2(0, 0)
		cuerpo.add_child(forma)
		s.add_child(cuerpo)
		_oclusor_rect(s, Vector2(0, 0), Vector2(ancho / 2.0, 3))
		s.light_mask = LUZ_SIN_SOMBRA
	else:
		# Se camina por ENCIMA: va pegado al suelo, siempre debajo de Cantuña y los enemigos
		s.z_as_relative = false
		s.z_index = -1
		var zona := Area2D.new()
		zona.name = "Frena"
		zona.collision_layer = 0
		zona.collision_mask = 1 | 2
		var forma := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(ancho, 8)
		forma.shape = r
		forma.position = Vector2(0, -2)
		zona.add_child(forma)
		zona.body_entered.connect(func(b): if b.has_method("frenar"): b.frenar(1))
		zona.body_exited.connect(func(b): if b.has_method("frenar"): b.frenar(-1))
		s.add_child(zona)


# ---------------------------------------------------------------- instrumentos

## Reparte instrumentos andinos y objetos de "Extras" por el suelo libre del nivel.
static func repartir_objetos(nivel: Node2D) -> void:
	_repartir_objetos(nivel)


static func _repartir_objetos(nivel: Node2D) -> void:
	var clave := String(nivel.scene_file_path).get_file().get_basename()
	if not INSTRUMENTOS_POR_NIVEL.has(clave) or nivel.has_node("Instrumentos"):
		return
	var lista: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(clave)  # siempre en el mismo lugar
	for i in INSTRUMENTOS_POR_NIVEL[clave]:
		lista.append("res://resources/Export/Instrumentos/%s.png" % INSTRUMENTOS[i % INSTRUMENTOS.size()])
	for e in EXTRAS_POR_NIVEL.get(clave, []):
		if e == "calavera":  # todas las calaveras usan la textura amarilla nueva
			lista.append("res://resources/Export/Nivel2-3/calavera.amarilla.png")
		else:
			lista.append("res://resources/Export/Extras/%s.png" % e)
	var libres := _suelo_libre(nivel, rng)
	var cont := Node2D.new()
	cont.name = "Instrumentos"
	nivel.add_child(cont)
	var usados: Array[Vector2] = []
	for ruta in lista:
		var punto := Vector2.INF
		for intento in 60:
			if libres.is_empty():
				break
			var p: Vector2 = libres[rng.randi() % libres.size()]
			var lejos := true
			for u in usados:
				if u.distance_to(p) < 48:
					lejos = false
					break
			if lejos:
				punto = p
				break
		if punto == Vector2.INF:
			continue
		usados.append(punto)
		var s := Sprite2D.new()
		s.texture = load(ruta)
		s.position = punto
		s.flip_h = rng.randf() < 0.5
		s.modulate = Color(0.92, 0.9, 0.88)
		cont.add_child(s)


## Centros de baldosas del suelo que no chocan con nada y están lejos de objetos importantes.
static func _suelo_libre(nivel: Node2D, rng: RandomNumberGenerator) -> Array[Vector2]:
	var res: Array[Vector2] = []
	var espacio := nivel.get_world_2d().direct_space_state
	var evitar: Array[Vector2] = []
	for n in nivel.get_children():
		if n is Node2D and not n is TileMapLayer and not n is CanvasModulate:
			evitar.append((n as Node2D).global_position)
	# zonas de pelea y de paso que deben quedar despejadas
	var despejar := {"Capataz": 120.0, "EntradaArena": 70.0, "Hueco": 70.0, "Escalera": 40.0, "Salida": 40.0, "Diablo": 60.0}
	var forma := CircleShape2D.new()
	forma.radius = 12.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.collision_mask = 1 | 4
	q.collide_with_areas = true
	# Contornos de la sala (polígonos de borde): el objeto debe quedar DENTRO del mayor
	# y fuera de los demás (pilares interiores).
	var contornos: Array[PackedVector2Array] = []
	for c in nivel.find_children("*", "CollisionPolygon2D", true, false):
		if c.build_mode == CollisionPolygon2D.BUILD_SEGMENTS and c.polygon.size() >= 3:
			contornos.append(c.global_transform * c.polygon)
	contornos.sort_custom(func(a, b): return _area(a) > _area(b))
	var capas: Array = []
	for hijo in nivel.get_children():
		if hijo is TileMapLayer:
			capas.append(hijo)
		elif hijo is Node2D and not hijo is CharacterBody2D:
			for nieto in hijo.get_children():  # p. ej. el atrio está dentro de "Ambientacion"
				if nieto is TileMapLayer:
					capas.append(nieto)
	for hijo in capas:
		if _tiene_colision(hijo):
			continue
		var capa := hijo as TileMapLayer
		for celda in capa.get_used_cells():
			if rng.randf() > 0.35:
				continue  # basta una muestra
			var p := capa.to_global(capa.map_to_local(celda))
			var cerca := false
			for e in evitar:
				if e.distance_to(p) < 30:
					cerca = true
					break
			for nombre in despejar:
				var nodo := nivel.get_node_or_null(nombre) as Node2D
				if nodo and nodo.global_position.distance_to(p) < despejar[nombre]:
					cerca = true
			if cerca:
				continue
			if not contornos.is_empty():
				if not Geometry2D.is_point_in_polygon(p, contornos[0]):
					continue
				if _distancia_a_borde(p, contornos[0]) < 22.0:  # que no quede pegado a la pared
					continue
				var en_pilar := false
				for k in range(1, contornos.size()):
					if Geometry2D.is_point_in_polygon(p, contornos[k]):
						en_pilar = true
				if en_pilar:
					continue
			q.transform = Transform2D(0, p)
			if not espacio.intersect_shape(q, 1).is_empty():
				continue
			# Junto a las paredes y en las esquinas, no en medio del paso
			var muros := 0
			var ejes := {}
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var rq := PhysicsRayQueryParameters2D.create(p, p + d * 26.0, 1)
				if not espacio.intersect_ray(rq).is_empty():
					muros += 1
					ejes[absf(d.x) > 0] = true
			if muros == 0:
				continue
			res.append(p)
			if ejes.size() == 2:   # esquina: doble probabilidad
				res.append(p)
	return res


static func _distancia_a_borde(p: Vector2, pol: PackedVector2Array) -> float:
	var minimo := INF
	for i in pol.size():
		var c := Geometry2D.get_closest_point_to_segment(p, pol[i], pol[(i + 1) % pol.size()])
		minimo = minf(minimo, c.distance_to(p))
	return minimo


static func _area(pol: PackedVector2Array) -> float:
	var a := 0.0
	for i in pol.size():
		a += pol[i].cross(pol[(i + 1) % pol.size()])
	return absf(a) / 2.0


# ---------------------------------------------------------------- luz

static func _luz_con_sombras(nivel: Node2D) -> void:
	var j := nivel.get_node_or_null("Jugador")
	if j == null or not "luz" in j:
		return
	var luz: PointLight2D = j.luz
	luz.shadow_enabled = true
	luz.shadow_color = Color(0, 0, 0, 0.85)
	luz.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	luz.shadow_filter_smooth = 1.5
	luz.range_item_cull_mask = 1 | LUZ_SIN_SOMBRA
	luz.shadow_item_cull_mask = SOMBRA_FUERTE          # esta luz solo choca con paredes y enemigos
	if not luz.has_node("LuzSuave"):
		var gemela := LuzGemela.new()                # y su gemela choca también con los objetos
		gemela.name = "LuzSuave"
		luz.add_child(gemela)
	# Luz ambiental (velas, antorchas…): también proyecta sombras
	for l in nivel.find_children("*", "PointLight2D", true, false):
		if l == luz or l.get_parent() == luz or j.is_ancestor_of(l):
			continue
		l.shadow_enabled = true
		l.shadow_color = Color(0, 0, 0, 0.6)
		l.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		l.shadow_filter_smooth = 1.0
		l.shadow_item_cull_mask = SOMBRA_FUERTE | SOMBRA_SUAVE
		l.range_item_cull_mask = 1 | LUZ_SIN_SOMBRA


## Copia de la luz de Cantuña que choca con TODO (paredes, enemigos y objetos).
## Se reparte la energía: 60 % luz "fuerte" + 40 % esta → detrás de un objeto queda 60 % de luz.
class LuzGemela extends PointLight2D:
	const PARTE := 0.4
	var _energia_total := -1.0

	func _ready() -> void:
		shadow_enabled = true
		shadow_color = Color(0, 0, 0, 0.85)
		shadow_filter = Light2D.SHADOW_FILTER_PCF5
		shadow_filter_smooth = 1.5
		shadow_item_cull_mask = 1 | 2
		range_item_cull_mask = 1 | 2

	func _process(_delta: float) -> void:
		var madre := get_parent() as PointLight2D
		if madre == null:
			return
		texture = madre.texture
		texture_scale = madre.texture_scale
		color = madre.color
		enabled = madre.enabled
		offset = madre.offset
		# la madre conserva su energía "de diseño"; aquí se divide entre las dos
		var total := madre.get_meta("energia_total", madre.energy) as float
		if not madre.has_meta("energia_total") or absf(madre.energy - total * (1.0 - PARTE)) > 0.001:
			total = madre.energy
			madre.set_meta("energia_total", total)
			madre.energy = total * (1.0 - PARTE)
		energy = total * PARTE
