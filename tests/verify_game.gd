extends Node
## Comprehensive 1920x1080 Visual & Functional Audit for Lego For Life (Modern Fun UI, Real Box Art, Shop & Museum Displays, Room Furniture, Rename & SFX).

const OUT_DIR := "C:/Users/Admin/.gemini/antigravity/brain/0409118b-1e2b-4df0-b2d6-7422f06a4e6b/scratch/verify_polish"


func _ready() -> void:
	call_deferred("_run_all_checks")


func _run_all_checks() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	print("=== LEGO FOR LIFE POLISH & BOX-ART EDITION (1920x1080) VERIFICATION START ===")
	var main := get_tree().current_scene
	await _wait_frames(8)

	# 1. Verify ALL 224 sets have real rendered Box Art textures!
	assert(GameState.set_order.size() == 224, "Expected 224 sets!")
	var art_ok := 0
	for sid in GameState.set_order:
		var tex := BrickCatalog.get_set_box_art(sid)
		assert(tex != null, "Missing rendered box art PNG for %s" % sid)
		art_ok += 1
	print("  ALL %d / 224 REAL 3D LEGO BOX ART TEXTURES LOADED OK!" % art_ok)

	# 2. Verify all fun station-specific SFX & radio toggle run cleanly!
	AudioManager.play_shop_open()
	AudioManager.play_cash_register()
	AudioManager.play_desk_sit()
	AudioManager.play_museum_open()
	AudioManager.play_gacha_open()
	AudioManager.play_book_flip()
	AudioManager.play_bed_sleep()
	AudioManager.play_bed_wake()
	var radio_on := AudioManager.toggle_studio_music()
	assert(radio_on, "Expected studio radio toggle ON")
	AudioManager.toggle_studio_music()
	print("  All 10 Fun Station SFX + Cozy Studio Radio OK!")

	# 3. Verify live Museum Renaming updates 3D gallery signs!
	GameState.set_museum_name("Grand Brick Gallery")
	assert(main.world._museum_title_sign.text == "Grand Brick Gallery", "Expected live 3D wall sign rename!")
	assert(main.world._museum_arch_sign.text == "Grand Brick Gallery", "Expected live 3D arch sign rename!")
	print("  Live Museum Rename ('Grand Brick Gallery') OK!")

	# 3b. Verify Roblox-style [Alt] Mouse Lock/Free toggle + Shop open/close persistence!
	assert(main.player.mouse_locked == true, "Expected mouse_locked default true!")
	main._toggle_mouse_lock()
	assert(main.player.mouse_locked == false, "Expected Alt toggle -> Free mouse!")
	assert(main.hud._mouse_lock_btn.text == "Free", "Expected HUD button text 'Free'!")
	main._toggle_mouse_lock()
	assert(main.player.mouse_locked == true, "Expected Alt toggle -> Locked mouse!")
	assert(main.hud._mouse_lock_btn.text == "Lock", "Expected HUD button text 'Lock'!")
	main.modals.open_shop()
	assert(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Expected visible cursor inside Shop UI!")
	main.modals.close_modal()
	assert(main.player.mouse_locked == true, "Expected mouse_locked preserved after closing Shop!")
	assert(Input.mouse_mode != Input.MOUSE_MODE_VISIBLE, "Expected mouse immediately re-locked on Shop close!")
	print("  [Alt] Lock/Free toggle + Shop Lock persistence OK!")

	# 3c. Stress-test FULL realistic unboxing (box open -> cut -> chunked pour -> guide scan) on 86-brick Master set!
	var t0 := Time.get_ticks_msec()
	main._enter_desk_mode()
	while main._is_gliding:
		await get_tree().process_frame
	if main.modals.is_open():
		main.modals.close_modal()
	main.build_station.start_new_set_unboxing("complex_orient_express")
	await _wait_frames(4)
	await main.build_station._open_sealed_box()
	for pi in range(main.build_station._unbox_packs.size()):
		await main.build_station._cut_brick_pack(main.build_station._unbox_packs[pi])
		await main.build_station._pour_brick_pack(main.build_station._unbox_packs[pi])
	await main.build_station._animate_move_booklet_to_ipad()
	assert(main.build_station.state == BuildStation.State.BUILDING, "Expected BUILDING state after unboxing Orient Express!")
	assert(main.build_station._tray_items.size() == GameState.get_set("complex_orient_express")["bricks"].size(), "Expected all Orient Express bricks in tray!")
	var unbox_ms := Time.get_ticks_msec() - t0
	print("  86-brick Master Complex ('Orient Express') full unbox + chunked pour + guide scan OK (%d ms)!" % unbox_ms)
	main.build_station.finish_celebration_and_clear()
	main._enter_walking_mode(false)
	await _wait_frames(4)

	# 4. SHOT 1: First-Person View of the Upgraded Brick Shop (10 Box-Art Boxes on 2 Shelves + 3 Rotating 3D Counter Models!)
	main.player.set_control_active(false)
	main.player.camera.current = true
	main.player.position = Vector3(-1.85, 0.1, 1.35)
	main.player.rotation_degrees.y = 90.0
	main.player.camera_pivot.rotation_degrees.x = -6.0
	main.hud.set_desk_mode(false)
	main.hud.set_fp_prompt("Open brick shop (224 sets)")
	await _wait_frames(10)
	await _save_shot("polish_1_shop_displays_3d.png")

	# 5. SHOT 2: Cozy Studio Room showing Properly-Oriented Oak Bed + Nightstand Lamp, Build Desk & Grand Brick Gallery Archway!
	main.player.position = Vector3(-0.95, 0.1, 1.35)
	main.player.rotation_degrees.y = -48.0
	main.player.camera_pivot.rotation_degrees.x = -7.0
	main.hud.set_fp_prompt("Rest or sleep in bed")
	await _wait_frames(10)
	await _save_shot("polish_2_studio_bed_and_room.png")

	# 6. SHOT 3: Smooth Zoom into Brick Shop -> Modern 3-Column Visual LEGO Box-Art Storefront!
	GameState.coins = 2850
	GameState.owned_boxes = ["crown_frog", "lamborghini_sian", "complex_orient_express", "nin_source_dragon"]
	main.hud._on_coins_changed(GameState.coins, 0)
	main.hud.set_fp_prompt("")
	await main._zoom_camera_to_pose(main.world.station_cam_poses["shop"], func() -> void:
		main.modals.open_shop("Supercars", "", "All")
	, 0.18)
	await _wait_frames(16)
	await _save_shot("polish_3_shop_box_art_grid.png")
	main.modals.close_modal()
	while main._is_gliding:
		await get_tree().process_frame
	await _wait_frames(4)

	# 7. SHOT 4: Grand Museum Gallery (Inside the Hall!) with Renamed Sign, Curator Podium, Wall Art Posters & Box-Art Pedestal Plaques!
	GameState.completed_builds = [
		{ "uid": "p1", "set_id": "lamborghini_sian",             "quality": "RARE",      "set_rarity": "LEGENDARY", "build_time": 165.0, "coins_per_sec": 89,  "pedestal_idx": -1 },
		{ "uid": "p2", "set_id": "complex_orient_express",       "quality": "EPIC",      "set_rarity": "MASTER",    "build_time": 324.0, "coins_per_sec": 247, "pedestal_idx": -1 },
		{ "uid": "p3", "set_id": "nin_source_dragon",            "quality": "EPIC",      "set_rarity": "EPIC",      "build_time": 168.0, "coins_per_sec": 62,  "pedestal_idx": -1 },
		{ "uid": "p4", "set_id": "complex_tower_bridge",         "quality": "RARE",      "set_rarity": "MASTER",    "build_time": 310.0, "coins_per_sec": 176, "pedestal_idx": -1 },
		{ "uid": "p5", "set_id": "sw_millennium_falcon",         "quality": "LEGENDARY", "set_rarity": "LEGENDARY", "build_time": 210.0, "coins_per_sec": 192, "pedestal_idx": -1 },
		{ "uid": "p6", "set_id": "mc_creeper_mine",              "quality": "UNCOMMON",  "set_rarity": "UNCOMMON",  "build_time": 98.0,  "coins_per_sec": 7,   "pedestal_idx": -1 },
	]
	GameState.museum_slots.clear()
	GameState.place_build_on_pedestal("p1", 0)
	GameState.place_build_on_pedestal("p2", 1)
	GameState.place_build_on_pedestal("p3", 6)
	GameState.place_build_on_pedestal("p4", 7)
	GameState.place_build_on_pedestal("p5", 2)
	GameState.place_build_on_pedestal("p6", 8)
	main.world.refresh_all_pedestals()
	main._camera_zoomed_for_modal = false
	main.player.set_control_active(false)
	main.player.camera.current = true
	main.player.position = Vector3(5.35, 0.1, 0.20)
	main.player.rotation_degrees.y = -90.0
	main.player.camera_pivot.rotation_degrees.x = -5.0
	main.hud.set_fp_prompt("Rename museum & gallery overview")
	await _wait_frames(12)
	await _save_shot("polish_4_museum_renamed_and_posters.png")

	# 8. SHOT 5: Museum Curator & Live Rename Modal with 12-Pedestal Visual Box-Art Overview!
	main.hud.set_fp_prompt("")
	main.modals.open_museum_curator()
	await _wait_frames(16)
	await _save_shot("polish_5_museum_curator_modal.png")
	main.modals.close_modal()
	await _wait_frames(4)

	# 9. SHOT 6: Lucky Brick Roller with Live Box-Art Reel!
	main.modals.open_gacha_roller("Ninjago")
	await _wait_frames(16)
	await _save_shot("polish_6_roller_box_art.png")
	main.modals.close_modal()
	await _wait_frames(4)

	# 10. SHOT 7: Studio Bed Menu (Zoomed onto Pillow looking across studio + bookshelf!) + Test Sleep Time-of-Day Transition!
	await main._zoom_camera_to_pose(main.world.station_cam_poses["bed"], func() -> void:
		main.modals.open_bed_menu()
	, 0.18)
	await _wait_frames(16)
	await _save_shot("polish_7_studio_bed_menu.png")
	main.modals.close_modal()
	var nap_res := GameState.rest_in_bed(2) # Cozy Sunset!
	assert(str(nap_res["tod_name"]) == "Cozy Sunset" and int(nap_res["coins_collected"]) >= 15, "Expected Cozy Sunset rest reward!")
	print("  Studio Bed Rest & Time-of-Day ('Cozy Sunset', +%d coins) OK!" % int(nap_res["coins_collected"]))

	# 11. SHOT 8: Builder's Library Interactive Book (Zoomed toward Bookshelf!) + Sealed Set Boxes Visual Picker!
	await main._zoom_camera_to_pose(main.world.station_cam_poses["bookshelf"], func() -> void:
		main.modals.open_library_book()
	, 0.18)
	await _wait_frames(16)
	await _save_shot("polish_8_builders_library.png")
	main.modals.close_modal()
	await _wait_frames(4)

	main.modals.open_box_selector()
	await _wait_frames(16)
	await _save_shot("polish_9_sealed_boxes_art.png")
	main.modals.close_modal()

	# Restore clean starter save for the player!
	GameState.coins = 100
	GameState.museum_name = "My Lego Museum"
	GameState.time_of_day = 0
	GameState.total_naps_taken = 0
	GameState.total_coins_earned = 100
	GameState.total_bricks_snapped = 0
	GameState.total_bricks_removed = 0
	GameState.total_sets_built = 0
	GameState.total_rolls_spun = 0
	GameState.total_build_seconds = 0.0
	GameState.owned_boxes = ["crown_frog"]
	GameState.completed_builds.clear()
	GameState.museum_slots.clear()
	GameState.set_mastery.clear()
	GameState.in_progress_build.clear()
	GameState.save_game()

	print("=== ALL POLISH, BOX-ART, ROOM FURNITURE & SFX CHECKS PASSED (9 FULL-HD SCREENSHOTS)! ===")
	get_tree().quit(0)


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var full := "%s/%s" % [OUT_DIR, filename]
	img.save_png(full)
	print("  Saved screenshot: %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
