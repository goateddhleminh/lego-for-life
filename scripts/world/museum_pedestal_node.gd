extends Node3D
class_name MuseumPedestalNode
## Interactive illuminated museum pedestal that displays a finished LEGO set, rotates it, emits quality sparkles, and shows a plaque.

var pedestal_idx: int = 0
var _model_mount: Node3D
var _plaque_label: Label3D
var _art_plaque_mesh: MeshInstance3D
var _rarity_light: OmniLight3D
var _particles: GPUParticles3D
var _interact_body: StaticBody3D
var _current_uid: String = ""


func setup(idx: int) -> void:
	pedestal_idx = idx
	name = "MuseumPedestal_%d" % idx

	# Instantiate Blender marble-and-gold glass pedestal
	var ped_scene: PackedScene = load("res://assets/props/museum_pedestal.glb")
	if ped_scene != null:
		var vis: Node3D = ped_scene.instantiate()
		add_child(vis)

	# Physics collider + Layer 2 interactable
	_interact_body = StaticBody3D.new()
	_interact_body.collision_layer = 1 | 2
	_interact_body.set_meta("interact_type", "pedestal")
	_interact_body.set_meta("pedestal_idx", idx)
	_interact_body.set_meta("interact_prompt", "[E] Place LEGO Set on Pedestal #%d" % (idx + 1))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.90, 1.65, 0.90)
	cs.shape = box
	cs.position = Vector3(0.0, 0.825, 0.0)
	_interact_body.add_child(cs)
	add_child(_interact_body)

	# Rotating model mount sitting squarely on the velvet pad (y = 1.07m)
	_model_mount = Node3D.new()
	_model_mount.name = "ModelMount"
	_model_mount.position = Vector3(0.0, 1.075, 0.0)
	add_child(_model_mount)

	# Subtle warm gallery showcase light inside glass dome (disabled when empty on WebGL2 for fast boot!)
	_rarity_light = OmniLight3D.new()
	_rarity_light.position = Vector3(0.0, 1.54, 0.0)
	_rarity_light.light_color = Color("#fff2d6")
	_rarity_light.light_energy = 0.45
	_rarity_light.omni_range = 1.6
	_rarity_light.visible = not OS.has_feature("web")
	add_child(_rarity_light)

	# Floating sparkle emitter (skip WebGL2 transform-feedback GPUParticles on Web for instant startup!)
	if not OS.has_feature("web"):
		_particles = _create_sparkle_emitter()
		_particles.position = Vector3(0.0, 1.24, 0.0)
		_particles.emitting = false
		add_child(_particles)

	# Crisp floating gallery info plaque on the front of the pedestal
	_plaque_label = Label3D.new()
	_plaque_label.position = Vector3(0.0, 0.81, 0.40)
	_plaque_label.pixel_size = 0.0021
	_plaque_label.font_size = 24
	_plaque_label.outline_size = 6
	_plaque_label.outline_modulate = Color("#121520")
	_plaque_label.modulate = Color("#fff7e2")
	_plaque_label.text = "Pedestal %d\nEmpty" % (idx + 1)
	add_child(_plaque_label)

	# Framed real LEGO Box Art plaque mounted on the front face of the marble pedestal!
	_art_plaque_mesh = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.46, 0.345)
	_art_plaque_mesh.mesh = qm
	_art_plaque_mesh.position = Vector3(0.0, 0.46, 0.395)
	_art_plaque_mesh.visible = false
	add_child(_art_plaque_mesh)


func get_inspect_camera_pose() -> Dictionary:
	## World-space smooth zoom-in camera position framing this pedestal's glass showcase!
	var cam_pos := to_global(Vector3(0.0, 1.48, 1.52))
	var look_at_pt := to_global(Vector3(0.0, 1.24, 0.0))
	return { "pos": cam_pos, "look": look_at_pt, "fov": 48.0 }


func _process(delta: float) -> void:
	if _current_uid != "" and _model_mount != null:
		_model_mount.rotation.y += delta * 0.55


func refresh_display(animate_drop: bool = false) -> void:
	for c in _model_mount.get_children():
		c.queue_free()

	if not GameState.museum_slots.has(pedestal_idx):
		_current_uid = ""
		_plaque_label.text = "Pedestal %d\nEmpty" % (pedestal_idx + 1)
		_plaque_label.modulate = Color("#d8d0c2")
		if _art_plaque_mesh != null:
			_art_plaque_mesh.visible = false
		_rarity_light.light_color = Color("#fff2dc")
		_rarity_light.light_energy = 0.35
		_rarity_light.visible = not OS.has_feature("web")
		if _particles != null:
			_particles.emitting = false
		_interact_body.set_meta("interact_prompt", "Place LEGO set on pedestal %d" % (pedestal_idx + 1))
		return

	var uid: String = GameState.museum_slots[pedestal_idx]
	var rec := GameState.get_build_by_uid(uid)
	if rec.is_empty():
		return

	_current_uid = uid
	var set_data := GameState.get_set(rec["set_id"])
	var quality: String = str(rec.get("quality", "COMMON"))
	var qmeta: Dictionary = GameState.QUALITY_META.get(quality, GameState.QUALITY_META["COMMON"])
	var qcol: Color = qmeta["color"]

	var model := BrickCatalog.build_complete_model(set_data, quality)
	var bounds := BrickCatalog.compute_set_bounds(set_data.get("bricks", []))
	# Auto-scale cleanly inside the 0.66m glass vitrine so 12-stud-long Master builds & tall towers NEVER clip!
	var diag_horiz := sqrt(bounds.x * bounds.x + bounds.z * bounds.z)
	var fit_h := 0.54 / maxf(diag_horiz, 0.16)
	var fit_v := 0.48 / maxf(bounds.y, 0.14)
	var display_scale := clampf(minf(fit_h, fit_v), 0.50, 1.48)
	model.scale = Vector3.ONE * display_scale
	_model_mount.add_child(model)

	# Smooth theatrical drop-in animation when newly placed onto this pedestal!
	if animate_drop:
		model.position.y = 0.34
		model.scale = Vector3.ONE * (display_scale * 0.72)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(model, "position:y", 0.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(model, "scale", Vector3.ONE * display_scale, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var ltw := create_tween()
		ltw.tween_property(_rarity_light, "light_energy", 2.8, 0.14)
		ltw.tween_property(_rarity_light, "light_energy", 1.25 if quality in ["LEGENDARY", "MYTHIC"] else 0.75, 0.42)

	var rate := int(rec.get("coins_per_sec", 2))
	var set_name: String = set_data.get("name", "Set")
	_plaque_label.text = "%s\n%s  ·  +%d/s" % [set_name, qmeta["badge"], rate]
	_plaque_label.modulate = qcol

	# Mount the real rendered LEGO Box Art texture onto the pedestal's front gallery plaque!
	if _art_plaque_mesh != null:
		var art_tex := BrickCatalog.get_set_box_art(str(rec["set_id"]))
		if art_tex != null:
			var pmat := StandardMaterial3D.new()
			pmat.albedo_texture = art_tex
			pmat.roughness = 0.24
			if not OS.has_feature("web"):
				pmat.clearcoat_enabled = true
				pmat.clearcoat = 0.38
			_art_plaque_mesh.material_override = pmat
			_art_plaque_mesh.visible = true
		else:
			_art_plaque_mesh.visible = false

	_rarity_light.visible = true
	_rarity_light.light_color = qcol.lerp(Color.WHITE, 0.35)
	_rarity_light.light_energy = 1.25 if quality in ["LEGENDARY", "MYTHIC"] else 0.75
	if _particles != null:
		_particles.emitting = quality in ["RARE", "EPIC", "LEGENDARY", "MYTHIC"]
		if _particles.process_material is ParticleProcessMaterial:
			(_particles.process_material as ParticleProcessMaterial).color = qcol

	_interact_body.set_meta("interact_prompt", "Inspect %s (%s · +%d/s)" % [set_name, qmeta["label"], rate])


func _create_sparkle_emitter() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 1.6
	p.preprocess = 0.5
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.24, 0.20, 0.24)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.06
	pm.initial_velocity_max = 0.16
	pm.gravity = Vector3(0.0, 0.03, 0.0)
	pm.scale_min = 0.012
	pm.scale_max = 0.026
	p.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(0.038, 0.038)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	var sz := 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := absf(float(x) - half + 0.5) / half
			var dy := absf(float(y) - half + 0.5) / half
			var dist := sqrt(dx * dx + dy * dy)
			var a := clampf(pow(clampf(1.0 - dist * 1.4, 0.0, 1.0), 2.0) + clampf(1.0 - minf(dx, dy) * 5.0, 0.0, 1.0) * clampf(1.0 - maxf(dx, dy), 0.0, 1.0) * 0.9, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 1.8
	quad.material = mat
	p.draw_pass_1 = quad
	return p
