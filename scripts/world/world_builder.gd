extends Node3D
class_name WorldBuilder
## Constructs the complete architectural 3D Lego For Life Studio, Brick Shop (with boxed sets + rotating 3D showcase models),
## Lucky Roller, Grand Museum Gallery (with live-renamable signs, wall art, Curator Podium & 12 glass pedestals),
## and Cozy Usable Room Furniture (Bed + Nightstand Lamp, Tall Bookshelf Library, Retro Studio Radio) + Time-of-Day lighting!

var desk_anchor: Node3D
var cutting_mat_mesh: MeshInstance3D
var organizer_tray_node: Node3D
var ipad_node: Node3D
var ipad_screen_mesh: MeshInstance3D
var desk_hero_spot: SpotLight3D
var desk_plant_node: Node3D
var gacha_node: Node3D
var radio_node: Node3D
var pedestals: Array[MuseumPedestalNode] = []

# Dynamic lighting & live museum sign references
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun_light: DirectionalLight3D
var _studio_fill: OmniLight3D
var _bedside_light: OmniLight3D
var _museum_title_sign: Label3D
var _museum_arch_sign: Label3D
var _podium_title_sign: Label3D

var _env_time: float = 0.0
var _gacha_caps: Array[Node3D] = []
var _shop_displays: Array[Node3D] = []

# Station cinematic zoom-in camera anchor poses (world space)
var station_cam_poses: Dictionary = {}


func _process(delta: float) -> void:
	_env_time += delta
	# Subtle sunlit breeze sway on the potted desk plant leaves
	if is_instance_valid(desk_plant_node):
		desk_plant_node.rotation_degrees.z = sin(_env_time * 1.35) * 1.1
		desk_plant_node.rotation_degrees.x = cos(_env_time * 0.95) * 0.6
	# Gentle capsule float inside the Lucky Brick Roller glass globe
	for i in range(_gacha_caps.size()):
		if is_instance_valid(_gacha_caps[i]):
			_gacha_caps[i].position.y = sin(_env_time * 1.8 + float(i) * 1.1) * 0.008
	# Smooth showcase rotation on live 3D Brick Shop countertop display models!
	for i in range(_shop_displays.size()):
		if is_instance_valid(_shop_displays[i]):
			_shop_displays[i].rotation.y += delta * (0.62 if i % 2 == 0 else -0.52)


func build_world() -> void:
	_setup_environment()
	_build_studio_room()
	_build_desk_station()
	_build_shop_and_gacha()
	_build_studio_furniture()
	_build_museum_gallery()
	_spawn_sunbeam_dust_motes()
	if OS.has_feature("web"):
		_strip_clearcoat_for_web(self)
	refresh_all_pedestals()

	# Listen for live museum renames & time-of-day lighting changes!
	if not GameState.museum_name_changed.is_connected(_on_museum_name_changed):
		GameState.museum_name_changed.connect(_on_museum_name_changed)
	if not GameState.time_of_day_changed.is_connected(apply_time_of_day):
		GameState.time_of_day_changed.connect(apply_time_of_day)
	_on_museum_name_changed(GameState.museum_name)
	apply_time_of_day(GameState.time_of_day)


func _on_museum_name_changed(new_name: String) -> void:
	if is_instance_valid(_museum_title_sign):
		_museum_title_sign.text = new_name
	if is_instance_valid(_museum_arch_sign):
		_museum_arch_sign.text = new_name
	if is_instance_valid(_podium_title_sign):
		_podium_title_sign.text = "%s\nCurator Podium" % new_name


func apply_time_of_day(tod_idx: int) -> void:
	## Smoothly transitions the entire studio & gallery sky, sun angle, and bedside lamp for Morning / Daylight / Sunset / Night!
	if _env == null or _sky_mat == null or _sun_light == null:
		return
	var top_col := Color("#3f7ec2")
	var hor_col := Color("#f6cda2")
	var sun_col := Color("#ffe9c6")
	var sun_energy := 1.12
	var sun_rot := Vector3(-44.0, -38.0, 0.0)
	var amb_energy := 0.28
	var fill_energy := 0.55
	var bed_lamp_energy := 0.35

	match tod_idx:
		0: # Golden Morning
			top_col = Color("#3f7ec2")
			hor_col = Color("#f6cda2")
			sun_col = Color("#ffe9c6")
			sun_energy = 1.12
			sun_rot = Vector3(-44.0, -38.0, 0.0)
			amb_energy = 0.28
			fill_energy = 0.55
			bed_lamp_energy = 0.35
		1: # Bright Studio Daylight
			top_col = Color("#4a96e0")
			hor_col = Color("#dcecfb")
			sun_col = Color("#fff9ee")
			sun_energy = 1.28
			sun_rot = Vector3(-62.0, -24.0, 0.0)
			amb_energy = 0.36
			fill_energy = 0.62
			bed_lamp_energy = 0.15
		2: # Cozy Sunset
			top_col = Color("#2e4070")
			hor_col = Color("#f28b54")
			sun_col = Color("#ffb374")
			sun_energy = 1.05
			sun_rot = Vector3(-24.0, -54.0, 0.0)
			amb_energy = 0.24
			fill_energy = 0.65
			bed_lamp_energy = 1.15
		3: # Warm Studio Night
			top_col = Color("#0c1428")
			hor_col = Color("#1e2b4a")
			sun_col = Color("#8eb4e8")
			sun_energy = 0.28
			sun_rot = Vector3(-52.0, -30.0, 0.0)
			amb_energy = 0.14
			fill_energy = 0.78
			bed_lamp_energy = 1.85

	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var is_web := OS.has_feature("web")
	var l_scale := 0.72 if is_compat else 1.0
	var a_scale := 0.66 if is_compat else 1.0

	var tw := create_tween().set_parallel(true)
	if is_web:
		tw.tween_property(_env, "background_color", top_col.lerp(hor_col, 0.35), 0.55)
		tw.tween_property(_env, "ambient_light_color", hor_col.lerp(Color.WHITE, 0.45), 0.55)
		tw.tween_property(_env, "ambient_light_energy", clampf(amb_energy * 1.9, 0.32, 0.72), 0.55)
	else:
		tw.tween_property(_sky_mat, "sky_top_color", top_col, 0.55)
		tw.tween_property(_sky_mat, "sky_horizon_color", hor_col, 0.55)
		tw.tween_property(_env, "ambient_light_energy", amb_energy * a_scale, 0.55)
	tw.tween_property(_sun_light, "light_color", sun_col, 0.55)
	tw.tween_property(_sun_light, "light_energy", sun_energy * l_scale, 0.55)
	tw.tween_property(_sun_light, "rotation_degrees", sun_rot, 0.55)
	if is_instance_valid(_studio_fill):
		tw.tween_property(_studio_fill, "light_energy", fill_energy * l_scale, 0.55)
	if is_instance_valid(_bedside_light):
		tw.tween_property(_bedside_light, "light_energy", bed_lamp_energy, 0.55)


func set_celebration_lighting(active: bool) -> void:
	if not is_instance_valid(desk_hero_spot):
		return
	var tw := create_tween()
	tw.tween_property(desk_hero_spot, "light_energy", 3.6 if active else 1.85, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func pulse_radio_animation() -> void:
	if not is_instance_valid(radio_node):
		return
	var tw := create_tween()
	tw.tween_property(radio_node, "scale", Vector3(1.08, 0.94, 1.08), 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(radio_node, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	_env = Environment.new()
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color("#3f7ec2")
	_sky_mat.sky_horizon_color = Color("#f6cda2")
	_sky_mat.ground_bottom_color = Color("#b89d7e")
	_sky_mat.ground_horizon_color = Color("#e8cba8")
	_sky_mat.sun_angle_max = 16.0
	sky.sky_material = _sky_mat
	_env.sky = sky
	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var is_web := OS.has_feature("web")
	if is_web:
		# Skip heavy WebGL2 ProceduralSky radiance cubemap convolution for ultra-fast cold-cache browser boot!
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color("#7ab0e4")
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color("#f8eedc")
		_env.ambient_light_energy = 0.56
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	else:
		_env.background_mode = Environment.BG_SKY
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_energy = 0.22 if is_compat else 0.28
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.84 if is_web else (0.78 if is_compat else 0.90)

	if not is_compat:
		_env.ssao_enabled = true
		_env.ssao_radius = 0.38
		_env.ssao_intensity = 1.55
		_env.ssao_power = 1.4

		_env.ssil_enabled = true
		_env.ssil_radius = 2.4
		_env.ssil_intensity = 0.85

		_env.ssr_enabled = true
		_env.ssr_max_steps = 48
		_env.ssr_fade_in = 0.12
		_env.ssr_fade_out = 1.6

	if not is_web:
		_env.glow_enabled = true
		_env.glow_intensity = 0.25 if is_compat else 0.42
		_env.glow_bloom = 0.04 if is_compat else 0.08
		_env.glow_hdr_threshold = 1.35 if is_compat else 1.18

	we.environment = _env
	add_child(we)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "SunLight"
	_sun_light.light_color = Color("#ffe9c6")
	_sun_light.light_energy = 0.80 if is_compat else 1.12
	_sun_light.shadow_enabled = true
	_sun_light.shadow_bias = 0.015
	_sun_light.shadow_normal_bias = 1.1
	_sun_light.shadow_blur = 1.0 if is_web else 1.35
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if is_web else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun_light.directional_shadow_blend_splits = not is_web
	_sun_light.directional_shadow_max_distance = 28.0 if is_web else 34.0
	_sun_light.rotation_degrees = Vector3(-44.0, -38.0, 0.0)
	add_child(_sun_light)

	_studio_fill = OmniLight3D.new()
	_studio_fill.name = "StudioWarmFill"
	_studio_fill.position = Vector3(0.4, 3.1, 1.4)
	_studio_fill.light_color = Color("#ffedd4")
	_studio_fill.light_energy = 0.52 if is_web else (0.40 if is_compat else 0.55)
	_studio_fill.omni_range = 11.0 if is_web else 9.5
	add_child(_studio_fill)

	if is_web:
		# Single clean warm gallery OmniLight on WebGL2 keeps fragment light loops & shader compile ultra-fast!
		var mus_fill := OmniLight3D.new()
		mus_fill.name = "MuseumWarmFill"
		mus_fill.position = Vector3(11.6, 3.8, 0.0)
		mus_fill.light_color = Color("#fff3dd")
		mus_fill.light_energy = 0.72
		mus_fill.omni_range = 14.0
		add_child(mus_fill)
	else:
		# Soft Shop corner accent spot illuminating both the counter showcase & boxed shelves!
		var shop_spot := SpotLight3D.new()
		shop_spot.position = Vector3(-2.3, 3.35, 1.25)
		shop_spot.light_color = Color("#fff2dc")
		shop_spot.light_energy = 1.45 if is_compat else 2.10
		shop_spot.spot_range = 7.5
		shop_spot.spot_angle = 56.0
		shop_spot.spot_attenuation = 1.15
		shop_spot.shadow_enabled = true
		shop_spot.shadow_blur = 1.5
		add_child(shop_spot)
		shop_spot.look_at(Vector3(-4.4, 1.25, 1.35), Vector3.UP)

		# Museum gallery warm architectural ceiling downlights
		for mx in [7.6, 11.6, 15.6]:
			var ml := SpotLight3D.new()
			ml.position = Vector3(mx, 4.55, 0.0)
			ml.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			ml.light_color = Color("#fff3dd")
			ml.light_energy = 0.98 if is_compat else 1.55
			ml.spot_range = 9.0
			ml.spot_angle = 66.0
			ml.spot_attenuation = 1.1
			ml.shadow_enabled = (mx == 11.6)
			ml.shadow_blur = 1.8
			add_child(ml)


func _build_studio_room() -> void:
	var wood_floor := _make_shader_mat("res://assets/shaders/hardwood_floor.gdshader")
	var plaster_wall := _make_shader_mat("res://assets/shaders/studio_plaster.gdshader")
	var rug_mat := _make_shader_mat("res://assets/shaders/woven_rug.gdshader")
	var wainscot := _make_std_mat(Color("#ddd2be"), 0.68)
	var trim_white := _make_std_mat(Color("#f4efe6"), 0.46)
	var dark_oak := _make_std_mat(Color("#4f311b"), 0.42)
	var gold_mat := _make_std_mat(Color("#dca92c"), 0.22, 0.85)

	_add_box("StudioFloor", Vector3(-0.5, -0.1, 0.15), Vector3(10.0, 0.2, 9.3), wood_floor)
	_add_box("StudioCeiling", Vector3(-0.5, 3.9, 0.15), Vector3(10.0, 0.2, 9.3), trim_white)

	_add_box("StudioWallNorth", Vector3(-0.5, 1.9, -4.5), Vector3(10.2, 3.8, 0.25), plaster_wall)
	_add_box("StudioWainscotN", Vector3(-0.5, 0.55, -4.34), Vector3(10.0, 1.1, 0.08), wainscot)
	_add_box("StudioChairRailN", Vector3(-0.5, 1.12, -4.29), Vector3(10.0, 0.06, 0.10), dark_oak, false)

	_add_box("StudioWallSouthL", Vector3(-3.3, 1.9, 4.8), Vector3(4.6, 3.8, 0.25), plaster_wall)
	_add_box("StudioWallSouthR", Vector3(2.8, 1.9, 4.8), Vector3(3.6, 3.8, 0.25), plaster_wall)
	_add_box("StudioWallSouthBot", Vector3(0.0, 0.55, 4.8), Vector3(2.2, 1.1, 0.25), plaster_wall)
	_add_box("StudioWallSouthTop", Vector3(0.0, 3.45, 4.8), Vector3(2.2, 0.7, 0.25), plaster_wall)
	_add_box("WinFrameTop", Vector3(0.0, 3.08, 4.75), Vector3(2.2, 0.09, 0.14), trim_white, false)
	_add_box("WinFrameBot", Vector3(0.0, 1.12, 4.75), Vector3(2.2, 0.09, 0.16), dark_oak, false)
	_add_box("WinMullionV", Vector3(0.0, 2.1, 4.75), Vector3(0.07, 2.0, 0.10), trim_white, false)

	_add_box("StudioWallWest", Vector3(-5.5, 1.9, 0.15), Vector3(0.25, 3.8, 9.5), plaster_wall)

	_add_box("EastWallNorth", Vector3(4.5, 1.9, -3.25), Vector3(0.32, 3.8, 2.8), plaster_wall)
	_add_box("EastWallSouth", Vector3(4.5, 1.9, 3.35), Vector3(0.32, 3.8, 3.1), plaster_wall)
	_add_box("EastArchHeader", Vector3(4.5, 3.4, 0.0), Vector3(0.36, 0.9, 3.9), plaster_wall)
	_add_box("ArchPillarN", Vector3(4.5, 1.5, -1.85), Vector3(0.46, 3.0, 0.34), trim_white)
	_add_box("ArchPillarS", Vector3(4.5, 1.5, 1.85), Vector3(0.46, 3.0, 0.34), trim_white)
	_add_box("ArchGoldTrim", Vector3(4.5, 2.95, 0.0), Vector3(0.48, 0.12, 4.0), gold_mat, false)

	_museum_arch_sign = _add_world_sign(GameState.museum_name, Vector3(4.24, 3.28, 0.0), Vector3(0.0, -90.0, 0.0), Color("#d9a224"), 38)

	_add_box("StudioRug", Vector3(0.0, 0.008, 0.6), Vector3(3.4, 0.016, 2.6), rug_mat, false)

	# 3D Giant Studded LEGO Wall Art + Floating Oak Workshop Shelf behind desk
	var accent_colors := [Color("#c9242e"), Color("#e8b61e"), Color("#2154b8"), Color("#218f3d")]
	for i in range(4):
		var bx := -1.35 + i * 0.90
		var col_m := _make_std_mat(accent_colors[i], 0.22)
		if not OS.has_feature("web"):
			col_m.clearcoat_enabled = true
			col_m.clearcoat = 0.4
		_add_box("WallBrick_%d" % i, Vector3(bx, 2.58, -4.31), Vector3(0.56, 0.28, 0.12), col_m, false)
		for sx in [-0.14, 0.14]:
			var stud := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.075
			cyl.bottom_radius = 0.078
			cyl.height = 0.055
			stud.mesh = cyl
			stud.material_override = col_m
			stud.position = Vector3(bx + sx, 2.58, -4.23)
			stud.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			add_child(stud)

	_add_box("StudioWallShelf", Vector3(0.0, 2.02, -4.18), Vector3(3.4, 0.07, 0.34), dark_oak, false)
	var shelf_decor := [
		["brick_2x4", "cherry_red", Vector3(-1.25, 2.055, -4.16), 14.0],
		["brick_2x2", "crown_yellow", Vector3(-0.98, 2.055, -4.14), -22.0],
		["slope_2x2", "royal_blue", Vector3(0.95, 2.055, -4.16), 28.0],
		["plate_round_2x2", "frog_green", Vector3(1.24, 2.055, -4.15), 0.0],
	]
	for sd in shelf_decor:
		var bn := BrickCatalog.instantiate_brick(sd[0], sd[1])
		bn.position = sd[2]
		bn.rotation_degrees.y = sd[3]
		bn.scale = Vector3.ONE * 1.45
		add_child(bn)

	_add_world_sign("Lego For Life Studio", Vector3(0.0, 3.15, -4.34), Vector3.ZERO, Color("#2a2621"), 42)


func _build_desk_station() -> void:
	desk_anchor = Node3D.new()
	desk_anchor.name = "BuildDeskStation"
	desk_anchor.position = Vector3(0.0, 0.0, -1.15)
	add_child(desk_anchor)

	var desk_shader_mat := _make_shader_mat("res://assets/shaders/wood_desk.gdshader")
	var leg_mat := _make_std_mat(Color("#472a14"), 0.42)
	var brass_mat := _make_std_mat(Color("#d4a438"), 0.24, 0.86)
	var lamp_matte := _make_std_mat(Color("#1f1e1c"), 0.38, 0.25)

	var top_mesh := _add_box_child(desk_anchor, "DeskTop", Vector3(0.0, 0.75, 0.0), Vector3(1.80, 0.06, 0.96), desk_shader_mat, true)
	top_mesh.get_parent().collision_layer = 1 | 2
	top_mesh.get_parent().set_meta("interact_type", "desk")
	top_mesh.get_parent().set_meta("interact_prompt", "Sit at build desk")

	for lx in [-0.82, 0.82]:
		for lz in [-0.40, 0.40]:
			_add_box_child(desk_anchor, "DeskLeg", Vector3(lx, 0.36, lz), Vector3(0.075, 0.72, 0.075), leg_mat, true)

	var chair_seat := _make_std_mat(Color("#2a3444"), 0.72)
	_add_box_child(desk_anchor, "DeskStoolTop", Vector3(0.0, 0.46, 0.72), Vector3(0.42, 0.06, 0.42), chair_seat, false)
	_add_box_child(desk_anchor, "DeskStoolPost", Vector3(0.0, 0.23, 0.72), Vector3(0.06, 0.46, 0.06), leg_mat, false)

	# Articulated Architect Desk Lamp
	var lamp_root := Node3D.new()
	lamp_root.name = "ArchitectLamp"
	lamp_root.position = Vector3(-0.74, 0.78, -0.34)
	desk_anchor.add_child(lamp_root)
	_add_cyl_child(lamp_root, "LampBase", Vector3(0.0, 0.015, 0.0), 0.085, 0.092, 0.03, lamp_matte)
	_add_cyl_child(lamp_root, "LampLowerArm", Vector3(0.04, 0.22, 0.02), 0.012, 0.012, 0.44, brass_mat, Vector3(8.0, 0.0, -14.0))
	_add_cyl_child(lamp_root, "LampUpperArm", Vector3(0.24, 0.54, 0.14), 0.011, 0.011, 0.44, brass_mat, Vector3(36.0, 0.0, -56.0))
	_add_cyl_child(lamp_root, "LampShade", Vector3(0.44, 0.62, 0.26), 0.042, 0.105, 0.12, lamp_matte, Vector3(24.0, 0.0, -32.0))
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb_mat.albedo_color = Color("#fff4d4")
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color("#ffe7b0")
	bulb_mat.emission_energy_multiplier = 2.6
	_add_cyl_child(lamp_root, "LampBulb", Vector3(0.46, 0.58, 0.28), 0.038, 0.038, 0.02, bulb_mat, Vector3(24.0, 0.0, -32.0))

	desk_hero_spot = SpotLight3D.new()
	desk_hero_spot.name = "DeskHeroSpot"
	desk_hero_spot.position = Vector3(-0.18, 1.82, 0.22)
	desk_hero_spot.light_color = Color("#fff3dc")
	desk_hero_spot.light_energy = 1.85
	desk_hero_spot.spot_range = 4.2
	desk_hero_spot.spot_angle = 46.0
	desk_hero_spot.spot_attenuation = 1.15
	desk_hero_spot.shadow_enabled = not OS.has_feature("web")
	desk_hero_spot.visible = not OS.has_feature("web")
	desk_hero_spot.shadow_bias = 0.008
	desk_hero_spot.shadow_normal_bias = 0.7
	desk_hero_spot.shadow_blur = 1.25
	desk_anchor.add_child(desk_hero_spot)
	desk_hero_spot.look_at(desk_anchor.to_global(Vector3(0.06, 0.78, 0.06)), Vector3.UP)

	# Cutting Mat
	var mat_base_m := _make_std_mat(Color("#086b3a"), 0.72)
	_add_box_child(desk_anchor, "CuttingMatBase", Vector3(0.14, 0.7825, 0.08), Vector3(0.684, 0.005, 0.444), mat_base_m, false)
	var mat_shader := _make_shader_mat("res://assets/shaders/cutting_mat.gdshader")
	var mat_plane := PlaneMesh.new()
	mat_plane.size = Vector2(0.68, 0.44)
	cutting_mat_mesh = MeshInstance3D.new()
	cutting_mat_mesh.name = "CuttingMat"
	cutting_mat_mesh.mesh = mat_plane
	cutting_mat_mesh.material_override = mat_shader
	cutting_mat_mesh.position = Vector3(0.14, 0.786, 0.08)
	desk_anchor.add_child(cutting_mat_mesh)

	var tray_scene: PackedScene = load("res://assets/props/organizer_tray.glb")
	organizer_tray_node = tray_scene.instantiate()
	organizer_tray_node.name = "OrganizerTray"
	organizer_tray_node.position = Vector3(-0.41, 0.781, 0.04)
	desk_anchor.add_child(organizer_tray_node)

	var ipad_scene: PackedScene = load("res://assets/props/ipad_tablet.glb")
	ipad_node = ipad_scene.instantiate()
	ipad_node.name = "IPadTablet"
	ipad_node.position = Vector3(0.14, 0.781, -0.25)
	desk_anchor.add_child(ipad_node)
	ipad_screen_mesh = _find_mesh_by_name(ipad_node, "TabletScreen")

	var plant_scene: PackedScene = load("res://assets/props/potted_plant.glb")
	desk_plant_node = plant_scene.instantiate()
	desk_plant_node.name = "DeskPlant"
	desk_plant_node.position = Vector3(0.67, 0.781, -0.10)
	desk_plant_node.scale = Vector3.ONE * 1.12
	desk_anchor.add_child(desk_plant_node)

	# Cozy desk reference books + ceramic builder's coffee mug on the right edge!
	_add_box_child(desk_anchor, "DeskBook1", Vector3(0.69, 0.795, 0.22), Vector3(0.19, 0.028, 0.24), _make_std_mat(Color("#1d4e89"), 0.48), false)
	_add_box_child(desk_anchor, "DeskBook2", Vector3(0.68, 0.822, 0.21), Vector3(0.17, 0.024, 0.22), _make_std_mat(Color("#c92a2a"), 0.48), false)
	_add_cyl_child(desk_anchor, "DeskMug", Vector3(-0.68, 0.825, 0.24), 0.040, 0.036, 0.088, _make_std_mat(Color("#f4efe6"), 0.22))
	_add_cyl_child(desk_anchor, "DeskCoffee", Vector3(-0.68, 0.864, 0.24), 0.034, 0.034, 0.006, _make_std_mat(Color("#3b2314"), 0.16))

	_add_world_sign("Build desk", Vector3(0.0, 1.56, -1.35), Vector3.ZERO, Color("#efe9de"), 26)


func _build_shop_and_gacha() -> void:
	var counter_mat := _make_std_mat(Color("#20293d"), 0.40)
	var counter_top := _make_std_mat(Color("#ece3d3"), 0.28)
	var gold_mat := _make_std_mat(Color("#dca92c"), 0.22, 0.85)
	var stand_mat := _make_std_mat(Color("#191b20"), 0.22, 0.18)

	var shop_root := Node3D.new()
	shop_root.name = "BrickShopStation"
	shop_root.position = Vector3(-4.25, 0.0, 1.35)
	shop_root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	add_child(shop_root)

	var body := _add_box_child(shop_root, "ShopCounter", Vector3(0.0, 0.50, 0.0), Vector3(2.6, 1.0, 0.85), counter_mat, true)
	body.get_parent().collision_layer = 1 | 2
	body.get_parent().set_meta("interact_type", "shop")
	body.get_parent().set_meta("interact_prompt", "Open brick shop (224 sets)")

	_add_box_child(shop_root, "ShopTop", Vector3(0.0, 1.03, 0.0), Vector3(2.7, 0.07, 0.94), counter_top, false)
	_add_box_child(shop_root, "ShopTrim", Vector3(0.0, 0.96, 0.44), Vector3(2.64, 0.06, 0.04), gold_mat, false)

	_add_box_child(shop_root, "ShopShelfBack", Vector3(0.0, 1.4, -0.95), Vector3(2.95, 2.8, 0.16), counter_mat, true)
	for sy in [1.12, 1.82]:
		_add_box_child(shop_root, "ShelfBoard", Vector3(0.0, sy, -0.74), Vector3(2.80, 0.06, 0.38), counter_top, false)

	# 1. Populate BOTH shop display shelves with 10 real physical LEGO Boxes wearing their ACTUAL rendered Box Art!
	var box_base_scene: PackedScene = load("res://assets/props/lego_box_base.glb")
	var box_lid_scene: PackedScene = load("res://assets/props/lego_box_lid.glb")
	var lower_shelf_ids := ["lamborghini_sian", "nin_source_dragon", "mc_creeper_mine", "sw_millennium_falcon", "crown_frog"]
	var upper_shelf_ids := ["complex_orient_express", "complex_tower_bridge", "arch_eiffel_tower", "art_starry_night", "space_saturn_v"]

	for row_cfg in [[1.27, lower_shelf_ids], [1.97, upper_shelf_ids]]:
		var shelf_y: float = row_cfg[0]
		var ids: Array = row_cfg[1]
		for i in range(ids.size()):
			var sid: String = ids[i]
			var sdata := GameState.get_set(sid)
			if sdata.is_empty():
				continue
			var bx := -1.04 + float(i) * 0.52
			var disp_box := Node3D.new()
			disp_box.position = Vector3(bx, shelf_y, -0.70)
			# Stand upright leaning cleanly back toward the shelf wall so players see the FULL real box art!
			disp_box.rotation_degrees = Vector3(76.0, -4.0 + float(i % 3) * 4.0, 0.0)
			disp_box.scale = Vector3.ONE * 1.15
			var b_base: Node3D = box_base_scene.instantiate()
			var b_lid: Node3D = box_lid_scene.instantiate()
			b_lid.position = Vector3(0.0, 0.085, -0.12)
			var bmat := _make_std_mat(Color(sdata.get("box_color", "#2266cc")), 0.32)
			_tint_meshes(b_base, bmat)
			_tint_meshes(b_lid, bmat)
			apply_box_art_to_lid(b_lid, sid)
			disp_box.add_child(b_base)
			disp_box.add_child(b_lid)
			shop_root.add_child(disp_box)

	# 2. Live Rotating 3D Built LEGO Display Models right on the Brick Shop Counter!
	_shop_displays.clear()
	var counter_showcase := [
		["lamborghini_sian", -0.82],
		["nin_source_dragon", 0.0],
		["mc_crafting_table", 0.82],
	]
	for item in counter_showcase:
		var sid: String = item[0]
		var cx: float = item[1]
		var sdata := GameState.get_set(sid)
		if sdata.is_empty():
			continue
		# Sleek dark charcoal & brass mini turntable plinth on the counter
		_add_cyl_child(shop_root, "ShopStand_%s" % sid, Vector3(cx, 1.09, 0.04), 0.17, 0.19, 0.045, stand_mat)
		_add_cyl_child(shop_root, "ShopStandTrim_%s" % sid, Vector3(cx, 1.072, 0.04), 0.194, 0.194, 0.012, gold_mat)

		var pivot := Node3D.new()
		pivot.name = "ShopModel_%s" % sid
		pivot.position = Vector3(cx, 1.116, 0.04)
		var model := BrickCatalog.build_complete_model(sdata, "COMMON")
		var bounds := BrickCatalog.compute_set_bounds(sdata.get("bricks", []))
		var span := maxf(maxf(bounds.x, bounds.z), bounds.y)
		var fit_s := clampf(0.28 / maxf(span, 0.14), 0.55, 1.05)
		model.scale = Vector3.ONE * fit_s
		pivot.add_child(model)
		shop_root.add_child(pivot)
		_shop_displays.append(pivot)

		# Sleek dark charcoal & gold angled price plaque in front of each counter display model
		var plaque_back := _add_box_child(shop_root, "ShopPlaque_%s" % sid, Vector3(cx, 1.095, 0.28), Vector3(0.46, 0.088, 0.018), stand_mat, false)
		plaque_back.get_parent().rotation_degrees = Vector3(-24.0, 0.0, 0.0)
		var pl := Label3D.new()
		pl.text = "%s\n%s coins" % [str(sdata["name"]), StudioTheme.format_int(int(sdata.get("shop_price", 60)))]
		pl.position = Vector3(cx, 1.098, 0.295)
		pl.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
		pl.pixel_size = 0.00145
		pl.font_size = 20
		pl.outline_size = 5
		pl.outline_modulate = Color("#0c0c0d")
		pl.modulate = Color("#f7e3ab")
		shop_root.add_child(pl)

	_add_world_sign("Brick shop", Vector3(-4.2, 2.66, 1.35), Vector3(0.0, 90.0, 0.0), Color("#efe9de"), 34)

	# Smooth camera zoom-in target for opening the Brick Shop!
	station_cam_poses["shop"] = {
		"pos": Vector3(-2.35, 1.56, 1.35),
		"look": Vector3(-4.55, 1.38, 1.35),
		"fov": 52.0,
	}

	# Lucky Brick Roller Machine
	var gacha_scene: PackedScene = load("res://assets/props/gacha_machine.glb")
	gacha_node = gacha_scene.instantiate()
	gacha_node.name = "LuckyRollerMachine"
	gacha_node.position = Vector3(-4.15, 0.0, -1.75)
	gacha_node.rotation_degrees = Vector3(0.0, 62.0, 0.0)
	add_child(gacha_node)

	_gacha_caps.clear()
	_collect_nodes_matching(gacha_node, "Cap", _gacha_caps)

	var gacha_col := StaticBody3D.new()
	gacha_col.collision_layer = 1 | 2
	gacha_col.set_meta("interact_type", "gacha")
	gacha_col.set_meta("interact_prompt", "Spin lucky roller (%d coins)" % GameState.GACHA_ROLL_COST)
	var gcs := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(0.95, 1.90, 0.95)
	gcs.shape = gbox
	gcs.position = Vector3(0.0, 0.95, 0.0)
	gacha_col.add_child(gcs)
	gacha_node.add_child(gacha_col)

	_add_world_sign("Lucky roller · %d coins" % GameState.GACHA_ROLL_COST, Vector3(-4.05, 2.25, -1.75), Vector3(0.0, 62.0, 0.0), Color("#efe9de"), 26)

	station_cam_poses["gacha"] = {
		"pos": Vector3(-2.45, 1.48, -1.05),
		"look": Vector3(-4.15, 1.25, -1.75),
		"fov": 48.0,
	}


func _build_studio_furniture() -> void:
	## Adds usable cozy bedroom-studio items: Oak Platform Bed + Nightstand Lamp, Tall Bookshelf Library, and Retro Studio Radio!
	# 1. COZY MODERN STUDIO BED (Northeast corner — headboard flush against North wall, nightstand next to pillow!)
	var bed_scene: PackedScene = load("res://assets/props/studio_bed.glb")
	if bed_scene != null:
		var bed := bed_scene.instantiate()
		bed.name = "StudioBed"
		bed.position = Vector3(3.38, 0.0, -3.26)
		bed.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		add_child(bed)

		var bed_col := StaticBody3D.new()
		bed_col.collision_layer = 1 | 2
		bed_col.set_meta("interact_type", "bed")
		bed_col.set_meta("interact_prompt", "Rest or sleep in bed")
		var bcs := CollisionShape3D.new()
		var bbox := BoxShape3D.new()
		bbox.size = Vector3(1.52, 0.85, 2.15)
		bcs.shape = bbox
		bcs.position = Vector3(0.0, 0.425, 0.0)
		bed_col.add_child(bcs)
		bed.add_child(bed_col)

		# Warm bedside lamp glow right inside the linen shade (local +Z corresponds to Blender -Y!)
		_bedside_light = OmniLight3D.new()
		_bedside_light.name = "BedsideLampLight"
		_bedside_light.position = Vector3(1.04, 0.88, 0.75)
		_bedside_light.light_color = Color("#ffdca4")
		_bedside_light.light_energy = 0.45
		_bedside_light.omni_range = 4.5
		bed.add_child(_bedside_light)

		# Cozy camera pose lying on the pillow looking softly across the studio!
		station_cam_poses["bed"] = {
			"pos": Vector3(3.38, 0.84, -3.86),
			"look": Vector3(-0.35, 1.18, 0.45),
			"fov": 64.0,
		}

	# 2. TALL OAK BOOKSHELF & BUILDER'S LIBRARY (Southeast corner — open book shelves facing -Z into the studio!)
	var shelf_scene: PackedScene = load("res://assets/props/bookshelf.glb")
	if shelf_scene != null:
		var shelf := shelf_scene.instantiate()
		shelf.name = "StudioBookshelf"
		shelf.position = Vector3(2.85, 0.0, 4.46)
		shelf.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		add_child(shelf)

		var sh_col := StaticBody3D.new()
		sh_col.collision_layer = 1 | 2
		sh_col.set_meta("interact_type", "bookshelf")
		sh_col.set_meta("interact_prompt", "Read Builder's Library")
		var scs := CollisionShape3D.new()
		var sbox := BoxShape3D.new()
		sbox.size = Vector3(1.40, 2.06, 0.44)
		scs.shape = sbox
		scs.position = Vector3(0.0, 1.03, 0.0)
		sh_col.add_child(scs)
		shelf.add_child(sh_col)

		_add_world_sign("Builder's library", Vector3(2.85, 2.28, 4.34), Vector3(0.0, 180.0, 0.0), Color("#efe9de"), 24)

		station_cam_poses["bookshelf"] = {
			"pos": Vector3(2.85, 1.38, 2.65),
			"look": Vector3(2.85, 1.24, 4.30),
			"fov": 50.0,
		}

	# 3. RETRO TABLETOP STUDIO RADIO ON WALNUT SIDE TABLE (Southwest corner — X=-2.55, Z=4.18)
	var table_mat := _make_std_mat(Color("#523319"), 0.42)
	_add_box("RadioSideTableTop", Vector3(-2.55, 0.62, 4.18), Vector3(0.92, 0.05, 0.50), table_mat, true)
	for lx in [-0.38, 0.38]:
		for lz in [-0.18, 0.18]:
			_add_box("RadioTableLeg", Vector3(-2.55 + lx, 0.31, 4.18 + lz), Vector3(0.05, 0.62, 0.05), table_mat, false)
	# Stack of colorful LEGO design books next to the radio
	_add_box("TableBookA", Vector3(-2.82, 0.665, 4.18), Vector3(0.24, 0.036, 0.18), _make_std_mat(Color("#d98218"), 0.48), false)
	_add_box("TableBookB", Vector3(-2.81, 0.698, 4.18), Vector3(0.22, 0.030, 0.16), _make_std_mat(Color("#24785a"), 0.48), false)

	var radio_scene: PackedScene = load("res://assets/props/studio_radio.glb")
	if radio_scene != null:
		radio_node = radio_scene.instantiate()
		radio_node.name = "StudioRadio"
		radio_node.position = Vector3(-2.36, 0.645, 4.18)
		radio_node.rotation_degrees = Vector3(0.0, 168.0, 0.0)
		add_child(radio_node)

		var r_col := StaticBody3D.new()
		r_col.collision_layer = 1 | 2
		r_col.set_meta("interact_type", "radio")
		r_col.set_meta("interact_prompt", "Toggle cozy studio radio")
		var rcs := CollisionShape3D.new()
		var rbox := BoxShape3D.new()
		rbox.size = Vector3(0.55, 0.42, 0.34)
		rcs.shape = rbox
		rcs.position = Vector3(0.0, 0.18, 0.0)
		r_col.add_child(rcs)
		radio_node.add_child(r_col)
		_add_world_sign("Studio radio", Vector3(-2.36, 1.15, 4.24), Vector3(0.0, 180.0, 0.0), Color("#efe9de"), 20)


func _build_museum_gallery() -> void:
	var marble_floor := _make_shader_mat("res://assets/shaders/marble_vein.gdshader")
	var plaster_wall := _make_shader_mat("res://assets/shaders/studio_plaster.gdshader")
	var velvet_carpet := _make_shader_mat("res://assets/shaders/velvet_carpet.gdshader")
	var wainscot_warm := _make_std_mat(Color("#b6a488"), 0.56)
	var gold_trim := _make_std_mat(Color("#d9a224"), 0.22, 0.85)
	var glass_sky := _make_std_mat(Color("#b8d9f2"), 0.08, 0.0, 0.20)

	_add_box("MuseumFloor", Vector3(11.6, -0.1, 0.0), Vector3(14.4, 0.2, 10.2), marble_floor)
	_add_box("MuseumCarpet", Vector3(11.4, 0.009, 0.0), Vector3(13.2, 0.018, 2.4), velvet_carpet, false)
	_add_box("CarpetBorderN", Vector3(11.4, 0.011, -1.24), Vector3(13.2, 0.018, 0.09), gold_trim, false)
	_add_box("CarpetBorderS", Vector3(11.4, 0.011, 1.24), Vector3(13.2, 0.018, 0.09), gold_trim, false)

	_add_box("MuseumWallN", Vector3(11.6, 2.4, -5.0), Vector3(14.4, 4.8, 0.3), plaster_wall)
	_add_box("MuseumWallS", Vector3(11.6, 2.4, 5.0), Vector3(14.4, 4.8, 0.3), plaster_wall)
	_add_box("MuseumWallE", Vector3(18.7, 2.4, 0.0), Vector3(0.3, 4.8, 10.3), plaster_wall)
	_add_box("MuseumWainN", Vector3(11.6, 0.6, -4.83), Vector3(14.2, 1.2, 0.08), wainscot_warm, false)
	_add_box("MuseumWainS", Vector3(11.6, 0.6, 4.83), Vector3(14.2, 1.2, 0.08), wainscot_warm, false)
	_add_box("MuseumWainE", Vector3(18.53, 0.6, 0.0), Vector3(0.08, 1.2, 9.8), wainscot_warm, false)

	for px in [7.6, 11.6, 15.6]:
		_add_box("PilasterN_%d" % int(px), Vector3(px, 2.4, -4.80), Vector3(0.34, 4.5, 0.16), wainscot_warm, false)
		_add_box("PilasterS_%d" % int(px), Vector3(px, 2.4, 4.80), Vector3(0.34, 4.5, 0.16), wainscot_warm, false)

	_add_box("GoldCorniceN", Vector3(11.6, 4.35, -4.82), Vector3(14.2, 0.16, 0.14), gold_trim, false)
	_add_box("GoldCorniceS", Vector3(11.6, 4.35, 4.82), Vector3(14.2, 0.16, 0.14), gold_trim, false)
	_add_box("GoldCorniceE", Vector3(18.52, 4.35, 0.0), Vector3(0.14, 0.16, 9.8), gold_trim, false)

	_add_box("RoofBeamN", Vector3(11.6, 4.85, -3.5), Vector3(14.4, 0.25, 3.0), plaster_wall)
	_add_box("RoofBeamS", Vector3(11.6, 4.85, 3.5), Vector3(14.4, 0.25, 3.0), plaster_wall)
	for rx in [7.6, 11.6, 15.6]:
		_add_box("SkylightCross_%d" % int(rx), Vector3(rx, 4.82, 0.0), Vector3(0.28, 0.22, 4.2), plaster_wall, false)
	_add_box("SkylightGlass", Vector3(11.6, 4.88, 0.0), Vector3(14.0, 0.05, 4.0), glass_sky, false)

	# Iconic Giant Golden Studded Brick Emblem + Live-Renamable Museum Name Sign!
	var hero_gold := _make_std_mat(Color("#e8b024"), 0.18, 0.84)
	_add_box("GiantBrickBase", Vector3(17.95, 2.25, 0.0), Vector3(0.45, 0.92, 1.75), hero_gold, false)
	for sz in [-0.44, 0.44]:
		_add_cyl_child(self, "GiantBrickStud", Vector3(17.70, 2.25, sz), 0.24, 0.25, 0.14, hero_gold, Vector3(0.0, 0.0, 90.0))
	_museum_title_sign = _add_world_sign(GameState.museum_name, Vector3(18.42, 3.55, 0.0), Vector3(0.0, -90.0, 0.0), Color("#c99418"), 52)

	# 6 Curated Framed Box-Art Exhibition Posters mounted along the North & South Gallery Walls!
	var wall_frames := [
		[Vector3(9.6, 2.72, -4.81), Vector3.ZERO, "complex_orient_express"],
		[Vector3(13.6, 2.72, -4.81), Vector3.ZERO, "lamborghini_sian"],
		[Vector3(17.0, 2.72, -4.81), Vector3.ZERO, "complex_ninjago_city_markets"],
		[Vector3(9.6, 2.72, 4.81), Vector3(0.0, 180.0, 0.0), "sw_millennium_falcon"],
		[Vector3(13.6, 2.72, 4.81), Vector3(0.0, 180.0, 0.0), "art_starry_night"],
		[Vector3(17.0, 2.72, 4.81), Vector3(0.0, 180.0, 0.0), "complex_sagrada_familia"],
	]
	for wf in wall_frames:
		_add_gallery_wall_poster(wf[0], wf[1], wf[2], gold_trim)

	# Interactive Marble & Brass Curator Podium right inside the Museum Entrance (Rename Museum + Gallery Overview!)
	var podium_scene: PackedScene = load("res://assets/props/museum_podium.glb")
	if podium_scene != null:
		var pod := podium_scene.instantiate()
		pod.name = "MuseumCuratorPodium"
		pod.position = Vector3(5.38, 0.0, -1.65)
		pod.rotation_degrees = Vector3(0.0, -58.0, 0.0)
		add_child(pod)

		var pod_col := StaticBody3D.new()
		pod_col.collision_layer = 1 | 2
		pod_col.set_meta("interact_type", "museum_podium")
		pod_col.set_meta("interact_prompt", "Rename museum & gallery overview")
		var pcs := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3(0.76, 1.25, 0.62)
		pcs.shape = pbox
		pcs.position = Vector3(0.0, 0.625, 0.0)
		pod_col.add_child(pcs)
		pod.add_child(pod_col)

		_podium_title_sign = Label3D.new()
		_podium_title_sign.text = "%s\nCurator Podium" % GameState.museum_name
		_podium_title_sign.position = Vector3(0.0, 1.15, 0.02)
		_podium_title_sign.rotation_degrees = Vector3(-66.0, 0.0, 0.0)
		_podium_title_sign.pixel_size = 0.0014
		_podium_title_sign.font_size = 22
		_podium_title_sign.outline_size = 5
		_podium_title_sign.outline_modulate = Color("#12110f")
		_podium_title_sign.modulate = Color("#f5d684")
		pod.add_child(_podium_title_sign)

		station_cam_poses["museum_podium"] = {
			"pos": Vector3(4.45, 1.65, -0.75),
			"look": Vector3(11.6, 1.80, -0.40),
			"fov": 56.0,
		}

	# 12 Illuminated Display Pedestals
	pedestals.clear()
	for i in range(6):
		var px := 6.6 + float(i) * 2.0
		var ped_n := MuseumPedestalNode.new()
		ped_n.position = Vector3(px, 0.0, -3.15)
		ped_n.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		add_child(ped_n)
		ped_n.setup(i)
		pedestals.append(ped_n)

		var ped_s := MuseumPedestalNode.new()
		ped_s.position = Vector3(px, 0.0, 3.15)
		ped_s.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		add_child(ped_s)
		ped_s.setup(i + 6)
		pedestals.append(ped_s)


func _add_gallery_wall_poster(pos: Vector3, rot_deg: Vector3, set_id: String, frame_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = rot_deg
	add_child(holder)

	_add_box_child(holder, "PosterFrame", Vector3(0.0, 0.0, 0.0), Vector3(1.52, 1.16, 0.06), frame_mat, false)
	var art_tex := BrickCatalog.get_set_box_art(set_id)
	if art_tex != null:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.40, 1.05)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = art_tex
		mat.roughness = 0.28
		if not OS.has_feature("web"):
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.35
		qm.material = mat
		mi.mesh = qm
		mi.position = Vector3(0.0, 0.0, 0.036)
		holder.add_child(mi)


func apply_box_art_to_lid(lid_node: Node, set_id: String) -> void:
	## Applies the real 3D-rendered LEGO Box Art texture onto any physical LegoBoxCoverArt mesh!
	var tex := BrickCatalog.get_set_box_art(set_id)
	if tex == null:
		return
	var cover_mi := _find_mesh_by_name(lid_node, "CoverArt")
	if cover_mi != null:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.roughness = 0.24
		if not OS.has_feature("web"):
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.42
		mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
		cover_mi.material_override = mat


func get_pedestal_by_idx(idx: int) -> MuseumPedestalNode:
	for ped in pedestals:
		if ped.pedestal_idx == idx:
			return ped
	return null


func _spawn_sunbeam_dust_motes() -> void:
	# Skip WebGL2 transform-feedback GPUParticles at boot on Web for instant Frame #1 startup!
	if OS.has_feature("web"):
		return
	for cfg in [[Vector3(0.0, 1.9, 0.5), Vector3(3.6, 1.3, 3.0), 34], [Vector3(11.6, 2.4, 0.0), Vector3(5.8, 1.6, 3.2), 48]]:
		var p := GPUParticles3D.new()
		p.position = cfg[0]
		p.amount = cfg[2]
		p.lifetime = 7.5
		p.preprocess = 4.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = cfg[1]
		pm.direction = Vector3(0.15, 0.3, -0.1)
		pm.spread = 180.0
		pm.initial_velocity_min = 0.015
		pm.initial_velocity_max = 0.045
		pm.gravity = Vector3(0.0, 0.004, 0.0)
		pm.scale_min = 0.006
		pm.scale_max = 0.013
		pm.color = Color(1.0, 0.94, 0.78, 0.42)
		p.process_material = pm

		var quad := QuadMesh.new()
		quad.size = Vector2(0.018, 0.018)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.vertex_color_use_as_albedo = true
		var sz := 16
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var half := float(sz) * 0.5
		for py in range(sz):
			for px in range(sz):
				var dx := (float(px) - half + 0.5) / half
				var dy := (float(py) - half + 0.5) / half
				var r := sqrt(dx * dx + dy * dy)
				var a := pow(clampf(1.0 - r, 0.0, 1.0), 2.2)
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, a))
		mat.albedo_texture = ImageTexture.create_from_image(img)
		quad.material = mat
		p.draw_pass_1 = quad
		add_child(p)


func refresh_all_pedestals(animate_idx: int = -1) -> void:
	for ped in pedestals:
		ped.refresh_display(ped.pedestal_idx == animate_idx)


# --- Geometry helpers ---

func _make_shader_mat(path: String) -> Material:
	if OS.has_feature("web"):
		return _make_web_fast_mat(path)
	var sm := ShaderMaterial.new()
	sm.shader = load(path)
	return sm


func _make_web_fast_mat(path: String) -> StandardMaterial3D:
	## Uses shared StandardMaterial3D + crisp procedural ImageTextures on HTML5 WebGL2 so
	## browsers compile ONLY 1 opaque shader instead of 15+ heavy custom shaders on first load!
	var m := StandardMaterial3D.new()
	if "cutting_mat" in path:
		var w := 256
		var h := 168
		var img := Image.create(w, h, false, Image.FORMAT_RGB8)
		img.fill(Color("#097642"))
		var line_c := Color("#d8f0e2")
		var pad_x := 14
		var pad_y := 10
		# Border + crisp 18x12 studio cutting mat grid
		for x in range(pad_x, w - pad_x):
			img.set_pixel(x, pad_y, line_c)
			img.set_pixel(x, h - pad_y - 1, line_c)
		for y in range(pad_y, h - pad_y):
			img.set_pixel(pad_x, y, line_c)
			img.set_pixel(w - pad_x - 1, y, line_c)
		for gx in range(1, 18):
			var px := pad_x + int(round(float(w - pad_x * 2) * float(gx) / 18.0))
			for y in range(pad_y, h - pad_y):
				img.set_pixel(px, y, line_c if gx == 9 else Color("#6cc297"))
		for gy in range(1, 12):
			var py := pad_y + int(round(float(h - pad_y * 2) * float(gy) / 12.0))
			for x in range(pad_x, w - pad_x):
				img.set_pixel(x, py, line_c if gy == 6 else Color("#6cc297"))
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.roughness = 0.72
		return m
	elif "hardwood_floor" in path:
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in range(128):
			var plank := y / 22
			var seam_y := (y % 22) == 0
			var tone := 0.90 + float((plank * 37) % 10) * 0.020
			for x in range(128):
				var seam_x := ((x + plank * 47) % 64) == 0
				var g := sin(float(y) * 0.8 + float(x) * 0.09) * 0.035
				var c := Color(0.68 * tone + g, 0.45 * tone + g * 0.7, 0.24 * tone + g * 0.4)
				if seam_y or seam_x:
					c = c.darkened(0.50)
				img.set_pixel(x, y, c)
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.uv1_scale = Vector3(5.5, 5.5, 1.0)
		m.roughness = 0.56
		return m
	elif "wood_desk" in path:
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in range(128):
			var plank := y / 21
			var seam := (y % 21) == 0
			var tone := 0.93 + float((plank * 23) % 7) * 0.018
			for x in range(128):
				var g := sin(float(y) * 1.1 + sin(float(x) * 0.12) * 1.8) * 0.04
				var c := Color(0.72 * tone + g, 0.43 * tone + g * 0.6, 0.19 * tone + g * 0.3)
				if seam:
					c = c.darkened(0.42)
				img.set_pixel(x, y, c)
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.roughness = 0.44
		return m
	elif "marble_vein" in path:
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in range(128):
			for x in range(128):
				var grout := (x % 64 == 0) or (y % 64 == 0)
				var v := pow(1.0 - absf(sin((float(x) * 0.08 + float(y) * 0.06 + sin(float(x) * 0.05) * 1.6))), 6.0)
				var c := Color(0.86, 0.84, 0.80).lerp(Color(0.68, 0.64, 0.56), v * 0.45)
				if grout:
					c = Color(0.56, 0.53, 0.49)
				img.set_pixel(x, y, c)
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.uv1_scale = Vector3(6.5, 5.0, 1.0)
		m.roughness = 0.22
		return m
	elif "woven_rug" in path:
		var img := Image.create(128, 96, false, Image.FORMAT_RGB8)
		for y in range(96):
			for x in range(128):
				var border := (x >= 5 and x <= 122 and y >= 5 and y <= 90) and not (x >= 8 and x <= 119 and y >= 8 and y <= 87)
				var wv := 0.94 + float((x + y) % 2) * 0.08
				img.set_pixel(x, y, Color(0.84, 0.79, 0.70) if border else Color(0.18 * wv, 0.31 * wv, 0.40 * wv))
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.roughness = 0.88
		return m
	elif "velvet_carpet" in path:
		var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for y in range(64):
			for x in range(64):
				var stripe := (y >= 4 and y <= 6) or (y >= 57 and y <= 59)
				img.set_pixel(x, y, Color(0.84, 0.66, 0.24) if stripe else Color(0.48, 0.09, 0.14))
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.roughness = 0.82
		return m
	# studio_plaster fallback
	m.albedo_color = Color("#ece6dc")
	m.roughness = 0.84
	return m


func _make_std_mat(color: Color, roughness: float = 0.5, metallic: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = roughness
	m.metallic = metallic
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _add_box(node_name: String, pos: Vector3, size: Vector3, mat: Material, with_collider: bool = true) -> MeshInstance3D:
	return _add_box_child(self, node_name, pos, size, mat, with_collider)


func _add_box_child(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material, with_collider: bool) -> MeshInstance3D:
	var holder: Node3D
	if with_collider:
		var sb := StaticBody3D.new()
		sb.name = node_name
		sb.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		parent.add_child(sb)
		holder = sb
	else:
		holder = Node3D.new()
		holder.name = node_name
		holder.position = pos
		parent.add_child(holder)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	holder.add_child(mi)
	return mi


func _add_cyl_child(parent: Node3D, node_name: String, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _add_world_sign(text: String, pos: Vector3, rot_deg: Vector3, color: Color, font_size: int) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = rot_deg
	lbl.pixel_size = 0.0042
	lbl.font_size = font_size
	lbl.outline_size = 8
	lbl.outline_modulate = Color("#161513")
	lbl.modulate = color
	add_child(lbl)
	return lbl


func _find_mesh_by_name(node: Node, target_name: String) -> MeshInstance3D:
	if node is MeshInstance3D and target_name in node.name:
		return node as MeshInstance3D
	for c in node.get_children():
		var found := _find_mesh_by_name(c, target_name)
		if found != null:
			return found
	return null


func _collect_nodes_matching(node: Node, substr: String, out: Array[Node3D]) -> void:
	if node is Node3D and substr in node.name:
		out.append(node as Node3D)
	for c in node.get_children():
		_collect_nodes_matching(c, substr, out)


func _tint_meshes(node: Node, mat: Material) -> void:
	if node is MeshInstance3D and not ("CoverArt" in node.name or "SealTab" in node.name):
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_tint_meshes(c, mat)


func _strip_clearcoat_for_web(node: Node) -> void:
	## Disables clearcoat permutations on imported Blender GLB materials under WebGL2 so
	## browsers compile ONE single fast opaque shader instead of stalling on first-load compilation.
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
		_strip_clearcoat_for_web(c)
