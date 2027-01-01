extends CanvasLayer
## Interface da primeira etapa: barra de bateria, estado da lanterna
## e botão grande LANTERNA para toque.

var player  # o jogador (player.gd); tipo livre porque os sinais são dele
var battery_bar: ProgressBar
var status_label: Label
var light_button: Button


func setup(p) -> void:
	player = p

	battery_bar = ProgressBar.new()
	battery_bar.min_value = 0.0
	battery_bar.max_value = 100.0
	battery_bar.value = 100.0
	battery_bar.show_percentage = false
	battery_bar.custom_minimum_size = Vector2(220, 18)
	battery_bar.position = Vector2(20, 20)
	add_child(battery_bar)

	status_label = Label.new()
	status_label.position = Vector2(20, 44)
	status_label.text = "Bateria: 100%"
	status_label.add_theme_color_override("font_color", Color(0.85, 0.9, 0.85))
	add_child(status_label)

	light_button = Button.new()
	light_button.text = "LANTERNA: OFF"
	light_button.custom_minimum_size = Vector2(200, 90)
	light_button.pressed.connect(player.toggle_flashlight)
	add_child(light_button)

	player.battery_changed.connect(_on_battery)
	player.flashlight_changed.connect(_on_flash)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	light_button.position = Vector2(size.x - 220.0, size.y - 110.0)


func _on_battery(value: float) -> void:
	battery_bar.value = value
	if value <= 0.0:
		status_label.text = "Bateria descarregada"
	else:
		status_label.text = "Bateria: %d%%" % int(value)


func _on_flash(on: bool) -> void:
	light_button.text = "LANTERNA: " + ("ON" if on else "OFF")
