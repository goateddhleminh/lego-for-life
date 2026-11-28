extends Node3D
## Main Game Orchestrator for Lego For Life.
## Connects 3D World, First-Person Player, Smooth Cinematic Camera Zooms (Shop, Desk, Museum, Roller, Bed, Bookshelf),
## OLED Brick Guide OS, Realistic Build Desk, Modern Fun HUD & Modals, and Station-Specific SFX.

enum Mode { WALKING, DESK, MODAL, RESTING_IN_BED }

var mode: Mode = Mode.WALKING
var _mode_before_modal: Mode = Mode.WALKING

var world: WorldBuilder
var player: PlayerFP
var ipad_guide: IPadGuide
var build_station: BuildStation
var hud: GameHUD
var modals: ModalMenus
var _glide_cam: Camera3D
var _is_gliding: bool = false
var _camera_zoomed_for_modal: bool = false
var _sleep_curtain: ColorRect

var _pending_celebration_quality: String = "COMMON"
var _pending_celebration_elapsed: float = 0.0


func _ready() -> void:
	var is_web := OS.has_feature("web")
	if is_web:
		print("[LegoForLife] Starting world build (sets=%d)..." % GameState.set_order.size())
	world = WorldBuilder.new()
	world.name = "World"
	add_child(world)
	world.build_world()
	if is_web:
		print("[LegoForLife] World built OK")

	player = PlayerFP.new()
	player.name = "PlayerFP"
	player.position = Vector3(0.0, 0.1, 1.85)
	add_child(player)
	player.interactable_hovered.connect(_on_fp_hovered)
	player.interact_requested.connect(_on_fp_interact)
	player.mouse_lock_changed.connect(_on_mouse_lock_changed)

	_glide_cam = Camera3D.new()
	_glide_cam.name = "CameraGlide"
	_glide_cam.near = 0.02
	_glide_cam.far = 120.0
	add_child(_glide_cam)

	ipad_guide = IPadGuide.new()
	ipad_guide.name = "IPadGuide"
	add_child(ipad_guide)
	ipad_guide.setup(world.ipad_screen_mesh)

	build_station = BuildStation.new()
	build_station.name = "BuildStation"
	add_child(build_station)
	build_station.setup(world.desk_anchor, ipad_guide)
	build_station.status_hint_changed.connect(func(t: String) -> void: hud.set_status_hint(t))
	build_station.hover_part_changed.connect(func(t: String) -> void: hud.set_hover_part(t))
	build_station.step_changed.connect(func(cur: int, tot: int) -> void: hud.set_step_readout(cur, tot))
	build_station.build_completed_ready.connect(_on_build_completed_ready)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	add_child(hud)
	hud.prev_step_requested.connect(func() -> void: build_station.change_manual_step(-1))
	hud.next_step_requested.connect(func() -> void: build_station.change_manual_step(1))
	hud.check_build_requested.connect(func() -> void: build_station.check_build_manually())
	hud.help_requested.connect(_open_help_modal)
	hud.profile_requested.connect(_open_profile_modal)
	hud.mouse_lock_toggle_requested.connect(_toggle_mouse_lock)
	hud.stand_up_requested.connect(_stand_up_from_desk)
	hud.switch_box_requested.connect(_open_box_selector_modal)
	hud.roulette_landed.connect(func(q: String, r: Dictionary) -> void:
		build_station.apply_revealed_quality(q, r)
	)
	hud.celebration_claimed.connect(_on_celebration_claimed)

	modals = ModalMenus.new()
	modals.name = "ModalMenus"
	add_child(modals)
	modals.modal_closed.connect(_on_modal_closed)
	modals.box_selected_to_build.connect(_on_box_selected)
	modals.pedestal_updated.connect(func(pidx: int) -> void: world.refresh_all_pedestals(pidx))
	modals.sleep_requested.connect(_perform_sleep_transition)
	modals.lie_down_requested.connect(_enter_bed_chill_mode)

	# Fullscreen eyelid-blink curtain for cozy sleeping animation!
	var sleep_layer := CanvasLayer.new()
	sleep_layer.layer = 25
	add_child(sleep_layer)
	_sleep_curtain = ColorRect.new()
	_sleep_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_curtain.color = Color(0.04, 0.04, 0.06, 0.0)
	_sleep_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sleep_layer.add_child(_sleep_curtain)

	_enter_walking_mode()
	hud.set_mouse_lock_state(player.mouse_locked)
	if OS.has_feature("web"):
		print("[LegoForLife] Studio ready!")
		hud.show_toast("Move mouse to look  ·  Press Alt for Lock/Free mouse  ·  E to interact", StudioTheme.ACCENT)


func _on_mouse_lock_changed(locked: bool) -> void:
	hud.set_mouse_lock_state(locked)


func _toggle_mouse_lock() -> void:
	if mode != Mode.WALKING or _is_gliding:
		return
	var locked := player.toggle_mouse_lock()
	AudioManager.play_switch_click()
	hud.show_toast(
		"Mouse locked to view  ·  Press Alt to free cursor" if locked else "Free mouse mode  ·  Right-drag to look  ·  Press Alt to lock",
		StudioTheme.ACCENT if locked else StudioTheme.ROYAL
	)


func _input(event: InputEvent) -> void:
	if _is_gliding:
		return
	# Catch [Alt] globally in _input so GUI focus never steals the Lock/Free mouse toggle!
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_ALT and mode == Mode.WALKING and not modals.is_open():
			_toggle_mouse_lock()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _is_gliding:
		return

	if mode == Mode.RESTING_IN_BED:
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var kc := (event as InputEventKey).keycode
			if kc == KEY_ESCAPE or kc == KEY_SPACE or kc == KEY_E:
				_get_up_from_bed()
		return

	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_TAB:
			if modals.is_open():
				modals.close_modal()
			elif build_station.state != BuildStation.State.CELEBRATING:
				_open_profile_modal()
			return

	if event.is_action_pressed("ui_cancel"):
		if modals.is_open():
			modals.close_modal()
		elif mode == Mode.DESK and build_station.state != BuildStation.State.CELEBRATING:
			_stand_up_from_desk()
		elif mode == Mode.WALKING:
			_open_help_modal()


func _enter_walking_mode(animate_glide: bool = false) -> void:
	mode = Mode.WALKING
	world.set_celebration_lighting(false)
	var from_cam := build_station.desk_camera
	var was_seated := build_station.is_seated
	if was_seated:
		build_station.exit_desk_view()
	hud.set_desk_mode(false)
	# Immediately restore user's Lock/Free preference so cursor never lingers unlocked!
	player.restore_mouse_mode()
	if animate_glide and was_seated:
		AudioManager.play_camera_whoosh()
		_glide_between(from_cam, player.camera, func() -> void:
			player.set_control_active(true)
		)
	else:
		player.set_control_active(true)


func _enter_desk_mode() -> void:
	if _is_gliding:
		return
	AudioManager.play_desk_sit()
	mode = Mode.DESK
	player.set_control_active(false)
	hud.set_desk_mode(true)
	build_station.enter_desk_view()
	_glide_between(player.camera, build_station.desk_camera, func() -> void:
		if build_station.state == BuildStation.State.IDLE:
			_open_box_selector_modal()
	)


func _stand_up_from_desk() -> void:
	if _is_gliding or build_station.state == BuildStation.State.CELEBRATING:
		return
	_enter_walking_mode(true)


func _glide_between(from_cam: Camera3D, to_cam: Camera3D, on_done: Callable, dur: float = 0.42) -> void:
	_is_gliding = true
	_glide_cam.global_transform = from_cam.global_transform
	_glide_cam.fov = from_cam.fov
	_glide_cam.current = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_glide_cam, "global_transform", to_cam.global_transform, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_glide_cam, "fov", to_cam.fov, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	to_cam.current = true
	_is_gliding = false
	if on_done.is_valid():
		on_done.call()


func _zoom_camera_to_pose(pose: Dictionary, on_arrived: Callable, dur: float = 0.36) -> void:
	## Smoothly zooms the camera toward any 3D station (Shop, Museum Pedestal, Lucky Roller, Bed, Bookshelf) before opening UI!
	if pose.is_empty():
		on_arrived.call()
		return
	_is_gliding = true
	_camera_zoomed_for_modal = true
	_glide_cam.global_transform = player.camera.global_transform
	_glide_cam.fov = player.camera.fov
	_glide_cam.current = true

	var target_pos: Vector3 = pose["pos"]
	var look_pt: Vector3 = pose["look"]
	var target_fov: float = float(pose.get("fov", 52.0))
	var target_xf := Transform3D(Basis.IDENTITY, target_pos).looking_at(look_pt, Vector3.UP)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(_glide_cam, "global_transform", target_xf, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_glide_cam, "fov", target_fov, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	_is_gliding = false
	if on_arrived.is_valid():
		on_arrived.call()


func _zoom_back_to_player(dur: float = 0.30) -> void:
	if not _camera_zoomed_for_modal:
		_enter_walking_mode(false)
		return
	_camera_zoomed_for_modal = false
	_is_gliding = true
	AudioManager.play_camera_whoosh()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_glide_cam, "global_transform", player.camera.global_transform, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_glide_cam, "fov", player.camera.fov, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	_is_gliding = false
	_enter_walking_mode(false)


func _on_fp_hovered(prompt: String, _target: Node) -> void:
	hud.set_fp_prompt(prompt)


func _on_fp_interact(target: Node) -> void:
	if mode != Mode.WALKING or target == null or _is_gliding:
		return
	var itype: String = str(target.get_meta("interact_type", ""))
	match itype:
		"desk":
			_enter_desk_mode()
		"shop":
			AudioManager.play_shop_open()
			_mode_before_modal = Mode.WALKING
			mode = Mode.MODAL
			player.set_control_active(false)
			hud.set_fp_prompt("")
			_zoom_camera_to_pose(world.station_cam_poses.get("shop", {}), func() -> void:
				modals.open_shop()
			)
		"gacha":
			AudioManager.play_gacha_open()
			_mode_before_modal = Mode.WALKING
			mode = Mode.MODAL
			player.set_control_active(false)
			hud.set_fp_prompt("")
			_zoom_camera_to_pose(world.station_cam_poses.get("gacha", {}), func() -> void:
				modals.open_gacha_roller()
			)
		"pedestal":
			AudioManager.play_museum_open()
			var pidx := int(target.get_meta("pedestal_idx", 0))
			_mode_before_modal = Mode.WALKING
			mode = Mode.MODAL
			player.set_control_active(false)
			hud.set_fp_prompt("")
			var ped := world.get_pedestal_by_idx(pidx)
			var pose := ped.get_inspect_camera_pose() if ped != null else {}
			_zoom_camera_to_pose(pose, func() -> void:
				modals.open_pedestal_manager(pidx)
			)
		"museum_podium":
			AudioManager.play_museum_open()
			_mode_before_modal = Mode.WALKING
			mode = Mode.MODAL
			player.set_control_active(false)
			hud.set_fp_prompt("")
			_zoom_camera_to_pose(world.station_cam_poses.get("museum_podium", {}), func() -> void:
				modals.open_museum_curator()
			)
		"bed":
			AudioManager.play_ui_click()
			_mode_before_modal = Mode.WALKING
			mode = Mode.MODAL
			player.set_control_active(false)
			hud.set_fp_prompt("")
			_zoom_camera_to_pose(world.station_cam_poses.get("bed", {}), func() -> void:
				modals.open_bed_menu()
			, 0.48)
		"bookshelf":
			AudioManager.play_book_flip()
			_mode_before_modal = Mode.WALKING
			mode = Mode.MODAL
			player.set_control_active(false)
			hud.set_fp_prompt("")
			_zoom_camera_to_pose(world.station_cam_poses.get("bookshelf", {}), func() -> void:
				modals.open_library_book()
			)
		"radio":
			var playing := AudioManager.toggle_studio_music()
			world.pulse_radio_animation()
			hud.show_toast(
				"Studio radio on  ·  Cozy Rhodes lounge" if playing else "Studio radio muted",
				StudioTheme.ACCENT if playing else StudioTheme.TEXT_SECONDARY
			)


func _perform_sleep_transition(target_tod: int) -> void:
	## Smooth cozy eyelid close -> lullaby -> Time-of-Day lighting shift -> sunrise chime -> rested coin reward!
	_is_gliding = true
	AudioManager.play_bed_sleep()
	var fade_in := create_tween()
	fade_in.tween_property(_sleep_curtain, "color:a", 0.96, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await fade_in.finished

	var res := GameState.rest_in_bed(target_tod)
	await get_tree().create_timer(0.45).timeout

	AudioManager.play_bed_wake()
	var fade_out := create_tween()
	fade_out.tween_property(_sleep_curtain, "color:a", 0.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await fade_out.finished
	_is_gliding = false

	hud.show_toast("Rested until %s  ·  +%s coins collected" % [
		str(res["tod_name"]), StudioTheme.format_int(int(res["coins_collected"]))
	], StudioTheme.POSITIVE)
	_zoom_back_to_player(0.42)


func _enter_bed_chill_mode() -> void:
	## Lets the player stay relaxed in bed enjoying the cozy studio view until pressing Space / Esc!
	mode = Mode.RESTING_IN_BED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set_status_hint("Resting in studio bed  ·  Press Space or Esc to get up")


func _get_up_from_bed() -> void:
	hud.set_status_hint("")
	AudioManager.play_ui_click()
	_zoom_back_to_player(0.44)


func _open_box_selector_modal() -> void:
	if build_station.state == BuildStation.State.CELEBRATING:
		return
	hud.set_fp_prompt("")
	_mode_before_modal = mode
	mode = Mode.MODAL
	modals.open_box_selector()


func _open_profile_modal() -> void:
	AudioManager.play_ui_click()
	hud.set_fp_prompt("")
	_mode_before_modal = mode
	mode = Mode.MODAL
	if _mode_before_modal == Mode.WALKING:
		player.set_control_active(false)
	modals.open_player_profile()


func _open_help_modal() -> void:
	AudioManager.play_ui_click()
	hud.set_fp_prompt("")
	_mode_before_modal = mode
	mode = Mode.MODAL
	if _mode_before_modal == Mode.WALKING:
		player.set_control_active(false)
	modals.open_help()


func _on_modal_closed() -> void:
	if mode == Mode.RESTING_IN_BED:
		return
	if _mode_before_modal == Mode.DESK:
		mode = Mode.DESK
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		# Immediately snap mouse back to user's Lock / Free state the instant the Shop/Modal closes!
		player.restore_mouse_mode()
		_zoom_back_to_player()


func _on_box_selected(set_id: String) -> void:
	if GameState.consume_box_to_start_build(set_id):
		mode = Mode.DESK
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		build_station.start_new_set_unboxing(set_id)


func _on_build_completed_ready(set_data: Dictionary, rolled_quality: String, elapsed_sec: float, reward: Dictionary) -> void:
	_pending_celebration_quality = rolled_quality
	_pending_celebration_elapsed = elapsed_sec
	world.set_celebration_lighting(true)
	hud.play_quality_roulette(set_data, rolled_quality, reward)


func _on_celebration_claimed(go_to_museum: bool) -> void:
	world.set_celebration_lighting(false)
	var rec := GameState.finish_current_build(_pending_celebration_quality, _pending_celebration_elapsed)
	build_station.finish_celebration_and_clear()
	hud.show_toast("+%s coins earned  ·  %s stored for %s" % [
		StudioTheme.format_int(int(rec.get("instant_coins", 0))),
		GameState.get_set(rec["set_id"]).get("name", "Set"),
		GameState.museum_name
	], StudioTheme.POSITIVE)
	if go_to_museum:
		_enter_walking_mode()
		player.teleport_to(Vector3(2.4, 0.1, 0.0), -90.0)
	else:
		_open_box_selector_modal()
