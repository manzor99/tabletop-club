extends WindowDialog

# Here to Slay interactive Setup, Expansion & Party Leader Selector for Tabletop Club v0.1.5 (Godot 3.6.3)

var _room = null
var _layout: Dictionary = {}
var _tabs: TabContainer = null
var _status_label: Label = null
var _ui_built: bool = false

# Setup & Expansion state
var _player_count: int = 6
var _player_count_opt: OptionButton = null
var _exp_cbs: Dictionary = {}         # exp_key -> CheckBox
var _merge_exp_cb: CheckBox = null

# Per-seat controls & tracking
var _seats_box: VBoxContainer = null
var _seat_rows: Dictionary = {}       # seat_id -> PanelContainer
var _seat_opts: Dictionary = {}       # seat_id -> OptionButton
var _seat_status: Dictionary = {}     # seat_id -> Label
var _seat_leader_map: Dictionary = {} # seat_id -> Array of leader dicts currently in its OptionButton
var _seat_spawned: Dictionary = {}    # seat_id -> Array of spawned piece names
var _seat_plaques: Dictionary = {}    # seat_id -> String piece name of Selector - Seat N

# Deck & expansion tracked piece names
var _deck_spawned: Array = []
var _exp_spawned: Array = []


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
	if _layout.empty() and not _is_server():
		_request_layout_from_server()
	elif _seat_rows.empty() and not _layout.empty():
		_rebuild_seat_rows()
	_refresh_seat_visibility_and_leaders()
	if _tabs != null and initial_tab >= 0 and initial_tab < _tabs.get_tab_count():
		_tabs.current_tab = initial_tab
	if _layout.empty() and not _is_server():
		_set_status("Syncing Party Leaders from host...")
	elif focus_seat > 0:
		_set_status("Select a Party Leader for Seat %d (spawns matching Class Player Mat!)." % focus_seat)
	popup_centered(Vector2(780, 560))


func get_client_layout_payload() -> Dictionary:
	if _layout.empty():
		_load_layout()
	return {
		"seats": _layout.get("seats", []),
		"leaders": _layout.get("leaders", []),
		"seat_plaque_buttons": _layout.get("seat_plaque_buttons", []),
	}


func apply_synced_layout(data: Dictionary) -> void:
	if not (data is Dictionary) or data.empty():
		return
	if _layout.empty():
		_layout = data.duplicate(true)
	else:
		for k in data.keys():
			if not _layout.has(k):
				_layout[k] = data[k]
	if _ui_built and _seat_rows.empty():
		_rebuild_seat_rows()
	_refresh_seat_visibility_and_leaders()
	_set_status("Ready — pick a Party Leader for your seat!")


func _hit_button(btns: Array, u: float, v: float) -> Dictionary:
	for b in btns:
		if u >= float(b["u0"]) and u <= float(b["u1"]) and v >= float(b["v0"]) and v <= float(b["v1"]):
			return b
	return {}


func _find_leader_by_name(lname: String) -> Dictionary:
	for ld in _layout.get("leaders", []):
		if str(ld.get("name", "")) == lname:
			return ld
	return {}


func handle_3d_board_click(entry_path: String, u: float, v: float, _board_pos: Vector3, from_remote_client: bool = false, remote_sender_id: int = 0) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	if entry_path == "HereToSlay/boards/Selector - Setup and Expansions":
		if not from_remote_client:
			open_dialog(0, 0)
	elif entry_path.begins_with("HereToSlay/boards/Selector - Seat "):
		var num_str: String = entry_path.substr("HereToSlay/boards/Selector - Seat ".length()).strip_edges()
		var sid: int = int(num_str) if num_str.is_valid_integer() else 1
		if not _is_server():
			# Header band (top 13.5% of plaque) opens the full Party Leader dialog locally
			if v < 0.135:
				open_dialog(1, sid)
				return
			# Otherwise relay 3D seat portrait clicks directly to the host (clients may not have local hts_layout.json!)
			var cbtn: Dictionary = _hit_button(_layout.get("seat_plaque_buttons", []), u, v)
			if _layout.empty() or (not cbtn.empty() and str(cbtn.get("action", "")) == "leader"):
				_relay_3d_click(entry_path, u, v, _board_pos)
				return
			open_dialog(1, sid)
			return
		var btn: Dictionary = _hit_button(_layout.get("seat_plaque_buttons", []), u, v)
		if not btn.empty() and str(btn.get("action", "")) == "leader":
			var ld: Dictionary = _find_leader_by_name(str(btn.get("value", "")))
			if not ld.empty():
				_spawn_seat_leader(sid, ld)
				return
		if not from_remote_client:
			open_dialog(1, sid)
		elif remote_sender_id > 1 and has_meta("_game_ui"):
			var gui = get_meta("_game_ui")
			if gui != null and gui.has_method("send_open_hts_dialog_to_client"):
				gui.send_open_hts_dialog_to_client(remote_sender_id, 1, sid)


func reset_seat_near(board_pos: Vector3) -> void:
	if _layout.empty():
		_load_layout()
	var best_sid: int = 0
	var best_d2: float = 1e18
	for s in _layout.get("seats", []):
		var dx: float = float(s["x"]) - board_pos.x
		var dz: float = float(s["z"]) - board_pos.z
		var d2: float = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_sid = int(s["id"])
	if best_sid > 0 and best_d2 < 900.0:
		_reset_seat(best_sid, true)
		_set_status("Reset Seat %d back to Party Leader Selector." % best_sid)


func _load_layout() -> void:
	var candidates = [
		ProjectSettings.globalize_path("res://../assets/HereToSlay/hts_layout.json"),
		OS.get_executable_path().get_base_dir() + "/assets/HereToSlay/hts_layout.json",
		OS.get_user_data_dir() + "/assets/HereToSlay/hts_layout.json",
		"assets/HereToSlay/hts_layout.json",
		OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS) + "/TabletopClub/assets/HereToSlay/hts_layout.json",
		OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP) + "/TabletopClub/assets/HereToSlay/hts_layout.json",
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
	window_title = "Here to Slay — Expansions, Player Count & Party Leader Selector"
	resizable = true
	rect_min_size = Vector2(740, 520)

	var root_vbox = VBoxContainer.new()
	root_vbox.anchor_right = 1.0
	root_vbox.anchor_bottom = 1.0
	root_vbox.margin_left = 12
	root_vbox.margin_top = 8
	root_vbox.margin_right = -12
	root_vbox.margin_bottom = -10
	add_child(root_vbox)

	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tabs)

	# ---------------- TAB 1: Expansions & Setup ----------------
	var tab1 = VBoxContainer.new()
	tab1.name = "Expansions & Setup"
	tab1.add_constant_override("separation", 10)
	_tabs.add_child(tab1)

	# Player count row
	var pc_row = HBoxContainer.new()
	pc_row.add_constant_override("separation", 10)
	tab1.add_child(pc_row)
	var pc_lbl = Label.new()
	pc_lbl.text = "Number of Player Seats (reduces table clutter):"
	pc_row.add_child(pc_lbl)
	_player_count_opt = OptionButton.new()
	for n in [2, 3, 4, 5, 6]:
		_player_count_opt.add_item("%d Players" % n, n)
	_player_count_opt.select(4) # default 6 players
	_player_count_opt.connect("item_selected", self, "_on_player_count_changed")
	pc_row.add_child(_player_count_opt)

	var sep1 = HSeparator.new()
	tab1.add_child(sep1)

	var exp_hdr = Label.new()
	exp_hdr.text = "Select Expansions to Include:"
	tab1.add_child(exp_hdr)

	var exp_defs = [
		["wd",    "Warriors & Druids Expansion  (+33 Main, +2 Monsters, +2 Leaders: Warrior & Druid)"],
		["bn",    "Berserkers & Necromancers Expansion  (+31 Main, +2 Monsters, +2 Leaders: Berserker & Necromancer)"],
		["ds",    "Dragon Sorcerer Expansion  (+14 Main, +1 Monster, +1 Leader: The Fearless Flame [Sorcerer])"],
		["me",    "Monster Expansion  (+13 Extra Monsters)"],
		["promo", "Exclusive & Dual-Class Party Leaders  (+7 Promo Leaders)"],
		["bq",    "Banner Quest Expansion  (+22 Main, +Boosters, +2 Monsters, 11 Banners, Class Tokens & Rules)"],
		["hs",    "Here to Sleigh Expansion  (+20 Main, 22 Gift Deck, 6 Checklists, 4 Overlays & Markers)"],
	]
	for ed in exp_defs:
		var cb = CheckBox.new()
		cb.text = ed[1]
		cb.pressed = false
		cb.connect("toggled", self, "_on_expansion_toggled")
		tab1.add_child(cb)
		_exp_cbs[ed[0]] = cb

	var sep2 = HSeparator.new()
	tab1.add_child(sep2)

	_merge_exp_cb = CheckBox.new()
	_merge_exp_cb.text = "Shuffle selected expansion Main & Monster cards directly into the Center Decks (uncheck to place them on side trays)"
	_merge_exp_cb.pressed = true
	tab1.add_child(_merge_exp_cb)

	var btn_row1 = HBoxContainer.new()
	btn_row1.add_constant_override("separation", 12)
	tab1.add_child(btn_row1)

	var apply_btn = Button.new()
	apply_btn.text = "Apply Setup & Shuffle Decks (No Monsters Out)"
	apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_btn.connect("pressed", self, "_on_apply_setup")
	btn_row1.add_child(apply_btn)

	var all_exp_btn = Button.new()
	all_exp_btn.text = "Select All Expansions"
	all_exp_btn.connect("pressed", self, "_on_toggle_all_expansions", [true])
	btn_row1.add_child(all_exp_btn)

	var base_only_btn = Button.new()
	base_only_btn.text = "Base Game Only"
	base_only_btn.connect("pressed", self, "_on_toggle_all_expansions", [false])
	btn_row1.add_child(base_only_btn)

	# ---------------- TAB 2: Seats & Party Leaders ----------------
	var tab2 = VBoxContainer.new()
	tab2.name = "Players & Party Leaders"
	tab2.add_constant_override("separation", 8)
	_tabs.add_child(tab2)

	var p_hdr = Label.new()
	p_hdr.text = "Pick a Party Leader for each active seat — spawns the Leader card + its matching Class Player Mat + Rules Card + Dice!"
	p_hdr.autowrap = true
	tab2.add_child(p_hdr)

	var sc = ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab2.add_child(sc)

	_seats_box = VBoxContainer.new()
	_seats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seats_box.add_constant_override("separation", 6)
	sc.add_child(_seats_box)

	_rebuild_seat_rows()

	var btn_row2 = HBoxContainer.new()
	btn_row2.add_constant_override("separation", 10)
	tab2.add_child(btn_row2)

	var deal_all_btn = Button.new()
	deal_all_btn.text = "Deal Random Unique Leaders & Matching Mats to All Active Seats"
	deal_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deal_all_btn.connect("pressed", self, "_on_deal_random_all_seats")
	btn_row2.add_child(deal_all_btn)

	var reset_all_btn = Button.new()
	reset_all_btn.text = "Reset All Seats"
	reset_all_btn.connect("pressed", self, "_on_reset_all_seats")
	btn_row2.add_child(reset_all_btn)

	# Status bar
	_status_label = Label.new()
	_status_label.text = "Ready — configure Player Count & Expansions, then pick Party Leaders!"
	root_vbox.add_child(_status_label)

	_refresh_seat_visibility_and_leaders()


func _rebuild_seat_rows() -> void:
	if _seats_box == null:
		return
	for ch in _seats_box.get_children():
		_seats_box.remove_child(ch)
		ch.queue_free()
	_seat_rows.clear()
	_seat_opts.clear()
	_seat_status.clear()
	_seat_leader_map.clear()
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		var panel = PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_seats_box.add_child(panel)
		_seat_rows[sid] = panel

		var hb = HBoxContainer.new()
		hb.add_constant_override("separation", 8)
		panel.add_child(hb)

		var lbl = Label.new()
		lbl.text = str(s["label"])
		lbl.rect_min_size = Vector2(165, 0)
		hb.add_child(lbl)

		var opt = OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(opt)
		_seat_opts[sid] = opt

		var spawn_btn = Button.new()
		spawn_btn.text = "Spawn Mat & Leader"
		spawn_btn.connect("pressed", self, "_on_spawn_seat_clicked", [sid])
		hb.add_child(spawn_btn)

		var rnd_btn = Button.new()
		rnd_btn.text = "Random"
		rnd_btn.connect("pressed", self, "_on_random_seat_clicked", [sid])
		hb.add_child(rnd_btn)

		var clr_btn = Button.new()
		clr_btn.text = "Reset"
		clr_btn.connect("pressed", self, "_on_reset_seat_clicked", [sid])
		hb.add_child(clr_btn)

		var st_lbl = Label.new()
		st_lbl.text = ""
		st_lbl.rect_min_size = Vector2(70, 0)
		hb.add_child(st_lbl)
		_seat_status[sid] = st_lbl


func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func _is_exp_on(key: String) -> bool:
	return _exp_cbs.has(key) and _exp_cbs[key].pressed


func _get_available_leaders() -> Array:
	var res: Array = []
	for ld in _layout.get("leaders", []):
		var src: String = str(ld.get("source", "base"))
		if src == "base" or _is_exp_on(src):
			res.append(ld)
	return res


func _refresh_seat_visibility_and_leaders() -> void:
	var avail: Array = _get_available_leaders()
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		if _seat_rows.has(sid):
			_seat_rows[sid].visible = (sid <= _player_count)
		if _seat_opts.has(sid):
			var opt: OptionButton = _seat_opts[sid]
			var prev_name: String = ""
			if opt.selected >= 0 and opt.selected < opt.get_item_count():
				prev_name = opt.get_item_text(opt.selected)
			opt.clear()
			_seat_leader_map[sid] = avail
			var keep_idx: int = 0
			for i in range(avail.size()):
				var nm: String = str(avail[i]["name"])
				opt.add_item(nm, i)
				if nm == prev_name:
					keep_idx = i
			if avail.size() > 0:
				opt.select(keep_idx)


func _on_player_count_changed(idx: int) -> void:
	_player_count = _player_count_opt.get_item_id(idx)
	_refresh_seat_visibility_and_leaders()
	_sync_active_seat_plaques()
	_set_status("Set table to %d player seats." % _player_count)


func _on_expansion_toggled(_pressed: bool) -> void:
	_refresh_seat_visibility_and_leaders()


func _on_toggle_all_expansions(enable: bool) -> void:
	for k in _exp_cbs.keys():
		_exp_cbs[k].pressed = enable
	_refresh_seat_visibility_and_leaders()
	_set_status("Selected all expansions — click Apply Setup to update decks!" if enable else "Reset to Base Game only — click Apply Setup to update decks!")


func _make_xform(x: float, y: float, z: float, yaw_deg: float = 0.0, flip_z: bool = false) -> Transform:
	var b: Basis = Basis(Vector3.UP, deg2rad(yaw_deg))
	if flip_z:
		b = b * Basis(Vector3.FORWARD, PI)
	return Transform(b, Vector3(x, y, z))


func _get_seat_info(sid: int) -> Dictionary:
	for s in _layout.get("seats", []):
		if int(s["id"]) == sid:
			return s
	return {}


func _clear_seat_area(sid: int) -> void:
	if _room == null:
		return
	var to_rm: Array = []
	if _seat_spawned.has(sid):
		for n in _seat_spawned[sid]:
			to_rm.append(n)
		_seat_spawned[sid] = []
	if _seat_plaques.has(sid) and not str(_seat_plaques[sid]).empty():
		to_rm.append(_seat_plaques[sid])
		_seat_plaques[sid] = ""
	# Also sweep any preexisting plaque/mat/cards in this seat box (e.g. loaded from .tc!)
	var s = _get_seat_info(sid)
	if not s.empty():
		var sx: float = float(s["x"])
		var sz: float = float(s["z"])
		var plaque_ep: String = "HereToSlay/boards/Selector - Seat %d" % sid
		for nm in _room.root_find_by_entry(plaque_ep):
			if not (nm in to_rm):
				to_rm.append(nm)
		for nm in _room.root_find_in_seat_box(sx, sz, 25.0, 20.0):
			if not (nm in to_rm):
				to_rm.append(nm)
	if not to_rm.empty():
		_room.root_remove_names(to_rm)


func _reset_seat(sid: int, respawn_plaque: bool) -> void:
	_clear_seat_area(sid)
	if _seat_status.has(sid):
		_seat_status[sid].text = ""
	if respawn_plaque and sid <= _player_count and _room != null:
		var s = _get_seat_info(sid)
		if not s.empty():
			var plaque_ep: String = "HereToSlay/boards/Selector - Seat %d" % sid
			var pnm = _room.root_spawn_piece(plaque_ep, _make_xform(float(s["x"]), 0.14, float(s["z"]), float(s["yaw"])), true)
			_seat_plaques[sid] = pnm


func _sync_active_seat_plaques() -> void:
	if _room == null:
		return
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		if sid > _player_count:
			_clear_seat_area(sid)
			if _seat_status.has(sid):
				_seat_status[sid].text = ""
		else:
			# Ensure active seat has either a spawned player mat OR a selector plaque
			var has_mat: bool = (_seat_spawned.has(sid) and not _seat_spawned[sid].empty())
			var plaque_ep: String = "HereToSlay/boards/Selector - Seat %d" % sid
			var existing_plaques: Array = _room.root_find_by_entry(plaque_ep)
			if not has_mat and existing_plaques.empty():
				var pnm = _room.root_spawn_piece(plaque_ep, _make_xform(float(s["x"]), 0.14, float(s["z"]), float(s["yaw"])), true)
				_seat_plaques[sid] = pnm


func _spawn_seat_leader(sid: int, leader_dict: Dictionary) -> void:
	if _room == null or leader_dict.empty():
		return
	var s = _get_seat_info(sid)
	if s.empty():
		return
	_clear_seat_area(sid)

	var sx: float = float(s["x"])
	var sz: float = float(s["z"])
	var syaw: float = float(s["yaw"])
	var z_in: float = -1.0 if sz > 0.0 else 1.0
	var x_dir: float = 1.0 if syaw == 0.0 else -1.0
	var mat_top: float = float(_layout.get("mat_top", 0.28))

	var spawned: Array = []

	# 1. Matching Class Player Mat (locked!)
	var mat_ep: String = str(leader_dict["mat"])
	var mnm = _room.root_spawn_piece(mat_ep, _make_xform(sx, 0.14, sz, syaw), true)
	if not mnm.empty():
		spawned.append(mnm)

	# 2. Matching Party Leader Card (placed face-up cleanly on the top-left slot of their Player Mat!)
	var card_ep: String = str(leader_dict["card"])
	var lx: float = sx - x_dir * 18.8
	var lz: float = sz - z_in * 5.3
	var cnm = _room.root_spawn_piece(card_ep, _make_xform(lx, mat_top + 0.08, lz, syaw), false)
	if not cnm.empty():
		spawned.append(cnm)

	# 3. Rules Reference Card + 2 colored d6 dice right beside the mat's inner edge!
	var rules_ep: String = str(_layout.get("rules_card", ""))
	if not rules_ep.empty():
		var rnm = _room.root_spawn_piece(rules_ep, _make_xform(sx - 18.5, 0.08, sz + z_in * 16.2, syaw), false)
		if not rnm.empty():
			spawned.append(rnm)
	var dice_ep: String = str(s.get("dice", "TabletopClub/dice/d6/d6 (White)"))
	var d1 = _room.root_spawn_piece(dice_ep, _make_xform(sx - 11.2, 1.05, sz + z_in * 16.2, 0.0), false)
	var d2 = _room.root_spawn_piece(dice_ep, _make_xform(sx - 8.0, 1.05, sz + z_in * 16.2, 0.0), false)
	if not d1.empty(): spawned.append(d1)
	if not d2.empty(): spawned.append(d2)

	_seat_spawned[sid] = spawned
	if _seat_status.has(sid):
		_seat_status[sid].text = "Ready"
	_set_status("Seat %d spawned: %s with matching %s!" % [sid, str(leader_dict["name"]), mat_ep.get_file()])


func _on_spawn_seat_clicked(sid: int) -> void:
	var opt: OptionButton = _seat_opts.get(sid, null)
	var lst: Array = _seat_leader_map.get(sid, [])
	if opt == null or lst.empty():
		return
	var idx: int = clamp(opt.selected, 0, lst.size() - 1)
	if not _is_server():
		_relay_action("spawn_seat_leader", {"sid": sid, "leader_name": str(lst[idx].get("name", ""))})
		_set_status("Requested leader spawn for Seat %d." % sid)
		return
	_spawn_seat_leader(sid, lst[idx])


func _on_random_seat_clicked(sid: int) -> void:
	if not _is_server():
		_relay_action("random_seat", {"sid": sid})
		_set_status("Requested random leader for Seat %d." % sid)
		return
	var lst: Array = _seat_leader_map.get(sid, [])
	if lst.empty():
		return
	randomize()
	var idx: int = randi() % lst.size()
	if _seat_opts.has(sid):
		_seat_opts[sid].select(idx)
	_spawn_seat_leader(sid, lst[idx])


func _on_reset_seat_clicked(sid: int) -> void:
	if not _is_server():
		_relay_action("reset_seat", {"sid": sid})
		_set_status("Requested reset for Seat %d." % sid)
		return
	_reset_seat(sid, true)
	_set_status("Reset Seat %d back to Leader Selector." % sid)


func _on_deal_random_all_seats() -> void:
	if not _is_server():
		_relay_action("deal_random_all", {"player_count": _player_count})
		_set_status("Requested random leaders for all seats.")
		return
	var avail: Array = _get_available_leaders().duplicate()
	if avail.empty():
		return
	randomize()
	avail.shuffle()
	for sid in range(1, _player_count + 1):
		var ld: Dictionary = avail[(sid - 1) % avail.size()]
		var full_lst: Array = _seat_leader_map.get(sid, [])
		for i in range(full_lst.size()):
			if str(full_lst[i]["name"]) == str(ld["name"]):
				_seat_opts[sid].select(i)
				break
		_spawn_seat_leader(sid, ld)
	_set_status("Dealt %d random unique Party Leaders with matching Class Mats!" % _player_count)


func _on_reset_all_seats() -> void:
	if not _is_server():
		_relay_action("reset_all_seats", {"player_count": _player_count})
		_set_status("Requested reset for all seats.")
		return
	for sid in range(1, 7):
		_reset_seat(sid, sid <= _player_count)
	_set_status("Reset all %d active seats." % _player_count)


func _clear_decks_and_expansions() -> void:
	if _room == null:
		return
	var to_rm: Array = []
	for n in _deck_spawned:
		to_rm.append(n)
	for n in _exp_spawned:
		to_rm.append(n)
	_deck_spawned = []
	_exp_spawned = []
	# Also clear any pre-loaded decks on Center Playmat or expansion trays/tokens on wings
	for ep_prefix in [
		"HereToSlay/boards/Zone - ",
		"HereToSlay/boards/Banner Quest Rules",
		"HereToSlay/pieces/",
	]:
		for nm in _room.root_find_by_prefix(ep_prefix):
			if not (nm in to_rm):
				to_rm.append(nm)
	# Clear any cards/stacks sitting on Center Playmat (x in [-25..25], z in [-9.5..9.5])
	for nm in _room.root_find_in_seat_box(0.0, 0.0, 26.0, 10.0):
		var nd = _room.get_node_or_null("Pieces/" + str(nm))
		if nd != null and nd is Piece:
			var ep: String = str(nd.piece_entry.get("entry_path", ""))
			if ep != "HereToSlay/boards/Center Playmat":
				if not (nm in to_rm):
					to_rm.append(nm)
	if not to_rm.empty():
		_room.root_remove_names(to_rm)


func _on_apply_setup() -> void:
	if _room == null or (_is_server() and _layout.empty()):
		return
	if not _is_server():
		var exp_map: Dictionary = {}
		for k in _exp_cbs.keys():
			exp_map[k] = _exp_cbs[k].pressed
		_relay_action("apply_setup", {
			"player_count": _player_count,
			"merge_exp": (_merge_exp_cb != null and _merge_exp_cb.pressed),
			"expansions": exp_map,
		})
		_set_status("Setup request sent to host!")
		hide()
		return
	_clear_decks_and_expansions()
	_sync_active_seat_plaques()

	var decks: Dictionary = _layout.get("decks", {})
	var center_top: float = float(_layout.get("center_playmat_top", 0.32))
	var zone_top: float = float(_layout.get("zone_top", 0.24))
	var merge_in: bool = (_merge_exp_cb != null and _merge_exp_cb.pressed)

	var main_cards: Array = decks.get("base_main", []).duplicate()
	var mon_cards: Array = decks.get("base_monsters", []).duplicate()

	var wd_on: bool = _is_exp_on("wd")
	var bn_on: bool = _is_exp_on("bn")
	var ds_on: bool = _is_exp_on("ds")
	var me_on: bool = _is_exp_on("me")
	var bq_on: bool = _is_exp_on("bq")
	var hs_on: bool = _is_exp_on("hs")

	if merge_in:
		if wd_on:
			main_cards += decks.get("wd_main", [])
			mon_cards += decks.get("wd_monsters", [])
		if bn_on:
			main_cards += decks.get("bn_main", [])
			mon_cards += decks.get("bn_monsters", [])
		if ds_on:
			main_cards += decks.get("ds_main", [])
			mon_cards += decks.get("ds_monsters", [])
		if me_on:
			mon_cards += decks.get("me_monsters", [])
		if bq_on:
			main_cards += decks.get("bq_main", [])
			if wd_on:
				main_cards += decks.get("bq_wd_booster", [])
			if bn_on:
				main_cards += decks.get("bq_bn_booster", [])
			mon_cards += decks.get("bq_monsters", [])
		if hs_on:
			main_cards += decks.get("hs_main", [])
	else:
		# Spawn selected expansion decks neatly on labeled trays off to the left side!
		if wd_on:
			_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Zone - Warriors and Druids", _make_xform(-50.0, 0.12, -16.0), true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("wd_main", []), _make_xform(-58.0, zone_top, -14.5), true, true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("wd_monsters", []), _make_xform(-44.0, zone_top, -14.5), true, true))
		if bn_on:
			_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Zone - Berserkers and Necromancers", _make_xform(-88.0, 0.12, -16.0), true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bn_main", []), _make_xform(-96.0, zone_top, -14.5), true, true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bn_monsters", []), _make_xform(-82.0, zone_top, -14.5), true, true))
		if ds_on:
			_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Zone - Dragon Sorcerer", _make_xform(-50.0, 0.12, 16.0), true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("ds_main", []), _make_xform(-58.0, zone_top, 17.5), true, true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("ds_monsters", []), _make_xform(-44.0, zone_top, 17.5), true, true))
		if me_on:
			_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Zone - Monster Expansion", _make_xform(-88.0, 0.12, 16.0), true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("me_monsters", []), _make_xform(-88.0, zone_top, 17.5), true, true))

	# Spawn shuffled Center Main Deck (landscape on top-right slot) & shuffled Monster Deck (slot 4, NO monsters dealt out!)
	var main_sn = _room.hts_spawn_card_stack(main_cards, _make_xform(18.75, center_top, -3.70, 90.0), true, true)
	var mon_sn = _room.hts_spawn_card_stack(mon_cards, _make_xform(7.50, center_top, 0.0, 0.0), true, true)
	if not main_sn.empty(): _deck_spawned.append(main_sn)
	if not mon_sn.empty(): _deck_spawned.append(mon_sn)

	# Special Expansion Components on Right Wing (ONLY if selected!)
	if bq_on:
		var zx: float = 62.0
		var zz: float = -16.5
		_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Zone - Banner Quest", _make_xform(zx, 0.12, zz), true))
		_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Banner Quest Rules", _make_xform(99.0, 0.12, zz), true))
		if not merge_in:
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bq_main", []), _make_xform(zx - 19.5, zone_top, zz - 2.5), true, true))
			if wd_on:
				_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bq_wd_booster", []), _make_xform(zx - 11.5, zone_top, zz - 2.5), true, true))
			if bn_on:
				_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bq_bn_booster", []), _make_xform(zx - 3.5, zone_top, zz - 2.5), true, true))
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bq_monsters", []), _make_xform(zx + 16.5, zone_top, zz - 1.0), true, true))
		_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("bq_banners", []), _make_xform(zx + 6.5, zone_top, zz - 1.0), false, false))
		for i in range(10):
			var ci: int = i % 5
			var ri: int = int(i / 5)
			var tx: float = (zx - 20.0) + ci * 3.8
			var tz: float = (zz + 6.2) + ri * 3.4
			for k in range(4):
				_exp_spawned.append(_room.root_spawn_piece("HereToSlay/pieces/Banner Class Token %d" % (i + 1), _make_xform(tx, zone_top + 0.14 + k * 0.285 + 0.004, tz), false))

	if hs_on:
		var zx2: float = 62.0
		var zz2: float = 16.5
		_exp_spawned.append(_room.root_spawn_piece("HereToSlay/boards/Zone - Here to Sleigh", _make_xform(zx2, 0.12, zz2), true))
		if not merge_in:
			_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("hs_main", []), _make_xform(zx2 - 19.0, zone_top, zz2 - 1.5), true, true))
		_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("hs_gifts", []), _make_xform(zx2 - 10.5, zone_top, zz2 - 1.5), true, true))
		_exp_spawned.append(_room.hts_spawn_card_stack(decks.get("hs_checklists", []), _make_xform(zx2 - 2.0, zone_top, zz2 - 1.5), false, false))
		for i in range(4):
			var ox: float = (zx2 + 7.0) + (i % 2) * 8.2
			var ok: int = int(i / 2)
			_exp_spawned.append(_room.root_spawn_piece("HereToSlay/pieces/Sleigh Overlay %d" % (i + 1), _make_xform(ox, zone_top + 0.12 + ok * 0.245 + 0.004, zz2 - 1.0), false))
		for s_idx in range(6):
			var cx: float = (zx2 - 20.0) + s_idx * 3.2
			for k in range(5):
				_exp_spawned.append(_room.root_spawn_piece("HereToSlay/pieces/Sleigh Check Marker", _make_xform(cx, zone_top + 0.12 + k * 0.245 + 0.004, zz2 + 8.5), false))

	_refresh_seat_visibility_and_leaders()
	_set_status("Setup applied! Shuffled Main Deck (%d cards) & Monster Deck (%d cards, 0 dealt) for %d players." % [main_cards.size(), mon_cards.size(), _player_count])

func _is_server() -> bool:
	return _room != null and _room.is_inside_tree() and ((not _room.get_tree().has_network_peer()) or _room.get_tree().is_network_server())

func _relay_action(action: String, payload: Dictionary = {}) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_selector_action"):
			gui.send_selector_action("hts", action, payload)

func _relay_3d_click(entry_path: String, u: float, v: float, board_pos: Vector3) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_3d_selector_click"):
			gui.send_3d_selector_click(entry_path, u, v, board_pos)

func _request_layout_from_server() -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("request_selector_layout_from_server"):
			gui.request_selector_layout_from_server("hts")

func srv_execute_action(action: String, payload: Dictionary) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	match action:
		"spawn_seat_leader":
			var ld: Dictionary = _find_leader_by_name(str(payload.get("leader_name", "")))
			if not ld.empty():
				_spawn_seat_leader(int(payload.get("sid", 1)), ld)
		"random_seat":
			_on_random_seat_clicked(int(payload.get("sid", 1)))
		"reset_seat":
			_on_reset_seat_clicked(int(payload.get("sid", 1)))
		"deal_random_all":
			if payload.has("player_count"):
				_player_count = int(clamp(int(payload["player_count"]), 2, 6))
			_on_deal_random_all_seats()
		"reset_all_seats":
			if payload.has("player_count"):
				_player_count = int(clamp(int(payload["player_count"]), 2, 6))
			_on_reset_all_seats()
		"apply_setup":
			if payload.has("player_count"):
				_player_count = int(clamp(int(payload["player_count"]), 2, 6))
				if _player_count_opt != null:
					for i in range(_player_count_opt.get_item_count()):
						if _player_count_opt.get_item_id(i) == _player_count:
							_player_count_opt.select(i)
							break
			if _merge_exp_cb != null and payload.has("merge_exp"):
				_merge_exp_cb.pressed = bool(payload["merge_exp"])
			var emap = payload.get("expansions", {})
			if emap is Dictionary:
				for k in emap.keys():
					if _exp_cbs.has(k):
						_exp_cbs[k].pressed = bool(emap[k])
			_refresh_seat_visibility_and_leaders()
			_on_apply_setup()
