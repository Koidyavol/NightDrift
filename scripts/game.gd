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
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	var moon_fill := DirectionalLight3D.new()
	moon_fill.name = "City night fill light"
	moon_fill.rotation_degrees = Vector3(-48, -28, 0)
	moon_fill.light_color = Color(0.62, 0.72, 1.0)
	moon_fill.light_energy = 0.48
	moon_fill.shadow_enabled = false
	add_child(moon_fill)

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

	# Street lamps illuminate both road edges at regular intervals.
	for i in range(11):
		var lamp_z := 25.0 - float(i) * 23.0
		for side in [-1, 1]:
			var sx := float(side) * 8.15
			var pole := _box("Tiang lampu jalan", Vector3(0.13, 5.2, 0.13), Vector3(sx, 2.6, lamp_z - 95), Color(0.12, 0.16, 0.22))
			add_child(pole)
			var arm := _box("Lengan lampu jalan", Vector3(0.95, 0.12, 0.12), Vector3(sx - float(side) * 0.42, 5.05, lamp_z - 95), Color(0.16, 0.20, 0.27))
			add_child(arm)
			var fixture := _box("Lampu LED jalan", Vector3(0.58, 0.10, 0.30), Vector3(sx - float(side) * 0.82, 4.98, lamp_z - 95), Color(1.0, 0.82, 0.52))
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(1.0, 0.78, 0.42)
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.68, 0.30)
			glow.emission_energy_multiplier = 2.8
			fixture.material_override = glow
			add_child(fixture)
			var light := OmniLight3D.new()
			light.name = "Cahaya lampu jalan"
			light.position = Vector3(sx - float(side) * 0.82, 4.75, lamp_z - 95)
			light.light_color = Color(1.0, 0.78, 0.48)
			light.light_energy = 2.0
			light.omni_range = 17.0
			light.shadow_enabled = false
			add_child(light)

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
		_add_player_headlights(root)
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
	var blue := Color(0.025, 0.13, 0.58)
	var blue_light := Color(0.055, 0.24, 0.88)
	var white := Color(0.91, 0.94, 1.0)
	var glass := Color(0.012, 0.035, 0.058)
	var black := Color(0.008, 0.011, 0.017)
	var carbon := Color(0.025, 0.032, 0.045)
	var alloy := Color(0.48, 0.55, 0.66)

	# Sculpted multi-section body shell: narrower nose, wide arches, tapered tail.
	var body_mesh := _make_bmw_body_mesh()
	var body_instance := MeshInstance3D.new()
	body_instance.name = "BMW E46 sculpted body"
	body_instance.mesh = body_mesh
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = blue
	body_mat.metallic = 0.78
	body_mat.roughness = 0.24
	body_mat.clearcoat_enabled = true
	body_mat.clearcoat = 0.85
	body_mat.clearcoat_roughness = 0.16
	body_instance.material_override = body_mat
	root.add_child(body_instance)

	# Lower front fascia, splitter and rear diffuser.
	root.add_child(_box("Front bumper lower lip", Vector3(1.96, 0.16, 0.24), Vector3(0, 0.38, -2.20), black))
	root.add_child(_box("Carbon front splitter", Vector3(2.16, 0.075, 0.42), Vector3(0, 0.29, -2.23), carbon))
	root.add_child(_box("Rear diffuser", Vector3(1.72, 0.16, 0.34), Vector3(0, 0.34, 2.14), carbon))
	for side in [-1, 1]:
		root.add_child(_box("Diffuser fin", Vector3(0.055, 0.13, 0.34), Vector3(float(side) * 0.48, 0.29, 2.19), alloy))
		root.add_child(_box("Deep side skirt", Vector3(0.13, 0.20, 2.82), Vector3(float(side) * 1.00, 0.40, 0.02), carbon))

	# Sloped glasshouse with a raised roof and visible window framing.
	_add_car_quad(root, "Roof panel", Vector3(-0.66, 1.34, -0.62), Vector3(0.66, 1.34, -0.62), Vector3(0.64, 1.34, 0.57), Vector3(-0.64, 1.34, 0.57), black)
	_add_car_quad(root, "Windshield", Vector3(-0.70, 0.96, -1.02), Vector3(0.70, 0.96, -1.02), Vector3(0.66, 1.32, -0.62), Vector3(-0.66, 1.32, -0.62), glass)
	_add_car_quad(root, "Rear glass", Vector3(-0.64, 1.32, 0.57), Vector3(0.64, 1.32, 0.57), Vector3(0.73, 0.96, 1.12), Vector3(-0.73, 0.96, 1.12), glass)
	_add_car_quad(root, "Left side glass", Vector3(-0.91, 0.98, -0.91), Vector3(-0.68, 1.30, -0.58), Vector3(-0.66, 1.30, 0.53), Vector3(-0.88, 0.98, 0.98), glass)
	_add_car_quad(root, "Right side glass", Vector3(0.91, 0.98, -0.91), Vector3(0.68, 1.30, -0.58), Vector3(0.66, 1.30, 0.53), Vector3(0.88, 0.98, 0.98), glass)
	# Window pillars and roof edge trim.
	for side in [-1, 1]:
		root.add_child(_box("A pillar", Vector3(0.075, 0.42, 0.10), Vector3(float(side) * 0.69, 1.14, -0.83), blue))
		root.add_child(_box("C pillar", Vector3(0.085, 0.40, 0.12), Vector3(float(side) * 0.69, 1.13, 0.82), blue))
		root.add_child(_box("Window belt trim", Vector3(0.035, 0.045, 1.83), Vector3(float(side) * 0.91, 0.96, 0.02), black))

	# Widebody wheel arches and detailed four-wheel assembly.
	for side in [-1, 1]:
		for z in [-1.38, 1.38]:
			var tire := _cylinder("Performance tire", 0.445, 0.31, black)
			tire.position = Vector3(float(side) * 1.03, 0.46, z)
			tire.rotation_degrees.z = 90.0
			root.add_child(tire)
			var rim := _cylinder("Forged alloy wheel", 0.305, 0.325, alloy)
			rim.position = Vector3(float(side) * 1.055, 0.46, z)
			rim.rotation_degrees.z = 90.0
			root.add_child(rim)
			var hub := _cylinder("Wheel center cap", 0.085, 0.34, black)
			hub.position = Vector3(float(side) * 1.075, 0.46, z)
			hub.rotation_degrees.z = 90.0
			root.add_child(hub)
			for spoke_index in range(5):
				var angle := TAU * float(spoke_index) / 5.0
				var spoke := _box("Five spoke alloy", Vector3(0.035, 0.30, 0.055), Vector3(float(side) * 1.085, 0.46 + sin(angle) * 0.15, z + cos(angle) * 0.15), alloy)
				spoke.rotation.x = angle
				root.add_child(spoke)
			# Subtle arch lip follows the tire circumference.
			var arch := TorusMesh.new()
			arch.inner_radius = 0.035
			arch.outer_radius = 0.49
			arch.rings = 36
			arch.ring_segments = 8
			var arch_node := MeshInstance3D.new()
			arch_node.name = "Widebody wheel arch lip"
			arch_node.mesh = arch
			arch_node.position = Vector3(float(side) * 0.995, 0.48, z)
			arch_node.rotation_degrees.z = 90.0
			var arch_mat := StandardMaterial3D.new()
			arch_mat.albedo_color = blue_light
			arch_mat.metallic = 0.68
			arch_mat.roughness = 0.27
			arch_node.material_override = arch_mat
			root.add_child(arch_node)

	# BMW-inspired front kidney grille, intakes and lamps.
	root.add_child(_box("Twin kidney grille left", Vector3(0.24, 0.23, 0.055), Vector3(-0.16, 0.69, -2.235), black))
	root.add_child(_box("Twin kidney grille right", Vector3(0.24, 0.23, 0.055), Vector3(0.16, 0.69, -2.235), black))
	root.add_child(_box("Lower central intake", Vector3(0.94, 0.15, 0.06), Vector3(0, 0.48, -2.245), black))
	for side in [-1, 1]:
		root.add_child(_box("Front side intake", Vector3(0.32, 0.18, 0.055), Vector3(float(side) * 0.78, 0.48, -2.20), black))
		root.add_child(_box("Xenon headlight housing", Vector3(0.50, 0.11, 0.10), Vector3(float(side) * 0.66, 0.79, -2.12), Color(0.70, 0.84, 1.0)))
		root.add_child(_box("Headlight inner projector", Vector3(0.20, 0.055, 0.045), Vector3(float(side) * 0.66, 0.82, -2.18), white))
		root.add_child(_box("Red rear lamp", Vector3(0.47, 0.13, 0.09), Vector3(float(side) * 0.59, 0.73, 2.18), Color(0.78, 0.018, 0.028)))
		root.add_child(_box("Rear lamp white strip", Vector3(0.22, 0.045, 0.025), Vector3(float(side) * 0.59, 0.74, 2.23), Color(1.0, 0.72, 0.62)))
		var exhaust := _cylinder("Titanium exhaust", 0.075, 0.18, alloy)
		exhaust.position = Vector3(float(side) * 0.55, 0.43, 2.24)
		exhaust.rotation_degrees.z = 90.0
		root.add_child(exhaust)
		root.add_child(_box("Side mirror", Vector3(0.22, 0.13, 0.24), Vector3(float(side) * 0.96, 1.02, -0.77), blue_light))

	# Sculpted hood details and the signature blue / white racing livery.
	for side in [-1, 1]:
		root.add_child(_box("Hood power vent", Vector3(0.22, 0.035, 0.42), Vector3(float(side) * 0.61, 0.91, -1.56), black))
		root.add_child(_box("Hood racing stripe", Vector3(0.105, 0.018, 1.18), Vector3(float(side) * 0.22, 0.965, -1.46), white))
		root.add_child(_box("Roof racing stripe", Vector3(0.105, 0.018, 1.10), Vector3(float(side) * 0.22, 1.415, -0.02), blue_light))
		root.add_child(_box("Front fender vent", Vector3(0.30, 0.10, 0.045), Vector3(float(side) * 0.94, 0.78, -1.05), black))

	# Tall GT wing with shaped end plates and twin mounts.
	for side in [-1, 1]:
		root.add_child(_box("GT wing upright", Vector3(0.085, 0.46, 0.12), Vector3(float(side) * 0.66, 1.19, 1.78), alloy))
		root.add_child(_box("GT wing end plate", Vector3(0.055, 0.25, 0.38), Vector3(float(side) * 1.08, 1.42, 1.78), black))
	root.add_child(_box("Large GT rear wing", Vector3(2.30, 0.12, 0.34), Vector3(0, 1.43, 1.78), black))
	root.add_child(_box("Wing blue center panel", Vector3(0.72, 0.025, 0.29), Vector3(0, 1.50, 1.78), blue_light))

func _add_player_headlights(root: Node3D) -> void:
	for side in [-1, 1]:
		var beam := SpotLight3D.new()
		beam.name = "Sorot lampu depan BMW"
		beam.position = Vector3(float(side) * 0.66, 0.82, -2.10)
		beam.rotation_degrees = Vector3(-5, 0, 0)
		beam.light_color = Color(0.72, 0.86, 1.0)
		beam.light_energy = 3.2
		beam.spot_range = 34.0
		beam.spot_angle = 34.0
		beam.spot_attenuation = 1.1
		beam.shadow_enabled = false
		root.add_child(beam)

func _make_bmw_body_mesh() -> ArrayMesh:
	var stations := [
		[-2.30, 0.78, 0.40, 0.50, 0.82],
		[-2.12, 0.91, 0.38, 0.53, 0.91],
		[-1.72, 0.99, 0.37, 0.55, 0.96],
		[-1.35, 1.04, 0.38, 0.57, 0.99],
		[-0.72, 1.01, 0.39, 0.58, 0.98],
		[0.00, 1.00, 0.39, 0.58, 0.97],
		[0.72, 1.03, 0.39, 0.57, 0.98],
		[1.35, 1.04, 0.40, 0.56, 0.97],
		[1.78, 0.98, 0.42, 0.55, 0.92],
		[2.12, 0.88, 0.46, 0.56, 0.84],
		[2.28, 0.73, 0.50, 0.59, 0.72]
	]
	var ring_points: Array = []
	for station in stations:
		var z: float = station[0]
		var w: float = station[1]
		var bottom: float = station[2]
		var shoulder: float = station[3]
		var top: float = station[4]
		ring_points.append([
			Vector3(-w * 0.78, top, z),
			Vector3(-w * 0.94, shoulder, z),
			Vector3(-w, bottom + 0.12, z),
			Vector3(-w * 0.88, bottom, z),
			Vector3(w * 0.88, bottom, z),
			Vector3(w, bottom + 0.12, z),
			Vector3(w * 0.94, shoulder, z),
			Vector3(w * 0.78, top, z)
		])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(ring_points.size() - 1):
		for j in range(8):
			var j2: int = (j + 1) % 8
			var a: Vector3 = ring_points[i][j]
			var b: Vector3 = ring_points[i + 1][j]
			var c: Vector3 = ring_points[i + 1][j2]
			var d: Vector3 = ring_points[i][j2]
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(c)
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(d)
	st.generate_normals()
	return st.commit()

func _add_car_quad(root: Node3D, label: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.42
	material.roughness = 0.20
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	root.add_child(instance)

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
