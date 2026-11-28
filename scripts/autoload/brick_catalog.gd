extends Node
## BrickCatalog — Parametric LEGO brick metadata, ABS materials, quality finishes, and 3D instantiation.
## Exact scale matches Blender generator (5x real LEGO): 1 stud = 0.040m, 1 plate = 0.016m, 1 brick = 0.048m.

const STUD: float = 0.040
const PLATE_H: float = 0.016
const BRICK_H: float = 0.048

const BRICKS: Dictionary = {
	"plate_4x4":        { "label": "4x4 Plate",          "size": Vector3i(4, 1, 4), "sym": 90,  "preserve_mat": false },
	"plate_2x4":        { "label": "2x4 Plate",          "size": Vector3i(2, 1, 4), "sym": 180, "preserve_mat": false },
	"plate_2x2":        { "label": "2x2 Plate",          "size": Vector3i(2, 1, 2), "sym": 90,  "preserve_mat": false },
	"plate_1x4":        { "label": "1x4 Plate",          "size": Vector3i(1, 1, 4), "sym": 180, "preserve_mat": false },
	"plate_1x2":        { "label": "1x2 Plate",          "size": Vector3i(1, 1, 2), "sym": 180, "preserve_mat": false },
	"plate_1x1":        { "label": "1x1 Plate",          "size": Vector3i(1, 1, 1), "sym": 90,  "preserve_mat": false },
	"plate_round_2x2":  { "label": "2x2 Round Crown",    "size": Vector3i(2, 1, 2), "sym": 90,  "preserve_mat": false },
	"brick_2x4":        { "label": "2x4 Brick",          "size": Vector3i(2, 3, 4), "sym": 180, "preserve_mat": false },
	"brick_2x2":        { "label": "2x2 Brick",          "size": Vector3i(2, 3, 2), "sym": 90,  "preserve_mat": false },
	"brick_1x3":        { "label": "1x3 Brick",          "size": Vector3i(1, 3, 3), "sym": 180, "preserve_mat": false },
	"brick_1x2":        { "label": "1x2 Brick",          "size": Vector3i(1, 3, 2), "sym": 180, "preserve_mat": false },
	"brick_1x1":        { "label": "1x1 Brick",          "size": Vector3i(1, 3, 1), "sym": 90,  "preserve_mat": false },
	"brick_1x1_snot":   { "label": "1x1 Side-Stud Brick","size": Vector3i(1, 3, 1), "sym": 360, "preserve_mat": false },
	"slope_1x2":        { "label": "1x2 45° Slope",      "size": Vector3i(1, 3, 2), "sym": 360, "preserve_mat": false },
	"slope_2x2":        { "label": "2x2 45° Slope",      "size": Vector3i(2, 3, 2), "sym": 360, "preserve_mat": false },
	"slope_1x1_cheese": { "label": "1x1 Cheese Slope",   "size": Vector3i(1, 2, 1), "sym": 360, "preserve_mat": false },
	"slope_inv_1x2":    { "label": "1x2 Inverted Slope", "size": Vector3i(1, 3, 2), "sym": 360, "preserve_mat": false },
	"slope_curved_1x2": { "label": "1x2 Curved Slope",   "size": Vector3i(1, 2, 2), "sym": 360, "preserve_mat": false },
	"tile_round_1x1_eye":{ "label": "Googly Eye Tile",   "size": Vector3i(1, 1, 1), "sym": 90,  "preserve_mat": true  },
	"tile_1x2":         { "label": "1x2 Smooth Tile",    "size": Vector3i(1, 1, 2), "sym": 180, "preserve_mat": false },
	"tile_2x2":         { "label": "2x2 Smooth Tile",    "size": Vector3i(2, 1, 2), "sym": 90,  "preserve_mat": false },
	"brick_2x3":        { "label": "2x3 Brick",          "size": Vector3i(2, 3, 3), "sym": 180, "preserve_mat": false },
	"cylinder_1x1":     { "label": "1x1 Round Brick",    "size": Vector3i(1, 3, 1), "sym": 90,  "preserve_mat": false },
	"wheel_tire_1x2":   { "label": "Sport Wheel & Tire", "size": Vector3i(1, 3, 2), "sym": 180, "preserve_mat": true  },
	"windshield_2x2":   { "label": "2x2 Canopy Glass",   "size": Vector3i(2, 3, 2), "sym": 360, "preserve_mat": true  },
	"arch_1x3":         { "label": "1x3 Arch Brick",     "size": Vector3i(1, 3, 3), "sym": 180, "preserve_mat": false },
	"cone_1x1":         { "label": "1x1 Taper Cone",     "size": Vector3i(1, 3, 1), "sym": 90,  "preserve_mat": false },
	"cone_2x2":         { "label": "2x2 Spire Cone",     "size": Vector3i(2, 4, 2), "sym": 90,  "preserve_mat": false },
	"dish_2x2":         { "label": "2x2 Radar Dish",     "size": Vector3i(2, 1, 2), "sym": 90,  "preserve_mat": false },
	"wing_wedge_2x3":   { "label": "2x3 Delta Wing",     "size": Vector3i(2, 1, 3), "sym": 360, "preserve_mat": false },
	"plate_round_1x1":  { "label": "1x1 Round Stud",     "size": Vector3i(1, 1, 1), "sym": 90,  "preserve_mat": false },
	"plate_2x6":        { "label": "2x6 Long Plate",     "size": Vector3i(2, 1, 6), "sym": 180, "preserve_mat": false },
	"plate_4x6":        { "label": "4x6 Base Plate",     "size": Vector3i(4, 1, 6), "sym": 180, "preserve_mat": false },
	"brick_1x4":        { "label": "1x4 Long Brick",     "size": Vector3i(1, 3, 4), "sym": 180, "preserve_mat": false },
	"slope_2x3":        { "label": "2x3 Swept Slope",    "size": Vector3i(2, 3, 3), "sym": 360, "preserve_mat": false },
	"tile_grille_1x2":  { "label": "1x2 Radiator Grille","size": Vector3i(1, 1, 2), "sym": 180, "preserve_mat": false },
	"plate_round_4x4":  { "label": "4x4 Round Plate",    "size": Vector3i(4, 1, 4), "sym": 90,  "preserve_mat": false },
	"arch_1x4":         { "label": "1x4 Grand Arch",     "size": Vector3i(1, 3, 4), "sym": 180, "preserve_mat": false },
	"blade_horn_1x2":   { "label": "1x2 Dragon Blade",   "size": Vector3i(1, 2, 2), "sym": 360, "preserve_mat": false },
}

const COLORS: Dictionary = {
	"royal_blue":     { "name": "Royal Blue",     "hex": Color("#1f57d1") },
	"pure_white":     { "name": "White",          "hex": Color("#f3f5f8") },
	"lime_green":     { "name": "Lime Green",     "hex": Color("#b4e61e") },
	"lambo_lime":     { "name": "Mantice Lime",   "hex": Color("#76cc18") },
	"frog_green":     { "name": "Bright Green",   "hex": Color("#1fa83b") },
	"dark_green":     { "name": "Forest Green",   "hex": Color("#145924") },
	"sand_green":     { "name": "Sand Green",     "hex": Color("#7ea68c") },
	"olive_green":    { "name": "Olive Green",    "hex": Color("#6d7740") },
	"crown_yellow":   { "name": "Gold Yellow",    "hex": Color("#ffcf1c") },
	"pearl_gold":     { "name": "Pearl Gold",     "hex": Color("#d49e2a") },
	"fox_orange":     { "name": "Fox Orange",     "hex": Color("#f07818") },
	"warm_amber":     { "name": "Warm Amber",     "hex": Color("#f8a41e") },
	"penguin_black":  { "name": "Jet Black",      "hex": Color("#1b1e26") },
	"cherry_red":     { "name": "Corsa Red",      "hex": Color("#d91e2b") },
	"dark_red":       { "name": "Crimson Red",    "hex": Color("#8f141e") },
	"stem_green":     { "name": "Leaf Green",     "hex": Color("#216b2b") },
	"warm_tan":       { "name": "Sandstone Tan",  "hex": Color("#dfc692") },
	"dark_tan":       { "name": "Dark Tan",       "hex": Color("#b49764") },
	"dark_slate":     { "name": "Slate Grey",     "hex": Color("#383e4c") },
	"light_grey":     { "name": "Light Grey",     "hex": Color("#c4cbd4") },
	"metallic_silver":{ "name": "Silver",         "hex": Color("#adb7c4") },
	"sky_cyan":       { "name": "Sky Cyan",       "hex": Color("#28b8e8") },
	"bugatti_azure":  { "name": "French Azure",   "hex": Color("#1b7ee0") },
	"navy_blue":      { "name": "Midnight Blue",  "hex": Color("#142854") },
	"teal_cyan":      { "name": "Dark Turquoise", "hex": Color("#0f8c8c") },
	"wood_brown":     { "name": "Wood Brown",     "hex": Color("#7c4d28") },
	"dark_brown":     { "name": "Dark Oak",       "hex": Color("#4a2d18") },
	"terracotta":     { "name": "Terracotta",     "hex": Color("#c45836") },
	"blossom_pink":   { "name": "Blossom Pink",   "hex": Color("#f49ec4") },
	"coral_pink":     { "name": "Vibrant Coral",  "hex": Color("#f25c66") },
	"magenta":        { "name": "Magenta",        "hex": Color("#b82474") },
	"royal_purple":   { "name": "Royal Purple",   "hex": Color("#6d2eb8") },
	"lavender":       { "name": "Lavender",       "hex": Color("#a98ae6") },
	"trans_blue":     { "name": "Ice Blue",       "hex": Color("#68d6ff") },
	"trans_orange":   { "name": "Flame Orange",   "hex": Color("#ff6b1a") },
}

var _scene_cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _box_art_cache: Dictionary = {}
var _abs_shader: Shader
var _ghost_mat: ShaderMaterial
var _outline_shader: Shader
var _outline_mat: ShaderMaterial
var _mythic_mat: ShaderMaterial
var _legendary_mat: StandardMaterial3D


func _ready() -> void:
	_init_special_materials()


func _init_special_materials() -> void:
	_abs_shader = load("res://assets/shaders/abs_plastic.gdshader")
	var ghost_shader: Shader = load("res://assets/shaders/guide_ghost.gdshader")
	_ghost_mat = ShaderMaterial.new()
	_ghost_mat.shader = ghost_shader

	_outline_shader = load("res://assets/shaders/cyan_outline.gdshader")
	if _outline_shader != null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = _outline_shader
		_outline_mat.set_shader_parameter("outline_color", Color("#33e6ff"))
		_outline_mat.set_shader_parameter("outline_width", 0.0026)

	# 24K Gold Metallic ABS finish for LEGENDARY quality builds
	_legendary_mat = StandardMaterial3D.new()
	_legendary_mat.albedo_color = Color("#ffca3a")
	_legendary_mat.metallic = 0.90
	_legendary_mat.roughness = 0.16
	if not OS.has_feature("web"):
		_legendary_mat.clearcoat_enabled = true
		_legendary_mat.clearcoat = 0.72
		_legendary_mat.clearcoat_roughness = 0.10
	_legendary_mat.emission_enabled = true
	_legendary_mat.emission = Color("#ffaa18")
	_legendary_mat.emission_energy_multiplier = 0.22

	var mythic_shader: Shader = load("res://assets/shaders/mythic_iridescent.gdshader")
	_mythic_mat = ShaderMaterial.new()
	_mythic_mat.shader = mythic_shader


func get_brick_scene(brick_id: String) -> PackedScene:
	if not _scene_cache.has(brick_id):
		var path := "res://assets/bricks/%s.glb" % brick_id
		var packed: PackedScene = load(path)
		assert(packed != null, "Missing brick GLB: %s" % path)
		_scene_cache[brick_id] = packed
	return _scene_cache[brick_id]


func get_set_box_art(set_id: String) -> Texture2D:
	## Loads and caches the real 3D-rendered LEGO Box Art cover PNG for any of the 224 sets!
	if _box_art_cache.has(set_id):
		return _box_art_cache[set_id]
	var path := "res://assets/previews/%s.png" % set_id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_box_art_cache[set_id] = tex
	return tex


func get_color(color_key: String) -> Color:
	if COLORS.has(color_key):
		return COLORS[color_key]["hex"]
	return Color.WHITE


func get_color_name(color_key: String) -> String:
	if COLORS.has(color_key):
		return COLORS[color_key]["name"]
	return color_key.capitalize()


func get_brick_label(brick_id: String) -> String:
	if BRICKS.has(brick_id):
		return BRICKS[brick_id]["label"]
	return brick_id


func get_brick_size(brick_id: String) -> Vector3i:
	if BRICKS.has(brick_id):
		return BRICKS[brick_id]["size"]
	return Vector3i(1, 3, 1)


func get_brick_volume(brick_id: String) -> float:
	var s := get_brick_size(brick_id)
	return float(s.x * s.y * s.z)


func is_rotation_match(brick_id: String, current_rot: int, target_rot: int) -> bool:
	var sym: int = BRICKS.get(brick_id, {}).get("sym", 360)
	var a := posmod(current_rot, 360)
	var b := posmod(target_rot, 360)
	if sym == 90:
		return true
	if sym == 180:
		return (a % 180) == (b % 180)
	return a == b


func get_abs_material(color_key: String, highlight_outline: bool = false) -> Material:
	var cache_key := "%s_%s" % [color_key, "out" if highlight_outline else "std"]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key]

	var mat: Material
	if OS.has_feature("web"):
		# Share the single compiled StandardMaterial3D shader on WebGL2 for instant cold-cache boot & zero unboxing stalls!
		var sm := StandardMaterial3D.new()
		sm.albedo_color = get_color(color_key)
		sm.roughness = 0.22
		sm.metallic = 0.0
		if highlight_outline:
			# Subtle cyan rim glow using already-compiled StandardMaterial3D (avoids custom next_pass WebGL2 compile!)
			sm.emission_enabled = true
			sm.emission = Color("#24d8ff")
			sm.emission_energy_multiplier = 0.26
		mat = sm
	else:
		var shm := ShaderMaterial.new()
		shm.shader = _abs_shader
		shm.set_shader_parameter("base_color", get_color(color_key))
		if highlight_outline and _outline_mat != null:
			shm.next_pass = _outline_mat
		mat = shm

	_mat_cache[cache_key] = mat
	return mat


func set_brick_hover_amount(brick_node: Node, amount: float) -> void:
	if OS.has_feature("web") or not is_instance_valid(brick_node):
		return
	if brick_node is GeometryInstance3D:
		(brick_node as GeometryInstance3D).set_instance_shader_parameter("hover_amount", amount)
	for c in brick_node.get_children():
		set_brick_hover_amount(c, amount)


func set_brick_finish_pulse(brick_node: Node, amount: float) -> void:
	if OS.has_feature("web") or not is_instance_valid(brick_node):
		return
	if brick_node is GeometryInstance3D:
		(brick_node as GeometryInstance3D).set_instance_shader_parameter("finish_pulse", amount)
	for c in brick_node.get_children():
		set_brick_finish_pulse(c, amount)


func apply_quality_finish_to_brick(brick_node: Node3D, quality_tier: String) -> void:
	if quality_tier != "LEGENDARY" and quality_tier != "MYTHIC":
		return
	if brick_node.has_meta("preserve_mat") and brick_node.get_meta("preserve_mat"):
		return
	var mat: Material = _legendary_mat if quality_tier == "LEGENDARY" else _mythic_mat
	_apply_material_recursive(brick_node, mat)


func instantiate_brick(brick_id: String, color_key: String, quality_tier: String = "COMMON", highlight_outline: bool = false) -> Node3D:
	var packed := get_brick_scene(brick_id)
	var root := Node3D.new()
	root.name = "Brick_%s" % brick_id
	var visual: Node3D = packed.instantiate()
	root.add_child(visual)

	var preserve: bool = BRICKS.get(brick_id, {}).get("preserve_mat", false)
	if not preserve:
		var mat: Material = get_abs_material(color_key, highlight_outline)
		if quality_tier == "LEGENDARY":
			mat = _legendary_mat
		elif quality_tier == "MYTHIC":
			mat = _mythic_mat
		_apply_material_recursive(visual, mat)
	else:
		if OS.has_feature("web"):
			_strip_web_clearcoat(visual)
		if highlight_outline and _outline_shader != null:
			# For multi-material eye tile, apply outline next-pass on a duplicated material
			_apply_outline_to_existing(visual)

	return root


func _strip_web_clearcoat(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var sm := mi.get_active_material(s)
				if sm is StandardMaterial3D and (sm as StandardMaterial3D).clearcoat_enabled:
					var dup := (sm as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.clearcoat_enabled = false
					mi.set_surface_override_material(s, dup)
	for c in node.get_children():
		_strip_web_clearcoat(c)


func apply_quality_finish(model_root: Node3D, quality_tier: String) -> void:
	if quality_tier != "LEGENDARY" and quality_tier != "MYTHIC":
		return
	var mat: Material = _legendary_mat if quality_tier == "LEGENDARY" else _mythic_mat
	for child in model_root.get_children():
		if child.has_meta("preserve_mat") and child.get_meta("preserve_mat"):
			continue
		_apply_material_recursive(child, mat)


func create_guide_ghost(brick_id: String) -> Node3D:
	var packed := get_brick_scene(brick_id)
	var root := Node3D.new()
	root.name = "Ghost_%s" % brick_id
	var visual: Node3D = packed.instantiate()
	root.add_child(visual)
	_apply_material_recursive(visual, _ghost_mat)
	_disable_shadows_recursive(visual)
	return root


func get_footprint_dims(brick_id: String, rot_deg: int) -> Vector2i:
	var sz := get_brick_size(brick_id)
	var norm_rot := posmod(rot_deg, 360)
	if norm_rot == 0 or norm_rot == 180:
		return Vector2i(sz.x, sz.z)
	return Vector2i(sz.z, sz.x)


func get_occupied_cells(brick_id: String, gx: int, gy: int, gz: int, rot_deg: int, attach: String = "top") -> Array[Vector3i]:
	## Returns all integer stud-plate voxels (x, y_plate, z) occupied by a brick at (gx, gy, gz, rot).
	var cells: Array[Vector3i] = []
	if attach != "top":
		# Side-mounted tile lives on the exterior side stud — does not consume interior stud columns
		return cells
	var sz := get_brick_size(brick_id)
	var fp := get_footprint_dims(brick_id, rot_deg)
	for dx in range(fp.x):
		for dz in range(fp.y):
			for dy in range(sz.y):
				cells.append(Vector3i(gx + dx, gy + dy, gz + dz))
	return cells


func compute_entry_transform(entry: Dictionary, center_offset: Vector3 = Vector3.ZERO) -> Transform3D:
	## Computes the exact local Transform3D of a brick entry inside a LEGO set model.
	var brick_id: String = entry["brick"]
	var gx: float = float(entry["x"])
	var gy: float = float(entry["y"])
	var gz: float = float(entry["z"])
	var rot_deg: int = int(entry.get("rot", 0))
	var attach: String = str(entry.get("attach", "top"))
	var sz := get_brick_size(brick_id)

	var basis := Basis.IDENTITY
	var pos := Vector3.ZERO

	if attach == "top":
		var norm_rot := posmod(rot_deg, 360)
		var w := float(sz.x) if (norm_rot == 0 or norm_rot == 180) else float(sz.z)
		var d := float(sz.z) if (norm_rot == 0 or norm_rot == 180) else float(sz.x)
		pos = Vector3((gx + w * 0.5) * STUD, gy * PLATE_H, (gz + d * 0.5) * STUD)
		basis = Basis(Vector3.UP, deg_to_rad(float(norm_rot)))
	else:
		# Side-mounted tile (e.g., Googly Eye attached onto a 1x1 SNOT brick's side stud!)
		# (gx, gy, gz) specifies the host 1x1x3 SNOT brick's stud coordinate.
		var host_center := Vector3((gx + 0.5) * STUD, (gy + 1.5) * PLATE_H, (gz + 0.5) * STUD)
		var side_offset := STUD * 0.5 + 0.001
		match attach:
			"left":
				pos = host_center + Vector3(-side_offset, 0.0, 0.0)
				basis = Basis(Vector3.FORWARD, deg_to_rad(-90.0)) # local +Y -> -X
			"right":
				pos = host_center + Vector3(side_offset, 0.0, 0.0)
				basis = Basis(Vector3.FORWARD, deg_to_rad(90.0))  # local +Y -> +X
			"front":
				pos = host_center + Vector3(0.0, 0.0, side_offset)
				basis = Basis(Vector3.RIGHT, deg_to_rad(90.0))    # local +Y -> +Z
			"back":
				pos = host_center + Vector3(0.0, 0.0, -side_offset)
				basis = Basis(Vector3.RIGHT, deg_to_rad(-90.0))   # local +Y -> -Z

	return Transform3D(basis, pos - center_offset)


func compute_set_center_offset(bricks_list: Array) -> Vector3:
	## Returns an XZ center offset (Y stays 0 at baseplate bottom) so any set sits centered on the cutting mat/pedestal.
	var min_x := 9999.0
	var max_x := -9999.0
	var min_z := 9999.0
	var max_z := -9999.0
	for entry in bricks_list:
		if str(entry.get("attach", "top")) != "top":
			continue
		var sz := get_brick_size(entry["brick"])
		var rot := posmod(int(entry.get("rot", 0)), 360)
		var w := float(sz.x) if (rot == 0 or rot == 180) else float(sz.z)
		var d := float(sz.z) if (rot == 0 or rot == 180) else float(sz.x)
		var x0 := float(entry["x"]) * STUD
		var z0 := float(entry["z"]) * STUD
		min_x = minf(min_x, x0)
		max_x = maxf(max_x, x0 + w * STUD)
		min_z = minf(min_z, z0)
		max_z = maxf(max_z, z0 + d * STUD)
	if min_x > max_x:
		return Vector3.ZERO
	return Vector3((min_x + max_x) * 0.5, 0.0, (min_z + max_z) * 0.5)


func compute_set_bounds(bricks_list: Array) -> Vector3:
	## Returns exact (width_x, height_y, depth_z) bounding extents in meters for auto-framing on iPad, Desk & Museum Pedestals.
	var min_x := 9999.0
	var max_x := -9999.0
	var min_z := 9999.0
	var max_z := -9999.0
	var max_y := 0.06
	for entry in bricks_list:
		if str(entry.get("attach", "top")) != "top":
			continue
		var sz := get_brick_size(entry["brick"])
		var rot := posmod(int(entry.get("rot", 0)), 360)
		var w := float(sz.x) if (rot == 0 or rot == 180) else float(sz.z)
		var d := float(sz.z) if (rot == 0 or rot == 180) else float(sz.x)
		var x0 := float(entry["x"]) * STUD
		var z0 := float(entry["z"]) * STUD
		var y1 := (float(entry["y"]) + float(sz.y)) * PLATE_H + 0.008
		min_x = minf(min_x, x0)
		max_x = maxf(max_x, x0 + w * STUD)
		min_z = minf(min_z, z0)
		max_z = maxf(max_z, z0 + d * STUD)
		max_y = maxf(max_y, y1)
	if min_x > max_x:
		return Vector3(0.16, 0.12, 0.16)
	return Vector3(max_x - min_x, max_y, max_z - min_z)


func build_complete_model(set_data: Dictionary, quality_tier: String = "COMMON") -> Node3D:
	## Instantiates a full completed LEGO set model ready for museum pedestals or thumbnails.
	var root := Node3D.new()
	root.name = "Model_%s" % str(set_data.get("id", "set"))
	var bricks: Array = set_data.get("bricks", [])
	var center_off := compute_set_center_offset(bricks)
	for entry in bricks:
		var b_id: String = entry["brick"]
		var col: String = entry["color"]
		var brick_node := instantiate_brick(b_id, col, quality_tier, false)
		brick_node.set_meta("preserve_mat", BRICKS.get(b_id, {}).get("preserve_mat", false))
		brick_node.transform = compute_entry_transform(entry, center_off)
		root.add_child(brick_node)
	return root


func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
	for c in node.get_children():
		_apply_material_recursive(c, mat)


func _apply_outline_to_existing(node: Node) -> void:
	if OS.has_feature("web") or _outline_mat == null:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var orig := mi.get_active_material(s)
				if orig != null:
					var dup := orig.duplicate()
					dup.next_pass = _outline_mat
					mi.set_surface_override_material(s, dup)
	for c in node.get_children():
		_apply_outline_to_existing(c)


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_shadows_recursive(c)
