extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var sun: DirectionalLight3D
var time_of_day := 0.28
var deer_nodes: Array[Node3D] = []
var deer_directions: Array[float] = []
var deer_legs: Array = []
var ambient_player: AudioStreamPlayer

func _ready() -> void:
	_build_environment()
	_build_terrain()
	_build_forest()
	_build_river_and_waterfall()
	_build_village()
	_build_cave()
	_build_wildlife()
	_build_player()
	_build_mobile_controls()
	_build_ambient_audio()

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material, collision := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = material
	n.position = pos
	parent.add_child(n)
	if collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		body.position = pos
		parent.add_child(body)
	return n

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.68, 0.72)
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.62, 0.72, 0.7)
	e.fog_density = 0.002
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _height(x: float, z: float) -> float:
	var hills := sin(x * 0.035) * 3.0 + cos(z * 0.027) * 4.0 + sin((x + z) * 0.018) * 7.0
	var ridge := maxf(0.0, 1.0 - absf(x + 57.0) / 30.0) * 19.0
	var far_ridge := maxf(0.0, 1.0 - absf(x - 77.0) / 25.0) * 14.0
	return hills + ridge + far_ridge

func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var divisions := 100
	var span := 220.0
	for z in range(divisions):
		for x in range(divisions):
			var x0 := -span * 0.5 + span * float(x) / divisions
			var x1 := -span * 0.5 + span * float(x + 1) / divisions
			var z0 := -span * 0.5 + span * float(z) / divisions
			var z1 := -span * 0.5 + span * float(z + 1) / divisions
			var a := Vector3(x0, _height(x0,z0), z0)
			var b := Vector3(x1, _height(x1,z0), z0)
			var c := Vector3(x0, _height(x0,z1), z1)
			var d := Vector3(x1, _height(x1,z1), z1)
			for v in [a,c,b,b,c,d]:
				st.set_uv(Vector2((v.x + 110.0) / 220.0, (v.z + 110.0) / 220.0))
				st.add_vertex(v)
	st.generate_normals()
	var terrain_mesh := st.commit()
	var ground := MeshInstance3D.new()
	ground.name = "MountainTerrain"
	ground.mesh = terrain_mesh
	ground.material_override = _mat(Color(0.20, 0.34, 0.16))
	add_child(ground)
	var body := StaticBody3D.new()
	body.name = "TerrainCollision"
	var collision := CollisionShape3D.new()
	collision.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(collision)
	add_child(body)

func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 48291
	var positions: Array[Transform3D] = []
	for i in range(850):
		var x := rng.randf_range(-103, 103)
		var z := rng.randf_range(-103, 103)
		if absf(x) < 14.0 and absf(z) < 17.0: continue
		if absf(x - 24.0) < 10.0 and absf(z) < 78.0: continue
		if absf(x + 57.0) < 15.0: continue
		var scale := rng.randf_range(0.75, 1.45)
		positions.append(Transform3D(Basis().scaled(Vector3(scale,scale,scale)), Vector3(x,_height(x,z),z)))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.36
	trunk_mesh.height = 3.2
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.65
	leaf_mesh.height = 3.2
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = positions.size()
	var leaves := MultiMesh.new()
	leaves.transform_format = MultiMesh.TRANSFORM_3D
	leaves.mesh = leaf_mesh
	leaves.instance_count = positions.size()
	for i in range(positions.size()):
		var t := positions[i]
		trunks.set_instance_transform(i, t.translated_local(Vector3(0,1.6,0)))
		leaves.set_instance_transform(i, t.translated_local(Vector3(0,3.3,0)))
	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.multimesh = trunks
	trunk_node.material_override = _mat(Color(0.24,0.13,0.07))
	add_child(trunk_node)
	var leaf_node := MultiMeshInstance3D.new()
	leaf_node.multimesh = leaves
	leaf_node.material_override = _mat(Color(0.045,0.20,0.075))
	add_child(leaf_node)

func _build_river_and_waterfall() -> void:
	var water_mat := _mat(Color(0.08,0.43,0.62),0.22)
	var water := MeshInstance3D.new()
	var river_mesh := BoxMesh.new()
	river_mesh.size = Vector3(7,0.32,155)
	water.mesh = river_mesh
	water.position = Vector3(24,0.8,0)
	water.material_override = water_mat
	add_child(water)
	var fall := MeshInstance3D.new()
	var fall_mesh := BoxMesh.new()
	fall_mesh.size = Vector3(7,12,1.2)
	fall.mesh = fall_mesh
	fall.position = Vector3(24,5.5,-78)
	fall.material_override = water_mat
	add_child(fall)
	for i in range(18):
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.4
		sphere.height = 2.1
		rock.mesh = sphere
		rock.position = Vector3(24 + (1 if i % 2 == 0 else -1) * (4.5 + float(i%3)), 1.0, -82 + i*9)
		rock.scale = Vector3(1.3,0.8,1.8)
		rock.material_override = _mat(Color(0.27,0.30,0.26))
		add_child(rock)
	for z in [-24.0,12.0,48.0]:
		_box(self,"WoodBridge",Vector3(24,1.35,z),Vector3(12,0.45,3.4),_mat(Color(0.29,0.17,0.08)))
		for side in [-1.0,1.0]:
			_box(self,"BridgeRail",Vector3(24+side*5.4,2.0,z),Vector3(0.25,1.0,3.4),_mat(Color(0.20,0.12,0.06)))

func _build_village() -> void:
	var wood := _mat(Color(0.35,0.20,0.11))
	var roof := _mat(Color(0.18,0.11,0.08))
	for p in [Vector3(-8,0,-8),Vector3(-2,0,5),Vector3(7,0,-11),Vector3(2,0,12),Vector3(-13,0,13)]:
		var house := Node3D.new()
		house.position = Vector3(p.x,_height(p.x,p.z),p.z)
		add_child(house)
		_box(house,"Cabin",Vector3(0,1.5,0),Vector3(5,3,4),wood)
		_box(house,"Roof",Vector3(0,3.5,0),Vector3(5.8,1,4.8),roof)
		_box(house,"Door",Vector3(0,0.9,2.03),Vector3(1.0,1.8,0.12),_mat(Color(0.12,0.07,0.035)))
	for p in [Vector3(-30,0,-22),Vector3(45,0,32),Vector3(-76,0,58)]:
		var tower := Node3D.new()
		tower.position = Vector3(p.x,_height(p.x,p.z),p.z)
		add_child(tower)
		_box(tower,"TowerLegs",Vector3(0,3.8,0),Vector3(2.4,7.6,2.4),wood)
		_box(tower,"LookoutPlatform",Vector3(0,7.8,0),Vector3(4.5,0.5,4.5),roof)
		_box(tower,"RoofCap",Vector3(0,9.0,0),Vector3(3.6,0.5,3.6),wood)

func _build_cave() -> void:
	var cave := Node3D.new()
	cave.position = Vector3(-57,_height(-57,-35),-35)
	add_child(cave)
	var stone := _mat(Color(0.19,0.22,0.20))
	for p in [Vector3(-4,2,0),Vector3(4,2,0),Vector3(0,4.2,0)]:
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 3.4
		sphere.height = 4.2
		rock.mesh = sphere
		rock.position = p
		rock.scale = Vector3(1.0,1.0,1.4)
		rock.material_override = stone
		cave.add_child(rock)
	var darkness := _box(cave,"CaveMouth",Vector3(0,1.3,1.2),Vector3(4.2,2.8,0.2),_mat(Color(0.025,0.03,0.025)),false)
	darkness.position.z = 1.25

func _build_wildlife() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 711
	for i in range(8):
		var deer := Node3D.new()
		deer.name = "WanderingDeer_%02d" % i
		var x := rng.randf_range(-88, 88)
		var z := rng.randf_range(-88, 88)
		deer.position = Vector3(x, _height(x, z) + 0.8, z)
		add_child(deer)
		var coat := _mat(Color(0.48, 0.29, 0.14))
		var body := MeshInstance3D.new()
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = 0.42
		body_mesh.height = 1.4
		body.mesh = body_mesh
		body.rotation_degrees.z = 90
		body.material_override = coat
		deer.add_child(body)
		var leg_group: Array[Node3D] = []
		for side in [-1.0, 1.0]:
			for front in [-1.0, 1.0]:
				var leg_pivot := Node3D.new()
				leg_pivot.position = Vector3(side * 0.23, -0.35, front * 0.36)
				deer.add_child(leg_pivot)
				leg_group.append(leg_pivot)
				var leg := MeshInstance3D.new()
				var leg_mesh := CylinderMesh.new()
				leg_mesh.top_radius = 0.055
				leg_mesh.bottom_radius = 0.075
				leg_mesh.height = 0.75
				leg.mesh = leg_mesh
				leg.position.y = -0.35
				leg.material_override = coat
				leg_pivot.add_child(leg)
		var neck := MeshInstance3D.new()
		var neck_mesh := CapsuleMesh.new()
		neck_mesh.radius = 0.16
		neck_mesh.height = 0.72
		neck.mesh = neck_mesh
		neck.position = Vector3(0, 0.34, -0.58)
		neck.rotation_degrees.x = -28
		neck.material_override = coat
		deer.add_child(neck)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.23
		head.mesh = head_mesh
		head.position = Vector3(0, 0.63, -0.82)
		head.material_override = coat
		deer.add_child(head)
		deer_nodes.append(deer)
		deer_directions.append(rng.randf_range(-PI, PI))
		deer_legs.append(leg_group)

func _build_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 12, 0)
	player.set_script(PLAYER_SCRIPT)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	var visual_root := Node3D.new()
	visual_root.name = "VisualRoot"
	player.add_child(visual_root)
	var skin := _mat(Color(0.72, 0.48, 0.30))
	var cloth := _mat(Color(0.12, 0.24, 0.19))
	var dark := _mat(Color(0.12, 0.09, 0.07))
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34
	torso_mesh.height = 1.05
	torso.mesh = torso_mesh
	torso.position.y = 1.12
	torso.material_override = cloth
	visual_root.add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head.mesh = head_mesh
	head.position = Vector3(0, 1.88, 0)
	head.material_override = skin
	visual_root.add_child(head)
	for side in [-1.0, 1.0]:
		var arm_pivot := Node3D.new()
		arm_pivot.name = "LeftArm" if side < 0 else "RightArm"
		arm_pivot.position = Vector3(side * 0.42, 1.48, 0)
		visual_root.add_child(arm_pivot)
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.12
		arm_mesh.height = 0.72
		arm.mesh = arm_mesh
		arm.position.y = -0.34
		arm.material_override = skin
		arm_pivot.add_child(arm)
		var leg_pivot := Node3D.new()
		leg_pivot.name = "LeftLeg" if side < 0 else "RightLeg"
		leg_pivot.position = Vector3(side * 0.17, 0.68, 0)
		visual_root.add_child(leg_pivot)
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.14
		leg_mesh.height = 0.78
		leg.mesh = leg_mesh
		leg.position.y = -0.35
		leg.material_override = dark
		leg_pivot.add_child(leg)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position.y = 1.55
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.1, 6.2)
	camera.rotation_degrees.x = -14
	camera.current = true
	pivot.add_child(camera)
	add_child(player)

func _build_mobile_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	add_child(layer)
	var viewport_size := get_viewport().get_visible_rect().size
	var actions := [
		["move_forward", Vector2(105, -142)],
		["move_back", Vector2(105, -42)],
		["move_left", Vector2(55, -92)],
		["move_right", Vector2(155, -92)],
		["jump", Vector2(-105, -100)]
	]
	for item in actions:
		var touch := TouchScreenButton.new()
		touch.action = item[0]
		touch.position = Vector2(30, viewport_size.y - 30) + item[1]
		var circle := CircleShape2D.new()
		circle.radius = 29.0 if item[0] != "jump" else 35.0
		touch.shape = circle
		touch.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
		layer.add_child(touch)
		var hint := Label.new()
		hint.text = "↑" if item[0] == "move_forward" else "↓" if item[0] == "move_back" else "←" if item[0] == "move_left" else "→" if item[0] == "move_right" else "قفز"
		hint.position = touch.position - Vector2(18, 15)
		hint.add_theme_font_size_override("font_size", 22)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.visible = DisplayServer.is_touchscreen_available()
		layer.add_child(hint)

func _build_ambient_audio() -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var samples := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9124
	for i in range(44100):
		var t := float(i) / float(stream.mix_rate)
		var wind := sin(TAU * t * 0.22) * 0.025 + sin(TAU * t * 0.41) * 0.012
		var chirp_time := fposmod(t, 1.15)
		var chirp_envelope := exp(-chirp_time * 10.0) if chirp_time < 0.20 else 0.0
		var chirp := sin(TAU * (1650.0 * chirp_time + 1750.0 * chirp_time * chirp_time)) * chirp_envelope * 0.075
		var second_time := chirp_time - 0.29
		var second_envelope := exp(-second_time * 13.0) if second_time > 0.0 and second_time < 0.12 else 0.0
		var second_chirp := sin(TAU * (2150.0 * second_time + 1200.0 * second_time * second_time)) * second_envelope * 0.045
		var noise := rng.randf_range(-0.012, 0.012)
		samples.append(clampi(int(128.0 + (wind + chirp + second_chirp + noise) * 127.0), 0, 255))
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = samples.size()
	ambient_player = AudioStreamPlayer.new()
	ambient_player.stream = stream
	ambient_player.volume_db = -25.0
	add_child(ambient_player)
	ambient_player.play()

func _process(delta: float) -> void:
	for i in range(deer_nodes.size()):
		var deer := deer_nodes[i]
		var phase := float(i) * 1.7 + Time.get_ticks_msec() * 0.001
		if int(Time.get_ticks_msec() / 5000.0) % 2 == 0:
			deer_directions[i] += sin(phase * 0.3) * delta * 0.18
		var move_dir := Vector3(sin(deer_directions[i]), 0.0, cos(deer_directions[i]))
		var deer_speed := 0.45 + 0.25 * sin(phase)
		deer.position += move_dir * delta * deer_speed
		deer.position.x = clampf(deer.position.x, -100.0, 100.0)
		deer.position.z = clampf(deer.position.z, -100.0, 100.0)
		for leg_index in range(deer_legs[i].size()):
			var leg_pivot: Node3D = deer_legs[i][leg_index]
			leg_pivot.rotation.x = sin(phase * 5.0 + float(leg_index % 2) * PI) * 0.42 * minf(deer_speed / 0.7, 1.0)
		deer.position.y = _height(deer.position.x, deer.position.z) + 0.8
		deer.rotation.y = deer_directions[i]
	time_of_day = fposmod(time_of_day + delta * 0.002,1.0)
	sun.rotation_degrees.x = -80.0 + time_of_day * 360.0
	sun.light_energy = 0.25 + maxf(0.0,sin(time_of_day*TAU))*1.2
