extends Node3D
class_name BuildStation
## Realistic First-Person Brick Workbench:
##   1. Unboxing: Open cardboard carton -> Brick Packs + Printed Guide Booklet slide out ->
##      Cut each Pack's tear strip -> Tip & pour bricks onto desk/tray -> Move Guide Booklet into Brick Guide OS with scan animation!
##   2. Realistic Free-Placement Building (ZERO Auto Guide, ZERO Pre-Place Ghosts!):
##      Place ANY brick ANYWHERE on the 14x9 cutting mat or stack on existing bricks — right OR wrong!
##      Click placed bricks on the mat to lift/move/fix mistakes; Right-click to return to tray.
##      Translation-invariant blueprint validator checks your assembly anywhere on the mat!

signal status_hint_changed(text: String)
signal hover_part_changed(text: String)
signal step_changed(current_step: int, total_steps: int)
signal build_session_started(set_name: String)
signal build_session_ended()
signal build_completed_ready(set_data: Dictionary, rolled_quality: String, elapsed_sec: float, reward: Dictionary)

enum State { IDLE, UNBOX_BOX, UNBOX_ITEMS, BUILDING, CELEBRATING }

const MAT_LOCAL_POS := Vector3(0.14, 0.786, 0.08)
const TRAY_LOCAL_POS := Vector3(-0.41, 0.788, 0.04)

# Generous 15 x 9 stud cutting mat workspace (comfortably fits 12-stud-long Master Complex builds!)
const GRID_MIN_X := -7
const GRID_MAX_X := 7
const GRID_MIN_Z := -4
const GRID_MAX_Z := 4

# 8 compartment local centers inside organizer_tray.glb (2 columns x 4 rows)
const TRAY_BINS: Array[Vector3] = [
	Vector3(-0.082, 0.012, -0.205),
	Vector3( 0.082, 0.012, -0.205),
	Vector3(-0.082, 0.012, -0.068),
	Vector3( 0.082, 0.012, -0.068),
	Vector3(-0.082, 0.012,  0.068),
	Vector3( 0.082, 0.012,  0.068),
	Vector3(-0.082, 0.012,  0.205),
	Vector3( 0.082, 0.012,  0.205),
]

var desk_anchor: Node3D
var ipad_guide: IPadGuide
var desk_camera: Camera3D

var state: State = State.IDLE
var is_seated: bool = false

# Smooth orbit/zoom desk camera
var _cam_target := Vector3(-0.02, 0.93, -0.05)
var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.62
var _cam_dist: float = 1.06
var _target_yaw: float = 0.0
var _target_pitch: float = -0.62
var _target_dist: float = 1.06
var _target_look := Vector3(-0.02, 0.93, -0.05)
var _is_orbiting: bool = false
var _rmb_down_pos := Vector2.ZERO
var _rmb_dragged: bool = false

# Set & Manual State
var _set_data: Dictionary = {}
var _center_offset: Vector3 = Vector3.ZERO
var _current_step: int = 1
var _elapsed_sec: float = 0.0
var _guide_loaded: bool = false

# Containers mounted on desk_anchor
var _model_container: Node3D
var _tray_container: Node3D
var _unbox_container: Node3D
var _fx_container: Node3D

# Unboxing interactive props
var _box_root: Node3D
var _box_lid: Node3D
var _unbox_packs: Array[Dictionary] = [] # { id, node, strip, brick_indices, cut, poured, rest_pos }
var _guide_booklet_node: Node3D
var _guide_booklet_pos := Vector3(0.18, 0.0, 0.02)
var _unbox_animating: bool = false
var _hovered_unbox_kind: String = ""     # "pack_0", "pack_1", "booklet", ""

# Free-Placement Brick Engine State
var _tray_items: Array[Dictionary] = []     # Loose bricks in organizer tray: { uid, brick, color, bin_idx, node, rest_pos, rest_rot_y, tray_scale }
var _placed_bricks: Array[Dictionary] = []  # Bricks currently snapped on cutting mat (right OR wrong!):
                                            #   { uid, brick, color, gx, gy, gz, rot, attach, node, cells }
var _next_brick_uid: int = 1
var _held_item: Dictionary = {}             # Brick currently in hand
var _held_rot_deg: int = 0
var _held_target_rot_deg: float = 0.0
var _preview_gx: int = 0
var _preview_gy: int = 0
var _preview_gz: int = 0
var _preview_attach: String = "top"
var _preview_valid: bool = false            # True when hovering over the cutting mat (always allows wrong placement!)
var _hovered_tray_idx: int = -1
var _hovered_placed_uid: int = -1
var _prev_hover_node: Node = null

# Tactile animation state (drag banking tilt, rotate hop, snap camera micro-kick)
var _prev_held_pos := Vector3.ZERO
var _drag_tilt := Vector2.ZERO
var _rotate_hop_y: float = 0.0
var _cam_kick: float = 0.0

var _cel_particles: GPUParticles3D
var _cel_spin_active: bool = false

# Pre-cached unboxing GLB scenes & sparkle texture (prevents mid-unbox disk/parse stalls!)
var _box_base_scene: PackedScene
var _box_lid_scene: PackedScene
var _polybag_scene: PackedScene
var _tear_strip_scene: PackedScene
var _guide_booklet_scene: PackedScene
var _star_sparkle_tex: ImageTexture


func setup(p_desk_anchor: Node3D, p_ipad_guide: IPadGuide) -> void:
	desk_anchor = p_desk_anchor
	ipad_guide = p_ipad_guide

	if not OS.has_feature("web"):
		_ensure_unbox_scenes_loaded()

	desk_camera = Camera3D.new()
	desk_camera.name = "DeskBuildCamera"
	desk_camera.fov = 46.0
	desk_camera.near = 0.02
	desk_camera.far = 40.0
	desk_anchor.add_child(desk_camera)

	_model_container = Node3D.new()
	_model_container.name = "AssembledModel"
	_model_container.position = MAT_LOCAL_POS
	desk_anchor.add_child(_model_container)

	_tray_container = Node3D.new()
	_tray_container.name = "TrayBricks"
	_tray_container.position = TRAY_LOCAL_POS
	desk_anchor.add_child(_tray_container)

	_unbox_container = Node3D.new()
	_unbox_container.name = "UnboxingStage"
	_unbox_container.position = MAT_LOCAL_POS
	desk_anchor.add_child(_unbox_container)

	_fx_container = Node3D.new()
	_fx_container.name = "SnapFX"
	_fx_container.position = MAT_LOCAL_POS
	desk_anchor.add_child(_fx_container)

	if not OS.has_feature("web"):
		_cel_particles = _create_celebration_particles()
		_cel_particles.emitting = false
		_fx_container.add_child(_cel_particles)

	_reset_camera_view(true)


func _ensure_unbox_scenes_loaded() -> void:
	if _box_base_scene == null:
		_box_base_scene = load("res://assets/props/lego_box_base.glb")
		_box_lid_scene = load("res://assets/props/lego_box_lid.glb")
		_polybag_scene = load("res://assets/props/polybag.glb")
		_tear_strip_scene = load("res://assets/props/polybag_tear_strip.glb")
		_guide_booklet_scene = load("res://assets/props/guide_booklet.glb")


func enter_desk_view() -> void:
	_ensure_unbox_scenes_loaded()
	is_seated = true
	desk_camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if state == State.CELEBRATING:
		_frame_celebration_camera()
	else:
		_reset_camera_view(false)

	if state == State.IDLE and not GameState.in_progress_build.is_empty():
		_resume_saved_build()


func exit_desk_view() -> void:
	if not _held_item.is_empty():
		_return_held_to_tray()
	_save_progress()
	is_seated = false
	desk_camera.current = false
	hover_part_changed.emit("")
	status_hint_changed.emit("")
	build_session_ended.emit()


func start_new_set_unboxing(set_id: String) -> void:
	_clear_desk()
	_set_data = GameState.get_set(set_id)
	if _set_data.is_empty():
		return
	_center_offset = BrickCatalog.compute_set_center_offset(_set_data["bricks"])
	_current_step = 1
	_elapsed_sec = 0.0
	_guide_loaded = false
	_cel_spin_active = false
	_model_container.rotation = Vector3.ZERO
	_model_container.position = MAT_LOCAL_POS

	_reset_camera_view(false)
	_spawn_sealed_box()
	state = State.UNBOX_BOX
	ipad_guide.show_idle("Unbox your set and move the printed guide booklet here")
	build_session_started.emit(str(_set_data.get("name", "Set")))
	step_changed.emit(1, int(_set_data.get("steps", 1)))
	status_hint_changed.emit("Click the sealed carton to open the box")


func _resume_saved_build() -> void:
	var prog := GameState.in_progress_build
	var set_id: String = str(prog.get("set_id", ""))
	_set_data = GameState.get_set(set_id)
	if _set_data.is_empty():
		return
	_center_offset = BrickCatalog.compute_set_center_offset(_set_data["bricks"])
	_current_step = clampi(int(prog.get("current_step", 1)), 1, int(_set_data.get("steps", 1)))
	_elapsed_sec = float(prog.get("elapsed_sec", 0.0))
	_guide_loaded = bool(prog.get("guide_loaded", false))

	_clear_desk()
	if not bool(prog.get("unboxed", false)):
		_spawn_sealed_box()
		state = State.UNBOX_BOX
		ipad_guide.show_idle("Unbox your set and move the printed guide booklet here")
		status_hint_changed.emit("Click the sealed carton to open the box")
	else:
		# Reconstruct free-placed bricks on the mat + remaining unplaced bricks in tray!
		var saved_placed: Array = prog.get("placed_bricks", [])
		var remaining_pool := _build_full_brick_pool()
		for pb in saved_placed:
			if typeof(pb) != TYPE_DICTIONARY:
				continue
			var b_id: String = str(pb.get("brick", ""))
			var col: String = str(pb.get("color", ""))
			# Remove one matching brick from tray pool
			for pi in range(remaining_pool.size()):
				if remaining_pool[pi]["brick"] == b_id and remaining_pool[pi]["color"] == col:
					remaining_pool.remove_at(pi)
					break
			_spawn_placed_brick_record(
				b_id, col,
				int(pb.get("gx", 0)), int(pb.get("gy", 0)), int(pb.get("gz", 0)),
				int(pb.get("rot", 0)), str(pb.get("attach", "top")), false
			)
		_populate_tray_from_pool(remaining_pool, false)
		_guide_loaded = true
		state = State.BUILDING
		_refresh_manual()
		step_changed.emit(_current_step, int(_set_data.get("steps", 1)))
		status_hint_changed.emit("Drag bricks from the tray and release on the mat  ·  Hold and drag placed bricks to adjust")
	build_session_started.emit(str(_set_data.get("name", "Set")))


func change_manual_step(delta_step: int) -> void:
	if state != State.BUILDING or _set_data.is_empty():
		return
	var total := int(_set_data.get("steps", 1))
	var next_st := clampi(_current_step + delta_step, 1, total)
	if next_st != _current_step:
		_current_step = next_st
		AudioManager.play_brick_rotate()
		_refresh_manual()
		step_changed.emit(_current_step, total)


func check_build_manually() -> String:
	## Lets the player verify their real-life assembly against the manual at any time!
	if state != State.BUILDING or _set_data.is_empty():
		return ""
	var eval := _evaluate_blueprint_match()
	if bool(eval["is_complete"]):
		_trigger_build_complete()
		return "All bricks aligned — set complete"
	var matched: int = int(eval["matched_count"])
	var total: int = int(eval["total_count"])
	var wrong: int = int(eval["wrong_count"])
	var missing: int = total - matched
	AudioManager.play_error()
	var msg := ""
	if wrong > 0 and missing > 0:
		msg = "%d of %d bricks aligned  ·  %d misplaced on the mat, %d remaining" % [matched, total, wrong, missing]
	elif wrong > 0:
		msg = "%d misplaced on the mat — compare with the manual and click any brick to adjust" % wrong
	else:
		msg = "%d of %d bricks aligned  ·  %d bricks left in the tray" % [matched, total, missing]
	status_hint_changed.emit(msg)
	return msg


func apply_revealed_quality(quality: String, reward: Dictionary) -> void:
	## Beat 3 of Set Finished Animation:
	##   - Staggered bottom-to-top per-brick material transformation wave (24K Gold / Iridescent Mythic!)
	##   - Multi-color celebratory star fireworks + expanding halo ring!
	var qmeta: Dictionary = GameState.QUALITY_META.get(quality, GameState.QUALITY_META["COMMON"])
	var qcol: Color = qmeta["color"]
	ipad_guide.show_celebration(_elapsed_sec, reward["set_rarity"], qmeta["badge"], qcol, int(reward["museum_rate"]))

	# Burst celebratory star fireworks & expanding golden/rarity shockwave halo around model!
	var hero_center := _model_container.global_position + Vector3(0.0, 0.14, 0.0)
	_spawn_impact_ring(hero_center, 0.36, qcol, 0.55)
	_spawn_celebration_fireworks(hero_center, qcol)

	# Bottom-to-top per-brick transformation sweep!
	var sorted := _placed_bricks.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["gy"]) < int(b["gy"])
	)
	for i in range(sorted.size()):
		var b_node: Node3D = sorted[i]["node"]
		if not is_instance_valid(b_node):
			continue
		var delay := float(i) * 0.022
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(b_node):
				return
			if quality == "LEGENDARY" or quality == "MYTHIC":
				BrickCatalog.apply_quality_finish_to_brick(b_node, quality)
			var btw := create_tween()
			btw.tween_property(b_node, "scale", Vector3.ONE * 1.15, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			btw.tween_property(b_node, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)

	# Hero whole-model pop settle
	var tw := create_tween()
	tw.tween_property(_model_container, "scale", Vector3.ONE * 1.09, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_model_container, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _cel_particles != null:
		if _cel_particles.process_material is ParticleProcessMaterial:
			(_cel_particles.process_material as ParticleProcessMaterial).color = qcol
		_cel_particles.position = Vector3(0.0, 0.16, 0.0)
		_cel_particles.emitting = true


func finish_celebration_and_clear() -> void:
	if _cel_particles != null:
		_cel_particles.emitting = false
	_cel_spin_active = false
	_clear_desk()
	state = State.IDLE
	ipad_guide.show_idle()
	status_hint_changed.emit("")


# ============================================================
# 1. REALISTIC UNBOXING (Carton -> Cuttable Packs + Guide Booklet -> Drop Bricks + Scan Guide)
# ============================================================

func _spawn_sealed_box() -> void:
	_ensure_unbox_scenes_loaded()
	_box_root = Node3D.new()
	_box_root.position = Vector3(0.0, 0.30, 0.04)
	_unbox_container.add_child(_box_root)

	var base_n: Node3D = _box_base_scene.instantiate()
	_box_lid = _box_lid_scene.instantiate()
	_box_lid.position = Vector3(0.0, 0.085, -0.12)

	var is_web := OS.has_feature("web")
	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color(_set_data.get("box_color", "#26843c"))
	box_mat.roughness = 0.36
	if not is_web:
		box_mat.clearcoat_enabled = true
		box_mat.clearcoat = 0.22
	_tint_box_cardboard(base_n, box_mat)
	_tint_box_cardboard(_box_lid, box_mat)

	# Apply the real 3D-rendered LEGO Box Art cover image right onto the physical sealed carton lid!
	var cover_tex := BrickCatalog.get_set_box_art(str(_set_data.get("id", "")))
	var cover_mi := _find_node_containing(_box_lid, "CoverArt")
	if cover_tex != null and cover_mi is MeshInstance3D:
		var cmat := StandardMaterial3D.new()
		cmat.albedo_texture = cover_tex
		cmat.roughness = 0.22
		if not is_web:
			cmat.clearcoat_enabled = true
			cmat.clearcoat = 0.45
		(cover_mi as MeshInstance3D).material_override = cmat
	else:
		var lbl := Label3D.new()
		lbl.text = "%s\n%s · %d bricks" % [
			str(_set_data.get("name", "Set")),
			GameState.SET_RARITY_META[_set_data.get("rarity", "COMMON")]["label"],
			int(_set_data.get("brick_count", 24))
		]
		lbl.position = Vector3(0.0, 0.015, 0.12)
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl.pixel_size = 0.00105
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.outline_modulate = Color("#12110f")
		lbl.modulate = Color("#efe9de")
		_box_lid.add_child(lbl)

	if is_web:
		_sanitize_web_unbox_node(base_n)
		_sanitize_web_unbox_node(_box_lid)

	_box_root.add_child(base_n)
	_box_root.add_child(_box_lid)

	var tw := create_tween()
	tw.tween_property(_box_root, "position:y", 0.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	AudioManager.play_brick_pickup()


func _open_sealed_box() -> void:
	if _unbox_animating:
		return
	_unbox_animating = true
	AudioManager.play_box_tear()

	var seal := _find_node_containing(_box_lid, "SealTab")
	if seal != null:
		seal.visible = false

	var tw := create_tween()
	tw.tween_property(_box_lid, "rotation_degrees:x", -118.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Pre-warm this set's unique brick GLB scenes chunked 2-per-frame WHILE the lid swings open
	# so unboxing large/complex sets with unseen brick parts NEVER causes a main-thread lag spike!
	var all_bricks: Array = _set_data.get("bricks", [])
	var seen_ids: Dictionary = {}
	var loaded_in_frame := 0
	for entry in all_bricks:
		var bid: String = str(entry["brick"])
		if seen_ids.has(bid):
			continue
		seen_ids[bid] = true
		BrickCatalog.get_brick_scene(bid)
		loaded_in_frame += 1
		if loaded_in_frame >= 2:
			loaded_in_frame = 0
			await get_tree().process_frame

	if tw.is_running():
		await tw.finished

	# Split all set bricks across 2, 3, or 4 numbered clear plastic packs based on set complexity!
	var total_n := all_bricks.size()
	var pack_count := 4 if total_n >= 75 else (3 if total_n >= 49 else 2)
	var pack_splits: Array = []
	for p_i in range(pack_count):
		var start_i := int(floor(float(p_i * total_n) / float(pack_count)))
		var end_i := int(floor(float((p_i + 1) * total_n) / float(pack_count)))
		pack_splits.append(range(start_i, end_i))

	var pack_positions: Array[Vector3] = []
	if pack_count == 2:
		pack_positions = [Vector3(-0.18, 0.0, 0.06), Vector3(0.02, 0.0, 0.08)]
	elif pack_count == 3:
		pack_positions = [Vector3(-0.22, 0.0, -0.05), Vector3(-0.04, 0.0, 0.08), Vector3(-0.20, 0.0, 0.12)]
	else:
		pack_positions = [
			Vector3(-0.23, 0.0, -0.06),
			Vector3(-0.05, 0.0, -0.05),
			Vector3(-0.22, 0.0,  0.11),
			Vector3(-0.04, 0.0,  0.11),
		]

	var is_web := OS.has_feature("web")
	_unbox_packs.clear()

	for p_i in range(pack_count):
		var pack_root := Node3D.new()
		pack_root.name = "BrickPack_%d" % (p_i + 1)
		pack_root.position = Vector3(0.0, 0.07, 0.0)
		pack_root.scale = Vector3.ONE * 0.25
		_unbox_container.add_child(pack_root)

		var pouch: Node3D = _polybag_scene.instantiate()
		var strip: Node3D = _tear_strip_scene.instantiate()
		if is_web:
			_sanitize_web_unbox_node(pouch)
			_sanitize_web_unbox_node(strip)
		pack_root.add_child(pouch)
		pack_root.add_child(strip)

		# Place sample bricks visibly inside the clear plastic pack (2 on Web for silky frames, 3 on Desktop)
		var indices: Array[int] = []
		for bi in pack_splits[p_i]:
			indices.append(bi)
		var max_samples := 2 if is_web else 3
		for sample_i in range(mini(max_samples, indices.size())):
			var entry: Dictionary = all_bricks[indices[sample_i]]
			var mini_b := BrickCatalog.instantiate_brick(entry["brick"], entry["color"])
			_set_shadow_casting(mini_b, false)
			mini_b.scale = Vector3.ONE * 0.42
			mini_b.position = Vector3(-0.028 + sample_i * 0.028, 0.015, -0.015 + (sample_i % 2) * 0.026)
			mini_b.rotation_degrees = Vector3(12.0 * sample_i, 35.0 * sample_i, 0.0)
			pack_root.add_child(mini_b)

		# Pack number label printed cleanly on the bag
		var plbl := Label3D.new()
		plbl.text = "Pack %d  (%d pcs)" % [p_i + 1, indices.size()]
		plbl.position = Vector3(0.0, 0.064, 0.01)
		plbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		plbl.pixel_size = 0.00092
		plbl.font_size = 20
		plbl.outline_size = 6
		plbl.outline_modulate = Color("#f7f3eb")
		plbl.modulate = Color("#161513")
		pack_root.add_child(plbl)

		var target_p: Vector3 = pack_positions[p_i]
		var target_scale := 0.88 if pack_count >= 3 else 1.0
		var ptw := create_tween().set_parallel(true)
		ptw.tween_property(pack_root, "scale", Vector3.ONE * target_scale, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ptw.tween_property(pack_root, "position", target_p, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ptw.tween_property(pack_root, "rotation_degrees:y", -8.0 + float(p_i % 2) * 14.0, 0.40)

		_unbox_packs.append({
			"id": p_i,
			"node": pack_root,
			"strip": strip,
			"label": plbl,
			"indices": indices,
			"cut": false,
			"poured": false,
			"rest_pos": target_p,
		})

	# Slide out the Printed Instruction Guide Booklet right beside the packs!
	_guide_booklet_node = _guide_booklet_scene.instantiate()
	if is_web:
		_sanitize_web_unbox_node(_guide_booklet_node)
	_guide_booklet_node.name = "PrintedGuideBooklet"
	_guide_booklet_node.position = Vector3(0.0, 0.06, -0.02)
	_guide_booklet_node.scale = Vector3.ONE * 0.3
	_unbox_container.add_child(_guide_booklet_node)

	var blbl := Label3D.new()
	blbl.text = "GUIDE MAP\n%s" % str(_set_data.get("name", "Set"))
	blbl.position = Vector3(0.0, 0.013, 0.02)
	blbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	blbl.pixel_size = 0.00095
	blbl.font_size = 19
	blbl.outline_size = 4
	blbl.outline_modulate = Color("#12110f")
	blbl.modulate = Color("#efe9de")
	_guide_booklet_node.add_child(blbl)

	_guide_booklet_pos = Vector3(0.21, 0.0, 0.04)
	var gtw := create_tween().set_parallel(true)
	gtw.tween_property(_guide_booklet_node, "scale", Vector3.ONE, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	gtw.tween_property(_guide_booklet_node, "position", _guide_booklet_pos, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	gtw.tween_property(_guide_booklet_node, "rotation_degrees:y", 10.0, 0.44)

	AudioManager.play_bag_crinkle()

	# Slide opened carton cleanly off the workspace
	var box_tw := create_tween()
	box_tw.tween_property(_box_root, "position", Vector3(0.68, 0.0, -0.28), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	box_tw.tween_property(_box_root, "scale", Vector3.ZERO, 0.14)
	await box_tw.finished
	if is_instance_valid(_box_root):
		_box_root.queue_free()
		_box_root = null

	state = State.UNBOX_ITEMS
	_unbox_animating = false
	_update_unbox_hint()


func _interact_unbox_item(kind: String) -> void:
	if _unbox_animating or kind.is_empty():
		return

	if kind == "booklet" and is_instance_valid(_guide_booklet_node) and not _guide_loaded:
		_animate_move_booklet_to_ipad()
		return

	if kind.begins_with("pack_"):
		var idx := int(kind.substr(5))
		if idx < 0 or idx >= _unbox_packs.size():
			return
		var pack := _unbox_packs[idx]
		if pack["poured"]:
			return
		if not pack["cut"]:
			_cut_brick_pack(pack)
		else:
			_pour_brick_pack(pack)


func _cut_brick_pack(pack: Dictionary) -> void:
	_unbox_animating = true
	pack["cut"] = true
	AudioManager.play_scissor_snip()
	AudioManager.play_bag_crinkle()

	var strip: Node3D = pack["strip"]
	var plbl: Label3D = pack["label"]
	plbl.text = "Cut open  ·  Click to pour"

	# Slice the red-dashed tear strip cleanly off the back edge of the pack!
	var tw := create_tween().set_parallel(true)
	tw.tween_property(strip, "position", Vector3(0.05, 0.04, -0.09), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(strip, "rotation_degrees", Vector3(18.0, 26.0, -14.0), 0.24)
	tw.tween_property(strip, "scale", Vector3.ZERO, 0.26).set_delay(0.10)

	var pnode: Node3D = pack["node"]
	var shake := create_tween()
	shake.tween_property(pnode, "rotation_degrees:z", 5.0, 0.08)
	shake.tween_property(pnode, "rotation_degrees:z", 0.0, 0.10)
	await tw.finished
	if is_instance_valid(strip):
		strip.queue_free()

	_unbox_animating = false
	_update_unbox_hint()


func _pour_brick_pack(pack: Dictionary) -> void:
	_unbox_animating = true
	pack["poured"] = true
	AudioManager.play_bag_crinkle()

	var pnode: Node3D = pack["node"]
	var tray_rel := TRAY_LOCAL_POS - MAT_LOCAL_POS # Vector from cutting mat center to tray center

	# Lift cut pack -> move over the cream organizer tray -> tip upside down & pour bricks!
	var lift_tw := create_tween().set_parallel(true)
	lift_tw.tween_property(pnode, "position", Vector3(tray_rel.x + 0.04, 0.26, tray_rel.z), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lift_tw.tween_property(pnode, "rotation_degrees", Vector3(0.0, 0.0, 142.0), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await lift_tw.finished

	# Drop & pour this pack's bricks tumbling right into the organizer tray (chunked 4 bricks/frame for 0 lag)!
	AudioManager.play_bag_pour_cascade(mini(10, (pack["indices"] as Array).size()))
	var all_bricks: Array = _set_data.get("bricks", [])
	var pack_pool: Array[Dictionary] = []
	for bi in pack["indices"]:
		var e: Dictionary = all_bricks[bi]
		pack_pool.append({ "brick": e["brick"], "color": e["color"] })
	await _pour_pool_to_tray_async(pack_pool, Vector3(0.04, 0.23, 0.0))

	# Gentle shake while pouring, then dispose empty wrapper
	var shake := create_tween()
	shake.tween_property(pnode, "position:y", 0.29, 0.08)
	shake.tween_property(pnode, "position:y", 0.24, 0.08)
	shake.tween_property(pnode, "position:y", 0.28, 0.08)
	shake.tween_property(pnode, "scale", Vector3.ZERO, 0.20)
	await shake.finished
	if is_instance_valid(pnode):
		pnode.queue_free()

	_unbox_animating = false
	_check_unbox_complete()


func _animate_move_booklet_to_ipad() -> void:
	## Dedicated multi-stage animation: lifts printed Guide Booklet off the desk, arcs it cleanly onto the iPad OLED screen, scans it into Brick Guide OS!
	_unbox_animating = true
	_guide_loaded = true
	AudioManager.play_brick_pickup()

	var ipad_rel := Vector3(0.0, 0.25, -0.31) # Center of iPad screen relative to MAT_LOCAL_POS
	# Stage 1: Lift & tilt booklet upright facing the player
	var tw1 := create_tween().set_parallel(true)
	tw1.tween_property(_guide_booklet_node, "position", _guide_booklet_pos + Vector3(0.0, 0.14, 0.0), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw1.tween_property(_guide_booklet_node, "rotation_degrees", Vector3(76.0, 0.0, 0.0), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw1.finished

	# Stage 2: Glide cleanly up and forward onto the iPad screen!
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_guide_booklet_node, "position", ipad_rel, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(_guide_booklet_node, "scale", Vector3.ONE * 1.15, 0.38)
	await tw2.finished

	# Stage 3: Optical scan sweep on the iPad OLED while booklet dissolves into Brick Guide OS!
	AudioManager.play_guide_scan()
	var absorb := create_tween().set_parallel(true)
	absorb.tween_property(_guide_booklet_node, "scale", Vector3(1.25, 0.01, 0.01), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	absorb.tween_property(_guide_booklet_node, "position:z", ipad_rel.z - 0.02, 0.32)

	await ipad_guide.play_scan_import_animation(str(_set_data.get("name", "Set")))
	if is_instance_valid(_guide_booklet_node):
		_guide_booklet_node.queue_free()
		_guide_booklet_node = null

	_refresh_manual()
	_unbox_animating = false
	_check_unbox_complete()


func _check_unbox_complete() -> void:
	var all_poured := true
	for p in _unbox_packs:
		if not p["poured"]:
			all_poured = false
			break
	if all_poured and _guide_loaded:
		state = State.BUILDING
		GameState.in_progress_build["unboxed"] = true
		GameState.in_progress_build["guide_loaded"] = true
		GameState.save_game()
		_refresh_manual()
		step_changed.emit(_current_step, int(_set_data.get("steps", 1)))
		status_hint_changed.emit("Drag bricks from the tray and release on the mat  ·  Hold and drag placed bricks to adjust")
	else:
		_update_unbox_hint()


func _update_unbox_hint() -> void:
	var uncut := 0
	var unpoured := 0
	for p in _unbox_packs:
		if not p["cut"]:
			uncut += 1
		elif not p["poured"]:
			unpoured += 1
	if uncut > 0:
		status_hint_changed.emit("Click each brick pack to cut it open along the red tear line")
	elif unpoured > 0:
		status_hint_changed.emit("Click the cut brick pack to pour bricks onto the desk tray")
	elif not _guide_loaded:
		status_hint_changed.emit("Click the printed Guide Map to load instructions into Brick Guide OS")


# ============================================================
# 2. TRAY BIN MANAGEMENT
# ============================================================

func _build_full_brick_pool() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for e in _set_data.get("bricks", []):
		pool.append({ "brick": e["brick"], "color": e["color"] })
	return pool


func _populate_tray_from_pool(pool: Array[Dictionary], animate_pour: bool) -> void:
	for c in _tray_container.get_children():
		c.queue_free()
	_tray_items.clear()
	_add_pool_to_tray(pool, animate_pour, Vector3(0.04, 0.23, 0.0))


func _pour_pool_to_tray_async(pool: Array[Dictionary], drop_origin: Vector3) -> void:
	## Chunk-spawns up to 4 bricks per frame so pouring 25-brick packs into the organizer tray NEVER stutters!
	var chunk_size := 4
	var idx := 0
	while idx < pool.size():
		var batch: Array[Dictionary] = []
		var end_i := mini(pool.size(), idx + chunk_size)
		for i in range(idx, end_i):
			batch.append(pool[i])
		_add_pool_to_tray(batch, true, drop_origin)
		idx = end_i
		if idx < pool.size():
			await get_tree().process_frame


func _add_pool_to_tray(pool: Array[Dictionary], animate_pour: bool, drop_origin: Vector3) -> void:
	# Assign each distinct (brick|color) a stable bin 0..7 (reusing existing bin if already present)
	var group_to_bin: Dictionary = {}
	var bin_counts: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	for it in _tray_items:
		var k := "%s|%s" % [it["brick"], it["color"]]
		group_to_bin[k] = int(it["bin_idx"])
		bin_counts[int(it["bin_idx"])] += 1

	var is_web := OS.has_feature("web")
	var pour_i := 0
	for entry in pool:
		var b_id: String = entry["brick"]
		var col: String = entry["color"]
		var k := "%s|%s" % [b_id, col]
		var bin_idx := -1
		if group_to_bin.has(k):
			bin_idx = int(group_to_bin[k])
		else:
			# Pick least-crowded bin 0..7
			var best_b := 0
			var best_c := 9999
			for bi in range(TRAY_BINS.size()):
				if bin_counts[bi] < best_c:
					best_c = bin_counts[bi]
					best_b = bi
			bin_idx = best_b
			group_to_bin[k] = bin_idx

		var copy_i := bin_counts[bin_idx]
		bin_counts[bin_idx] += 1

		var b_node := BrickCatalog.instantiate_brick(b_id, col)
		if is_web:
			# Skip real-time shadows on loose organizer tray bricks on WebGL2 (saves up to 86 shadow draw calls/frame!)
			_set_shadow_casting(b_node, false)
		var sz := BrickCatalog.get_brick_size(b_id)
		var max_dim := maxi(sz.x, sz.z)
		var tray_scale := 0.52 if max_dim >= 6 else (0.68 if max_dim >= 4 else 0.86)
		b_node.scale = Vector3.ONE * tray_scale

		var col_off := ((copy_i % 2) - 0.5) * 0.040
		var row_off := (((copy_i / 2) % 2) - 0.5) * 0.032
		var stack_y := floorf(float(copy_i) / 4.0) * 0.028
		var rest_pos := TRAY_BINS[bin_idx] + Vector3(col_off, stack_y, row_off)
		var rest_rot := fmod(float(copy_i) * 19.0 - 8.0, 36.0)
		b_node.rotation_degrees = Vector3(0.0, rest_rot, 0.0)
		_tray_container.add_child(b_node)

		if animate_pour:
			b_node.position = drop_origin + Vector3(randf_range(-0.02, 0.02), randf_range(0.0, 0.03), randf_range(-0.02, 0.02))
			var delay := float(pour_i) * 0.024
			var tw := create_tween()
			tw.tween_interval(delay)
			tw.tween_property(b_node, "position", rest_pos + Vector3(0.0, 0.07, 0.0), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(b_node, "position", rest_pos, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			pour_i += 1
		else:
			b_node.position = rest_pos

		_tray_items.append({
			"uid": _next_brick_uid,
			"brick": b_id,
			"color": col,
			"bin_idx": bin_idx,
			"node": b_node,
			"rest_pos": rest_pos,
			"rest_rot_y": rest_rot,
			"tray_scale": tray_scale,
		})
		_next_brick_uid += 1


# ============================================================
# 3. REALISTIC FREE-PLACEMENT STUD-GRID ENGINE (ALLOW MISTAKES!)
# ============================================================

func _process(delta: float) -> void:
	if state == State.BUILDING and is_seated:
		_elapsed_sec += delta
		ipad_guide.update_timer(_elapsed_sec)

	if _cel_spin_active:
		_model_container.rotation.y += delta * 0.65
		_model_container.position.y = MAT_LOCAL_POS.y + 0.042 + sin(Time.get_ticks_msec() * 0.0024) * 0.010

	if is_seated:
		if state == State.BUILDING:
			if Input.is_key_pressed(KEY_Q):
				ipad_guide.rotate_preview(-110.0 * delta)
			if Input.is_key_pressed(KEY_E):
				ipad_guide.rotate_preview(110.0 * delta)
			if Input.is_key_pressed(KEY_A):
				_target_yaw -= 1.65 * delta
			if Input.is_key_pressed(KEY_D):
				_target_yaw += 1.65 * delta

		_update_desk_camera(delta)

		if state == State.UNBOX_ITEMS and not _unbox_animating:
			_update_unbox_hover(delta)
		elif state == State.BUILDING:
			if _held_item.is_empty():
				_update_empty_hand_hover(delta)
			else:
				_update_held_brick_free_grid(delta)


func _input(event: InputEvent) -> void:
	# Always catch LMB release even if cursor drifted over a HUD bar while dragging a brick!
	if not is_seated or state != State.BUILDING:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and not _held_item.is_empty():
			_handle_left_release()


func _unhandled_input(event: InputEvent) -> void:
	if not is_seated:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if state == State.BUILDING and not _held_item.is_empty():
					# Instant 90-degree rotate while holding a brick (no accidental camera orbit!)
					_rotate_held_brick()
				else:
					_is_orbiting = true
					_rmb_down_pos = mb.position
					_rmb_dragged = false
			else:
				_is_orbiting = false
				if not _rmb_dragged and state == State.BUILDING and _held_item.is_empty() and _hovered_placed_uid != -1:
					_return_placed_brick_to_tray(_hovered_placed_uid)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and state != State.CELEBRATING:
			_target_dist = clampf(_target_dist - 0.08, 0.42, 1.48)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and state != State.CELEBRATING:
			_target_dist = clampf(_target_dist + 0.08, 0.42, 1.48)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_handle_left_press()

	elif event is InputEventMouseMotion and _is_orbiting and state != State.CELEBRATING:
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(_rmb_down_pos) > 5.0:
			_rmb_dragged = true
		_target_yaw -= mm.relative.x * 0.0065
		_target_pitch = clampf(_target_pitch - mm.relative.y * 0.0055, -1.28, -0.22)

	elif event.is_action_pressed("rotate_brick") and state == State.BUILDING and not _held_item.is_empty():
		_rotate_held_brick()
	elif event.is_action_pressed("reset_camera") and state != State.CELEBRATING:
		_reset_camera_view(false)
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if state == State.BUILDING:
			if kc == KEY_Z:
				change_manual_step(-1)
			elif kc == KEY_C:
				change_manual_step(1)
			elif kc == KEY_X and not _held_item.is_empty():
				_return_held_to_tray()


func _handle_left_press() -> void:
	if state == State.UNBOX_BOX:
		_open_sealed_box()
		return
	if state == State.UNBOX_ITEMS:
		_interact_unbox_item(_hovered_unbox_kind)
		return
	if state != State.BUILDING or not _held_item.is_empty():
		return

	# Hold-and-drag grab: Priority 1 = grab a placed brick on the mat to reposition it
	if _hovered_placed_uid != -1:
		_pick_up_placed_brick(_hovered_placed_uid)
		_update_held_brick_free_grid(1.0)
		return
	# Priority 2 = grab a loose brick from the cream organizer tray
	if _hovered_tray_idx != -1 and _hovered_tray_idx < _tray_items.size():
		_pick_up_tray_item(_hovered_tray_idx)
		_update_held_brick_free_grid(1.0)


func _handle_left_release() -> void:
	if state != State.BUILDING or _held_item.is_empty():
		return
	# Refresh target stud position on the exact release frame, then drop/snap or return to tray!
	_update_held_brick_free_grid(1.0)
	if _preview_valid:
		_place_held_brick_on_mat()
	else:
		_return_held_to_tray()


func _update_unbox_hover(delta: float) -> void:
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_orig := desk_camera.project_ray_origin(mouse_pos)
	var ray_dir := desk_camera.project_ray_normal(mouse_pos)
	var mat_y := _unbox_container.global_position.y + 0.025
	var best_kind := ""
	var best_d := 0.14

	if absf(ray_dir.y) > 0.001:
		var t := (mat_y - ray_orig.y) / ray_dir.y
		if t > 0.0:
			var local_p := _unbox_container.to_local(ray_orig + ray_dir * t)
			for p in _unbox_packs:
				if p["poured"] or not is_instance_valid(p["node"]):
					continue
				var rp: Vector3 = p["rest_pos"]
				var d := Vector2(local_p.x - rp.x, local_p.z - rp.z).length()
				if d < best_d:
					best_d = d
					best_kind = "pack_%d" % int(p["id"])
			if not _guide_loaded and is_instance_valid(_guide_booklet_node):
				var dg := Vector2(local_p.x - _guide_booklet_pos.x, local_p.z - _guide_booklet_pos.z).length()
				if dg < best_d:
					best_d = dg
					best_kind = "booklet"

	if best_kind != _hovered_unbox_kind:
		_hovered_unbox_kind = best_kind
		if best_kind == "booklet":
			AudioManager.play_hover()
			hover_part_changed.emit("Printed Guide Map  ·  Click to load into Brick Guide OS")
		elif best_kind.begins_with("pack_"):
			AudioManager.play_hover()
			var p := _unbox_packs[int(best_kind.substr(5))]
			if not p["cut"]:
				hover_part_changed.emit("Brick Pack %d  ·  Click to cut open" % (int(p["id"]) + 1))
			else:
				hover_part_changed.emit("Brick Pack %d (cut open)  ·  Click to pour bricks onto desk" % (int(p["id"]) + 1))
		else:
			hover_part_changed.emit("")

	# Smooth hover lift on packs and booklet
	for p in _unbox_packs:
		if p["poured"] or not is_instance_valid(p["node"]):
			continue
		var n: Node3D = p["node"]
		var is_h := (_hovered_unbox_kind == "pack_%d" % int(p["id"]))
		var ty := 0.016 if is_h else 0.0
		n.position.y = lerpf(n.position.y, ty, clampf(delta * 14.0, 0.0, 1.0))

	if not _guide_loaded and is_instance_valid(_guide_booklet_node):
		var ty_b := 0.016 if _hovered_unbox_kind == "booklet" else 0.0
		_guide_booklet_node.position.y = lerpf(_guide_booklet_node.position.y, ty_b, clampf(delta * 14.0, 0.0, 1.0))


func _update_empty_hand_hover(delta: float) -> void:
	# 1. Check 3D physics raycast against placed bricks on the cutting mat (Layer 4 = mask 8)
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_orig := desk_camera.project_ray_origin(mouse_pos)
	var ray_dir := desk_camera.project_ray_normal(mouse_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_orig, ray_orig + ray_dir * 4.0, 8)
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)

	var new_placed_uid := -1
	if not hit.is_empty():
		var col_node: Object = hit["collider"]
		if col_node is Node and (col_node as Node).has_meta("placed_uid"):
			new_placed_uid = int((col_node as Node).get_meta("placed_uid"))

	if new_placed_uid != -1:
		if new_placed_uid != _hovered_placed_uid:
			_hovered_placed_uid = new_placed_uid
			_hovered_tray_idx = -1
			AudioManager.play_hover()
			var pb := _get_placed_by_uid(new_placed_uid)
			if not pb.is_empty():
				_set_active_hover_node(pb["node"])
				hover_part_changed.emit("%s · %s   (Hold and drag to move  ·  Right-click to return to tray)" % [
					BrickCatalog.get_color_name(pb["color"]),
					BrickCatalog.get_brick_label(pb["brick"])
				])
		_animate_tray_rest(delta, -1)
		return

	if _hovered_placed_uid != -1:
		_hovered_placed_uid = -1
		_set_active_hover_node(null)
		hover_part_changed.emit("")

	# 2. Check organizer tray bins
	var tray_plane_y := _tray_container.global_position.y + 0.022
	var new_hover := -1
	if absf(ray_dir.y) > 0.001:
		var t := (tray_plane_y - ray_orig.y) / ray_dir.y
		if t > 0.0:
			var local_hit := _tray_container.to_local(ray_orig + ray_dir * t)
			if absf(local_hit.x) <= 0.18 and absf(local_hit.z) <= 0.30:
				var best_bin := -1
				var best_d := 0.11
				for bi in range(TRAY_BINS.size()):
					var d := Vector2(local_hit.x - TRAY_BINS[bi].x, local_hit.z - TRAY_BINS[bi].z).length()
					if d < best_d:
						best_d = d
						best_bin = bi
				if best_bin != -1:
					for i in range(_tray_items.size()):
						if int(_tray_items[i]["bin_idx"]) == best_bin:
							new_hover = i
							break

	if new_hover != _hovered_tray_idx:
		_hovered_tray_idx = new_hover
		if _hovered_tray_idx != -1:
			AudioManager.play_hover()
			var it := _tray_items[_hovered_tray_idx]
			_set_active_hover_node(it["node"])
			hover_part_changed.emit("%s · %s   (Hold and drag onto mat)" % [
				BrickCatalog.get_color_name(it["color"]),
				BrickCatalog.get_brick_label(it["brick"])
			])
		else:
			_set_active_hover_node(null)
			hover_part_changed.emit("")

	_animate_tray_rest(delta, _hovered_tray_idx)


func _animate_tray_rest(delta: float, hover_idx: int) -> void:
	for i in range(_tray_items.size()):
		var it := _tray_items[i]
		var n: Variant = it.get("node", null)
		if not is_instance_valid(n):
			continue
		var target_p: Vector3 = it["rest_pos"] + (Vector3(0.0, 0.024, 0.0) if i == hover_idx else Vector3.ZERO)
		(n as Node3D).position = (n as Node3D).position.lerp(target_p, clampf(delta * 16.0, 0.0, 1.0))


func _pick_up_tray_item(item_idx: int) -> void:
	var item: Dictionary = _tray_items[item_idx]
	_tray_items.remove_at(item_idx)
	_hovered_tray_idx = -1
	_set_active_hover_node(null)
	_held_item = item

	var node: Node3D = item["node"]
	_set_shadow_casting(node, true)
	var g_xform := node.global_transform
	_spawn_impact_ring(g_xform.origin + Vector3(0.0, 0.008, 0.0), 0.065, StudioTheme.ACCENT, 0.22)
	node.get_parent().remove_child(node)
	_model_container.add_child(node)
	node.global_transform = g_xform
	_prev_held_pos = node.position
	_drag_tilt = Vector2.ZERO
	_rotate_hop_y = 0.022

	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 1.07, 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_held_rot_deg = 0
	_held_target_rot_deg = 0.0
	AudioManager.play_brick_pickup()
	hover_part_changed.emit("Holding %s · %s   (R or Right-click to rotate  ·  Release on mat to drop)" % [
		BrickCatalog.get_color_name(item["color"]),
		BrickCatalog.get_brick_label(item["brick"])
	])


func _pick_up_placed_brick(uid: int) -> void:
	var idx := _find_placed_index(uid)
	if idx == -1:
		return
	var pb := _placed_bricks[idx]
	_placed_bricks.remove_at(idx)
	_hovered_placed_uid = -1
	_set_active_hover_node(null)

	var node: Node3D = pb["node"]
	_spawn_impact_ring(node.global_position + Vector3(0.0, 0.01, 0.0), 0.075, Color("#efe9de"), 0.22)
	# Strip placed collider while in hand so it doesn't raycast against itself!
	var col := node.get_node_or_null("PlacedCollider")
	if col != null:
		col.queue_free()

	# Crisp LEGO clutch-power unstick tug!
	_prev_held_pos = node.position
	_drag_tilt = Vector2.ZERO
	_rotate_hop_y = 0.026
	var tug := create_tween()
	tug.tween_property(node, "scale", Vector3(0.95, 1.09, 0.95), 0.06)
	tug.tween_property(node, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_held_rot_deg = int(pb["rot"])
	_held_target_rot_deg = float(_held_rot_deg)
	_held_item = {
		"uid": pb["uid"],
		"brick": pb["brick"],
		"color": pb["color"],
		"node": node,
	}
	AudioManager.play_brick_detach()
	GameState.record_brick_removed()
	_refresh_manual()
	hover_part_changed.emit("Moving %s · %s   (R or Right-click to rotate  ·  Release on mat to drop  ·  Release on tray to store)" % [
		BrickCatalog.get_color_name(pb["color"]),
		BrickCatalog.get_brick_label(pb["brick"])
	])


func _return_placed_brick_to_tray(uid: int) -> void:
	var idx := _find_placed_index(uid)
	if idx == -1:
		return
	var pb := _placed_bricks[idx]
	_placed_bricks.remove_at(idx)
	_hovered_placed_uid = -1
	_set_active_hover_node(null)
	var start_world := Vector3.ZERO
	if is_instance_valid(pb["node"]):
		start_world = (pb["node"] as Node3D).global_position
		(pb["node"] as Node3D).queue_free()
	var drop_local := _tray_container.to_local(start_world)
	_add_pool_to_tray([{ "brick": pb["brick"], "color": pb["color"] }], true, drop_local)
	AudioManager.play_brick_detach()
	GameState.record_brick_removed()
	_save_progress()
	_refresh_manual()
	hover_part_changed.emit("")


func _return_held_to_tray() -> void:
	if _held_item.is_empty():
		return
	var b_id: String = _held_item["brick"]
	var col: String = _held_item["color"]
	var start_world := _tray_container.global_position + Vector3(0.0, 0.14, 0.0)
	if is_instance_valid(_held_item.get("node")):
		start_world = (_held_item["node"] as Node3D).global_position
		(_held_item["node"] as Node3D).queue_free()
	_held_item = {}
	_preview_valid = false
	var drop_local := _tray_container.to_local(start_world)
	_add_pool_to_tray([{ "brick": b_id, "color": col }], true, drop_local)
	AudioManager.play_brick_pickup()
	hover_part_changed.emit("")


func _rotate_held_brick() -> void:
	_held_rot_deg = posmod(_held_rot_deg + 90, 360)
	_held_target_rot_deg += 90.0
	_rotate_hop_y = 0.024 # Snappy upward hop when flick-rotating a brick in hand!
	AudioManager.play_brick_rotate()


func _update_held_brick_free_grid(delta: float) -> void:
	## Pure realistic LEGO placement: projects cursor onto existing bricks OR the green cutting mat,
	## snaps to integer stud grid, stacks cleanly on top of any bricks underneath, and allows building RIGHT or WRONG!
	var node: Node3D = _held_item["node"]
	var b_id: String = _held_item["brick"]
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_orig := desk_camera.project_ray_origin(mouse_pos)
	var ray_dir := desk_camera.project_ray_normal(mouse_pos)

	# 1. Special realistic attachment: Side-mounted eye tile detects ANY placed brick_1x1_snot side stud!
	if b_id == "tile_round_1x1_eye":
		var side_hit := _find_nearest_snot_side_stud(ray_orig, ray_dir)
		if not side_hit.is_empty():
			_preview_gx = int(side_hit["gx"])
			_preview_gy = int(side_hit["gy"])
			_preview_gz = int(side_hit["gz"])
			_preview_attach = str(side_hit["attach"])
			_preview_valid = true
			var entry := { "brick": b_id, "x": _preview_gx, "y": _preview_gy, "z": _preview_gz, "rot": 0, "attach": _preview_attach }
			var tx := BrickCatalog.compute_entry_transform(entry, _center_offset)
			var hover_off := tx.basis.y * 0.010
			node.position = node.position.lerp(tx.origin + hover_off, clampf(delta * 24.0, 0.0, 1.0))
			node.basis = node.basis.slerp(tx.basis, clampf(delta * 22.0, 0.0, 1.0))
			return

	# 2. Raycast against already-placed bricks (Layer 4 = mask 8) first, else fallback to cutting mat surface (y = 0)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_orig, ray_orig + ray_dir * 4.0, 8)
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)

	var local_hit := Vector3.ZERO
	var got_hit := false
	if not hit.is_empty():
		local_hit = _model_container.to_local(hit["position"] + (hit["normal"] as Vector3) * 0.004)
		got_hit = true
	elif absf(ray_dir.y) > 0.001:
		var mat_y := _model_container.global_position.y
		var t := (mat_y - ray_orig.y) / ray_dir.y
		if t > 0.0:
			local_hit = _model_container.to_local(ray_orig + ray_dir * t)
			got_hit = true

	if not got_hit:
		_preview_valid = false
		return

	# Check if cursor is over the cutting mat (otherwise user is hovering over tray to return brick)
	if local_hit.x < -0.34 or local_hit.x > 0.34 or local_hit.z < -0.22 or local_hit.z > 0.22:
		_preview_valid = false
		node.position = node.position.lerp(Vector3(local_hit.x, 0.06, local_hit.z), clampf(delta * 18.0, 0.0, 1.0))
		node.basis = node.basis.slerp(Basis(Vector3.UP, deg_to_rad(_held_target_rot_deg)), clampf(delta * 18.0, 0.0, 1.0))
		return

	# Snap cursor cleanly to integer stud grid (gx, gz) centered on brick footprint (w, d)
	var fp := BrickCatalog.get_footprint_dims(b_id, _held_rot_deg)
	var world_stud_x := (local_hit.x + _center_offset.x) / BrickCatalog.STUD
	var world_stud_z := (local_hit.z + _center_offset.z) / BrickCatalog.STUD
	var gx := clampi(int(round(world_stud_x - float(fp.x) * 0.5)), GRID_MIN_X, GRID_MAX_X - fp.x + 1)
	var gz := clampi(int(round(world_stud_z - float(fp.y) * 0.5)), GRID_MIN_Z, GRID_MAX_Z - fp.y + 1)

	# Compute realistic physical stacking height gy on top of whatever bricks sit below!
	var gy := _compute_stack_height(b_id, gx, gz, _held_rot_deg)

	_preview_gx = gx
	_preview_gy = gy
	_preview_gz = gz
	_preview_attach = "top"
	_preview_valid = true

	var entry := { "brick": b_id, "x": gx, "y": gy, "z": gz, "rot": _held_rot_deg, "attach": "top" }
	var tx := BrickCatalog.compute_entry_transform(entry, _center_offset)

	# Decay rotate hop and compute physical fingertip inertia banking while dragging!
	_rotate_hop_y = lerpf(_rotate_hop_y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	var target_pos := tx.origin + Vector3(0.0, 0.015 + _rotate_hop_y, 0.0)
	var new_pos := node.position.lerp(target_pos, clampf(delta * 24.0, 0.0, 1.0))
	var vel := (new_pos - _prev_held_pos) / maxf(delta, 0.008)
	_prev_held_pos = new_pos
	var desired_tilt := Vector2(clampf(vel.z * 0.14, -0.22, 0.22), clampf(-vel.x * 0.14, -0.22, 0.22))
	_drag_tilt = _drag_tilt.lerp(desired_tilt, clampf(delta * 14.0, 0.0, 1.0))

	node.position = new_pos
	var base_b := Basis(Vector3.UP, deg_to_rad(_held_target_rot_deg))
	var tilt_b := Basis(Vector3.RIGHT, _drag_tilt.x) * Basis(Vector3.FORWARD, _drag_tilt.y)
	node.basis = node.basis.slerp(tilt_b * base_b, clampf(delta * 22.0, 0.0, 1.0))


func _compute_stack_height(brick_id: String, gx: int, gz: int, rot_deg: int) -> int:
	var fp := BrickCatalog.get_footprint_dims(brick_id, rot_deg)
	var max_top_y := 0
	for pb in _placed_bricks:
		if str(pb["attach"]) != "top":
			continue
		for cell in (pb["cells"] as Array):
			var c: Vector3i = cell
			if c.x >= gx and c.x < gx + fp.x and c.z >= gz and c.z < gz + fp.y:
				max_top_y = maxi(max_top_y, c.y + 1)
	return max_top_y


func _find_nearest_snot_side_stud(ray_orig: Vector3, ray_dir: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := 0.055
	for pb in _placed_bricks:
		if pb["brick"] != "brick_1x1_snot":
			continue
		var rot := posmod(int(pb["rot"]), 360)
		var attach := "front"
		match rot:
			90: attach = "right"
			180: attach = "back"
			270: attach = "left"
		# Check if another tile is already mounted on this side stud
		var occupied := false
		for other in _placed_bricks:
			if other["attach"] == attach and int(other["gx"]) == int(pb["gx"]) and int(other["gy"]) == int(pb["gy"]) and int(other["gz"]) == int(pb["gz"]):
				occupied = true
				break
		if occupied:
			continue
		var test_entry := { "brick": "tile_round_1x1_eye", "x": pb["gx"], "y": pb["gy"], "z": pb["gz"], "rot": 0, "attach": attach }
		var tx := BrickCatalog.compute_entry_transform(test_entry, _center_offset)
		var world_stud := _model_container.to_global(tx.origin)
		# Closest point distance from camera ray to side stud point
		var to_pt := world_stud - ray_orig
		var proj := to_pt.dot(ray_dir)
		if proj > 0.0:
			var closest := ray_orig + ray_dir * proj
			var d := closest.distance_to(world_stud)
			if d < best_dist:
				best_dist = d
				best = { "gx": int(pb["gx"]), "gy": int(pb["gy"]), "gz": int(pb["gz"]), "attach": attach }
	return best


func _place_held_brick_on_mat() -> void:
	var b_id: String = _held_item["brick"]
	var col: String = _held_item["color"]
	var node: Node3D = _held_item["node"]
	var uid: int = int(_held_item.get("uid", _next_brick_uid))
	_next_brick_uid = maxi(_next_brick_uid, uid + 1)

	var entry := {
		"brick": b_id,
		"x": _preview_gx,
		"y": _preview_gy,
		"z": _preview_gz,
		"rot": _held_rot_deg,
		"attach": _preview_attach,
	}
	var target_xform := BrickCatalog.compute_entry_transform(entry, _center_offset)
	node.basis = target_xform.basis
	node.set_meta("preserve_mat", BrickCatalog.BRICKS.get(b_id, {}).get("preserve_mat", false))

	# Crisp tactile press-down stud-lock animation + shockwave ring + subtle workbench camera micro-kick!
	node.position = target_xform.origin + Vector3(0.0, 0.030, 0.0)
	var tw := create_tween()
	tw.tween_property(node, "position", target_xform.origin, 0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_cam_kick = 0.0045
		var world_lock := _model_container.to_global(target_xform.origin + Vector3(0.0, 0.006, 0.0))
		_spawn_impact_ring(world_lock, 0.085, Color("#f2d08b"), 0.24)
		_spawn_snap_sparkles(world_lock + Vector3(0.0, 0.012, 0.0), BrickCatalog.get_color(col).lerp(Color.WHITE, 0.45))
	)
	tw.tween_property(node, "scale", Vector3(1.06, 0.90, 1.06), 0.045)
	tw.tween_property(node, "scale", Vector3.ONE, 0.085).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_attach_placed_collider(node, uid, b_id)

	var cells := BrickCatalog.get_occupied_cells(b_id, _preview_gx, _preview_gy, _preview_gz, _held_rot_deg, _preview_attach)
	_placed_bricks.append({
		"uid": uid,
		"brick": b_id,
		"color": col,
		"gx": _preview_gx,
		"gy": _preview_gy,
		"gz": _preview_gz,
		"rot": posmod(_held_rot_deg, 360),
		"attach": _preview_attach,
		"node": node,
		"cells": cells,
	})

	AudioManager.play_brick_snap(BrickCatalog.get_brick_volume(b_id))
	GameState.record_brick_snapped()
	_held_item = {}
	_preview_valid = false
	hover_part_changed.emit("")

	# Evaluate real-life assembly against the blueprint!
	var eval := _evaluate_blueprint_match()
	if bool(eval["is_complete"]):
		_trigger_build_complete()
		return

	# Auto-advance manual page if ALL steps up through _current_step are accurately built!
	var total_steps := int(_set_data.get("steps", 1))
	if _current_step < total_steps and _are_steps_up_to_matched(_current_step, eval["matched_indices"]):
		_current_step += 1
		AudioManager.play_step_complete()
		step_changed.emit(_current_step, total_steps)
		status_hint_changed.emit("Step %d complete  ·  Advancing manual to step %d of %d" % [_current_step - 1, _current_step, total_steps])
	elif _tray_items.is_empty():
		# All bricks have been placed on the mat, but something doesn't match the manual!
		var wrong := int(eval["wrong_count"])
		status_hint_changed.emit("All bricks placed, but %d %s out of alignment — inspect the guide and click any brick to fix" % [
			wrong, "piece is" if wrong == 1 else "pieces are"
		])

	_save_progress()
	_refresh_manual()


func _spawn_placed_brick_record(b_id: String, col: String, gx: int, gy: int, gz: int, rot: int, attach: String, animate: bool) -> void:
	var uid := _next_brick_uid
	_next_brick_uid += 1
	var node := BrickCatalog.instantiate_brick(b_id, col)
	node.set_meta("preserve_mat", BrickCatalog.BRICKS.get(b_id, {}).get("preserve_mat", false))
	var entry := { "brick": b_id, "x": gx, "y": gy, "z": gz, "rot": rot, "attach": attach }
	node.transform = BrickCatalog.compute_entry_transform(entry, _center_offset)
	_model_container.add_child(node)
	_attach_placed_collider(node, uid, b_id)
	var cells := BrickCatalog.get_occupied_cells(b_id, gx, gy, gz, rot, attach)
	_placed_bricks.append({
		"uid": uid,
		"brick": b_id,
		"color": col,
		"gx": gx,
		"gy": gy,
		"gz": gz,
		"rot": posmod(rot, 360),
		"attach": attach,
		"node": node,
		"cells": cells,
	})
	if animate:
		AudioManager.play_brick_snap(BrickCatalog.get_brick_volume(b_id))


func _attach_placed_collider(brick_node: Node3D, uid: int, brick_id: String) -> void:
	var sb := StaticBody3D.new()
	sb.name = "PlacedCollider"
	sb.collision_layer = 8 # Layer 4 dedicated to placed bricks on the cutting mat
	sb.collision_mask = 0
	sb.set_meta("placed_uid", uid)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	var sz := BrickCatalog.get_brick_size(brick_id)
	bs.size = Vector3(float(sz.x) * BrickCatalog.STUD, float(sz.y) * BrickCatalog.PLATE_H + 0.006, float(sz.z) * BrickCatalog.STUD)
	cs.shape = bs
	cs.position = Vector3(0.0, bs.size.y * 0.5, 0.0)
	sb.add_child(cs)
	brick_node.add_child(sb)


# ============================================================
# 4. TRANSLATION-INVARIANT BLUEPRINT MATCHER
# ============================================================

func _evaluate_blueprint_match() -> Dictionary:
	var blueprint: Array = _set_data.get("bricks", [])
	var total := blueprint.size()
	if total == 0:
		return { "matched_indices": [], "matched_count": 0, "total_count": 0, "wrong_count": 0, "is_complete": false }

	# Build O(N) spatial hash of placed bricks (turns 150,000 inner iterations into ~100 hash lookups on 86-brick Master sets!)
	var placed_by_key: Dictionary = {}
	for p_idx in range(_placed_bricks.size()):
		var p := _placed_bricks[p_idx]
		var pk := "%s|%s|%d|%d|%d|%s" % [p["brick"], p["color"], int(p["gx"]), int(p["gy"]), int(p["gz"]), str(p["attach"])]
		if not placed_by_key.has(pk):
			placed_by_key[pk] = []
		(placed_by_key[pk] as Array).append(p_idx)

	# Gather candidate (dx, dz) offsets so building the set ANYWHERE on the cutting mat is valid!
	var offsets: Array[Vector2i] = [Vector2i(0, 0)]
	var anchor: Dictionary = blueprint[0]
	for pb in _placed_bricks:
		if pb["brick"] == anchor["brick"] and pb["color"] == anchor["color"]:
			var cand := Vector2i(int(pb["gx"]) - int(anchor["x"]), int(pb["gz"]) - int(anchor["z"]))
			if not (cand in offsets):
				offsets.append(cand)

	var best_matched: Array[int] = []
	for off in offsets:
		var used_placed: Dictionary = {}
		var matched: Array[int] = []
		for b_idx in range(total):
			var b: Dictionary = blueprint[b_idx]
			var req_x := int(b["x"]) + off.x
			var req_y := int(b["y"])
			var req_z := int(b["z"]) + off.y
			var req_rot := int(b.get("rot", 0))
			var req_att := str(b.get("attach", "top"))
			var lookup_k := "%s|%s|%d|%d|%d|%s" % [b["brick"], b["color"], req_x, req_y, req_z, req_att]
			if not placed_by_key.has(lookup_k):
				continue

			for p_idx in (placed_by_key[lookup_k] as Array):
				if used_placed.has(p_idx):
					continue
				var p := _placed_bricks[p_idx]
				if req_att == "top" and not BrickCatalog.is_rotation_match(b["brick"], int(p["rot"]), req_rot):
					continue
				used_placed[p_idx] = true
				matched.append(b_idx)
				break
		if matched.size() > best_matched.size():
			best_matched = matched

	var wrong_count := maxi(0, _placed_bricks.size() - best_matched.size())
	var complete := (best_matched.size() == total) and (_placed_bricks.size() == total)
	return {
		"matched_indices": best_matched,
		"matched_count": best_matched.size(),
		"total_count": total,
		"wrong_count": wrong_count,
		"is_complete": complete,
	}


func _are_steps_up_to_matched(step_num: int, matched_indices: Array) -> bool:
	var blueprint: Array = _set_data.get("bricks", [])
	for i in range(blueprint.size()):
		if int(blueprint[i]["step"]) <= step_num and not (i in matched_indices):
			return false
	return true


func _trigger_build_complete() -> void:
	## 4-Beat "Set Finished!" Cinematic Celebration Sequence:
	##   Beat 1: Bottom-to-top cascading harmonic brick wave + golden edge pulse across every single brick!
	##   Beat 2: Dramatic sweeping hero camera reveal + model levitation onto spotlight showcase!
	##   Beat 3: Quality Roulette + per-brick Gold/Mythic transformation sweep + star fireworks!
	##   Beat 4: Majestic hero turntable showcase!
	state = State.CELEBRATING
	_set_active_hover_node(null)
	_recenter_completed_model()

	for c in _tray_container.get_children():
		c.queue_free()
	_tray_items.clear()

	status_hint_changed.emit("")
	hover_part_changed.emit("")

	# Beat 1: Bottom-to-top harmonic brick ripple wave!
	var sorted := _placed_bricks.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["gy"]) < int(b["gy"])
	)
	AudioManager.play_step_complete()
	for i in range(sorted.size()):
		var b_node: Node3D = sorted[i]["node"]
		if not is_instance_valid(b_node):
			continue
		var d := float(i) * 0.020
		get_tree().create_timer(d).timeout.connect(func() -> void:
			if not is_instance_valid(b_node):
				return
			BrickCatalog.set_brick_finish_pulse(b_node, 1.0)
			var wtw := create_tween()
			wtw.tween_property(b_node, "scale", Vector3(1.10, 1.14, 1.10), 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			wtw.tween_property(b_node, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			wtw.tween_callback(func() -> void:
				BrickCatalog.set_brick_finish_pulse(b_node, 0.0)
			)
		)

	# Expanding base shockwave ring as the wave begins
	_spawn_impact_ring(_model_container.global_position + Vector3(0.0, 0.015, 0.0), 0.28, StudioTheme.ACCENT, 0.55)

	# Beat 2: Sweeping hero camera orbit + lift model gently into spotlight!
	_cam_yaw = 0.58 # Start hero swoop from a dramatic 33-degree angle and glide smoothly to center!
	_frame_celebration_camera()
	var lift_tw := create_tween()
	lift_tw.tween_property(_model_container, "position:y", MAT_LOCAL_POS.y + 0.042, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(0.68).timeout
	if state != State.CELEBRATING:
		return

	var brick_count := int(_set_data.get("brick_count", 24))
	var quality := GameState.roll_build_quality(_elapsed_sec, brick_count)
	var reward := GameState.calculate_reward(_set_data["id"], quality)

	_cel_spin_active = true
	ipad_guide.show_celebration(_elapsed_sec, reward["set_rarity"], "Evaluating finish...", StudioTheme.TEXT_MUTED, int(reward["museum_rate"]))
	build_completed_ready.emit(_set_data, quality, _elapsed_sec, reward)


func _recenter_completed_model() -> void:
	if _placed_bricks.is_empty():
		return
	var avg := Vector3.ZERO
	for pb in _placed_bricks:
		var n: Node3D = pb["node"]
		avg.x += n.position.x
		avg.z += n.position.z
	avg.x /= float(_placed_bricks.size())
	avg.z /= float(_placed_bricks.size())
	for pb in _placed_bricks:
		var n: Node3D = pb["node"]
		n.position.x -= avg.x
		n.position.z -= avg.z


# ============================================================
# 5. HELPERS, CAMERA & PERSISTENCE
# ============================================================

func _refresh_manual() -> void:
	if _guide_loaded and not _set_data.is_empty():
		ipad_guide.show_build_step(_set_data, _current_step, _placed_bricks.size(), _elapsed_sec)


func _get_placed_by_uid(uid: int) -> Dictionary:
	for pb in _placed_bricks:
		if int(pb["uid"]) == uid:
			return pb
	return {}


func _find_placed_index(uid: int) -> int:
	for i in range(_placed_bricks.size()):
		if int(_placed_bricks[i]["uid"]) == uid:
			return i
	return -1


func _reset_camera_view(instant: bool) -> void:
	_target_yaw = 0.0
	_target_pitch = -0.62
	_target_dist = 1.06
	_target_look = Vector3(-0.02, 0.93, -0.05)
	if instant:
		_cam_yaw = _target_yaw
		_cam_pitch = _target_pitch
		_cam_dist = _target_dist
		_cam_target = _target_look
		_update_desk_camera(1.0)


func _frame_celebration_camera() -> void:
	var bounds := BrickCatalog.compute_set_bounds(_set_data.get("bricks", []))
	var span := maxf(maxf(bounds.x, bounds.z), bounds.y * 1.15)
	_target_yaw = 0.0
	_target_pitch = -0.24
	_target_dist = clampf(0.46 + span * 1.15, 0.56, 1.18)
	_target_look = Vector3(0.14, 0.88 + bounds.y * 0.42, -0.02)


func _update_desk_camera(delta: float) -> void:
	var k := clampf(delta * 8.5, 0.0, 1.0)
	_cam_yaw = lerpf(_cam_yaw, _target_yaw, k)
	_cam_pitch = lerpf(_cam_pitch, _target_pitch, k)
	_cam_dist = lerpf(_cam_dist, _target_dist, k)
	_cam_target = _cam_target.lerp(_target_look, k)
	_cam_kick = lerpf(_cam_kick, 0.0, clampf(delta * 20.0, 0.0, 1.0))

	var offset := Vector3(
		sin(_cam_yaw) * cos(_cam_pitch),
		-sin(_cam_pitch),
		cos(_cam_yaw) * cos(_cam_pitch)
	) * _cam_dist
	desk_camera.position = _cam_target + offset + Vector3(0.0, -_cam_kick, 0.0)
	desk_camera.look_at(desk_anchor.to_global(_cam_target), Vector3.UP)


func _set_active_hover_node(new_node: Node) -> void:
	if _prev_hover_node == new_node:
		return
	if is_instance_valid(_prev_hover_node):
		BrickCatalog.set_brick_hover_amount(_prev_hover_node, 0.0)
	_prev_hover_node = new_node
	if is_instance_valid(_prev_hover_node):
		BrickCatalog.set_brick_hover_amount(_prev_hover_node, 1.0)


func _spawn_impact_ring(world_pos: Vector3, max_radius: float, color: Color, dur: float = 0.24) -> void:
	## Crisp flat expanding ripple ring on clicks, grabs, stud snaps, and finish waves!
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.50
	torus.rings = 28
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.82)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	torus.material = mat
	mi.mesh = torus
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().root.add_child(mi)
	mi.global_position = world_pos
	mi.scale = Vector3(0.03, 0.015, 0.03)

	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius * 2.0, 0.012, max_radius * 2.0), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(mi.queue_free)


func _spawn_snap_sparkles(world_pos: Vector3, color: Color) -> void:
	if OS.has_feature("web"):
		return
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.94
	p.amount = 10
	p.lifetime = 0.36
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 82.0
	pm.initial_velocity_min = 0.18
	pm.initial_velocity_max = 0.48
	pm.gravity = Vector3(0.0, -1.4, 0.0)
	pm.scale_min = 0.010
	pm.scale_max = 0.022
	pm.color = color
	p.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.022, 0.022)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _make_star_sparkle_texture()
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	quad.material = mat
	p.draw_pass_1 = quad

	get_tree().root.add_child(p)
	p.global_position = world_pos
	p.emitting = true
	get_tree().create_timer(0.55).timeout.connect(p.queue_free)


func _spawn_celebration_fireworks(world_pos: Vector3, main_color: Color) -> void:
	## Multi-burst radiant star confetti burst when a completed set reveals its final Quality!
	if OS.has_feature("web"):
		return
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 42
	p.lifetime = 1.25
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 115.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.95
	pm.gravity = Vector3(0.0, -0.85, 0.0)
	pm.damping_min = 0.6
	pm.damping_max = 1.2
	pm.scale_min = 0.018
	pm.scale_max = 0.042
	pm.color = main_color
	p.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.038, 0.038)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _make_star_sparkle_texture()
	mat.emission_enabled = true
	mat.emission = main_color
	mat.emission_energy_multiplier = 2.2
	quad.material = mat
	p.draw_pass_1 = quad

	get_tree().root.add_child(p)
	p.global_position = world_pos
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


func _save_progress() -> void:
	if state in [State.BUILDING, State.UNBOX_BOX, State.UNBOX_ITEMS] and not _set_data.is_empty():
		var saved_list: Array = []
		for pb in _placed_bricks:
			saved_list.append({
				"brick": pb["brick"],
				"color": pb["color"],
				"gx": int(pb["gx"]),
				"gy": int(pb["gy"]),
				"gz": int(pb["gz"]),
				"rot": int(pb["rot"]),
				"attach": str(pb["attach"]),
			})
		GameState.in_progress_build = {
			"set_id": _set_data["id"],
			"unboxed": state == State.BUILDING,
			"guide_loaded": _guide_loaded,
			"current_step": _current_step,
			"placed_bricks": saved_list,
			"elapsed_sec": _elapsed_sec,
		}
		GameState.save_game()


func _clear_desk() -> void:
	for container in [_model_container, _tray_container, _unbox_container]:
		for c in container.get_children():
			c.queue_free()
	_tray_items.clear()
	_placed_bricks.clear()
	_unbox_packs.clear()
	_guide_booklet_node = null
	_box_root = null
	_held_item = {}
	_hovered_tray_idx = -1
	_hovered_placed_uid = -1
	_hovered_unbox_kind = ""
	_preview_valid = false


func _create_celebration_particles() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 1.6
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.16
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 45.0
	pm.initial_velocity_min = 0.06
	pm.initial_velocity_max = 0.16
	pm.gravity = Vector3(0.0, 0.02, 0.0)
	pm.scale_min = 0.010
	pm.scale_max = 0.022
	p.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.034, 0.034)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _make_star_sparkle_texture()
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 1.8
	quad.material = mat
	p.draw_pass_1 = quad
	return p


func _make_star_sparkle_texture() -> ImageTexture:
	if _star_sparkle_tex != null:
		return _star_sparkle_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := absf(float(x) - half + 0.5) / half
			var dy := absf(float(y) - half + 0.5) / half
			var dist := sqrt(dx * dx + dy * dy)
			var core := clampf(1.0 - dist * 1.4, 0.0, 1.0)
			var spikes := clampf(1.0 - minf(dx, dy) * 5.2, 0.0, 1.0) * clampf(1.0 - maxf(dx, dy), 0.0, 1.0)
			var a := clampf(core * core + spikes * 0.95, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_star_sparkle_tex = ImageTexture.create_from_image(img)
	return _star_sparkle_tex


func _sanitize_web_unbox_node(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is StandardMaterial3D:
			(mi.material_override as StandardMaterial3D).clearcoat_enabled = false
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var sm := mi.get_active_material(s)
				if sm is StandardMaterial3D and (sm as StandardMaterial3D).clearcoat_enabled:
					var dup := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.clearcoat_enabled = false
					mi.set_surface_override_material(s, dup)
	for c in node.get_children():
		_sanitize_web_unbox_node(c)


func _set_shadow_casting(node: Node, enabled: bool) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_set_shadow_casting(c, enabled)


func _tint_box_cardboard(node: Node, mat: Material) -> void:
	if node is MeshInstance3D and not ("CoverArt" in node.name or "SealTab" in node.name or "Insert" in node.name):
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_tint_box_cardboard(c, mat)


func _find_node_containing(node: Node, substr: String) -> Node:
	if substr in node.name:
		return node
	for c in node.get_children():
		var found := _find_node_containing(c, substr)
		if found != null:
			return found
	return null
