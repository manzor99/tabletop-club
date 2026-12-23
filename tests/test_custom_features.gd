extends SceneTree

# Automated regression test suite for Tabletop Club custom gameplay, physics, and UI features.
# Run from repo root:
#   <godot-or-tabletopclub-bin> --path game --script ../tests/test_custom_features.gd

var _step: int = 0
var _game = null
var _room = null
var _gui = null
var _passed: int = 0
var _failed: int = 0

func _check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [name, (": " + detail) if not detail.empty() else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [name, (": " + detail) if not detail.empty() else ""])

func _sorted_eps(pieces_arr: Array) -> Array:
	var out: Array = []
	for item in pieces_arr:
		out.append(str(item.get("entry_path", "")))
	out.sort()
	return out

func _initialize() -> void:
	var gscn = load("res://Scenes/Game/Game.tscn")
	_game = gscn.instance()
	get_root().add_child(_game)
	_game.start_singleplayer()

func _idle(_delta: float) -> void:
	_step += 1
	if _step == 8:
		_room = _game.get_node("Room")
		_gui = _game.get_node("GameUI")
		_run_unit_tests()
		_setup_live_stack_test()
	elif _step == 25:
		_verify_live_stack_test()
		print("\n=== TEST SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
		quit(0 if _failed == 0 else 1)

func _run_unit_tests() -> void:
	# ------------------------------------------------------------
	# 1. Rounded Card Mesh & ResourceManager Sharp Material
	# ------------------------------------------------------------
	var card_script = load("res://Scripts/Shapes/Card.gd")
	var card_mi = card_script.new()
	_check("CARD_MESH_CREATED", card_mi.mesh != null and card_mi.mesh.get_surface_count() == 2,
		"surfaces=%d" % (card_mi.mesh.get_surface_count() if card_mi.mesh != null else 0))
	var pts: Array = card_mi._build_perimeter()
	var uv_ok: bool = pts.size() >= 16
	for p in pts:
		var uf: Vector2 = card_mi._uv_front(p)
		var ub: Vector2 = card_mi._uv_back(p)
		if uf.x < 0.0 or uf.x > 1.0 or uf.y < 0.0 or uf.y > 1.0 or ub.x < 0.0 or ub.x > 1.0 or ub.y < 0.0 or ub.y > 1.0:
			uv_ok = false
			break
	_check("CARD_UV_BOUNDS", uv_ok, "perimeter_pts=%d" % pts.size())
	card_mi.free()

	var rm = get_root().get_node("ResourceManager")
	var sh = rm.root_get_sharp_shader()
	var img = Image.new()
	img.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.5, 0.2, 1.0))
	var itex = ImageTexture.new()
	itex.create_from_image(img, 0)
	var smat = rm.root_make_sharp_material(itex, Color(1.0, 0.9, 0.8, 1.0))
	_check("RESOURCEMANAGER_SHARP_MATERIAL", sh != null and smat is ShaderMaterial and smat.get_shader_param("albedo_tex") != null and smat.get_shader_param("albedo_color") == Color(1.0, 0.9, 0.8, 1.0), "sharp ShaderMaterial created")

	# ------------------------------------------------------------
	# 2. Auto-Shuffle on Fresh Load (Game.gd)
	# ------------------------------------------------------------
	var preset_ok: bool = (
		_game._is_fresh_game_preset_path("user://assets/ArkNova/games/Ark Nova.tc")
		and _game._is_fresh_game_preset_path("C:\\Games\\TabletopClub\\assets\\Root\\games\\Root.tc")
		and not _game._is_fresh_game_preset_path("user://saves/my_save.tc")
		and not _game._is_fresh_game_preset_path("user://saves/autosaves/auto_01.tc")
		and not _game._is_fresh_game_preset_path("C:/Users/Test/AppData/Roaming/TabletopClub/saves/games/g1.tc")
	)
	_check("AUTO_SHUFFLE_PRESET_PATH_GUARD", preset_ok, "presets accepted, saves rejected")

	var distinct_fd = {"pieces": [
		{"entry_path": "Pack/cards/A", "flip_y": true},
		{"entry_path": "Pack/cards/B", "flip_y": true},
		{"entry_path": "Pack/cards/C", "flip_y": true},
		{"entry_path": "Pack/cards/D", "flip_y": true},
		{"entry_path": "Pack/cards/E", "flip_y": true},
		{"entry_path": "Pack/cards/F", "flip_y": true},
		{"entry_path": "Pack/cards/G", "flip_y": true},
		{"entry_path": "Pack/cards/H", "flip_y": true},
	]}
	var identical_fd = {"pieces": [
		{"entry_path": "Pack/cards/Same", "flip_y": true},
		{"entry_path": "Pack/cards/Same", "flip_y": true},
		{"entry_path": "Pack/cards/Same", "flip_y": true},
	]}
	var non_card_stack = {"pieces": [
		{"entry_path": "Pack/pieces/TokenA", "flip_y": false},
		{"entry_path": "Pack/pieces/TokenB", "flip_y": false},
		{"entry_path": "Pack/pieces/TokenC", "flip_y": false},
	]}
	var single_fd = {"pieces": [{"entry_path": "Pack/cards/A", "flip_y": true}]}
	_check("AUTO_SHUFFLE_STACK_CLASSIFIER",
		_game._should_shuffle_stack_on_load(distinct_fd)
		and not _game._should_shuffle_stack_on_load(identical_fd)
		and not _game._should_shuffle_stack_on_load(non_card_stack)
		and not _game._should_shuffle_stack_on_load(single_fd),
		"distinct card decks shuffle; identical, non-card, and single-card stacks skipped")

	var orig_order: Array = []
	for item in distinct_fd["pieces"]:
		orig_order.append(item["entry_path"])
	var orig_sorted: Array = _sorted_eps(distinct_fd["pieces"])
	var changed_any: bool = false
	var multiset_ok: bool = true
	for _try in range(6):
		var st = {"stacks": {"100": distinct_fd.duplicate(true), "101": non_card_stack.duplicate(true)}}
		_game._shuffle_game_decks_in_state(st)
		var after_p: Array = st["stacks"]["100"]["pieces"]
		if _sorted_eps(after_p) != orig_sorted:
			multiset_ok = false
		var cur_order: Array = []
		for item in after_p:
			cur_order.append(item["entry_path"])
		if cur_order != orig_order:
			changed_any = true
		# Non-card stack must remain untouched
		if st["stacks"]["101"]["pieces"][0]["entry_path"] != "Pack/pieces/TokenA" or st["stacks"]["101"]["pieces"][2]["entry_path"] != "Pack/pieces/TokenC":
			multiset_ok = false
	_check("AUTO_SHUFFLE_RANDOMIZES_AND_PRESERVES_MULTISET", changed_any and multiset_ok, "shuffled=%s multiset_ok=%s" % [str(changed_any), str(multiset_ok)])

	# ------------------------------------------------------------
	# 3. Room Physics Basis Flattening & Infinite Container Rules
	# ------------------------------------------------------------
	var tilted_up: Basis = Basis(Vector3.UP, deg2rad(45.0)) * Basis(Vector3.RIGHT, deg2rad(22.0)) * Basis(Vector3.FORWARD, deg2rad(-15.0))
	var flat_up: Basis = _room._flatten_flat_basis(tilted_up)
	_check("FLATTEN_BASIS_FACE_UP", abs(flat_up.y.y - 1.0) < 0.001 and abs(flat_up.y.x) < 0.001 and abs(flat_up.y.z) < 0.001,
		"y=%s" % str(flat_up.y))

	var tilted_down: Basis = Basis(Vector3.UP, deg2rad(120.0)) * Basis(Vector3.FORWARD, PI) * Basis(Vector3.RIGHT, deg2rad(18.0))
	var flat_down: Basis = _room._flatten_flat_basis(tilted_down)
	_check("FLATTEN_BASIS_FACE_DOWN", abs(flat_down.y.y + 1.0) < 0.001 and abs(flat_down.y.x) < 0.001 and abs(flat_down.y.z) < 0.001,
		"y=%s" % str(flat_down.y))

	var cont_cls = load("res://Scripts/Game/Pieces/PieceContainer.gd")
	var c_inf = cont_cls.new()
	c_inf.piece_entry = {"entry_path": "AnyPack/containers/Gold Supply", "unlimited": true, "single_type": true, "accept_prefix": ""}
	var c_fin = cont_cls.new()
	c_fin.piece_entry = {"entry_path": "AnyPack/containers/Wood Supply", "unlimited": false, "single_type": true, "accept_prefix": ""}
	var c_bag = cont_cls.new()
	c_bag.piece_entry = {"entry_path": "AnyPack/containers/Vote Bag", "unlimited": false, "single_type": false, "accept_prefix": "AnyPack/pieces/Vote Cube"}
	var c_gen = cont_cls.new()
	c_gen.piece_entry = {"entry_path": "TabletopClub/containers/Bag", "unlimited": false, "single_type": false, "accept_prefix": ""}
	var piece_cls = load("res://Scripts/Game/Pieces/Piece.gd")
	var p_vote = piece_cls.new()
	p_vote.piece_entry = {"entry_path": "AnyPack/pieces/Vote Cube - Red"}
	var p_other = piece_cls.new()
	p_other.piece_entry = {"entry_path": "AnyPack/pieces/Worker"}
	var cont_ok: bool = (
		_room._is_infinite_container(c_inf)
		and not _room._is_infinite_container(c_fin)
		and not _room._is_infinite_container(c_bag)
		and not _room._is_infinite_container(c_gen)
		and c_bag.root_accepts_piece(p_vote)
		and not c_bag.root_accepts_piece(p_other)
		and c_gen.root_accepts_piece(p_vote)
		and c_gen.root_accepts_piece(p_other)
	)
	for obj in [c_inf, c_fin, c_bag, c_gen, p_vote, p_other]:
		obj.free()
	_check("CONFIG_DRIVEN_CONTAINER_RULES", cont_ok, "unlimited, accept_prefix, and generic container filtering verified")

	# ------------------------------------------------------------
	# 3b. AssetDB O(1) Indexed Config Lookup & Wildcard Precedence
	# ------------------------------------------------------------
	var adb = get_root().get_node("AssetDB")
	var cfg = ConfigFile.new()
	cfg.set_value("*", "box_collider", true)
	cfg.set_value("*", "mass", 5.0)
	cfg.set_value("*Tile.obj", "box_collider", false)
	cfg.set_value("Coin *", "unlimited", true)
	cfg.set_value("Special Cube.obj", "mass", 12.0)
	var idx = adb._build_config_index(cfg)
	var cfg_ok: bool = (
		adb._get_indexed_config_value(idx, "Bronze Cube.obj", "box_collider", false) == true
		and adb._get_indexed_config_value(idx, "Ocean Tile.obj", "box_collider", true) == false
		and adb._get_indexed_config_value(idx, "Coin 5 Supply.obj", "unlimited", false) == true
		and adb._get_indexed_config_value(idx, "Wood Supply.obj", "unlimited", false) == false
		and is_equal_approx(adb._get_indexed_config_value(idx, "Special Cube.obj", "mass", 1.0), 12.0)
		and is_equal_approx(adb._get_indexed_config_value(idx, "Other.obj", "mass", 1.0), 5.0)
	)
	_check("ASSETDB_INDEXED_CONFIG_LOOKUP", cfg_ok, "exact, prefix, suffix, and star wildcard precedence verified")

	# ------------------------------------------------------------
	# 4. All 5 Interactive Selector UIs (Load, Setup, Hit Testing, Seat Rotation)
	# ------------------------------------------------------------
	_check("GAMEUI_SELECTORS_MOUNTED",
		_gui._root_selector != null
		and _gui._hts_selector != null
		and _gui._heg_selector != null
		and _gui._ark_selector != null
		and _gui._tm_selector != null,
		"Root, HereToSlay, Hegemony, ArkNova, TerraformingMars selectors mounted on GameUI")

	var mp_relay_ok: bool = (
		_gui.has_method("send_selector_action")
		and _gui.has_method("send_3d_selector_click")
		and _gui.has_method("request_selector_action")
		and _gui.has_method("request_3d_selector_click")
		and _gui.has_method("request_reset_seat")
		and _gui._root_selector.has_method("srv_execute_action")
		and _gui._hts_selector.has_method("srv_execute_action")
		and _gui._heg_selector.has_method("srv_execute_action")
		and _gui._ark_selector.has_method("srv_execute_action")
		and _gui._tm_selector.has_method("srv_execute_action")
		and _gui._root_selector.get_meta("_game_ui") == _gui
		and _gui._tm_selector.get_meta("_game_ui") == _gui
	)
	_check("MULTIPLAYER_SELECTOR_RPC_RELAY", mp_relay_ok, "client-to-host RPC hub and all 5 selector handlers verified")

	var btns = [{"action": "map", "value": "m1", "u0": 0.1, "u1": 0.4, "v0": 0.2, "v1": 0.5}]
	var ark = _gui._ark_selector
	var h1 = ark._hit_button(btns, 0.25, 0.35)
	var h2 = ark._hit_button(btns, 0.85, 0.85)
	_check("SELECTOR_UV_HIT_TEST", str(h1.get("value", "")) == "m1" and h2.empty(), "inside hit + outside miss")

	var r0: Vector2 = ark._rot_offset(10.0, 5.0, 0.0)
	var r180: Vector2 = ark._rot_offset(10.0, 5.0, 180.0)
	_check("ARK_SELECTOR_SEAT_ROTATION",
		r0.distance_to(Vector2(10.0, 5.0)) < 0.001 and r180.distance_to(Vector2(-10.0, -5.0)) < 0.001,
		"0deg=%s 180deg=%s" % [str(r0), str(r180)])

	# 8. Board / seat selection must NEVER move or rotate the camera
	var cam_ctrl = _room.get_node("CameraController")
	var cam_xf_before: Transform = cam_ctrl.transform
	var cam_zoom_before: float = cam_ctrl._target_zoom
	_room.heg_focus_role_seat(1)
	_room.heg_focus_role_seat(3)
	var cam_moved: bool = cam_ctrl.transform.origin.distance_to(cam_xf_before.origin) > 0.0001
	var cam_rot: bool = (cam_ctrl.transform.basis.x - cam_xf_before.basis.x).length() > 0.0001
	var cam_zoomed: bool = abs(cam_ctrl._target_zoom - cam_zoom_before) > 0.0001
	_check("BOARD_SELECT_NO_CAMERA_MOVE",
		(not cam_moved) and (not cam_rot) and (not cam_zoomed) and (not cam_ctrl.has_method("heg_focus_seat")),
		"moved=%s rot=%s zoomed=%s" % [str(cam_moved), str(cam_rot), str(cam_zoomed)])

	# 9. Piece.gd sleep & stack-wake helpers present and thin box margins tight
	var p_cls = load("res://Scripts/Game/Pieces/Piece.gd")
	var p_probe = p_cls.new()
	_check("PIECE_SLEEP_AND_STACK_WAKE_HOOKS",
		p_probe.has_method("_wake_supported_above") and ("_rest_settle_frames" in p_probe),
		"wake helper + rest settle counter present")
	p_probe.free()

	# 10. AssetDB serializes SVG & scene imports to prevent Godot 3 ImageLoaderSVG deadlocks
	_check("ASSETDB_SVG_AND_SCENE_SERIALIZED",
		adb.MAX_SCENE_IMPORT_WORKERS == 1 and ("_svg_import_mutex" in adb),
		"scene_workers=%d has_svg_mutex=%s" % [adb.MAX_SCENE_IMPORT_WORKERS, str("_svg_import_mutex" in adb)])

	# 11. HereToSlaySelector client layout sync & srv_execute_action("apply_setup") safety
	var hts = _gui._hts_selector
	var hts_cls = load("res://Scripts/Game/UI/HereToSlaySelector.gd")
	var hts_cln = hts_cls.new()
	_gui.get_node("CanvasLayer").add_child(hts_cln)
	hts_cln._layout = {}
	hts_cln._build_ui()
	hts_cln._ui_built = true
	hts_cln.apply_synced_layout({
		"seats": [{"id": 1, "label": "Seat 1", "x": -76.0, "z": 55.5, "yaw": 0.0}],
		"leaders": [{"name": "Test Leader", "source": "base", "card": "", "mat": ""}],
		"seat_plaque_buttons": []
	})
	var hts_sync_ok: bool = (hts_cln._seat_rows.size() == 1 and hts_cln._seat_opts.has(1) and hts_cln._seat_opts[1].get_item_count() == 1)
	hts_cln.queue_free()
	hts.srv_execute_action("apply_setup", {"player_count": 4, "merge_exp": true, "expansions": {}})
	_check("HTS_SELECTOR_SYNC_AND_APPLY_SETUP",
		hts_sync_ok and hts.has_method("get_client_layout_payload") and _gui.has_method("request_selector_layout"),
		"sync_ok=%s player_count=%d" % [str(hts_sync_ok), hts._player_count])

	# 12. Double-sided cards with auto_zoom_back=true auto-preview when flipped face-down, while normal cards do not
	var ds_entry = {
		"entry_path": "Test/cards/DoubleSided",
		"scene_path": "res://Pieces/Card.tscn",
		"texture_path": "res://tabletop_club_icon.png",
		"texture_path_1": "res://tabletop_club_icon.png",
		"auto_zoom_back": true,
		"large_zoom": false,
		"scale": Vector2(11.0, 6.64),
		"mass": 6.0,
		"color": Color.white,
		"sfx": "card",
	}
	var normal_entry = ds_entry.duplicate()
	normal_entry["entry_path"] = "Test/cards/NormalCard"
	normal_entry["auto_zoom_back"] = false
	var fd_xf = Transform(Basis(Vector3.FORWARD, PI), Vector3(0.0, 0.5, 0.0))
	var pb = get_root().get_node("PieceBuilder")
	var ds_card = pb.build_piece(ds_entry)
	var norm_card = pb.build_piece(normal_entry)
	_room.get_node("Pieces").add_child(ds_card)
	_room.get_node("Pieces").add_child(norm_card)
	ds_card.global_transform = fd_xf
	norm_card.global_transform = fd_xf
	cam_ctrl._piece_mouse_is_over = ds_card
	cam_ctrl._root_hover_piece = ds_card
	cam_ctrl._root_hover_time = 0.5
	cam_ctrl._update_root_zoom_preview(0.05)
	var ds_back_visible: bool = (cam_ctrl._root_zoom_panel != null and cam_ctrl._root_zoom_panel.visible and cam_ctrl._root_zoom_rect.texture != null)
	cam_ctrl._piece_mouse_is_over = norm_card
	cam_ctrl._root_hover_piece = norm_card
	cam_ctrl._root_hover_time = 0.5
	cam_ctrl._update_root_zoom_preview(0.05)
	var norm_back_hidden: bool = (cam_ctrl._root_zoom_panel == null or not cam_ctrl._root_zoom_panel.visible)
	cam_ctrl._piece_mouse_is_over = null
	cam_ctrl._update_root_zoom_preview(0.05)
	ds_card.queue_free()
	norm_card.queue_free()
	_check("DOUBLE_SIDED_CARD_AUTO_ZOOM_BACK",
		ds_back_visible and norm_back_hidden and ("_root_zoom_last_flipped" in cam_ctrl),
		"ds_back_visible=%s norm_back_hidden=%s" % [str(ds_back_visible), str(norm_back_hidden)])

	# ------------------------------------------------------------
	# 10. Standable Pieces (Stand Up / Lay Down orientation toggle & yaw preservation)
	# ------------------------------------------------------------
	var st_piece = load("res://Scripts/Game/Pieces/Piece.gd").new()
	st_piece.piece_entry = {
		"entry_path": "Test/pieces/StandableWorker",
		"bounding_box": [Vector3(-0.6, -0.275, -1.425), Vector3(0.6, 0.275, 1.425)],
		"scale": Vector3(1.0, 2.5, 1.0),
		"standable": true,
	}
	st_piece.transform = Transform(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.275, 0.0))
	var st_flat_ok: bool = st_piece.is_standable() and (not st_piece.is_standing())
	var q_stand: Quat = st_piece._make_standable_quat(PI * 0.5, true)
	st_piece.transform.basis = Basis(q_stand)
	var st_up_ok: bool = st_piece.is_standing() and is_equal_approx(st_piece._get_standable_yaw(st_piece.transform.basis), PI * 0.5)
	var head_dir: Vector3 = st_piece.transform.basis.xform(Vector3(0.0, 0.0, -1.0))
	var head_up_ok: bool = head_dir.y > 0.99
	var q_lay: Quat = st_piece._make_standable_quat(st_piece._get_standable_yaw(st_piece.transform.basis), false)
	st_piece.transform.basis = Basis(q_lay)
	var st_lay_ok: bool = (not st_piece.is_standing()) and is_equal_approx(st_piece._get_standable_yaw(st_piece.transform.basis), PI * 0.5)
	st_piece.free()
	_check("STANDABLE_PIECE_ORIENTATION_TOGGLE",
		st_flat_ok and st_up_ok and head_up_ok and st_lay_ok,
		"flat=%s up=%s head_up=%s lay=%s" % [str(st_flat_ok), str(st_up_ok), str(head_up_ok), str(st_lay_ok)])

	# ------------------------------------------------------------
	# 11. Container Stored Pieces (parked static + zero collision layers; restored on release)
	# ------------------------------------------------------------
	var c_box = load("res://Scripts/Game/Pieces/PieceContainer.gd").new()
	c_box.piece_entry = {"entry_path": "Test/containers/Supply", "mass": 100.0, "single_type": true, "scale": Vector3(2, 1, 2)}
	var c_pieces_node = Spatial.new()
	c_pieces_node.name = "Pieces"
	c_box.add_child(c_pieces_node)
	c_box._pieces = c_pieces_node
	var inner_cube = load("res://Scripts/Game/Pieces/Piece.gd").new()
	inner_cube.name = "665"
	inner_cube.piece_entry = {"entry_path": "Test/pieces/Cube", "mass": 5.0, "scale": Vector3(1, 1, 1)}
	inner_cube.transform = Transform(Basis.IDENTITY, Vector3.ZERO)
	inner_cube.collision_layer = 1
	inner_cube.collision_mask = 1
	c_box.add_piece(inner_cube)
	var stored_ok: bool = (
		inner_cube.transform.origin.length() > 10000.0
		and inner_cube.mode == RigidBody.MODE_STATIC
		and inner_cube.collision_layer == 0
		and inner_cube.collision_mask == 0
	)
	var released_cube = c_box.remove_piece("665")
	var released_ok: bool = (
		released_cube != null
		and released_cube.mode == RigidBody.MODE_RIGID
		and released_cube.collision_layer == 1
		and released_cube.collision_mask == 1
	)
	if released_cube != null:
		released_cube.free()
	c_box.free()
	_check("CONTAINER_STORED_PIECE_COLLISION_ISOLATION",
		stored_ok and released_ok,
		"stored_ok=%s released_ok=%s" % [str(stored_ok), str(released_ok)])

	# ------------------------------------------------------------
	# 12. Container Stack Absorption Rules & Fresh Shuffle Groups
	# ------------------------------------------------------------
	var c_coin = load("res://Scripts/Game/Pieces/PieceContainer.gd").new()
	c_coin.piece_entry = {"entry_path": "Test/containers/Coin 5 Supply", "single_type": true, "unlimited": true}
	c_coin.root_allowed_entry_path = "Test/tokens/Coin 5"
	var st_ok = load("res://Pieces/StackLasagne.tscn").instance()
	var m_good = MeshInstance.new()
	m_good.set_meta("piece_entry", {"entry_path": "Test/tokens/Coin 5"})
	st_ok.get_node("CollisionShape/Pieces").add_child(m_good)
	var st_bad = load("res://Pieces/StackLasagne.tscn").instance()
	var m_bad = MeshInstance.new()
	m_bad.set_meta("piece_entry", {"entry_path": "Test/tokens/Coin 1"})
	st_bad.get_node("CollisionShape/Pieces").add_child(m_bad)
	var other_cont = load("res://Scripts/Game/Pieces/PieceContainer.gd").new()
	var stack_rules_ok: bool = (
		c_coin.root_accepts_piece(st_ok)
		and not c_coin.root_accepts_piece(st_bad)
		and not c_coin.root_accepts_piece(other_cont)
	)
	other_cont.free()
	st_bad.free()
	st_ok.free()
	c_coin.free()
	_check("CONTAINER_ACCEPTS_MATCHING_STACK", stack_rules_ok, "matching=True mismatch=False container=False")

	var fake_state: Dictionary = {
		"pieces": {
			"m1": {"entry_path": "Brass/Merchant - Wild", "is_locked": false, "transform": Transform(Basis.IDENTITY, Vector3(1, 0, 0))},
			"m2": {"entry_path": "Brass/Merchant - Cotton", "is_locked": false, "transform": Transform(Basis.IDENTITY, Vector3(2, 0, 0))},
			"m3": {"entry_path": "Brass/Merchant - Blank", "is_locked": false, "transform": Transform(Basis.IDENTITY, Vector3(3, 0, 0))},
			"b1": {"entry_path": "Brass/Beer Barrel", "is_locked": false, "transform": Transform(Basis.IDENTITY, Vector3(0, 0, 0))},
			"b2": {"entry_path": "Brass/Beer Barrel", "is_locked": false, "transform": Transform(Basis.IDENTITY, Vector3(0, 0, 0))},
		},
		"fresh_shuffle_groups": [{
			"pieces": ["m1", "m2", "m3"],
			"slots": [
				Transform(Basis.IDENTITY, Vector3(10, 0, 0)),
				Transform(Basis.IDENTITY, Vector3(20, 0, 0)),
				Transform(Basis.IDENTITY, Vector3(30, 0, 0)),
			],
			"lock_shuffled": true,
			"companions": ["b1", "b2"],
			"companion_slots": [
				Transform(Basis.IDENTITY, Vector3(10, 1, 0)),
				Transform(Basis.IDENTITY, Vector3(20, 1, 0)),
				Transform(Basis.IDENTITY, Vector3(30, 1, 0)),
			],
			"companion_exclude_substr": "Blank",
		}],
	}
	_game._shuffle_fresh_piece_groups_in_state(fake_state)
	var all_locked: bool = fake_state["pieces"]["m1"]["is_locked"] and fake_state["pieces"]["m2"]["is_locked"] and fake_state["pieces"]["m3"]["is_locked"]
	var blank_x: float = fake_state["pieces"]["m3"]["transform"].origin.x
	var b1_x: float = fake_state["pieces"]["b1"]["transform"].origin.x
	var b2_x: float = fake_state["pieces"]["b2"]["transform"].origin.x
	var companions_ok: bool = (b1_x != blank_x) and (b2_x != blank_x) and (b1_x != b2_x)
	_check("FRESH_SHUFFLE_GROUPS_LOCK_AND_COMPANIONS", all_locked and companions_ok,
		"locked=%s blank_x=%.0f beers=(%.0f,%.0f)" % [str(all_locked), blank_x, b1_x, b2_x])

func _setup_live_stack_test() -> void:
	# Test real StackSandwich top-of-stack ordering for BOTH face-up discard piles and face-down decks!
	var card_entry_a = {
		"entry_path": "Test/cards/CardA",
		"scene_path": "res://Pieces/Card.tscn",
		"texture_path": "res://tabletop_club_icon.png",
		"texture_path_1": "res://tabletop_club_icon.png",
		"scale": Vector2(5.4, 7.5),
		"mass": 6.0,
		"color": Color.white,
		"sfx": "card",
	}
	var card_entry_b = card_entry_a.duplicate()
	card_entry_b["entry_path"] = "Test/cards/CardB"
	var card_entry_c = card_entry_a.duplicate()
	card_entry_c["entry_path"] = "Test/cards/CardC"

	# 1. Face-up discard pile: drop A, then drop B from above, then drop C from above -> top must be C!
	var st_fu = _room.add_stack_empty("test_discard_fu", Transform(Basis.IDENTITY, Vector3(-10.0, 0.2, 0.0)), true)
	st_fu.add_piece(card_entry_a, Transform(Basis.IDENTITY, Vector3(-10.0, 0.25, 0.0)), st_fu.STACK_TOP, st_fu.FLIP_NO)
	st_fu.add_piece(card_entry_b, Transform(Basis.IDENTITY, Vector3(-10.0, 0.60, 0.0)), st_fu.STACK_AUTO, st_fu.FLIP_AUTO)
	st_fu.add_piece(card_entry_c, Transform(Basis.IDENTITY, Vector3(-10.0, 0.80, 0.0)), st_fu.STACK_AUTO, st_fu.FLIP_AUTO)

	# 2. Face-down deck (rotated 180 deg around Z so basis.y.y == -1): drop A, then drop B from above -> visual top (lowest index in flipped stack!) must be B!
	var fd_basis = Basis(Vector3.FORWARD, PI)
	var st_fd = _room.add_stack_empty("test_deck_fd", Transform(fd_basis, Vector3(10.0, 0.2, 0.0)), true)
	st_fd.add_piece(card_entry_a, Transform(fd_basis, Vector3(10.0, 0.25, 0.0)), st_fd.STACK_BOTTOM, st_fd.FLIP_NO)
	st_fd.add_piece(card_entry_b, Transform(fd_basis, Vector3(10.0, 0.60, 0.0)), st_fd.STACK_AUTO, st_fd.FLIP_AUTO)

func _verify_live_stack_test() -> void:
	var st_fu = _room.get_node("Pieces").get_node_or_null("test_discard_fu")
	var fu_ok: bool = false
	var fu_detail: String = "missing"
	if st_fu != null:
		var plist: Array = st_fu.get_pieces()
		var eps: Array = []
		for p in plist:
			eps.append(str(p.get("piece_entry", {}).get("entry_path", "")))
		fu_detail = str(eps)
		# In Stack.gd, index 0 is bottom and index size()-1 is top (+Y); for face-up stack, C dropped last must be at top!
		fu_ok = (eps.size() == 3 and eps[0] == "Test/cards/CardA" and eps[2] == "Test/cards/CardC")
		st_fu.queue_free()
	_check("LIVE_DISCARD_FACE_UP_TOP_ORDER", fu_ok, fu_detail)

	var st_fd = _room.get_node("Pieces").get_node_or_null("test_deck_fd")
	var fd_ok: bool = false
	var fd_detail: String = "missing"
	if st_fd != null:
		var plist2: Array = st_fd.get_pieces()
		var eps2: Array = []
		for p in plist2:
			eps2.append(str(p.get("piece_entry", {}).get("entry_path", "")))
		fd_detail = str(eps2)
		# For a flipped (face-down) stack, local -Y points world UP (+Y), so index 0 is the physical top card!
		fd_ok = (eps2.size() == 2 and eps2[0] == "Test/cards/CardB")
		st_fd.queue_free()
	_check("LIVE_DECK_FACE_DOWN_TOP_ORDER", fd_ok, fd_detail)
