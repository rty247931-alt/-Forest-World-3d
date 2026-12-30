extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var sun: DirectionalLight3D
var time_of_day := 0.28

func _ready() -> void:
	_build_environment()
	_build_terrain()
	_build_forest()
	_build_river()
	_build_village()
	_build_player()

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = material
	n.position = pos
	parent.add_child(n)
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
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var world := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 190
	sphere.height = 380
	world.mesh = sphere
	world.material_override = _mat(Color(0.16, 0.29, 0.24))
	world.position.y = -7
	add_child(world)

func _height(x: float, z: float) -> float:
	return sin(x * 0.035) * 3.0 + cos(z * 0.027) * 4.0 + sin((x + z) * 0.018) * 7.0

func _build_terrain() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(220, 220)
	mesh.subdivide_width = 100
	mesh.subdivide_depth = 100
	var arr := mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in range(verts.size()):
		var v := verts[i]
		v.y = _height(v.x, v.z)
		verts[i] = v
	arr[Mesh.ARRAY_VERTEX] = verts
	var custom := ArrayMesh.new()
	custom.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var ground := MeshInstance3D.new()
	ground.mesh = custom
	ground.material_override = _mat(Color(0.19, 0.34, 0.17))
	add_child(ground)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(220, 2, 220)
	col.shape = shape
	col.position.y = -1.5
	body.add_child(col)
	add_child(body)

func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 48291
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.36
	trunk_mesh.height = 3.2
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.65
	leaf_mesh.height = 3.2
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.mesh = trunk_mesh
	trunk_mm.instance_count = 620
	var leaf_mm := MultiMesh.new()
	leaf_mm.transform_format = MultiMesh.TRANSFORM_3D
	leaf_mm.mesh = leaf_mesh
	leaf_mm.instance_count = 620
	for i in range(620):
		var x := rng.randf_range(-98, 98)
		var z := rng.randf_range(-98, 98)
		if abs(x) < 13 and abs(z) < 13: continue
		if abs(x - 24) < 9 and abs(z + 5) < 15: continue
		var y := _height(x, z)
		var s := rng.randf_range(0.75, 1.45)
		var t := Transform3D(Basis().scaled(Vector3(s, s, s)), Vector3(x, y + 1.6 * s, z))
		trunk_mm.set_instance_transform(i, t)
		leaf_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), Vector3(x, y + 3.4 * s, z)))
	var trunks := MultiMeshInstance3D.new()
	trunks.multimesh = trunk_mm
	trunks.material_override = _mat(Color(0.24, 0.13, 0.07))
	add_child(trunks)
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = leaf_mm
	leaves.material_override = _mat(Color(0.055, 0.22, 0.095))
	add_child(leaves)

func _build_river() -> void:
	var water := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(7, 0.35, 150)
	water.mesh = plane
	water.position = Vector3(24, 0.6, 0)
	var wm := _mat(Color(0.08, 0.48, 0.66, 0.82), 0.25)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.material_override = wm
	add_child(water)
	for z in [-24.0, 12.0, 48.0]:
		_box(self, "WoodBridge", Vector3(24, 1.15, z), Vector3(11, 0.45, 3.2), _mat(Color(0.28, 0.16, 0.08)))

func _build_village() -> void:
	var wood := _mat(Color(0.35, 0.2, 0.11))
	var roof := _mat(Color(0.19, 0.12, 0.09))
	for p in [Vector3(-8, 0, -8), Vector3(-2, 0, 5), Vector3(7, 0, -11), Vector3(2, 0, 12)]:
		var house := Node3D.new()
		house.position = Vector3(p.x, _height(p.x, p.z), p.z)
		add_child(house)
		_box(house, "Cabin", Vector3(0, 1.5, 0), Vector3(5, 3, 4), wood)
		_box(house, "Roof", Vector3(0, 3.5, 0), Vector3(5.8, 1, 4.8), roof)
	for p in [Vector3(-30, 0, -22), Vector3(45, 0, 32)]:
		var tower := Node3D.new()
		tower.position = Vector3(p.x, _height(p.x, p.z), p.z)
		add_child(tower)
		_box(tower, "WatchTower", Vector3(0, 4, 0), Vector3(2.4, 8, 2.4), wood)
		_box(tower, "Platform", Vector3(0, 8.3, 0), Vector3(4.5, 0.5, 4.5), roof)

func _build_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 4, 0)
	player.set_script(PLAYER_SCRIPT)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 1.9
	collision.shape = capsule
	collision.position.y = 0.95
	player.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	visual.mesh = mesh
	visual.position.y = 0.95
	visual.material_override = _mat(Color(0.72, 0.58, 0.36))
	player.add_child(visual)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position.y = 1.5
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.3, 6.5)
	camera.rotation_degrees.x = -12
	camera.current = true
	pivot.add_child(camera)
	add_child(player)

func _process(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta * 0.002, 1.0)
	sun.rotation_degrees.x = -80.0 + time_of_day * 360.0
	sun.light_energy = 0.35 + maxf(0.0, sin(time_of_day * TAU)) * 1.15
