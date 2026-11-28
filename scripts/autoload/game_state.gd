extends Node
## GameState — Persistent economy, owned sealed sets, completed builds, museum pedestals, and full lifetime player stats.

signal coins_changed(new_coins: int, delta: int)
signal passive_rate_changed(coins_per_sec: float)
signal inventory_changed()
signal museum_changed()
signal museum_name_changed(new_name: String)
signal time_of_day_changed(tod_idx: int)
signal stats_changed()
signal active_build_changed()

const SAVE_PATH := "user://lego_for_life_save_v2.json"
const GACHA_ROLL_COST: int = 45
const PEDESTAL_COUNT: int = 12
const TIME_OF_DAY_NAMES: Array[String] = ["Golden Morning", "Bright Studio", "Cozy Sunset", "Warm Night"]

const SET_RARITY_META: Dictionary = {
	"COMMON":    { "label": "Common",    "color": Color("#aaa398"), "base_coins": 65,   "base_rate": 2,  "shop_price": 60,   "roll_weight": 42.5 },
	"UNCOMMON":  { "label": "Uncommon",  "color": Color("#4cc38a"), "base_coins": 135,  "base_rate": 5,  "shop_price": 140,  "roll_weight": 28.0 },
	"RARE":      { "label": "Rare",      "color": Color("#5aa9e6"), "base_coins": 260,  "base_rate": 11, "shop_price": 275,  "roll_weight": 16.0 },
	"EPIC":      { "label": "Epic",      "color": Color("#b47aea"), "base_coins": 520,  "base_rate": 24, "shop_price": 520,  "roll_weight": 8.0  },
	"LEGENDARY": { "label": "Legendary", "color": Color("#e59a24"), "base_coins": 980,  "base_rate": 48, "shop_price": 950,  "roll_weight": 4.0  },
	"MASTER":    { "label": "Master",    "color": Color("#e56eb8"), "base_coins": 1950, "base_rate": 95, "shop_price": 1800, "roll_weight": 1.5  },
}

const RARITY_ORDER: Array[String] = ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "MASTER"]

const THEME_ORDER: Array[String] = [
	"All",
	"Master Complex",
	"Ninjago",
	"Supercars",
	"Minecraft",
	"Star Wars",
	"Pirates & Adventure",
	"Jurassic & Creatures",
	"Trains & City",
	"Gaming",
	"Architecture",
	"Botanicals & Art",
	"Castles & Fantasy",
	"Space & Icons",
	"Studio Originals",
]

const QUALITY_META: Dictionary = {
	"COMMON":    { "label": "Common",    "badge": "Common quality",    "color": Color("#c8c2b8"), "mult": 1.0,  "weight": 34.0 },
	"UNCOMMON":  { "label": "Uncommon",  "badge": "Uncommon quality",  "color": Color("#4cc38a"), "mult": 1.35, "weight": 28.0 },
	"RARE":      { "label": "Rare",      "badge": "Rare quality",      "color": Color("#5aa9e6"), "mult": 1.85, "weight": 19.0 },
	"EPIC":      { "label": "Epic",      "badge": "Epic quality",      "color": Color("#b47aea"), "mult": 2.6,  "weight": 11.0 },
	"LEGENDARY": { "label": "Legendary", "badge": "Legendary quality", "color": Color("#e59a24"), "mult": 4.0,  "weight": 6.0  },
	"MYTHIC":    { "label": "Mythic",    "badge": "Mythic quality",    "color": Color("#e56eb8"), "mult": 7.5,  "weight": 2.0  },
}

const QUALITY_ORDER: Array[String] = ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC"]

var sets_by_id: Dictionary = {}
var set_order: Array[String] = []

# Player persistent data
var coins: int = 100
var museum_name: String = "My Lego Museum"
var time_of_day: int = 0
var total_naps_taken: int = 0
var owned_boxes: Array[String] = []
var completed_builds: Array[Dictionary] = []
var museum_slots: Dictionary = {}
var next_build_uid: int = 1

# Lifetime player statistics for Profile / Stats UI
var total_coins_earned: int = 100
var total_bricks_snapped: int = 0
var total_bricks_removed: int = 0
var total_sets_built: int = 0
var total_rolls_spun: int = 0
var total_build_seconds: float = 0.0
var set_mastery: Dictionary = {} # set_id -> { count, best_time, best_quality }

# Realistic free-placement in-progress build state
var in_progress_build: Dictionary = {}

var _passive_accum: float = 0.0
var _passive_rate: float = 0.0
var is_passive_coin_tick: bool = false


func _ready() -> void:
	_load_all_sets()
	if not load_save():
		coins = 100
		total_coins_earned = 100
		owned_boxes = ["crown_frog"]
		save_game()
	_recalc_passive_rate()


func _process(delta: float) -> void:
	if _passive_rate > 0.0:
		_passive_accum += _passive_rate * delta
		if _passive_accum >= 1.0:
			var whole := int(floor(_passive_accum))
			_passive_accum -= float(whole)
			coins += whole
			total_coins_earned += whole
			is_passive_coin_tick = true
			coins_changed.emit(coins, whole)
			is_passive_coin_tick = false


func _load_all_sets() -> void:
	sets_by_id.clear()
	set_order.clear()
	var dir := DirAccess.open("res://data/sets")
	if dir == null:
		push_error("Could not open res://data/sets")
		return
	var files: Array[String] = []
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".json"):
			files.append(fname)
		fname = dir.get_next()
	dir.list_dir_end()
	files.sort()

	for f in files:
		var path := "res://data/sets/%s" % f
		var text := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(text)
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("Invalid JSON set file: %s" % path)
			continue
		var data: Dictionary = parsed
		var brick_count: int = (data.get("bricks", []) as Array).size()
		var rarity := compute_set_rarity_from_bricks(brick_count, int(data.get("steps", 1)))
		data["brick_count"] = brick_count
		data["rarity"] = rarity
		if not data.has("theme"):
			data["theme"] = "Studio Originals"
		if not data.has("subtitle"):
			data["subtitle"] = ""
		var rmeta: Dictionary = SET_RARITY_META[rarity]
		data["shop_price"] = int(data.get("shop_price", rmeta["shop_price"]))
		sets_by_id[data["id"]] = data
		set_order.append(data["id"])

	set_order.sort_custom(func(a: String, b: String) -> bool:
		if a == "crown_frog":
			return true
		if b == "crown_frog":
			return false
		var sa: Dictionary = sets_by_id[a]
		var sb: Dictionary = sets_by_id[b]
		var ra := RARITY_ORDER.find(str(sa["rarity"]))
		var rb := RARITY_ORDER.find(str(sb["rarity"]))
		if ra != rb:
			return ra < rb
		var ba := int(sa["brick_count"])
		var bb := int(sb["brick_count"])
		if ba != bb:
			return ba < bb
		return str(sa.get("name", a)) < str(sb.get("name", b))
	)


func compute_set_rarity_from_bricks(brick_count: int, step_count: int) -> String:
	var complexity := brick_count + step_count * 2
	if complexity <= 38:
		return "COMMON"
	elif complexity <= 46:
		return "UNCOMMON"
	elif complexity <= 54:
		return "RARE"
	elif complexity <= 61:
		return "EPIC"
	elif complexity <= 84:
		return "LEGENDARY"
	return "MASTER"


func get_sets_for_theme(theme_filter: String = "All") -> Array[String]:
	if theme_filter == "All" or theme_filter.is_empty():
		return set_order.duplicate()
	var out: Array[String] = []
	for sid in set_order:
		if str(sets_by_id[sid].get("theme", "")) == theme_filter:
			out.append(sid)
	return out


func get_theme_rarity_odds(theme_filter: String = "All") -> Dictionary:
	## Returns exact normalized percentages { rarity -> pct_float } for the active theme capsule!
	var eligible := get_sets_for_theme(theme_filter)
	var present: Dictionary = {}
	for sid in eligible:
		var r: String = str(sets_by_id[sid]["rarity"])
		present[r] = true
	var total_w := 0.0
	for r in RARITY_ORDER:
		if present.has(r):
			total_w += float(SET_RARITY_META[r]["roll_weight"])
	var odds: Dictionary = {}
	if total_w <= 0.0:
		return odds
	for r in RARITY_ORDER:
		if present.has(r):
			odds[r] = (float(SET_RARITY_META[r]["roll_weight"]) / total_w) * 100.0
	return odds


func get_set(set_id: String) -> Dictionary:
	return sets_by_id.get(set_id, {})


func set_museum_name(raw_name: String) -> String:
	var cleaned := raw_name.strip_edges()
	if cleaned.is_empty():
		cleaned = "My Lego Museum"
	if cleaned.length() > 34:
		cleaned = cleaned.substr(0, 34).strip_edges()
	museum_name = cleaned
	museum_name_changed.emit(museum_name)
	save_game()
	return museum_name


func rest_in_bed(target_tod: int = -1) -> Dictionary:
	## Lets the player rest/sleep in their studio bed, cycling time of day & collecting rested passive coins!
	if target_tod >= 0 and target_tod < TIME_OF_DAY_NAMES.size():
		time_of_day = target_tod
	else:
		time_of_day = (time_of_day + 1) % TIME_OF_DAY_NAMES.size()
	total_naps_taken += 1
	var bonus_coins := maxi(15, int(round(_passive_rate * 25.0)))
	coins += bonus_coins
	total_coins_earned += bonus_coins
	coins_changed.emit(coins, bonus_coins)
	time_of_day_changed.emit(time_of_day)
	stats_changed.emit()
	save_game()
	return {
		"tod_idx": time_of_day,
		"tod_name": TIME_OF_DAY_NAMES[time_of_day],
		"coins_collected": bonus_coins,
	}


func record_brick_snapped() -> void:
	total_bricks_snapped += 1
	stats_changed.emit()


func record_brick_removed() -> void:
	total_bricks_removed += 1
	stats_changed.emit()


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	if amount > 0:
		total_coins_earned += amount
	coins_changed.emit(coins, amount)
	stats_changed.emit()
	save_game()


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins, -amount)
	save_game()
	return true


func buy_set(set_id: String) -> bool:
	var data := get_set(set_id)
	if data.is_empty():
		return false
	var price := int(data.get("shop_price", 60))
	if not spend_coins(price):
		return false
	owned_boxes.append(set_id)
	inventory_changed.emit()
	save_game()
	return true


func roll_mystery_set(theme_filter: String = "All") -> String:
	var eligible := get_sets_for_theme(theme_filter)
	if eligible.is_empty():
		eligible = set_order.duplicate()
	if eligible.is_empty() or not spend_coins(GACHA_ROLL_COST):
		return ""
	total_rolls_spun += 1

	# Group eligible sets by rarity bucket so displayed rarity percentages are mathematically exact!
	var buckets: Dictionary = {}
	for sid in eligible:
		var r: String = str(sets_by_id[sid]["rarity"])
		if not buckets.has(r):
			buckets[r] = []
		(buckets[r] as Array).append(sid)

	var total_w := 0.0
	for r in RARITY_ORDER:
		if buckets.has(r):
			total_w += float(SET_RARITY_META[r]["roll_weight"])

	var pick := randf() * total_w
	var running := 0.0
	var chosen_rarity := str(buckets.keys()[0])
	for r in RARITY_ORDER:
		if not buckets.has(r):
			continue
		running += float(SET_RARITY_META[r]["roll_weight"])
		if pick <= running:
			chosen_rarity = r
			break

	var group: Array = buckets[chosen_rarity]
	var chosen: String = str(group[randi() % group.size()])

	owned_boxes.append(chosen)
	inventory_changed.emit()
	stats_changed.emit()
	save_game()
	return chosen


func consume_box_to_start_build(set_id: String) -> bool:
	var idx := owned_boxes.find(set_id)
	if idx == -1:
		return false
	owned_boxes.remove_at(idx)
	in_progress_build = {
		"set_id": set_id,
		"unboxed": false,
		"guide_loaded": false,
		"current_step": 1,
		"placed_bricks": [],
		"elapsed_sec": 0.0,
	}
	inventory_changed.emit()
	active_build_changed.emit()
	save_game()
	return true


func roll_build_quality(elapsed_sec: float, brick_count: int) -> String:
	var speed_ratio := clampf((float(brick_count) * 6.0) / maxf(elapsed_sec, 12.0), 0.75, 1.45)
	var weights := {
		"COMMON":    float(QUALITY_META["COMMON"]["weight"]) / speed_ratio,
		"UNCOMMON":  float(QUALITY_META["UNCOMMON"]["weight"]),
		"RARE":      float(QUALITY_META["RARE"]["weight"]) * lerpf(1.0, speed_ratio, 0.4),
		"EPIC":      float(QUALITY_META["EPIC"]["weight"]) * lerpf(1.0, speed_ratio, 0.7),
		"LEGENDARY": float(QUALITY_META["LEGENDARY"]["weight"]) * speed_ratio,
		"MYTHIC":    float(QUALITY_META["MYTHIC"]["weight"]) * speed_ratio,
	}
	var total := 0.0
	for k in QUALITY_ORDER:
		total += weights[k]
	var r := randf() * total
	var acc := 0.0
	for k in QUALITY_ORDER:
		acc += weights[k]
		if r <= acc:
			return k
	return "COMMON"


func calculate_reward(set_id: String, quality: String) -> Dictionary:
	var sdata := get_set(set_id)
	var set_rarity: String = sdata.get("rarity", "COMMON")
	var rmeta: Dictionary = SET_RARITY_META[set_rarity]
	var qmeta: Dictionary = QUALITY_META[quality]
	var mult: float = float(qmeta["mult"])
	var instant_coins := int(round(float(rmeta["base_coins"]) * mult))
	var museum_rate := maxi(1, int(round(float(rmeta["base_rate"]) * mult)))
	return {
		"set_rarity": set_rarity,
		"quality": quality,
		"instant_coins": instant_coins,
		"museum_rate": museum_rate,
	}


func finish_current_build(quality: String, elapsed_sec: float) -> Dictionary:
	var set_id: String = in_progress_build.get("set_id", "")
	var reward := calculate_reward(set_id, quality)
	var uid := "build_%d" % next_build_uid
	next_build_uid += 1
	var record := {
		"uid": uid,
		"set_id": set_id,
		"quality": quality,
		"set_rarity": reward["set_rarity"],
		"build_time": elapsed_sec,
		"instant_coins": reward["instant_coins"],
		"coins_per_sec": reward["museum_rate"],
		"pedestal_idx": -1,
	}
	completed_builds.append(record)
	in_progress_build.clear()

	# Update lifetime builder statistics
	total_sets_built += 1
	total_build_seconds += elapsed_sec
	var earned := int(reward["instant_coins"])
	coins += earned
	total_coins_earned += earned

	var cur_m: Dictionary = set_mastery.get(set_id, { "count": 0, "best_time": 999999.0, "best_quality": "COMMON" })
	cur_m["count"] = int(cur_m.get("count", 0)) + 1
	cur_m["best_time"] = minf(float(cur_m.get("best_time", 999999.0)), elapsed_sec)
	if QUALITY_ORDER.find(quality) > QUALITY_ORDER.find(str(cur_m.get("best_quality", "COMMON"))):
		cur_m["best_quality"] = quality
	set_mastery[set_id] = cur_m

	coins_changed.emit(coins, earned)
	inventory_changed.emit()
	stats_changed.emit()
	active_build_changed.emit()
	save_game()
	return record


func get_unique_sets_built_count() -> int:
	return set_mastery.size()


func get_unplaced_builds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for b in completed_builds:
		if int(b.get("pedestal_idx", -1)) == -1:
			result.append(b)
	return result


func get_build_by_uid(uid: String) -> Dictionary:
	for b in completed_builds:
		if b.get("uid", "") == uid:
			return b
	return {}


func place_build_on_pedestal(uid: String, pedestal_idx: int) -> bool:
	if museum_slots.has(pedestal_idx):
		return false
	for b in completed_builds:
		if b.get("uid", "") == uid:
			var old_slot := int(b.get("pedestal_idx", -1))
			if old_slot != -1:
				museum_slots.erase(old_slot)
			b["pedestal_idx"] = pedestal_idx
			museum_slots[pedestal_idx] = uid
			_recalc_passive_rate()
			museum_changed.emit()
			inventory_changed.emit()
			stats_changed.emit()
			save_game()
			return true
	return false


func remove_build_from_pedestal(pedestal_idx: int) -> bool:
	if not museum_slots.has(pedestal_idx):
		return false
	var uid: String = museum_slots[pedestal_idx]
	museum_slots.erase(pedestal_idx)
	for b in completed_builds:
		if b.get("uid", "") == uid:
			b["pedestal_idx"] = -1
			break
	_recalc_passive_rate()
	museum_changed.emit()
	inventory_changed.emit()
	stats_changed.emit()
	save_game()
	return true


func get_passive_rate() -> float:
	return _passive_rate


func _recalc_passive_rate() -> void:
	var rate := 0.0
	for slot in museum_slots.keys():
		var uid: String = museum_slots[slot]
		var b := get_build_by_uid(uid)
		if not b.is_empty():
			rate += float(b.get("coins_per_sec", 0))
	_passive_rate = rate
	passive_rate_changed.emit(_passive_rate)


func save_game() -> void:
	var museum_str_keys := {}
	for k in museum_slots.keys():
		museum_str_keys[str(k)] = museum_slots[k]
	var payload := {
		"coins": coins,
		"museum_name": museum_name,
		"time_of_day": time_of_day,
		"total_naps_taken": total_naps_taken,
		"owned_boxes": owned_boxes,
		"completed_builds": completed_builds,
		"museum_slots": museum_str_keys,
		"next_build_uid": next_build_uid,
		"total_coins_earned": total_coins_earned,
		"total_bricks_snapped": total_bricks_snapped,
		"total_bricks_removed": total_bricks_removed,
		"total_sets_built": total_sets_built,
		"total_rolls_spun": total_rolls_spun,
		"total_build_seconds": total_build_seconds,
		"set_mastery": set_mastery,
		"in_progress_build": in_progress_build,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()


func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	coins = int(d.get("coins", 100))
	museum_name = str(d.get("museum_name", "My Lego Museum"))
	if museum_name.strip_edges().is_empty():
		museum_name = "My Lego Museum"
	time_of_day = clampi(int(d.get("time_of_day", 0)), 0, TIME_OF_DAY_NAMES.size() - 1)
	total_naps_taken = int(d.get("total_naps_taken", 0))
	total_coins_earned = int(d.get("total_coins_earned", coins))
	total_bricks_snapped = int(d.get("total_bricks_snapped", 0))
	total_bricks_removed = int(d.get("total_bricks_removed", 0))
	total_sets_built = int(d.get("total_sets_built", 0))
	total_rolls_spun = int(d.get("total_rolls_spun", 0))
	total_build_seconds = float(d.get("total_build_seconds", 0.0))
	set_mastery = d.get("set_mastery", {})
	owned_boxes.clear()
	for box in d.get("owned_boxes", []):
		if sets_by_id.has(str(box)):
			owned_boxes.append(str(box))
	completed_builds.clear()
	for b in d.get("completed_builds", []):
		if typeof(b) == TYPE_DICTIONARY and sets_by_id.has(str(b.get("set_id", ""))):
			completed_builds.append(b)
	museum_slots.clear()
	var mslots: Dictionary = d.get("museum_slots", {})
	for k in mslots.keys():
		museum_slots[int(k)] = str(mslots[k])
	next_build_uid = int(d.get("next_build_uid", 1))
	in_progress_build = d.get("in_progress_build", {})
	if not in_progress_build.is_empty() and not sets_by_id.has(str(in_progress_build.get("set_id", ""))):
		in_progress_build.clear()
	return true
