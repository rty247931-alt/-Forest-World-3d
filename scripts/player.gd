extends CharacterBody3D

@export var walk_speed := 5.5
@export var jump_velocity := 5.0
@export var mouse_sensitivity := 0.0025
var gravity := 18.0
var pivot: Node3D
var visual_root: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var walk_clock := 0.0

func _ready() -> void:
	pivot = get_node("Pivot")
	visual_root = get_node("VisualRoot")
	left_leg = visual_root.get_node("LeftLeg")
	right_leg = visual_root.get_node("RightLeg")
	left_arm = visual_root.get_node("LeftArm")
	right_arm = visual_root.get_node("RightArm")
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
		_rotate_camera(event.relative)
	elif event is InputEventScreenTouch and event.pressed and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _rotate_camera(relative: Vector2) -> void:
	rotate_y(-relative.x * mouse_sensitivity)
	pivot.rotate_x(-relative.y * mouse_sensitivity)
	pivot.rotation.x = clamp(pivot.rotation.x, -1.0, 0.55)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction.length() > 0.05:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
		walk_clock += delta * 9.0
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(direction.x, direction.z) + PI, delta * 9.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * delta * 4.0)
		walk_clock = lerp(walk_clock, 0.0, delta * 5.0)
	var swing := sin(walk_clock) * minf(Vector2(velocity.x, velocity.z).length() / walk_speed, 1.0) * 0.65
	left_leg.rotation.x = swing
	right_leg.rotation.x = -swing
	left_arm.rotation.x = -swing * 0.7
	right_arm.rotation.x = swing * 0.7
	move_and_slide()
