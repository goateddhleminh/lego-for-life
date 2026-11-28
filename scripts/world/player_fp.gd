extends CharacterBody3D
class_name PlayerFP
## First-person walking controller with smooth mouse look, subtle head-bob, footsteps, and raycast interaction.

signal interactable_hovered(prompt: String, target: Node)
signal interact_requested(target: Node)

@export var walk_speed: float = 3.8
@export var sprint_speed: float = 5.8
@export var mouse_sensitivity: float = 0.0022

var active: bool = true
var camera_pivot: Node3D
var camera: Camera3D
var raycast: RayCast3D

var _yaw: float = 0.0
var _pitch: float = -0.06
var _bob_t: float = 0.0
var _last_step_phase: int = 0
var _hovered_target: Node = null
var _base_cam_y: float = 1.62


func _ready() -> void:
	# Capsule collision body
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	add_child(col)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0.0, _base_cam_y, 0.0)
	add_child(camera_pivot)

	camera = Camera3D.new()
	camera.name = "FPCamera"
	camera.fov = 68.0
	camera.near = 0.03
	camera.far = 120.0
	camera_pivot.add_child(camera)

	raycast = RayCast3D.new()
	raycast.name = "InteractRay"
	raycast.target_position = Vector3(0.0, 0.0, -3.4)
	raycast.collision_mask = 2 # Interactables live on layer 2
	raycast.collide_with_areas = true
	raycast.collide_with_bodies = true
	camera.add_child(raycast)


func set_control_active(enabled: bool) -> void:
	active = enabled
	camera.current = enabled
	if enabled:
		# Browsers require a direct user click gesture before allowing Pointer Lock on HTML5 Web!
		if not OS.has_feature("web"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		velocity = Vector3.ZERO
		if _hovered_target != null:
			_hovered_target = null
			interactable_hovered.emit("", null)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity, deg_to_rad(-72.0), deg_to_rad(72.0))
		rotation.y = _yaw
		camera_pivot.rotation.x = _pitch
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif _hovered_target != null:
				interact_requested.emit(_hovered_target)
	elif event.is_action_pressed("interact"):
		if _hovered_target != null:
			interact_requested.emit(_hovered_target)


func _physics_process(delta: float) -> void:
	if not active:
		return

	# Gravity
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	else:
		velocity.y = 0.0

	var input_vec := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_vec.y -= 1.0
	if Input.is_action_pressed("move_back"):
		input_vec.y += 1.0
	if Input.is_action_pressed("move_left"):
		input_vec.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_vec.x += 1.0

	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var wish_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	if wish_dir.length_squared() > 0.001:
		velocity.x = lerpf(velocity.x, wish_dir.x * speed, clampf(12.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, wish_dir.z * speed, clampf(12.0 * delta, 0.0, 1.0))
		_bob_t += delta * (11.5 if Input.is_action_pressed("sprint") else 8.2)
		camera_pivot.position.y = _base_cam_y + sin(_bob_t) * 0.032
		var step_phase := int(floor(_bob_t / PI))
		if step_phase != _last_step_phase:
			_last_step_phase = step_phase
			AudioManager.play_footstep()
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(14.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(14.0 * delta, 0.0, 1.0))
		camera_pivot.position.y = lerpf(camera_pivot.position.y, _base_cam_y, clampf(10.0 * delta, 0.0, 1.0))

	move_and_slide()
	_update_interaction_ray()


func _update_interaction_ray() -> void:
	raycast.force_raycast_update()
	var hit: Object = raycast.get_collider() if raycast.is_colliding() else null
	var target: Node = null
	if hit is Node and (hit as Node).has_meta("interact_type"):
		target = hit as Node
	elif hit is Node and (hit as Node).get_parent() != null and (hit as Node).get_parent().has_meta("interact_type"):
		target = (hit as Node).get_parent()

	if target != _hovered_target:
		_hovered_target = target
		var prompt := ""
		if target != null:
			prompt = str(target.get_meta("interact_prompt", "[E] Interact"))
		interactable_hovered.emit(prompt, target)
