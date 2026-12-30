extends Node3D

const WORLD_LIMIT := 92.0
const PLAYER_SPEED := 5.2
const SPRINT_SPEED := 8.0
const GRAVITY := 24.0

var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var health := 100.0
var stamina := 100.0
var kills := 0
var attack_cooldown := 0.0
var hurt_cooldown := 0.0
var zombies: Array[CharacterBody3D] = []
var hud: Label
var status_label: Label
var health_bar: ProgressBar
var stamina_bar: ProgressBar
var mouse_captured := true
var world_materials: Dictionary = {}

func _ready() -> void:
	_seed_materials()
	_build_environment()
	_build_settlement()
	_build_player()
	_build_zombies()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if player == null:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	_update_player(delta)
	_update_zombies(delta)
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured:
		camera_pivot.rotate_y(-event.relative.x * 0.0025)
		camera.rotate_x(-event.relative.y * 0.0022)
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-48), deg_to_rad(28))
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			mouse_captured = not mouse_captured
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_captured else Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_F:
			_melee_attack()
		elif event.keycode == KEY_E:
			_interact()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mouse_captured:
		_melee_attack()

func _seed_materials() -> void:
	world_materials = {
		"asphalt": _mat(Color(0.105, 0.115, 0.11), 0.92),
		"concrete": _mat(Color(0.43, 0.43, 0.39), 0.9),
		"plaster": _mat(Color(0.55, 0.49, 0.39), 0.9),
		"old_green": _mat(Color(0.26, 0.34, 0.27), 0.9),
		"brick": _mat(Color(0.34, 0.20, 0.16), 0.92),
		"roof": _mat(Color(0.16, 0.18, 0.17), 0.88),
		"glass": _mat(Color(0.12, 0.20, 0.21, 0.72), 0.22, 0.1),
		"wood": _mat(Color(0.25, 0.17, 0.11), 0.9),
		"rust": _mat(Color(0.31, 0.19, 0.12), 0.88),
		"grass": _mat(Color(0.18, 0.22, 0.15), 1.0),
		"yellow": _mat(Color(0.62, 0.47, 0.17), 0.8),
		"white": _mat(Color(0.72, 0.70, 0.62), 0.8),
		"zombie": _mat(Color(0.30, 0.37, 0.28), 0.95),
		"blood": _mat(Color(0.25, 0.035, 0.025), 0.85)
	}

func _mat(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.14, 0.16)
	sky_mat.sky_horizon_color = Color(0.38, 0.34, 0.27)
	sky_mat.ground_bottom_color = Color(0.08, 0.09, 0.07)
	sky_mat.ground_horizon_color = Color(0.28, 0.27, 0.22)
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.43, 0.39)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.31, 0.31, 0.27)
	e.fog_density = 0.006
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.025
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -28, 0)
	sun.light_color = Color(0.83, 0.76, 0.62)
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 8, 0)
	fill.omni_range = 36
	fill.light_color = Color(0.38, 0.43, 0.39)
	fill.light_energy = 0.35
	add_child(fill)

func _build_settlement() -> void:
	_box_static("Ground", Vector3(0, -0.55, 0), Vector3(190, 1, 190), world_materials.grass)
	_box_static("Main asphalt road", Vector3(0, -0.035, 0), Vector3(15, 0.08, 178), world_materials.asphalt)
	_box_static("Cross street", Vector3(0, 0.01, 5), Vector3(178, 0.08, 12), world_materials.asphalt)
	for z in [-62.0, -35.0, -8.0, 20.0, 48.0, 73.0]:
		_box_static("Road marking", Vector3(0, 0.015, z), Vector3(0.22, 0.025, 3.2), world_materials.yellow)
	_apartment(Vector3(-30, 0, -44), 3, false)
	_apartment(Vector3(30, 0, -48), 4, true)
	_apartment(Vector3(-32, 0, 38), 3, true)
	_house(Vector3(-48, 0, -5), true)
	_house(Vector3(48, 0, 1), false)
	_house(Vector3(-49, 0, 59), false)
	_house(Vector3(49, 0, 57), true)
	_house(Vector3(-65, 0, 22), true)
	_school(Vector3(0, 0, -61))
	_shop(Vector3(20, 0, 18), "ПРОДУКТЫ")
	_shop(Vector3(-21, 0, 19), "МАГАЗИН")
	_clinic(Vector3(0, 0, 55))
	_bus_stop(Vector3(11, 0, -13))
	_ruin(Vector3(34, 0, 35))
	_ruin(Vector3(-7, 0, 78))
	for x in [-57.0, -42.0, 43.0, 58.0]:
		_fence(Vector3(x, 0, 0), 17.0)
	for z in [-75.0, -25.0, 32.0, 70.0]:
		_pole(Vector3(9.5, 0, z))
	for p in [Vector3(-70,0,-55), Vector3(68,0,-34), Vector3(-70,0,48), Vector3(69,0,67), Vector3(15,0,42), Vector3(-15,0,-20), Vector3(57,0,-68)]:
		_tree(p)
	_car(Vector3(5, 0, 30), 0.7)
	_car(Vector3(-5, 0, -25), -0.3)
	_car(Vector3(39, 0, -9), 1.5)
	for i in range(16):
		var x := float((i % 4) * 9 - 13)
		var z := float(int(i / 4) * 16 - 24)
		_rubble(Vector3(x, 0, z))

func _apartment(origin: Vector3, floors: int, damaged: bool) -> void:
	var h := float(floors) * 3.2
	_box_static("Apartment block", origin + Vector3(0, h * 0.5, 0), Vector3(15, h, 10), world_materials.brick if damaged else world_materials.plaster)
	_box_static("Flat roof", origin + Vector3(0, h + 0.18, 0), Vector3(15.5, 0.36, 10.5), world_materials.roof)
	for floor in range(floors):
		for x in [-5.5, -1.8, 1.8, 5.5]:
			for side in [-1.0, 1.0]:
				var win := Vector3(x, 1.65 + floor * 3.2, side * 5.06)
				_box_visual("Window", origin + win, Vector3(1.35, 1.25, 0.10), world_materials.glass)
				_box_visual("Window frame", origin + win + Vector3(0, 0, 0.07), Vector3(1.48, 0.09, 0.12), world_materials.concrete)
	_box_visual("Entrance", origin + Vector3(0, 1.1, 5.08), Vector3(1.5, 2.2, 0.16), world_materials.wood)
	if damaged:
		_box_visual("Broken facade", origin + Vector3(6.5, h - 1.0, 5.12), Vector3(2.4, 1.9, 0.12), world_materials.concrete)
		_box_visual("Exposed wall", origin + Vector3(7.65, h - 1.5, 0), Vector3(0.18, 2.8, 5.0), world_materials.rust)

func _house(origin: Vector3, damaged: bool) -> void:
	_box_static("Private house", origin + Vector3(0, 1.6, 0), Vector3(10, 3.2, 8), world_materials.old_green if not damaged else world_materials.plaster)
	_box_static("Pitched roof", origin + Vector3(0, 3.65, 0), Vector3(10.8, 0.55, 8.8), world_materials.roof)
	_box_visual("Front door", origin + Vector3(0, 1.05, 4.06), Vector3(1.2, 2.1, 0.12), world_materials.wood)
	for x in [-3.0, 3.0]:
		_box_visual("House window", origin + Vector3(x, 1.9, 4.07), Vector3(1.55, 1.1, 0.1), world_materials.glass)
	_fence(origin + Vector3(0, 0, 7), 11)
	if damaged:
		_box_visual("Collapsed wall", origin + Vector3(4.6, 0.7, 0), Vector3(0.35, 1.4, 3.5), world_materials.concrete)
	_rubble(origin + Vector3(-6, 0, 4))

func _school(origin: Vector3) -> void:
	_box_static("School building", origin + Vector3(0, 2.2, 0), Vector3(29, 4.4, 13), world_materials.plaster)
	_box_static("School roof", origin + Vector3(0, 4.55, 0), Vector3(29.5, 0.35, 13.5), world_materials.roof)
	_box_visual("School sign", origin + Vector3(0, 3.3, 6.58), Vector3(7, 0.8, 0.12), world_materials.old_green)
	for x in [-11,-7,-3,3,7,11]:
		_box_visual("School window", origin + Vector3(x, 2.7, 6.58), Vector3(1.6, 1.45, 0.1), world_materials.glass)
	_box_visual("School entrance", origin + Vector3(0, 1.2, 6.62), Vector3(2.1, 2.4, 0.15), world_materials.wood)
	_box_visual("Court", origin + Vector3(0, 0.05, -17), Vector3(20, 0.1, 12), world_materials.asphalt)
	_box_visual("Basketball backboard", origin + Vector3(-8, 3.1, -17), Vector3(0.15, 1.2, 1.7), world_materials.white)

func _shop(origin: Vector3, sign_text: String) -> void:
	_box_static("Rural shop", origin + Vector3(0, 1.8, 0), Vector3(11, 3.6, 8), world_materials.old_green)
	_box_static("Shop roof", origin + Vector3(0, 3.75, 0), Vector3(11.5, 0.35, 8.5), world_materials.roof)
	_box_visual("Shop sign", origin + Vector3(0, 3.0, 4.08), Vector3(6.2, 0.65, 0.12), world_materials.yellow)
	_box_visual("Shop window", origin + Vector3(-2.8, 1.9, 4.08), Vector3(2.5, 1.45, 0.1), world_materials.glass)
	_box_visual("Shop door", origin + Vector3(2.2, 1.1, 4.1), Vector3(1.2, 2.2, 0.14), world_materials.wood)

func _clinic(origin: Vector3) -> void:
	_box_static("Rural clinic", origin + Vector3(0, 1.7, 0), Vector3(17, 3.4, 10), world_materials.concrete)
	_box_static("Clinic roof", origin + Vector3(0, 3.55, 0), Vector3(17.5, 0.3, 10.5), world_materials.roof)
	_box_visual("Clinic sign", origin + Vector3(0, 2.8, 5.08), Vector3(3.2, 0.7, 0.1), world_materials.white)
	_box_visual("Clinic door", origin + Vector3(0, 1.1, 5.1), Vector3(1.25, 2.2, 0.12), world_materials.wood)

func _ruin(origin: Vector3) -> void:
	_box_static("Ruined building shell", origin + Vector3(0, 1.0, 0), Vector3(12, 2, 10), world_materials.concrete)
	_box_visual("Broken upper wall", origin + Vector3(-4, 3.1, -3), Vector3(4, 2.2, 0.35), world_materials.brick)
	_box_visual("Broken pillar", origin + Vector3(5.5, 2.2, 4.4), Vector3(0.45, 4.4, 0.45), world_materials.concrete)
	_rubble(origin + Vector3(0, 0, 5))

func _bus_stop(origin: Vector3) -> void:
	_box_visual("Bus stop roof", origin + Vector3(0, 2.6, 0), Vector3(5, 0.25, 2.1), world_materials.rust)
	for x in [-2.2, 2.2]:
		_box_visual("Bus stop post", origin + Vector3(x, 1.3, 0), Vector3(0.12, 2.6, 0.12), world_materials.rust)
	_box_visual("Bus stop bench", origin + Vector3(0, 0.55, 0.6), Vector3(2.5, 0.15, 0.5), world_materials.wood)

func _fence(origin: Vector3, length: float) -> void:
	for i in range(int(length / 1.5)):
		var x := float(i) * 1.5 - length * 0.5
		_box_visual("Fence slat", origin + Vector3(x, 0.85, 0), Vector3(0.12, 1.7, 0.12), world_materials.wood)
	_box_visual("Fence rail", origin + Vector3(0, 1.25, 0), Vector3(length, 0.12, 0.12), world_materials.wood)

func _pole(origin: Vector3) -> void:
	_box_visual("Power pole", origin + Vector3(0, 4, 0), Vector3(0.22, 8, 0.22), world_materials.wood)
	_box_visual("Power crossbar", origin + Vector3(0, 7.2, 0), Vector3(2.0, 0.15, 0.15), world_materials.wood)

func _tree(origin: Vector3) -> void:
	_box_visual("Tree trunk", origin + Vector3(0, 2.2, 0), Vector3(0.65, 4.4, 0.65), world_materials.wood)
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 2.2
	mesh.height = 4.4
	crown.mesh = mesh
	crown.position = origin + Vector3(0, 5.1, 0)
	crown.material_override = _mat(Color(0.16, 0.23, 0.16), 1.0)
	add_child(crown)

func _car(origin: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = origin
	root.rotation.y = yaw
	add_child(root)
	_box_visual_at(root, "Abandoned car body", Vector3(0, 0.85, 0), Vector3(4.5, 1.25, 2.0), world_materials.rust)
	_box_visual_at(root, "Car roof", Vector3(-0.2, 1.65, 0), Vector3(2.5, 0.8, 1.8), world_materials.concrete)
	for x in [-1.5, 1.5]:
		for z in [-1.05, 1.05]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.22
			wheel.mesh = cyl
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.45, z)
			wheel.material_override = world_materials.asphalt
			root.add_child(wheel)

func _rubble(origin: Vector3) -> void:
	for i in range(4):
		var chunk := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(randf_range(0.25, 1.0), randf_range(0.15, 0.5), randf_range(0.25, 0.9))
		chunk.mesh = mesh
		chunk.position = origin + Vector3(randf_range(-1.7, 1.7), mesh.size.y * 0.5, randf_range(-1.7, 1.7))
		chunk.rotation.y = randf_range(0, TAU)
		chunk.material_override = world_materials.concrete
		add_child(chunk)

func _box_visual(label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	mesh_instance.name = label
	add_child(mesh_instance)

func _box_visual_at(parent: Node3D, label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	mesh_instance.name = label
	parent.add_child(mesh_instance)

func _box_static(label: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.2, 8)
	player.floor_snap_length = 0.35
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var visual := MeshInstance3D.new()
	visual.mesh = capsule
	visual.position.y = 0.9
	visual.material_override = _mat(Color(0.20, 0.24, 0.23), 0.82)
	player.add_child(visual)
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	player.add_child(col)
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.45
	player.add_child(camera_pivot)
	var spring := SpringArm3D.new()
	spring.spring_length = 5.2
	spring.margin = 0.25
	camera_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.15, 0)
	camera.fov = 76
	spring.add_child(camera)
	camera.current = true
	add_child(player)

func _build_zombies() -> void:
	var spawn_points := [
		Vector3(-27, 0.2, -35), Vector3(28, 0.2, -39),
		Vector3(-43, 0.2, 6), Vector3(42, 0.2, 10),
		Vector3(0, 0.2, -48), Vector3(4, 0.2, 53),
		Vector3(-31, 0.2, 43), Vector3(35, 0.2, 34),
		Vector3(-54, 0.2, 57), Vector3(51, 0.2, -57)
	]
	for p in spawn_points:
		var z := CharacterBody3D.new()
		z.name = "Infected"
		z.position = p
		z.set_meta("health", 60.0)
		z.set_meta("attack_timer", randf_range(0.3, 1.2))
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = 0.43
		body_mesh.height = 1.85
		var visual := MeshInstance3D.new()
		visual.mesh = body_mesh
		visual.position.y = 0.92
		visual.material_override = world_materials.zombie
		z.add_child(visual)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.27
		head_mesh.height = 0.54
		head.mesh = head_mesh
		head.position = Vector3(0, 1.92, 0)
		head.material_override = world_materials.zombie
		z.add_child(head)
		var collision := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.43
		cap.height = 1.85
		collision.shape = cap
		collision.position.y = 0.92
		z.add_child(collision)
		add_child(z)
		zombies.append(z)

func _update_player(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_A): input.x -= 1.0
	if Input.is_key_pressed(KEY_D): input.x += 1.0
	if Input.is_key_pressed(KEY_W): input.y -= 1.0
	if Input.is_key_pressed(KEY_S): input.y += 1.0
	input = input.normalized()
	var forward := -camera_pivot.global_transform.basis.z
	var right := camera_pivot.global_transform.basis.x
	var direction := (right * input.x + forward * input.y)
	direction.y = 0
	direction = direction.normalized()
	var sprinting := Input.is_key_pressed(KEY_SHIFT) and stamina > 1.0 and input.length() > 0.1
	var speed := SPRINT_SPEED if sprinting else PLAYER_SPEED
	if sprinting:
		stamina = maxf(0.0, stamina - 23.0 * delta)
	else:
		stamina = minf(100.0, stamina + 13.0 * delta)
	if direction.length() > 0.1:
		player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 20.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 20.0 * delta)
		var target_yaw := atan2(-direction.x, -direction.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 9.0 * delta)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 18.0 * delta)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 18.0 * delta)
	if player.is_on_floor():
		if Input.is_key_pressed(KEY_SPACE):
			player.velocity.y = 7.2
	else:
		player.velocity.y -= GRAVITY * delta
	player.move_and_slide()
	player.global_position.x = clampf(player.global_position.x, -WORLD_LIMIT, WORLD_LIMIT)
	player.global_position.z = clampf(player.global_position.z, -WORLD_LIMIT, WORLD_LIMIT)

func _update_zombies(delta: float) -> void:
	for z in zombies:
		if not is_instance_valid(z):
			continue
		var hp := float(z.get_meta("health", 0.0))
		if hp <= 0:
			continue
		var to_player := player.global_position - z.global_position
		to_player.y = 0
		var distance := to_player.length()
		var dir := to_player.normalized()
		if distance < 23.0 and distance > 1.35:
			z.velocity.x = move_toward(z.velocity.x, dir.x * 2.15, 5.0 * delta)
			z.velocity.z = move_toward(z.velocity.z, dir.z * 2.15, 5.0 * delta)
			z.rotation.y = lerp_angle(z.rotation.y, atan2(-dir.x, -dir.z), 5.0 * delta)
		else:
			z.velocity.x = move_toward(z.velocity.x, 0.0, 4.0 * delta)
			z.velocity.z = move_toward(z.velocity.z, 0.0, 4.0 * delta)
		if z.is_on_floor():
			z.velocity.y = 0
		else:
			z.velocity.y -= GRAVITY * delta
		z.move_and_slide()
		var timer := float(z.get_meta("attack_timer", 0.0)) - delta
		if distance < 1.55 and timer <= 0.0 and hurt_cooldown <= 0.0:
			health = maxf(0.0, health - 9.0)
			hurt_cooldown = 0.65
			timer = 1.0
			status_label.text = "ТЕБЯ ЗАМЕТИЛИ. ОТХОДИ!"
		z.set_meta("attack_timer", timer)
	if health <= 0:
		status_label.text = "ТЫ ПОГИБ — нажми R, чтобы начать заново"
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()

func _melee_attack() -> void:
	if attack_cooldown > 0.0 or health <= 0.0:
		return
	attack_cooldown = 0.55
	var best: CharacterBody3D = null
	var best_distance := 2.6
	for z in zombies:
		if not is_instance_valid(z) or float(z.get_meta("health", 0.0)) <= 0.0:
			continue
		var offset := z.global_position - player.global_position
		offset.y = 0
		var d := offset.length()
		var facing := -player.global_transform.basis.z.dot(offset.normalized())
		if d < best_distance and facing > -0.1:
			best = z
			best_distance = d
	if best != null:
		var hp := float(best.get_meta("health", 0.0)) - 35.0
		best.set_meta("health", hp)
		if hp <= 0:
			best.visible = false
			best.collision_layer = 0
			best.collision_mask = 0
			kills += 1
			status_label.text = "ЗАРАЖЁННЫЙ УСТРАНЁН"
	else:
		status_label.text = "УДАР ВПУСТУЮ"

func _interact() -> void:
	status_label.text = "Пока здесь нечего подобрать. Исследуй посёлок."

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(22, 20)
	panel.custom_minimum_size = Vector2(285, 125)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	hud = Label.new()
	hud.text = "AFTERMATH  /  ПОСЛЕДНИЙ ПОСЁЛОК"
	hud.add_theme_font_size_override("font_size", 16)
	column.add_child(hud)
	health_bar = ProgressBar.new()
	health_bar.max_value = 100
	health_bar.value = health
	health_bar.custom_minimum_size = Vector2(260, 14)
	column.add_child(health_bar)
	stamina_bar = ProgressBar.new()
	stamina_bar.max_value = 100
	stamina_bar.value = stamina
	stamina_bar.custom_minimum_size = Vector2(260, 12)
	column.add_child(stamina_bar)
	status_label = Label.new()
	status_label.text = "Тишина слишком долго не продлится."
	column.add_child(status_label)
	var help := Label.new()
	help.text = "WASD — движение   SHIFT — бег   SPACE — прыжок\nМЫШЬ — обзор   ЛКМ / F — удар   E — действие   ESC — курсор"
	help.position = Vector2(22, 805)
	help.add_theme_font_size_override("font_size", 15)
	layer.add_child(help)
	var cross := Label.new()
	cross.text = "+"
	cross.position = Vector2(793, 438)
	cross.add_theme_font_size_override("font_size", 22)
	layer.add_child(cross)

func _update_hud() -> void:
	health_bar.value = health
	stamina_bar.value = stamina
	hud.text = "AFTERMATH  /  ЗАРАЖЁННЫЕ: %d  /  УБИЙСТВА: %d" % [_alive_zombies(), kills]
	if health > 0 and status_label.text.begins_with("ТЫ ПОГИБ"):
		status_label.text = "Тишина слишком долго не продлится."

func _alive_zombies() -> int:
	var count := 0
	for z in zombies:
		if is_instance_valid(z) and float(z.get_meta("health", 0.0)) > 0.0:
			count += 1
	return count
