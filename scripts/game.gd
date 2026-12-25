extends Node3D

const ROAD_WIDTH := 18.0
const ROAD_LENGTH := 260.0
const ACCELERATION := 25.0
const MAX_SPEED := 58.0
const REVERSE_SPEED := 18.0
const STEER_RATE := 1.85

var speed := 0.0
var steering := 0.0
var player: Node3D
var camera: Camera3D
var speed_label: Label
var status_label: Label
var touch := {"left": false, "right": false, "gas": false, "brake": false}
var traffic: Array[Node3D] = []

func _ready() -> void:
	_build_world()
	_build_player()
	_build_traffic()
	_build_camera()
	_build_hud()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.012, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.65)
	env.ambient_light_energy = 0.65
	world_env.environment = env
	add_child(world_env)

	var road := _box("Jalan Aspal", Vector3(ROAD_WIDTH, 0.25, ROAD_LENGTH), Vector3(0, -0.15, -95), Color(0.055, 0.06, 0.085))
	add_child(road)
	var ground := _box("Lantai Kota", Vector3(180, 0.2, 360), Vector3(0, -0.42, -95), Color(0.018, 0.025, 0.045))
	add_child(ground)

	for x in [-1, 1]:
		for i in range(14):
			var z := 28.0 - float(i) * 19.0
			var dash := _box("Garis Jalan", Vector3(0.16, 0.035, 7.0), Vector3(float(x) * 4.5, 0.015, z - 95), Color(0.8, 0.85, 0.95))
			add_child(dash)
		var rail := _box("Pembatas Neon", Vector3(0.22, 0.55, ROAD_LENGTH), Vector3(float(x) * 9.2, 0.25, -95), Color(0.0, 0.8, 1.0))
		add_child(rail)

	for i in range(22):
		var z := 35.0 - float(i) * 13.0
		for side in [-1, 1]:
			var h := 8.0 + float((i * 7 + side * 3) % 9)
			var building := _box("Gedung Kota", Vector3(5.0, h, 7.0), Vector3(float(side) * 17.0, h / 2.0 - 0.2, z - 95), Color(0.035, 0.045, 0.09))
			add_child(building)
			var sign := _box("Papan Neon", Vector3(0.12, 1.0, 3.0), Vector3(float(side) * 14.35, 2.8, z - 95), Color(0.95, 0.08 if i % 2 == 0 else 0.55, 0.55 if i % 2 == 0 else 1.0))
			add_child(sign)

func _build_player() -> void:
	player = _make_car(Color(0.04, 0.45, 0.95), true)
	player.position = Vector3(0, 0.25, 5)
	add_child(player)

func _build_traffic() -> void:
	for i in range(7):
		var car := _make_car([Color(0.85, 0.12, 0.18), Color(0.85, 0.75, 0.12), Color(0.65, 0.65, 0.72)][i % 3], false)
		car.position = Vector3([-5.0, 5.0, 0.0][i % 3], 0.25, -18.0 - float(i) * 31.0)
		add_child(car)
		traffic.append(car)

func _make_car(color: Color, is_player: bool) -> Node3D:
	var root := Node3D.new()
	if is_player:
		_build_bmw_m3_gtr(root)
		return root

	var body := _box("Bodi Mobil", Vector3(1.85, 0.62, 3.8), Vector3(0, 0.42, 0), color)
	root.add_child(body)
	var cabin := _box("Kabin", Vector3(1.42, 0.48, 1.8), Vector3(0, 0.94, -0.18), Color(0.025, 0.055, 0.09))
	root.add_child(cabin)
	var hood := _box("Kap Mesin", Vector3(1.62, 0.12, 0.8), Vector3(0, 0.78, -1.25), color.lightened(0.18))
	root.add_child(hood)
	for side in [-1, 1]:
		for z in [-1.2, 1.2]:
			var wheel := _box("Ban", Vector3(0.28, 0.52, 0.85), Vector3(float(side) * 0.98, 0.3, z), Color(0.008, 0.009, 0.014))
			root.add_child(wheel)
		var lamp := _box("Lampu", Vector3(0.42, 0.12, 0.12), Vector3(float(side) * 0.55, 0.55, -1.93), Color(1.0, 0.12, 0.12))
		root.add_child(lamp)
	return root

func _build_bmw_m3_gtr(root: Node3D) -> void:
	var blue := Color(0.025, 0.16, 0.72)
	var white := Color(0.88, 0.92, 0.98)
	var glass := Color(0.018, 0.045, 0.075)
	var black := Color(0.008, 0.012, 0.02)
	var metal := Color(0.48, 0.55, 0.66)

	# Wide coupe body, hood and rear deck.
	root.add_child(_box("BMW M3 GTR Widebody", Vector3(1.98, 0.48, 4.45), Vector3(0, 0.62, 0), blue))
	root.add_child(_box("Kap Mesin", Vector3(1.78, 0.16, 1.28), Vector3(0, 0.91, -1.42), blue.lightened(0.12)))
	root.add_child(_box("Front Bumper", Vector3(2.02, 0.22, 0.28), Vector3(0, 0.43, -2.22), black))
	root.add_child(_box("Rear Diffuser", Vector3(1.72, 0.18, 0.25), Vector3(0, 0.42, 2.18), black))
	root.add_child(_box("Kabin Kaca Gelap", Vector3(1.48, 0.52, 1.92), Vector3(0, 1.02, -0.12), glass))
	root.add_child(_box("Atap", Vector3(1.35, 0.12, 1.12), Vector3(0, 1.31, -0.12), black))
	root.add_child(_box("Kaca Depan", Vector3(1.34, 0.035, 0.48), Vector3(0, 1.22, -0.86), Color(0.06, 0.13, 0.19)))
	root.add_child(_box("Kaca Belakang", Vector3(1.30, 0.035, 0.42), Vector3(0, 1.22, 0.66), Color(0.06, 0.13, 0.19)))

	# White racing stripes on hood and roof.
	for side in [-1, 1]:
		root.add_child(_box("Garis Balap Kap", Vector3(0.13, 0.025, 1.12), Vector3(float(side) * 0.23, 1.005, -1.43), white))
		root.add_child(_box("Garis Balap Atap", Vector3(0.13, 0.025, 1.02), Vector3(float(side) * 0.23, 1.385, -0.12), blue))
		root.add_child(_box("Side Skirt", Vector3(0.14, 0.18, 2.9), Vector3(float(side) * 0.99, 0.43, 0), black))
		root.add_child(_box("Lampu Depan", Vector3(0.48, 0.10, 0.12), Vector3(float(side) * 0.62, 0.77, -2.12), Color(0.78, 0.92, 1.0)))
		root.add_child(_box("Lampu Belakang", Vector3(0.48, 0.10, 0.10), Vector3(float(side) * 0.60, 0.72, 2.16), Color(0.9, 0.025, 0.035)))
		root.add_child(_box("Spion", Vector3(0.24, 0.16, 0.25), Vector3(float(side) * 0.86, 1.02, -0.72), blue))

	# Four separate 3D tires and alloy hubs.
	for side in [-1, 1]:
		for z in [-1.38, 1.38]:
			var tire := _cylinder("Ban Sport", 0.43, 0.30, black)
			tire.position = Vector3(float(side) * 1.02, 0.43, z)
			tire.rotation_degrees.z = 90.0
			root.add_child(tire)
			var rim := _cylinder("Velg Alloy", 0.27, 0.315, metal)
			rim.position = Vector3(float(side) * 1.04, 0.43, z)
			rim.rotation_degrees.z = 90.0
			root.add_child(rim)
			var hub := _cylinder("Hub Velg", 0.09, 0.33, black)
			hub.position = Vector3(float(side) * 1.055, 0.43, z)
			hub.rotation_degrees.z = 90.0
			root.add_child(hub)

	# GT racing rear wing with two supports.
	for side in [-1, 1]:
		root.add_child(_box("Dudukan Spoiler", Vector3(0.10, 0.42, 0.14), Vector3(float(side) * 0.66, 1.12, 1.78), metal))
	root.add_child(_box("Spoiler GT", Vector3(2.28, 0.13, 0.34), Vector3(0, 1.36, 1.88), black))
	root.add_child(_box("Grille Depan", Vector3(0.62, 0.18, 0.035), Vector3(0, 0.62, -2.365), black))

func _cylinder(label: String, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.72 if label == "Velg Alloy" else 0.05
	material.roughness = 0.32 if label == "Velg Alloy" else 0.88
	instance.material_override = material
	return instance

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 7.5, 13.5)
	camera.rotation_degrees = Vector3(-19, 0, 0)
	camera.current = true
	add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(220, 72)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "NIGHTDRIFT  //  NIGHT RUN"
	title.add_theme_color_override("font_color", Color(0.1, 0.85, 1.0))
	column.add_child(title)
	speed_label = Label.new()
	speed_label.text = "0 KM/H"
	speed_label.add_theme_font_size_override("font_size", 25)
	column.add_child(speed_label)
	status_label = Label.new()
	status_label.text = "PROTOTIPE • MODE ARCADE"
	status_label.position = Vector2(18, 96)
	layer.add_child(status_label)

	var controls := HBoxContainer.new()
	controls.anchor_left = 0.0
	controls.anchor_top = 1.0
	controls.anchor_right = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = 18
	controls.offset_top = -82
	controls.offset_right = -18
	controls.offset_bottom = -14
	controls.add_theme_constant_override("separation", 10)
	layer.add_child(controls)
	_add_touch_button(controls, "KIRI", "left")
	_add_touch_button(controls, "KANAN", "right")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)
	_add_touch_button(controls, "REM", "brake")
	_add_touch_button(controls, "GAS", "gas")

func _add_touch_button(parent: HBoxContainer, caption: String, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(100, 58)
	button.modulate = Color(0.65, 0.9, 1.0, 0.92)
	button.button_down.connect(func(): touch[action] = true)
	button.button_up.connect(func(): touch[action] = false)
	parent.add_child(button)

func _physics_process(delta: float) -> void:
	var gas: bool = Input.is_action_pressed("ui_up") or bool(touch["gas"])
	var brake: bool = Input.is_action_pressed("ui_down") or bool(touch["brake"])
	var left: bool = Input.is_action_pressed("ui_left") or bool(touch["left"])
	var right: bool = Input.is_action_pressed("ui_right") or bool(touch["right"])
	if gas:
		speed = move_toward(speed, MAX_SPEED, ACCELERATION * delta)
	elif brake:
		speed = move_toward(speed, -REVERSE_SPEED, ACCELERATION * delta)
	else:
		speed = move_toward(speed, 0.0, 8.0 * delta)

	steering = float(right) - float(left)
	var steer_factor: float = clampf(absf(speed) / 18.0, 0.15, 1.0)
	player.position.x += steering * STEER_RATE * steer_factor * delta * (1.0 if speed >= 0.0 else -1.0)
	player.position.x = clamp(player.position.x, -7.2, 7.2)
	player.position.z -= speed * delta * 0.34
	player.rotation.y = lerp_angle(player.rotation.y, -steering * 0.22, delta * 5.0)
	for car in traffic:
		car.position.z += maxf(speed, 12.0) * delta * 0.22
		if car.position.z > 16.0:
			car.position.z = -210.0 - randf() * 35.0
			car.position.x = [-5.0, 0.0, 5.0][randi() % 3]
	camera.position.x = lerp(camera.position.x, player.position.x * 0.45, delta * 2.5)
	camera.position.z = player.position.z + 13.5
	camera.look_at(player.position + Vector3(0, 0.2, -7), Vector3.UP)
	speed_label.text = str(int(absf(speed) * 3.6)) + " KM/H"
	status_label.text = "JALAN: " + ("LURUS" if absf(steering) < 0.1 else "BELOK") + "   •   " + ("GAS" if gas else "MELUNCUR")

func _box(label: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.25
	material.roughness = 0.42
	instance.material_override = material
	return instance
