extends CharacterBody2D

enum State {
	IDLE,
	WALK,
	DASH,
	DASH_RECOVERY,
	LOCKED
}

@export_group("Movimiento")
@export var max_speed: float = 100.0
@export var acceleration: float = 1500.0
@export var friction: float = 4000.0

@export_group("Dash")
@export_range(1.0, 1000.0) var dash_speed: float = 280.0
@export_range(0.01, 1.0) var dash_duration: float = 0.10
@export_range(0.0, 3.0) var dash_cooldown: float = 0.45
@export var dash_recovery_friction: float = 500.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interactor: Node = get_node_or_null("Interactor")

var state: State = State.IDLE

var facing_direction: Vector2 = Vector2.DOWN
var dash_direction: Vector2 = Vector2.DOWN

var dash_time_left: float = 0.0
var cooldown_left: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	update_interactor()
	update_animation()


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)

	if state == State.LOCKED:
		return

	if state == State.DASH:
		move_dash(delta)
		return

	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	if direction != Vector2.ZERO:
		facing_direction = direction.normalized()
		update_interactor()

	if Input.is_action_just_pressed("dash") and cooldown_left <= 0.0:
		start_dash()
		move_dash(delta)
		return

	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(
			direction * max_speed,
			acceleration * delta
		)
		state = State.WALK
	else:
		var current_friction := friction

		if state == State.DASH_RECOVERY:
			current_friction = dash_recovery_friction

		velocity = velocity.move_toward(
			Vector2.ZERO,
			current_friction * delta
		)

		if velocity.is_zero_approx():
			velocity = Vector2.ZERO
			state = State.IDLE
		elif state != State.DASH_RECOVERY:
			state = State.IDLE

	move_and_slide()
	update_animation()


func start_dash() -> void:
	state = State.DASH
	dash_direction = facing_direction.normalized()
	dash_time_left = dash_duration

	update_animation()


func move_dash(delta: float) -> void:
	var step_time := minf(delta, dash_time_left)

	velocity = dash_direction * dash_speed

	var collided := move_and_slide()

	dash_time_left -= step_time

	if collided or dash_time_left <= 0.0:
		finish_dash()


func finish_dash() -> void:
	# Conserva la velocidad para que la recuperación
	# desacelere el impulso gradualmente.
	dash_time_left = 0.0
	cooldown_left = dash_cooldown
	state = State.DASH_RECOVERY

	update_animation()


func set_movement_locked(locked: bool) -> void:
	if locked:
		velocity = Vector2.ZERO
		dash_time_left = 0.0
		state = State.LOCKED
	elif state == State.LOCKED:
		state = State.IDLE

	update_animation()


func update_interactor() -> void:
	if interactor == null:
		return

	if interactor.has_method("set_facing_direction"):
		interactor.call(
			"set_facing_direction",
			facing_direction
		)


func update_animation() -> void:
	var action: String

	match state:
		State.WALK:
			action = "walk"
		State.DASH:
			action = "dash"
		State.DASH_RECOVERY:
			action = "walk"
		State.LOCKED:
			action = "locked"
		_:
			action = "idle"

	var direction_name := animation_direction()

	if try_animation(action, direction_name):
		return

	# Si todavía no existe una animación de dash,
	# se reutiliza la animación de caminar.
	if state == State.DASH:
		if try_animation("walk", direction_name):
			return

	# Compatibilidad con las animaciones actuales del ZIP.
	if state in [State.WALK, State.DASH, State.DASH_RECOVERY]:
		if play_if_present(
			"right",
			facing_direction.x < 0.0
		):
			return

	if try_animation("idle", direction_name):
		return

	play_if_present(
		"idle",
		facing_direction.x < 0.0
	)


func animation_direction() -> String:
	var direction_names := [
		"right",
		"down_right",
		"down",
		"down_left",
		"left",
		"up_left",
		"up",
		"up_right"
	]

	var sector := roundi(
		facing_direction.angle() / (PI / 4.0)
	)

	return direction_names[posmod(sector, 8)]


func try_animation(
	action: String,
	direction_name: String
) -> bool:
	var exact_animation := action + "_" + direction_name

	if play_if_present(exact_animation, false):
		return true

	# Las animaciones izquierdas pueden usar
	# el sprite derecho reflejado.
	if "left" in direction_name:
		var mirrored_direction := direction_name.replace(
			"left",
			"right"
		)

		var mirrored_animation := (
			action + "_" + mirrored_direction
		)

		if play_if_present(mirrored_animation, true):
			return true

	# Si todavía no existen animaciones diagonales,
	# se utiliza la animación vertical correspondiente.
	if "_" in direction_name:
		var vertical_direction := direction_name.get_slice(
			"_",
			0
		)

		var vertical_animation := (
			action + "_" + vertical_direction
		)

		if play_if_present(vertical_animation, false):
			return true

	return play_if_present(
		action,
		facing_direction.x < 0.0
	)


func play_if_present(
	animation_name: StringName,
	flip_sprite: bool
) -> bool:
	if not sprite.sprite_frames.has_animation(animation_name):
		return false

	if sprite.sprite_frames.get_frame_count(animation_name) == 0:
		return false

	sprite.flip_h = flip_sprite

	if sprite.animation != animation_name:
		sprite.play(animation_name)
	elif not sprite.is_playing():
		var loops := sprite.sprite_frames.get_animation_loop(
			animation_name
		)

		var final_frame := (
			sprite.sprite_frames.get_frame_count(animation_name) - 1
		)

		if loops or sprite.frame != final_frame:
			sprite.play(animation_name)

	return true
