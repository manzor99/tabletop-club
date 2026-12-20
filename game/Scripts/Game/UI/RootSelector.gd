extends WindowDialog

# Ultimate Root interactive selector dialog for Tabletop Club v0.1.5 (Godot 3.6.3)

var _room = null
var _layout: Dictionary = {}
var _tabs: TabContainer = null
var _status_label: Label = null

# Per-seat UI controls & tracked spawned piece names
var _seat_faction_opts: Dictionary = {}   # seat_id -> OptionButton
var _seat_vag_rows: Dictionary = {}       # seat_id -> HBoxContainer
var _seat_vag_opts: Dictionary = {}       # seat_id -> OptionButton
var _seat_knaves_boxes: Dictionary = {}   # seat_id -> VBoxContainer
var _seat_knaves_opts: Dictionary = {}    # seat_id -> Array of 3 OptionButtons
var _seat_status_lbls: Dictionary = {}    # seat_id -> Label
var _seat_panels: Dictionary = {}         # seat_id -> PanelContainer
var _seat_spawned: Dictionary = {}        # seat_id -> Array of piece names
var _seat_knaves_picks: Dictionary = {}   # seat_id -> Array of chosen Captain names (up to 3)
var _seat_knaves_board: Dictionary = {}   # seat_id -> String piece name of Knaves Picker board

# Map / Deck / Landmark / Hireling tracking
var _map_spawned: Array = []
var _current_map_name: String = "Autumn"
var _deck_spawned: Array = []
var _landmark_spawned: Array = []
var _hireling_spawned: Array = []
var _clearing_markers_cb: CheckBox = null
var _randomize_clearings_cb: CheckBox = null
var _ui_built: bool = false


func setup(room) -> void:
	_room = room
	_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true


func open_dialog(initial_tab: int = 0, focus_seat: int = 0) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	if _tabs != null and initial_tab >= 0 and initial_tab < _tabs.get_tab_count():
		_tabs.current_tab = initial_tab
	if focus_seat > 0:
		_highlight_seat(focus_seat)
	popup_centered(Vector2(820, 560))


func _load_layout() -> void:
	var candidates = [
		ProjectSettings.globalize_path("res://../assets/Root/root_layout.json"),
		OS.get_executable_path().get_base_dir() + "/assets/Root/root_layout.json",
		OS.get_user_data_dir() + "/assets/Root/root_layout.json",
		"assets/Root/root_layout.json",
		OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS) + "/TabletopClub/assets/Root/root_layout.json",
		OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP) + "/TabletopClub/assets/Root/root_layout.json",
	]
	for p in candidates:
		var f = File.new()
		if f.file_exists(p):
			if f.open(p, File.READ) == OK:
				var txt = f.get_as_text()
				f.close()
				var parsed = JSON.parse(txt)
				if parsed.error == OK and parsed.result is Dictionary:
					_layout = parsed.result
					return


func _build_ui() -> void:
	window_title = "Ultimate Root — Faction, Map, Deck & Hireling Selector"
	resizable = true
	rect_min_size = Vector2(780, 520)

	var root_vbox = VBoxContainer.new()
	root_vbox.anchor_right = 1.0
	root_vbox.anchor_bottom = 1.0
	root_vbox.margin_left = 10
	root_vbox.margin_top = 8
	root_vbox.margin_right = -10
	root_vbox.margin_bottom = -10
	add_child(root_vbox)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tabs)

	if _layout.empty():
		var err_lbl = Label.new()
		err_lbl.text = "Root asset pack (assets/Root/root_layout.json) was not found.\nMake sure assets/Root is installed and reimport assets."
		err_lbl.autowrap = true
		_tabs.add_child(err_lbl)
		return

	_build_seats_tab()
	_build_map_decks_tab()
	_build_landmarks_tab()
	_build_hirelings_tab()

	_status_label = Label.new()
	_status_label.text = "Tip: Click factions & setup buttons directly on the 3D boards! Hover cards (or hold Alt/Z on any board) to magnify."
	root_vbox.add_child(_status_label)


func _build_seats_tab() -> void:
	var scroll = ScrollContainer.new()
	scroll.name = "6 Player Seats"
	_tabs.add_child(scroll)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)

	var info = Label.new()
	info.text = "Pick a Faction (and Vagabond character if playing Vagabond) for any of the 6 table seats:"
	vbox.add_child(info)

	# Visual mirror of table: Top row = Seats 4, 5, 6; Bottom row = Seats 1, 2, 3
	var grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_constant_override("hseparation", 10)
	grid.add_constant_override("vseparation", 10)
	vbox.add_child(grid)

	var seat_by_id = {}
	for s in _layout.get("seats", []):
		seat_by_id[int(s["id"])] = s

	var faction_order: Array = _layout.get("faction_order", [])
	var vag_order: Array = _layout.get("vagabond_order", [])
	var cap_order: Array = _layout.get("knaves_captain_order", [])

	var display_order = [4, 5, 6, 1, 2, 3]
	for sid in display_order:
		if not seat_by_id.has(sid):
			continue
		var s = seat_by_id[sid]
		var panel = PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(panel)
		_seat_panels[sid] = panel

		var sv = VBoxContainer.new()
		panel.add_child(sv)

		var hdr = Label.new()
		hdr.text = str(s["label"])
		sv.add_child(hdr)

		var st_lbl = Label.new()
		st_lbl.text = "Current: Empty (Selector Plaque)"
		sv.add_child(st_lbl)
		_seat_status_lbls[sid] = st_lbl

		var f_opt = OptionButton.new()
		f_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for fname in faction_order:
			f_opt.add_item(str(fname))
		f_opt.connect("item_selected", self, "_on_seat_faction_changed", [sid])
		sv.add_child(f_opt)
		_seat_faction_opts[sid] = f_opt

		# Vagabond character row — hidden unless "Vagabond" is selected!
		var v_row = HBoxContainer.new()
		v_row.visible = false
		sv.add_child(v_row)
		var v_lbl = Label.new()
		v_lbl.text = "Vagabond:"
		v_row.add_child(v_lbl)
		var v_opt = OptionButton.new()
		v_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for vname in vag_order:
			v_opt.add_item(str(vname))
		v_row.add_child(v_opt)
		_seat_vag_rows[sid] = v_row
		_seat_vag_opts[sid] = v_opt

		# Knaves of the Deepwood (Skunks) 3 Captain Leaders — hidden unless Knaves is selected!
		var k_box = VBoxContainer.new()
		k_box.visible = false
		sv.add_child(k_box)
		var k_opts: Array = []
		var default_caps = [0, min(1, max(0, cap_order.size() - 1)), min(2, max(0, cap_order.size() - 1))]
		for ci in range(3):
			var kr = HBoxContainer.new()
			k_box.add_child(kr)
			var kl = Label.new()
			kl.text = "Captain %d:" % (ci + 1)
			kr.add_child(kl)
			var ko = OptionButton.new()
			ko.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for cname in cap_order:
				ko.add_item(str(cname))
			if cap_order.size() > default_caps[ci]:
				ko.select(default_caps[ci])
			kr.add_child(ko)
			k_opts.append(ko)
		_seat_knaves_boxes[sid] = k_box
		_seat_knaves_opts[sid] = k_opts
		_on_seat_faction_changed(f_opt.selected, sid)

		var btn_row = HBoxContainer.new()
		sv.add_child(btn_row)

		var spawn_btn = Button.new()
		spawn_btn.text = "Spawn Faction"
		spawn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spawn_btn.connect("pressed", self, "_on_spawn_seat_faction", [sid])
		btn_row.add_child(spawn_btn)

		var clear_btn = Button.new()
		clear_btn.text = "Clear"
		clear_btn.connect("pressed", self, "_on_clear_seat", [sid])
		btn_row.add_child(clear_btn)

	var bottom_row = HBoxContainer.new()
	vbox.add_child(bottom_row)
	var reset_all = Button.new()
	reset_all.text = "Reset All 6 Seats to Selector Plaques"
	reset_all.connect("pressed", self, "_on_reset_all_seats")
	bottom_row.add_child(reset_all)


func _build_map_decks_tab() -> void:
	var vbox = VBoxContainer.new()
	vbox.name = "Maps & Decks"
	_tabs.add_child(vbox)

	var map_hdr = Label.new()
	map_hdr.text = "Select Map (instantly swaps the center map board, ruins, craftable items, and map pieces):"
	vbox.add_child(map_hdr)

	var cm_row = HBoxContainer.new()
	vbox.add_child(cm_row)

	_clearing_markers_cb = CheckBox.new()
	_clearing_markers_cb.text = "Place 12 Clearing Markers (Locked)"
	_clearing_markers_cb.pressed = true
	cm_row.add_child(_clearing_markers_cb)

	_randomize_clearings_cb = CheckBox.new()
	_randomize_clearings_cb.text = "Randomize Clearing Suits"
	_randomize_clearings_cb.pressed = true
	cm_row.add_child(_randomize_clearings_cb)

	var rerand_btn = Button.new()
	rerand_btn.text = "Re-Randomize Clearings"
	rerand_btn.connect("pressed", self, "_on_rerandomize_clearings")
	cm_row.add_child(rerand_btn)

	var map_grid = GridContainer.new()
	map_grid.columns = 3
	map_grid.add_constant_override("hseparation", 8)
	map_grid.add_constant_override("vseparation", 8)
	vbox.add_child(map_grid)

	for mname in _layout.get("map_order", []):
		var b = Button.new()
		b.text = "Load " + str(mname) + " Map"
		b.rect_min_size = Vector2(180, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.connect("pressed", self, "_on_select_map", [str(mname)])
		map_grid.add_child(b)

	vbox.add_child(HSeparator.new())

	var deck_hdr = Label.new()
	deck_hdr.text = "Select Main Play Deck (swaps the main deck next to the map):"
	vbox.add_child(deck_hdr)

	var deck_row = HBoxContainer.new()
	vbox.add_child(deck_row)
	var main_decks = [
		["Standard Deck (Base)", "Standard"],
		["Exiles & Partisans Deck", "ExilesAndPartisans"],
		["Squires & Disciples Deck", "SquiresAndDisciples"],
	]
	for pair in main_decks:
		var b = Button.new()
		b.text = pair[0]
		b.rect_min_size = Vector2(0, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.connect("pressed", self, "_on_select_main_deck", [pair[1]])
		deck_row.add_child(b)

	vbox.add_child(HSeparator.new())

	var extra_hdr = Label.new()
	extra_hdr.text = "Spawn Extra Decks & Dice:"
	vbox.add_child(extra_hdr)

	var extra_row = HBoxContainer.new()
	vbox.add_child(extra_row)

	var extras = [
		["Vagabond Quests", "VagabondQuests", 49.0, -12.0],
		["Adset Cards", "AdsetCards", -46.0, 22.5],
		["Lilypad Frog Deck", "LilypadFrogDeck", 49.0, -2.0],
	]
	for ex in extras:
		var b = Button.new()
		b.text = "Spawn " + ex[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.connect("pressed", self, "_on_spawn_extra_deck", [ex[1], ex[2], ex[3]])
		extra_row.add_child(b)

	var dice_btn = Button.new()
	dice_btn.text = "Spawn 2 Combat Dice"
	dice_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_btn.connect("pressed", self, "_on_spawn_combat_dice")
	extra_row.add_child(dice_btn)


func _build_landmarks_tab() -> void:
	var vbox = VBoxContainer.new()
	vbox.name = "Landmarks (9)"
	_tabs.add_child(vbox)

	var hdr = Label.new()
	hdr.text = "Click any Landmark to spawn it beside the map:"
	vbox.add_child(hdr)

	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_constant_override("hseparation", 8)
	grid.add_constant_override("vseparation", 8)
	vbox.add_child(grid)

	var lms: Array = _layout.get("landmarks", [])
	for i in range(lms.size()):
		var lm = lms[i]
		var b = Button.new()
		b.text = str(lm["name"])
		b.rect_min_size = Vector2(0, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.connect("pressed", self, "_on_spawn_landmark", [i])
		grid.add_child(b)

	var clr = Button.new()
	clr.text = "Clear Spawned Landmarks"
	clr.connect("pressed", self, "_on_clear_landmarks")
	vbox.add_child(clr)


func _build_hirelings_tab() -> void:
	var vbox = VBoxContainer.new()
	vbox.name = "Hirelings (16)"
	_tabs.add_child(vbox)

	var top_row = HBoxContainer.new()
	vbox.add_child(top_row)

	var rand_btn = Button.new()
	rand_btn.text = "Deal 3 Random Hirelings"
	rand_btn.rect_min_size = Vector2(0, 34)
	rand_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand_btn.connect("pressed", self, "_on_deal_random_hirelings")
	top_row.add_child(rand_btn)

	var clr_btn = Button.new()
	clr_btn.text = "Clear Spawned Hirelings"
	clr_btn.connect("pressed", self, "_on_clear_hirelings")
	top_row.add_child(clr_btn)

	var info = Label.new()
	info.text = "Official Double-Sided Hireling Cards + Printed-Face 3D Meeples (press F to flip Promoted/Demoted):"
	vbox.add_child(info)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_constant_override("hseparation", 8)
	grid.add_constant_override("vseparation", 6)
	scroll.add_child(grid)

	var hlist: Array = _layout.get("hirelings", [])
	for i in range(hlist.size()):
		var h = hlist[i]
		var b = Button.new()
		b.text = str(h["name"])
		b.rect_min_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.connect("pressed", self, "_on_spawn_hireling", [i])
		grid.add_child(b)


func _on_seat_faction_changed(idx: int, seat_id: int) -> void:
	if not _seat_faction_opts.has(seat_id):
		return
	var f_opt: OptionButton = _seat_faction_opts[seat_id]
	if idx < 0 or idx >= f_opt.get_item_count():
		return
	var fname: String = f_opt.get_item_text(idx)
	if _seat_vag_rows.has(seat_id):
		_seat_vag_rows[seat_id].visible = (fname == "Vagabond")
	if _seat_knaves_boxes.has(seat_id):
		_seat_knaves_boxes[seat_id].visible = (fname == "Knaves of the Deepwood")


func _find_nearest_seat_id(pos: Vector3) -> int:
	var best_id = 1
	var best_d2 = 999999.0
	for s in _layout.get("seats", []):
		var dx = pos.x - float(s["x"])
		var dz = pos.z - float(s["z"])
		var d2 = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_id = int(s["id"])
	return best_id


func _hit_button(buttons: Array, u: float, v: float) -> Dictionary:
	for b in buttons:
		if u >= float(b["u0"]) and u <= float(b["u1"]) and v >= float(b["v0"]) and v <= float(b["v1"]):
			return b
	return {}


func get_hover_button_info(entry_path: String, u: float, v: float) -> Dictionary:
	if _layout.empty():
		_load_layout()
	if entry_path.begins_with("Root/boards/Selector - Seat "):
		return _hit_button(_layout.get("seat_plaque_buttons", []), u, v)
	if entry_path == "Root/boards/Selector - Vagabond Picker":
		return _hit_button(_layout.get("vag_plaque_buttons", []), u, v)
	if entry_path == "Root/boards/Selector - Knaves Picker":
		return _hit_button(_layout.get("knaves_plaque_buttons", []), u, v)
	if entry_path == "Root/boards/Selector - Map and Setup":
		return _hit_button(_layout.get("setup_board_buttons", []), u, v)
	return {}


func handle_3d_board_click(entry_path: String, u: float, v: float, board_pos: Vector3) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true

	# 1. Direct click on any Seat 1..6 Faction Selector Board!
	if entry_path.begins_with("Root/boards/Selector - Seat "):
		if not _is_server():
			_relay_3d_click(entry_path, u, v, board_pos)
			return
		var num_str = entry_path.replace("Root/boards/Selector - Seat ", "").strip_edges()
		if not num_str.is_valid_integer():
			return
		var sid = int(num_str)
		var btn = _hit_button(_layout.get("seat_plaque_buttons", []), u, v)
		if btn.empty():
			return
		var fname = str(btn.get("value", ""))
		if fname == "Vagabond":
			# Swap this seat's 3D plaque directly into the 12-Vagabond 3D Picker (zero popup!)
			_show_vagabond_3d_picker(sid)
			return
		if fname == "Knaves of the Deepwood":
			# Swap this seat's 3D plaque directly into the 12-Captain Knaves 3D Picker (pick 3 directly on the board, zero popup!)
			_show_knaves_3d_picker(sid)
			return
		# All other 11 factions spawn IMMEDIATELY on click — NO POPUP!
		_spawn_faction_direct(sid, fname, "")
		return

	# 2. Direct click on the 12-Vagabond 3D Picker Board!
	if entry_path == "Root/boards/Selector - Vagabond Picker":
		if not _is_server():
			_relay_3d_click(entry_path, u, v, board_pos)
			return
		var sid = _find_nearest_seat_id(board_pos)
		var btn = _hit_button(_layout.get("vag_plaque_buttons", []), u, v)
		if btn.empty():
			return
		var act = str(btn.get("action", ""))
		if act == "back":
			_on_clear_seat(sid)
			return
		if act == "vagabond":
			var vname = str(btn.get("value", ""))
			_spawn_faction_direct(sid, "Vagabond", vname)
			return
		return

	# 2B. Direct click on the 12-Captain Knaves 3D Picker Board (pick 3 Captains directly on board!)
	if entry_path == "Root/boards/Selector - Knaves Picker":
		if not _is_server():
			_relay_3d_click(entry_path, u, v, board_pos)
			return
		var sid = _find_nearest_seat_id(board_pos)
		var btn = _hit_button(_layout.get("knaves_plaque_buttons", []), u, v)
		if btn.empty():
			return
		var act = str(btn.get("action", ""))
		if act == "back":
			_on_clear_seat(sid)
			return
		if act == "knave_captain":
			var cname = str(btn.get("value", ""))
			if not _seat_knaves_picks.has(sid):
				_seat_knaves_picks[sid] = []
			var picks: Array = _seat_knaves_picks[sid]
			var existing_idx = picks.find(cname)
			if existing_idx >= 0:
				picks.remove(existing_idx)
			else:
				picks.append(cname)
			if picks.size() >= 3:
				var chosen = [picks[0], picks[1], picks[2]]
				_seat_knaves_picks[sid] = []
				if _room != null:
					_room.root_set_knaves_pick_markers(sid, "", [])
				_select_faction_in_dropdown(sid, "Knaves of the Deepwood")
				if _seat_knaves_opts.has(sid):
					var k_opts: Array = _seat_knaves_opts[sid]
					for ci in range(min(3, k_opts.size())):
						var ko: OptionButton = k_opts[ci]
						for oi in range(ko.get_item_count()):
							if ko.get_item_text(oi) == chosen[ci]:
								ko.select(oi)
								break
				_on_spawn_seat_faction(sid)
			else:
				_update_knaves_3d_markers(sid)
				_set_status("Seat %d Knaves Captains selected (%d/3): %s" % [sid, picks.size(), PoolStringArray(picks).join(", ")])
			return
		return

	# 3. Direct click on the Side Control Board (Maps, Clearings, Decks, Hirelings, Landmarks, Reset)!
	if entry_path == "Root/boards/Selector - Map and Setup":
		var btn = _hit_button(_layout.get("setup_board_buttons", []), u, v)
		if btn.empty():
			return
		var act = str(btn.get("action", ""))
		var val = str(btn.get("value", ""))
		if act == "open_hirelings":
			open_dialog(3, 0)
			return
		if act == "open_landmarks":
			open_dialog(2, 0)
			return
		if not _is_server():
			_relay_3d_click(entry_path, u, v, board_pos)
			return
		match act:
			"map":
				_on_select_map(val)
			"rand_clearings":
				_on_rerandomize_clearings()
			"deck":
				_on_select_main_deck(val)
			"deal_hirelings":
				_on_deal_random_hirelings()
			"clear_hirelings":
				_on_clear_hirelings()
			"open_hirelings":
				open_dialog(3, 0)
			"open_landmarks":
				open_dialog(2, 0)
			"clear_landmarks":
				_on_clear_landmarks()
			"reset_seats":
				_on_reset_all_seats()
		return


func _select_faction_in_dropdown(seat_id: int, fname: String) -> void:
	if not _seat_faction_opts.has(seat_id):
		return
	var f_opt: OptionButton = _seat_faction_opts[seat_id]
	for i in range(f_opt.get_item_count()):
		if f_opt.get_item_text(i) == fname:
			f_opt.select(i)
			_on_seat_faction_changed(i, seat_id)
			return


func _show_vagabond_3d_picker(seat_id: int) -> void:
	if _room == null:
		return
	var s = _seat_dict(seat_id)
	if s.empty():
		return
	var to_remove: Array = []
	if _seat_spawned.has(seat_id):
		for n in _seat_spawned[seat_id]:
			to_remove.append(n)
	var plaque_ep = "Root/boards/Selector - Seat %d" % seat_id
	for n in _room.root_find_by_entry(plaque_ep):
		if not (n in to_remove):
			to_remove.append(n)
	if not to_remove.empty():
		_room.root_remove_names(to_remove)
	var bt = float(_layout.get("board_thickness", 0.28))
	var xf = _make_xform(float(s["x"]), bt * 0.5 + 0.02, float(s["z"]), float(s["yaw"]))
	var pname = _room.root_spawn_piece("Root/boards/Selector - Vagabond Picker", xf, true)
	if not pname.empty():
		_seat_spawned[seat_id] = [pname]


func _show_knaves_3d_picker(seat_id: int) -> void:
	if _room == null:
		return
	var s = _seat_dict(seat_id)
	if s.empty():
		return
	var to_remove: Array = []
	if _seat_spawned.has(seat_id):
		for n in _seat_spawned[seat_id]:
			to_remove.append(n)
	var plaque_ep = "Root/boards/Selector - Seat %d" % seat_id
	for n in _room.root_find_by_entry(plaque_ep):
		if not (n in to_remove):
			to_remove.append(n)
	if not to_remove.empty():
		_room.root_remove_names(to_remove)
	_seat_knaves_picks[seat_id] = []
	_room.root_set_knaves_pick_markers(seat_id, "", [])
	var bt = float(_layout.get("board_thickness", 0.28))
	var xf = _make_xform(float(s["x"]), bt * 0.5 + 0.02, float(s["z"]), float(s["yaw"]))
	var pname = _room.root_spawn_piece("Root/boards/Selector - Knaves Picker", xf, true)
	if not pname.empty():
		_seat_spawned[seat_id] = [pname]
		_seat_knaves_board[seat_id] = pname
	_set_status("Seat %d: Click 3 Captains directly on the Knaves board!" % seat_id)


func _update_knaves_3d_markers(seat_id: int) -> void:
	if _room == null:
		return
	var bname: String = str(_seat_knaves_board.get(seat_id, ""))
	var picks: Array = _seat_knaves_picks.get(seat_id, [])
	var matched: Array = []
	for b in _layout.get("knaves_plaque_buttons", []):
		if str(b.get("action", "")) == "knave_captain" and (str(b.get("value", "")) in picks):
			matched.append(b)
	_room.root_set_knaves_pick_markers(seat_id, bname, matched)


func reset_seat_near(board_pos: Vector3) -> void:
	if _layout.empty():
		_load_layout()
	if _room == null:
		return
	var sid = _find_nearest_seat_id(board_pos)
	var s = _seat_dict(sid)
	if s.empty():
		return
	var to_remove: Array = []
	if _seat_spawned.has(sid):
		for n in _seat_spawned[sid]:
			if not (n in to_remove):
				to_remove.append(n)
		_seat_spawned[sid] = []
	# Also clear any pieces inside this seat's footprint (works even after loading a saved table!)
	for n in _room.root_find_in_seat_box(float(s["x"]), float(s["z"]), 30.0, 27.0):
		if not (n in to_remove):
			to_remove.append(n)
	if not to_remove.empty():
		_room.root_remove_names(to_remove)
	_on_clear_seat(sid)


func _spawn_faction_direct(seat_id: int, fname: String, forced_vagabond: String = "") -> void:
	_select_faction_in_dropdown(seat_id, fname)
	if not forced_vagabond.empty() and _seat_vag_opts.has(seat_id):
		var v_opt: OptionButton = _seat_vag_opts[seat_id]
		for i in range(v_opt.get_item_count()):
			if v_opt.get_item_text(i) == forced_vagabond:
				v_opt.select(i)
				break
	_on_spawn_seat_faction(seat_id)


func _highlight_seat(seat_id: int) -> void:
	for sid in _seat_panels:
		var p: PanelContainer = _seat_panels[sid]
		if sid == seat_id:
			p.modulate = Color(1.15, 1.12, 0.92, 1.0)
		else:
			p.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func _seat_dict(seat_id: int) -> Dictionary:
	for s in _layout.get("seats", []):
		if int(s["id"]) == seat_id:
			return s
	return {}


func _rot_offset(dx: float, dz: float, yaw_deg: float) -> Vector2:
	var rad = deg2rad(yaw_deg)
	var c = cos(rad)
	var s = sin(rad)
	# Godot Basis(Vector3.UP, rad) rotates (x, 0, z) -> (x*c + z*s, 0, -x*s + z*c)
	return Vector2(dx * c + dz * s, -dx * s + dz * c)


func _make_xform(x: float, y: float, z: float, yaw_deg: float) -> Transform:
	return Transform(Basis(Vector3.UP, deg2rad(yaw_deg)), Vector3(x, y, z))


func _on_clear_seat(seat_id: int) -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("clear_seat", {"seat_id": seat_id})
		return
	var s = _seat_dict(seat_id)
	if s.empty():
		return

	_seat_knaves_picks[seat_id] = []
	_seat_knaves_board.erase(seat_id)
	_room.root_set_knaves_pick_markers(seat_id, "", [])

	# Remove previously tracked pieces for this seat + any existing Seat N plaque
	var to_remove: Array = []
	if _seat_spawned.has(seat_id):
		for n in _seat_spawned[seat_id]:
			to_remove.append(n)
		_seat_spawned[seat_id] = []

	var plaque_ep = "Root/boards/Selector - Seat %d" % seat_id
	for n in _room.root_find_by_entry(plaque_ep):
		if not (n in to_remove):
			to_remove.append(n)

	if not to_remove.empty():
		_room.root_remove_names(to_remove)

	# Restore clean clickable Seat Selector plaque
	var bt = float(_layout.get("board_thickness", 0.28))
	var xf = _make_xform(float(s["x"]), bt * 0.5 + 0.02, float(s["z"]), float(s["yaw"]))
	var pname = _room.root_spawn_piece(plaque_ep, xf, true)
	if not pname.empty():
		_seat_spawned[seat_id] = [pname]

	if _seat_status_lbls.has(seat_id):
		_seat_status_lbls[seat_id].text = "Current: Empty (Selector Plaque)"
	if _room.has_method("root_clear_corvid_owner_if_gone"):
		_room.root_clear_corvid_owner_if_gone()
	_set_status("Cleared Seat %d." % seat_id)


func _on_reset_all_seats() -> void:
	if not _is_server():
		_relay_action("reset_all_seats", {})
		return
	for sid in [1, 2, 3, 4, 5, 6]:
		var s = _seat_dict(sid)
		if not s.empty():
			reset_seat_near(Vector3(float(s["x"]), 0.0, float(s["z"])))
		else:
			_on_clear_seat(sid)
	_set_status("Reset all 6 seats to selector plaques.")


func _on_spawn_seat_faction(seat_id: int) -> void:
	if _room == null:
		return
	var s = _seat_dict(seat_id)
	if s.empty():
		return

	var f_opt: OptionButton = _seat_faction_opts[seat_id]
	var fname: String = f_opt.get_item_text(f_opt.selected)
	if not _is_server():
		var vname = ""
		if _seat_vag_opts.has(seat_id):
			var vo: OptionButton = _seat_vag_opts[seat_id]
			vname = vo.get_item_text(vo.selected)
		var k_names: Array = []
		if _seat_knaves_opts.has(seat_id):
			for ko in _seat_knaves_opts[seat_id]:
				k_names.append(ko.get_item_text(ko.selected))
		_relay_action("spawn_seat_faction", {
			"seat_id": seat_id,
			"fname": fname,
			"vname": vname,
			"knaves": k_names,
		})
		_set_status("Requested %s spawn at Seat %d." % [fname, seat_id])
		return
	var factions: Dictionary = _layout.get("factions", {})
	if not factions.has(fname):
		return

	# Clear existing seat pieces and its selector plaque first
	var to_remove: Array = []
	if _seat_spawned.has(seat_id):
		for n in _seat_spawned[seat_id]:
			to_remove.append(n)
	var plaque_ep = "Root/boards/Selector - Seat %d" % seat_id
	for n in _room.root_find_by_entry(plaque_ep):
		if not (n in to_remove):
			to_remove.append(n)
	if not to_remove.empty():
		_room.root_remove_names(to_remove)

	var spawned: Array = []
	var sx = float(s["x"])
	var sz = float(s["z"])
	var syaw = float(s["yaw"])
	var bt = float(_layout.get("board_thickness", 0.8))
	var tt = float(_layout.get("token_thickness", 0.4))
	var fb: Dictionary = factions[fname]

	# 1. Boards (double-sided Faction Board + secondary mats — LOCKED by default!)
	for b in fb.get("boards", []):
		var off = _rot_offset(float(b["dx"]), float(b["dz"]), syaw)
		var bh = float(b.get("h", bt))
		var xf = _make_xform(sx + off.x, bh * 0.5 + 0.02, sz + off.y, syaw + float(b.get("yaw", 0.0)))
		var pn = _room.root_spawn_piece(str(b["entry_path"]), xf, true)
		if not pn.empty():
			spawned.append(pn)

	# 2. Pieces (buildings on board tracks, tokens, starting warriors — zero overlaps via extra_y; supports face_down + randomized secret Corvid Plots!)
	var spawn_pieces: Array = fb.get("pieces", [])
	if fname == "Corvid Conspiracy":
		var plot_slots: Array = []
		for p in spawn_pieces:
			if bool(p.get("face_down", false)):
				plot_slots.append([float(p["dx"]), float(p["dz"])])
		randomize()
		plot_slots.shuffle()
		var p_idx: int = 0
		var shuffled_list: Array = []
		for p in spawn_pieces:
			var cp: Dictionary = p.duplicate()
			if bool(cp.get("face_down", false)) and p_idx < plot_slots.size():
				cp["dx"] = plot_slots[p_idx][0]
				cp["dz"] = plot_slots[p_idx][1]
				p_idx += 1
			shuffled_list.append(cp)
		spawn_pieces = shuffled_list
	for p in spawn_pieces:
		var off = _rot_offset(float(p["dx"]), float(p["dz"]), syaw)
		var ph = float(p.get("h", tt))
		var extra_y = float(p.get("extra_y", 0.0))
		var base_y = (bt + 0.03) if bool(p.get("on_board", false)) else 0.03
		var xf = _make_xform(sx + off.x, base_y + ph * 0.5 + extra_y + 0.03, sz + off.y, syaw + float(p.get("yaw", 0.0)))
		if bool(p.get("face_down", false)):
			xf.basis = xf.basis * Basis(Vector3.FORWARD, PI)
		var pn = _room.root_spawn_piece(str(p["entry_path"]), xf, false)
		if not pn.empty():
			spawned.append(pn)

	# Assign Corvid Secret Plot Peek ONLY to the player whose Hand sits at this specific seat (0 = hidden from everyone if seat is empty!)
	if fname == "Corvid Conspiracy" and _room.has_method("root_assign_corvid_owner_for_seat"):
		_room.root_assign_corvid_owner_for_seat(sx, sz)
	elif _room.has_method("root_clear_corvid_owner_if_gone"):
		_room.root_clear_corvid_owner_if_gone()

	# 3. Individual Faction Cards (Leaders, Moods, Retainers, etc.)
	for c in fb.get("cards", []):
		var off = _rot_offset(float(c["dx"]), float(c["dz"]), syaw)
		var xf = _make_xform(sx + off.x, bt + 0.16, sz + off.y, syaw + float(c.get("yaw", 0.0)))
		var pn = _room.root_spawn_piece(str(c["entry_path"]), xf, false)
		if not pn.empty():
			spawned.append(pn)

	# 4. Faction Decks (Duchy Ministers, Lilypad Frog Deck, Vagabond Quests, Hundreds Side Moods)
	for dk in fb.get("decks", []):
		var off = _rot_offset(float(dk["dx"]), float(dk["dz"]), syaw)
		var fd = bool(dk.get("face_down", true))
		var xf = _make_xform(sx + off.x, bt + 0.45, sz + off.y, syaw)
		var sn = _room.root_spawn_stack(str(dk["stack_ep"]), xf, fd)
		if not sn.empty():
			spawned.append(sn)

	# 5. Upright Sculpted Warrior / Wood Supply Holders (pre-filled & type-locked to their own piece!)
	for bg in fb.get("bags", []):
		var off = _rot_offset(float(bg["dx"]), float(bg["dz"]), syaw)
		var bh = float(bg.get("h", 3.2))
		var xf = _make_xform(sx + off.x, bh * 0.5 + 0.05, sz + off.y, syaw)
		var cn = _room.root_spawn_container(str(bg["bag_ep"]), str(bg["inner_ep"]), int(bg["count"]), xf)
		if not cn.empty():
			spawned.append(cn)

	# 6. If Vagabond was selected, spawn Character Card ON the Character Card slot, Meeple & Starting Items ON the Satchel!
	var status_extra = ""
	if fname == "Vagabond":
		var v_opt: OptionButton = _seat_vag_opts[seat_id]
		var vname: String = v_opt.get_item_text(v_opt.selected)
		var vags: Dictionary = _layout.get("vagabonds", {})
		if vags.has(vname):
			var vb: Dictionary = vags[vname]
			status_extra = " (" + vname + ")"
			if not str(vb.get("card", "")).empty():
				# Dead-center inside the white Character Card frame on the Vagabond board!
				var off_c = _rot_offset(9.40, 5.40, syaw)
				var cn = _room.root_spawn_piece(str(vb["card"]), _make_xform(sx + off_c.x, bt + 0.14, sz + off_c.y, syaw), false)
				if not cn.empty():
					spawned.append(cn)
			if not str(vb.get("meeple", "")).empty():
				var off_m = _rot_offset(1.80, 1.40, syaw)
				var mh = float(vb.get("meeple_h", 2.1))
				var mn = _room.root_spawn_piece(str(vb["meeple"]), _make_xform(sx + off_m.x, bt + mh * 0.5 + 0.05, sz + off_m.y, syaw), false)
				if not mn.empty():
					spawned.append(mn)
			var items: Array = vb.get("items", [])
			for ii in range(items.size()):
				# Cleanly arranged inside the Satchel area on the Vagabond board!
				var icol = ii % 2
				var irow = int(ii / 2)
				var off_i = _rot_offset(0.4 + icol * 2.2, 3.6 + irow * 2.1, syaw)
				var iname = _room.root_spawn_piece(str(items[ii]), _make_xform(sx + off_i.x, bt + tt * 0.5 + 0.05, sz + off_i.y, syaw), false)
				if not iname.empty():
					spawned.append(iname)

	# 7. If Knaves of the Deepwood (Skunks) was selected, spawn ONLY the 3 chosen Captain meeples, their 3 cards, and their exact needed items!
	if fname == "Knaves of the Deepwood" and _seat_knaves_opts.has(seat_id):
		var k_caps: Dictionary = _layout.get("knaves_captains", {})
		var chosen_names: Array = []
		var k_opts: Array = _seat_knaves_opts[seat_id]
		var item_slot = 0
		for ci in range(k_opts.size()):
			var ko: OptionButton = k_opts[ci]
			var cname: String = ko.get_item_text(ko.selected)
			if not k_caps.has(cname):
				continue
			chosen_names.append(cname)
			var cd: Dictionary = k_caps[cname]
			# Spawn Captain Card neatly above the Knaves board
			if not str(cd.get("card", "")).empty():
				var off_cc = _rot_offset(-7.2 + ci * 7.2, -19.8, syaw)
				var cpn = _room.root_spawn_piece(str(cd["card"]), _make_xform(sx + off_cc.x, 0.22, sz + off_cc.y, syaw), false)
				if not cpn.empty():
					spawned.append(cpn)
			# Spawn Captain 3D Meeple right in front of its card (cleanly off the board!)
			if not str(cd.get("meeple", "")).empty():
				var mh = float(cd.get("meeple_h", 2.1))
				var off_cm = _rot_offset(-7.2 + ci * 7.2, -14.2, syaw)
				var mpn = _room.root_spawn_piece(str(cd["meeple"]), _make_xform(sx + off_cm.x, mh * 0.5 + 0.05, sz + off_cm.y, syaw), false)
				if not mpn.empty():
					spawned.append(mpn)
			# Spawn ONLY the 2 starting items needed for this Captain directly inside the Stash box ON the Knaves board (3x2 grid)!
			for iep in cd.get("items", []):
				var icol = item_slot % 3
				var irow = int(item_slot / 3)
				var off_ki = _rot_offset(-0.60 + icol * 2.30, 6.55 + irow * 2.15, syaw)
				var ipn = _room.root_spawn_piece(str(iep), _make_xform(sx + off_ki.x, bt + tt * 0.5 + 0.05, sz + off_ki.y, syaw), false)
				if not ipn.empty():
					spawned.append(ipn)
				item_slot += 1
		if not chosen_names.empty():
			status_extra = " (" + PoolStringArray(chosen_names).join(", ") + ")"

	_seat_spawned[seat_id] = spawned
	if _seat_status_lbls.has(seat_id):
		_seat_status_lbls[seat_id].text = "Current: " + fname + status_extra
	_set_status("Spawned %s%s at Seat %d!" % [fname, status_extra, seat_id])


func _on_rerandomize_clearings() -> void:
	if not _is_server():
		_relay_action("rerandomize_clearings", {
			"include_cm": (_clearing_markers_cb == null or _clearing_markers_cb.pressed),
			"do_rand_cm": (_randomize_clearings_cb == null or _randomize_clearings_cb.pressed),
		})
		return
	_on_select_map(_current_map_name)


func _on_select_map(mname: String) -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("select_map", {
			"mname": mname,
			"include_cm": (_clearing_markers_cb == null or _clearing_markers_cb.pressed),
			"do_rand_cm": (_randomize_clearings_cb == null or _randomize_clearings_cb.pressed),
		})
		_set_status("Requested %s Map from host." % mname)
		return
	var maps: Dictionary = _layout.get("maps", {})
	if not maps.has(mname):
		return
	_current_map_name = mname

	# Remove any previously spawned map pieces + any initial map & center-area tokens from .tc load
	var to_remove: Array = []
	for n in _map_spawned:
		to_remove.append(n)
	for n in _room.root_find_by_prefix("Root/boards/Map - "):
		if not (n in to_remove):
			to_remove.append(n)
	for n in _room.root_find_map_tokens_in_center():
		if not (n in to_remove):
			to_remove.append(n)
	if not to_remove.empty():
		_room.root_remove_names(to_remove)

	var spawned: Array = []
	var mt = float(_layout.get("map_thickness", 0.36))
	var tt = float(_layout.get("token_thickness", 0.20))
	var mb: Dictionary = maps[mname]

	# Spawn locked Map Board dead-center
	var bname = _room.root_spawn_piece(str(mb["board_ep"]), _make_xform(0.0, mt * 0.5 + 0.02, 0.0, 0.0), true)
	if not bname.empty():
		spawned.append(bname)

	var include_cm = (_clearing_markers_cb == null or _clearing_markers_cb.pressed)
	var do_rand_cm = (_randomize_clearings_cb == null or _randomize_clearings_cb.pressed)
	var items_arr: Array = mb.get("items", [])

	# Collect & optionally shuffle the 12 clearing marker suit entry paths across the 12 slots!
	var cm_eps: Array = []
	for it in items_arr:
		if bool(it.get("is_clearing_marker", false)):
			cm_eps.append(str(it["entry_path"]))
	randomize()
	if do_rand_cm and cm_eps.size() > 1:
		cm_eps.shuffle()
	var cm_idx = 0

	# Shuffle the 4 official Ruin Items (Boot, Bag, Hammer, Sword) to place underneath the 4 RUIN tiles!
	var ruin_items: Array = _layout.get("ruin_items", []).duplicate()
	if ruin_items.size() > 1:
		ruin_items.shuffle()
	var ruin_idx = 0

	for it in items_arr:
		var is_cm = bool(it.get("is_clearing_marker", false))
		var is_ruin = bool(it.get("is_ruin", false))
		var ih = float(it.get("h", tt))
		var ix = float(it["dx"])
		var iz = float(it["dz"])
		var iyaw = float(it.get("yaw", 0.0))

		if is_cm:
			if not include_cm:
				continue
			var ep = cm_eps[cm_idx] if cm_idx < cm_eps.size() else str(it["entry_path"])
			cm_idx += 1
			# Clearing markers are LOCKED by default!
			var pn = _room.root_spawn_piece(ep, _make_xform(ix, mt + ih * 0.5 + 0.03, iz, iyaw), true)
			if not pn.empty():
				spawned.append(pn)
		elif is_ruin:
			# Spawn shuffled Ruin Item flush on map underneath, and RUIN tile dead-centered cleanly on top!
			var map_top_y = mt + 0.02
			if not ruin_items.empty():
				var ri_ep = str(ruin_items[ruin_idx % ruin_items.size()])
				ruin_idx += 1
				var rpn = _room.root_spawn_piece(ri_ep, _make_xform(ix, map_top_y + tt * 0.5 + 0.005, iz, iyaw), false)
				if not rpn.empty():
					spawned.append(rpn)
			var upn = _room.root_spawn_piece(str(it["entry_path"]), _make_xform(ix, map_top_y + tt + ih * 0.5 + 0.01, iz, iyaw), false)
			if not upn.empty():
				spawned.append(upn)
		else:
			var pn = _room.root_spawn_piece(str(it["entry_path"]), _make_xform(ix, mt + ih * 0.5 + 0.04, iz, iyaw), false)
			if not pn.empty():
				spawned.append(pn)

	_map_spawned = spawned
	_set_status("Loaded %s Map (with randomized locked clearings & ruin items under ruins)!" % mname)


func _on_select_main_deck(deck_key: String) -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("select_main_deck", {"deck_key": deck_key})
		return
	var decks: Dictionary = _layout.get("decks", {})
	if not decks.has(deck_key):
		return

	var to_remove: Array = []
	for n in _deck_spawned:
		to_remove.append(n)
	# Also remove initial main deck near (42, -12) if still there
	for n in _room.root_find_near_xz(42.0, -12.0, 6.0, "Root/boards/"):
		if not (n in to_remove):
			to_remove.append(n)
	if not to_remove.empty():
		_room.root_remove_names(to_remove)

	var sn = _room.root_spawn_stack(str(decks[deck_key]), _make_xform(42.0, 0.6, -12.0, 0.0), true)
	_deck_spawned = [sn] if not sn.empty() else []
	_set_status("Swapped main deck to %s!" % deck_key)


func _on_spawn_extra_deck(deck_key: String, x: float, z: float) -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("spawn_extra_deck", {"deck_key": deck_key, "x": x, "z": z})
		return
	var decks: Dictionary = _layout.get("decks", {})
	if not decks.has(deck_key):
		return
	_room.root_spawn_stack(str(decks[deck_key]), _make_xform(x, 0.6, z, 0.0), true)
	_set_status("Spawned %s!" % deck_key)


func _on_spawn_combat_dice() -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("spawn_combat_dice", {})
		return
	var dep = str(_layout.get("combat_die_ep", "Root/dice/d12/Root Combat Die"))
	_room.root_spawn_piece(dep, _make_xform(42.0, 2.5, 4.0, 0.0), false)
	_room.root_spawn_piece(dep, _make_xform(48.0, 2.5, 4.0, 0.0), false)
	_set_status("Spawned 2 Root Combat Dice!")


func _on_spawn_landmark(idx: int) -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("spawn_landmark", {"idx": idx})
		return
	var lms: Array = _layout.get("landmarks", [])
	if idx < 0 or idx >= lms.size():
		return
	var lm = lms[idx]
	var slot = _landmark_spawned.size()
	var lx = 40.0 + (slot % 3) * 6.5
	var lz = 12.0 + int(slot / 3) * 6.5
	var lh = float(lm.get("h", 2.5))
	var pn = _room.root_spawn_piece(str(lm["entry_path"]), _make_xform(lx, lh * 0.5 + 0.08, lz, 0.0), false)
	if not pn.empty():
		_landmark_spawned.append(pn)
	_set_status("Spawned Landmark: %s!" % str(lm["name"]))


func _on_clear_landmarks() -> void:
	if not _is_server():
		_relay_action("clear_landmarks", {})
		return
	if _room != null and not _landmark_spawned.empty():
		_room.root_remove_names(_landmark_spawned)
		_landmark_spawned = []
	_set_status("Cleared spawned landmarks.")


func _on_spawn_hireling(idx: int) -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("spawn_hireling", {"idx": idx})
		return
	var hlist: Array = _layout.get("hirelings", [])
	if idx < 0 or idx >= hlist.size():
		return
	var h = hlist[idx]
	# Place Hirelings neatly to the LEFT of the Side Setup Control Board (zero overlap!)
	var slot = 0
	for n in _hireling_spawned:
		if str(n).begins_with("CARD:"):
			slot += 1
	var hx = -70.0 - (slot % 2) * 14.0
	var hz = -12.0 + int(slot / 2) * 12.5
	var pn = _room.root_spawn_piece(str(h["entry_path"]), _make_xform(hx, 0.25, hz, 0.0), false)
	if not pn.empty():
		_hireling_spawned.append("CARD:" + pn)
	# Spawn all 3D printed-face Hireling Meeples cleanly below the card (NO yellow circles!)
	var mep = str(h.get("meeple_ep", ""))
	var mcnt = int(h.get("meeple_count", 0))
	var mh = float(h.get("meeple_h", 2.25))
	if not mep.empty() and mcnt > 0:
		for mi in range(mcnt):
			var col = mi % 6
			var row = int(mi / 6)
			var mx = hx - 4.5 + col * 1.8
			var mz = hz + 4.4 + row * 1.7
			var mpn = _room.root_spawn_piece(mep, _make_xform(mx, mh * 0.5 + 0.05, mz, 0.0), false)
			if not mpn.empty():
				_hireling_spawned.append(mpn)
	_set_status("Spawned Hireling %s (+ %d 3D meeples)!" % [str(h["name"]), mcnt])


func _on_deal_random_hirelings() -> void:
	if not _is_server():
		_relay_action("deal_random_hirelings", {})
		return
	_on_clear_hirelings()
	var hlist: Array = _layout.get("hirelings", [])
	if hlist.empty():
		return
	var indices = []
	for i in range(hlist.size()):
		indices.append(i)
	randomize()
	indices.shuffle()
	var count = min(3, indices.size())
	var dealt = []
	for k in range(count):
		_on_spawn_hireling(indices[k])
		dealt.append(str(hlist[indices[k]]["name"]))
	_set_status("Dealt 3 random Hirelings (+ meeples): " + PoolStringArray(dealt).join(", "))


func _on_clear_hirelings() -> void:
	if not _is_server():
		_relay_action("clear_hirelings", {})
		return
	if _room != null and not _hireling_spawned.empty():
		var raw_names: Array = []
		for n in _hireling_spawned:
			var s = str(n)
			if s.begins_with("CARD:"):
				raw_names.append(s.substr(5))
			else:
				raw_names.append(s)
		_room.root_remove_names(raw_names)
		_hireling_spawned = []
	_set_status("Cleared spawned Hirelings and meeples.")

func _is_server() -> bool:
	return _room != null and _room.is_inside_tree() and ((not _room.get_tree().has_network_peer()) or _room.get_tree().is_network_server())

func _relay_action(action: String, payload: Dictionary = {}) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_selector_action"):
			gui.send_selector_action("root", action, payload)

func _relay_3d_click(entry_path: String, u: float, v: float, board_pos: Vector3) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_3d_selector_click"):
			gui.send_3d_selector_click(entry_path, u, v, board_pos)

func srv_execute_action(action: String, payload: Dictionary) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	match action:
		"clear_seat":
			_on_clear_seat(int(payload.get("seat_id", 1)))
		"reset_all_seats":
			_on_reset_all_seats()
		"spawn_seat_faction":
			var sid = int(payload.get("seat_id", 1))
			var fname = str(payload.get("fname", ""))
			var vname = str(payload.get("vname", ""))
			_select_faction_in_dropdown(sid, fname)
			if not vname.empty() and _seat_vag_opts.has(sid):
				var vo: OptionButton = _seat_vag_opts[sid]
				for i in range(vo.get_item_count()):
					if vo.get_item_text(i) == vname:
						vo.select(i)
						break
			var knaves = payload.get("knaves", [])
			if knaves is Array and _seat_knaves_opts.has(sid):
				var k_opts: Array = _seat_knaves_opts[sid]
				for ci in range(min(knaves.size(), k_opts.size())):
					var ko: OptionButton = k_opts[ci]
					for oi in range(ko.get_item_count()):
						if ko.get_item_text(oi) == str(knaves[ci]):
							ko.select(oi)
							break
			_on_spawn_seat_faction(sid)
		"rerandomize_clearings":
			if _clearing_markers_cb != null and payload.has("include_cm"):
				_clearing_markers_cb.pressed = bool(payload["include_cm"])
			if _randomize_clearings_cb != null and payload.has("do_rand_cm"):
				_randomize_clearings_cb.pressed = bool(payload["do_rand_cm"])
			_on_rerandomize_clearings()
		"select_map":
			if _clearing_markers_cb != null and payload.has("include_cm"):
				_clearing_markers_cb.pressed = bool(payload["include_cm"])
			if _randomize_clearings_cb != null and payload.has("do_rand_cm"):
				_randomize_clearings_cb.pressed = bool(payload["do_rand_cm"])
			_on_select_map(str(payload.get("mname", "Autumn")))
		"select_main_deck":
			_on_select_main_deck(str(payload.get("deck_key", "")))
		"spawn_extra_deck":
			_on_spawn_extra_deck(str(payload.get("deck_key", "")), float(payload.get("x", 42.0)), float(payload.get("z", -12.0)))
		"spawn_combat_dice":
			_on_spawn_combat_dice()
		"spawn_landmark":
			_on_spawn_landmark(int(payload.get("idx", 0)))
		"clear_landmarks":
			_on_clear_landmarks()
		"spawn_hireling":
			_on_spawn_hireling(int(payload.get("idx", 0)))
		"deal_random_hirelings":
			_on_deal_random_hirelings()
		"clear_hirelings":
			_on_clear_hirelings()
