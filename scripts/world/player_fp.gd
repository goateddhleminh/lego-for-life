extends CharacterBody3D
class_name PlayerFP
## First-person walking controller with smooth mouse look, Roblox-style [Alt] Lock/Free mouse toggle,
## zero browser Pointer-Lock popup banner on HTML5 Web, subtle head-bob, footsteps, and raycast interaction.

signal interactable_hovered(prompt: String, target: Node)
signal interact_requested(target: Node)
signal mouse_lock_changed(locked: bool)

@export var walk_speed: float = 3.8
@export var sprint_speed: float = 5.8
@export var mouse_sensitivity: float = 0.0024

var active: bool = true
var mouse_locked: bool = true # Persistent user preference toggled with [Alt] (like Roblox!)
var camera_pivot: Node3D
var camera: Camera3D
var raycast: RayCast3D

var _yaw: float = 0.0
var _pitch: float = -0.06
var _bob_t: float = 0.0
var _last_step_phase: int = 0
var _hovered_target: Node = null
var _base_cam_y: float = 1.62
var _rmb_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2(-9999.0, -9999.0)
var _pointer_inside_window: bool = false
var _has_mouse_moved: bool = false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_ENTER, NOTIFICATION_APPLICATION_FOCUS_IN:
			if _has_mouse_moved:
				_pointer_inside_window = true
		NOTIFICATION_WM_MOUSE_EXIT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_pointer_inside_window = false
			_rmb_dragging = false
			_last_mouse_pos = Vector2(-9999.0, -9999.0)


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
	_rmb_dragging = false
	_last_mouse_pos = Vector2(-9999.0, -9999.0)
	if enabled:
		# Automatically restore user's Lock / Free mouse state (stays locked after closing Shop/Modals!)
		_apply_mouse_mode()
	else:
		velocity = Vector3.ZERO
		if _hovered_target != null:
			_hovered_target = null
			interactable_hovered.emit("", null)


func set_mouse_locked(locked: bool) -> void:
	if mouse_locked == locked and active:
		_apply_mouse_mode()
		return
	mouse_locked = locked
	_last_mouse_pos = Vector2(-9999.0, -9999.0)
	if active:
		_apply_mouse_mode()
	mouse_lock_changed.emit(mouse_locked)


func toggle_mouse_lock() -> bool:
	set_mouse_locked(not mouse_locked)
	return mouse_locked


func restore_mouse_mode() -> void:
	## Immediately applies the user's persistent Lock / Free preference (even during camera zoom-back)
	## so closing any Shop/Modal never leaves the mouse unlocked!
	_last_mouse_pos = Vector2(-9999.0, -9999.0)
	if OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if mouse_locked else Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_locked else Input.MOUSE_MODE_VISIBLE


func teleport_to(pos: Vector3, yaw_deg: float) -> void:
	position = pos
	_yaw = deg_to_rad(yaw_deg)
	rotation.y = _yaw


func _apply_mouse_mode() -> void:
	if not active:
		return
	restore_mouse_mode()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_has_mouse_moved = true
		_pointer_inside_window = true
		var should_look := mouse_locked or _rmb_dragging
		if should_look:
			var rel := mm.relative
			# On Web without browser Pointer Lock, fallback to manual delta if browser sends 0 relative
			if OS.has_feature("web") and rel.length_squared() < 0.0001 and _last_mouse_pos.x > -5000.0:
				rel = mm.position - _last_mouse_pos
			_last_mouse_pos = mm.position
			# Ignore huge first-frame jump when entering viewport from outside
			if rel.length() < 260.0:
				var sens := mouse_sensitivity * (1.35 if OS.has_feature("web") else 1.0)
				_yaw -= rel.x * sens
				_pitch = clampf(_pitch - rel.y * sens, deg_to_rad(-72.0), deg_to_rad(72.0))
				rotation.y = _yaw
				camera_pivot.rotation.x = _pitch
		else:
			_last_mouse_pos = mm.position

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_dragging = mb.pressed
			_last_mouse_pos = mb.position
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# In Locked mode, left-click interacts directly with what the center crosshair aims at
			if mouse_locked:
				if not OS.has_feature("web") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					_apply_mouse_mode()
				elif _hovered_target != null:
					interact_requested.emit(_hovered_target)
			elif _hovered_target != null:
				interact_requested.emit(_hovered_target)

	elif event.is_action_pressed("interact"):
		if _hovered_target != null:
			interact_requested.emit(_hovered_target)


func _physics_process(delta: float) -> void:
	if not active:
		return

	# Smooth 360-degree edge-panning on Web when Locked without Pointer Lock (lets you turn endlessly without any browser popup!)
	# Only activates after real mouse movement and below the top HUD strip so idle boot (0,0) & HUD clicks never spin the camera!
	if OS.has_feature("web") and mouse_locked and _pointer_inside_window and _has_mouse_moved:
		var vp_size := get_viewport().get_visible_rect().size
		if vp_size.x > 64.0:
			var mpos := get_viewport().get_mouse_position()
			if mpos.y > 88.0:
				var nx := mpos.x / vp_size.x
				var edge_zone := 0.085
				if nx < edge_zone:
					var strength := clampf((edge_zone - nx) / edge_zone, 0.0, 1.0)
					_yaw += (1.15 + strength * 1.45) * delta
					rotation.y = _yaw
				elif nx > (1.0 - edge_zone):
					var strength := clampf((nx - (1.0 - edge_zone)) / edge_zone, 0.0, 1.0)
					_yaw -= (1.15 + strength * 1.45) * delta
					rotation.y = _yaw

	# Optional smooth Q/E keyboard camera turning for effortless browser navigation
	if Input.is_key_pressed(KEY_Q):
		_yaw += 1.85 * delta
		rotation.y = _yaw
	if Input.is_key_pressed(KEY_E) and _hovered_target == null:
		pass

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
