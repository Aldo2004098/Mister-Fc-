extends CharacterBody3D
## Jogador em primeira pessoa.
## Celular: metade esquerda da tela = andar (joystick virtual);
##          metade direita = olhar (arraste). Botão LANTERNA na tela.
## PC (para testar): WASD andar, clique prende o mouse, ESC solta, F = lanterna.

signal battery_changed(value: float)
signal flashlight_changed(on: bool)

const WALK_SPEED := 3.2
const GRAVITY := 18.0
const STICK_RADIUS := 90.0        # distância em pixels para o joystick virtual no máximo
const MOUSE_SENS := 0.0025
const TOUCH_LOOK_SENS := 0.004
const BATTERY_MAX := 100.0
const BATTERY_USE_PER_SEC := 1.5  # com a lanterna ligada, dura cerca de 67 segundos

var head: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var battery := BATTERY_MAX
var flashlight_on := false

var move_touch := -1              # índice do dedo que está andando
var move_origin := Vector2.ZERO
var move_vec := Vector2.ZERO
var look_touch := -1              # índice do dedo que está olhando
var look_last := Vector2.ZERO


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	head = Node3D.new()
	head.position.y = 1.6
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.05
	camera.far = 150.0
	head.add_child(camera)
	camera.make_current()

	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.95, 0.8)
	flashlight.light_energy = 4.0
	flashlight.spot_range = 30.0
	flashlight.spot_angle = 26.0
	flashlight.shadow_enabled = false   # desligado para ganhar desempenho no celular
	flashlight.visible = false
	camera.add_child(flashlight)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var input: Vector2 = move_vec
	if input == Vector2.ZERO:
		input = _keyboard_vector()
	var dir := global_transform.basis * Vector3(input.x, 0.0, input.y)
	dir.y = 0.0
	velocity.x = dir.x * WALK_SPEED
	velocity.z = dir.z * WALK_SPEED
	move_and_slide()

	if flashlight_on:
		battery = maxf(0.0, battery - BATTERY_USE_PER_SEC * delta)
		battery_changed.emit(battery)
		if battery <= 0.0:
			set_flashlight(false)


func _keyboard_vector() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		v.y += 1.0
	if Input.is_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		v.x += 1.0
	return v.limit_length(1.0)


func set_flashlight(on: bool) -> void:
	if on and battery <= 0.0:
		return
	flashlight_on = on
	flashlight.visible = on
	flashlight_changed.emit(on)


func toggle_flashlight() -> void:
	set_flashlight(not flashlight_on)


func _look(d: Vector2) -> void:
	rotate_y(-d.x)
	head.rotation.x = clampf(head.rotation.x - d.y, -1.3, 1.3)


# Usa _unhandled_input: toques em botões da interface não chegam aqui.
func _unhandled_input(event) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion:
		# Ignora os eventos de mouse gerados pelo toque no celular
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event.device != InputEvent.DEVICE_ID_EMULATION:
			_look(event.relative * MOUSE_SENS)
	elif event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_F:
				toggle_flashlight()
			elif event.keycode == KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _handle_touch(e) -> void:
	var half: float = get_viewport().get_visible_rect().size.x * 0.5
	if e.pressed:
		if e.position.x < half and move_touch == -1:
			move_touch = e.index
			move_origin = e.position
			move_vec = Vector2.ZERO
		elif e.position.x >= half and look_touch == -1:
			look_touch = e.index
			look_last = e.position
	else:
		if e.index == move_touch:
			move_touch = -1
			move_vec = Vector2.ZERO
		if e.index == look_touch:
			look_touch = -1


func _handle_drag(e) -> void:
	if e.index == move_touch:
		move_vec = ((e.position - move_origin) / STICK_RADIUS).limit_length(1.0)
	elif e.index == look_touch:
		var d: Vector2 = e.position - look_last
		look_last = e.position
		_look(d * TOUCH_LOOK_SENS)
