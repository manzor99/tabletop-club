extends WindowDialog

# Ark Nova interactive Expansions, Player Count & Zoo Map Selector for Tabletop Club v0.1.5 (Godot 3.6.3)

var _room = null
var _layout: Dictionary = {}
var _ui_built: bool = false
var _tabs: TabContainer = null
var _status_lbl: Label = null

# Expansion & Player Count controls
var _player_count: int = 4
var _pc_opt: OptionButton = null
var _cb_mw: CheckBox = null
var _cb_mp1: CheckBox = null
var _cb_mp2: CheckBox = null
var _cb_promo: CheckBox = null

# Seat UI & spawned object tracking
var _seat_rows: Dictionary = {}       # sid (1..4) -> PanelContainer
var _seat_opts: Dictionary = {}       # sid (1..4) -> OptionButton
var _seat_map_list: Dictionary = {}   # sid (1..4) -> Array of map dicts currently shown
var _seat_status: Dictionary = {}     # sid (1..4) -> Label
var _seat_spawned: Dictionary = {}    # sid (1..4) -> Array of piece/stack/container names
var _seat_chosen_map: Dictionary = {} # sid (1..4) -> String map id

# Center board dynamic objects tracked so Apply Setup replaces them cleanly
var _center_spawned: Array = []


func _ready() -> void:
	window_title = "Ark Nova — Expansions, Setup & Zoo Map Selector"
	resizable = true
	rect_min_size = Vector2(720, 520)
	rect_size = Vector2(760, 560)


func setup(room) -> void:
	_room = room
	_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true


func _load_layout() -> void:
	var candidates = [
		ProjectSettings.globalize_path("res://../assets/ArkNova/ark_nova_layout.json"),
		OS.get_executable_path().get_base_dir() + "/assets/ArkNova/ark_nova_layout.json",
		OS.get_user_data_dir() + "/assets/ArkNova/ark_nova_layout.json",
		"assets/ArkNova/ark_nova_layout.json",
	]
	for p in candidates:
		var f = File.new()
		if f.file_exists(p) and f.open(p, File.READ) == OK:
			var r = JSON.parse(f.get_as_text())
			f.close()
			if r.error == OK and r.result is Dictionary:
				_layout = r.result
				return


func _hit_button(btns: Array, u: float, v: float) -> Dictionary:
	for b in btns:
		if u >= float(b["u0"]) and u <= float(b["u1"]) and v >= float(b["v0"]) and v <= float(b["v1"]):
			return b
	return {}


func _find_map_by_id(mid: String) -> Dictionary:
	for m in _layout.get("maps", []):
		if str(m.get("id", "")) == mid:
			return m
	return {}


func _unlocked_maps() -> Array:
	var out: Array = []
	var want_mp1: bool = (_cb_mp1 != null and _cb_mp1.pressed)
	var want_mp2: bool = (_cb_mp2 != null and _cb_mp2.pressed)
	for m in _layout.get("maps", []):
		var pk: String = str(m.get("pack", "base"))
		if pk == "base" or (pk == "mp1" and want_mp1) or (pk == "mp2" and want_mp2):
			out.append(m)
	return out


func handle_3d_board_click(entry_path: String, u: float, v: float, _board_pos: Vector3) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	if entry_path == "ArkNova/boards/Selector - Setup and Expansions":
		open_dialog(0, 0)
	elif entry_path.begins_with("ArkNova/boards/Selector - Seat "):
		var num_str: String = entry_path.substr("ArkNova/boards/Selector - Seat ".length()).strip_edges()
		var sid: int = int(num_str) if num_str.is_valid_integer() else 1
		var btn: Dictionary = _hit_button(_layout.get("seat_plaque_buttons", []), u, v)
		if not btn.empty():
			var act: String = str(btn.get("action", ""))
			if act == "map":
				if not _is_server():
					_relay_3d_click(entry_path, u, v, _board_pos)
					return
				var m: Dictionary = _find_map_by_id(str(btn.get("value", "")))
				if not m.empty():
					_spawn_seat_map(sid, m)
					return
			elif act == "random":
				if not _is_server():
					_relay_3d_click(entry_path, u, v, _board_pos)
					return
				_on_random_seat_clicked(sid)
				return
			elif act == "dialog":
				open_dialog(1, sid)
				return
		open_dialog(1, sid)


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
	if best_sid > 0 and best_d2 < 1200.0:
		_reset_seat(best_sid, true)
		_set_status("Reset Seat %d back to Zoo Map Selector." % best_sid)


func open_dialog(tab_idx: int = 0, focus_seat: int = 0) -> void:
	_refresh_seat_ui()
	if _tabs != null and tab_idx >= 0 and tab_idx < _tabs.get_tab_count():
		_tabs.current_tab = tab_idx
	if focus_seat > 0:
		_set_status("Choose a Zoo Map for Seat %d (enable Map Packs 1 & 2 on Tab 1 for Maps 9-14 & T1)." % focus_seat)
	popup_centered(Vector2(760, 560))


func _set_status(msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg


func _make_xform(x: float, y: float, z: float, yaw_deg: float = 0.0) -> Transform:
	return Transform(Basis(Vector3.UP, deg2rad(yaw_deg)), Vector3(x, y, z))


func _rot_offset(ox: float, oz: float, yaw_deg: float) -> Vector2:
	var r: float = deg2rad(yaw_deg)
	var c: float = cos(r)
	var s: float = sin(r)
	# Godot Basis(UP, r): X' = c*x + s*z, Z' = -s*x + c*z
	return Vector2(c * ox + s * oz, -s * ox + c * oz)


func _get_seat_info(sid: int) -> Dictionary:
	for s in _layout.get("seats", []):
		if int(s["id"]) == sid:
			return s
	return {}


func _track_seat(sid: int, pname: String) -> void:
	if pname.empty():
		return
	if not _seat_spawned.has(sid):
		_seat_spawned[sid] = []
	_seat_spawned[sid].append(pname)


func _track_center(pname: String) -> void:
	if not pname.empty():
		_center_spawned.append(pname)


func _build_ui() -> void:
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

	var pc_row = HBoxContainer.new()
	pc_row.add_constant_override("separation", 10)
	tab1.add_child(pc_row)
	var pc_lbl = Label.new()
	pc_lbl.text = "Number of Players:"
	pc_row.add_child(pc_lbl)
	_pc_opt = OptionButton.new()
	_pc_opt.add_item("1 Player (Solo Mode + Solo Board)", 1)
	_pc_opt.add_item("2 Players (3 Base Conservation Projects)", 2)
	_pc_opt.add_item("3 Players (4 Base Conservation Projects)", 3)
	_pc_opt.add_item("4 Players (4 Base Conservation Projects)", 4)
	_pc_opt.select(3)
	_pc_opt.connect("item_selected", self, "_on_player_count_changed")
	pc_row.add_child(_pc_opt)

	tab1.add_child(HSeparator.new())

	var exp_hdr = Label.new()
	exp_hdr.text = "Select Expansions to Include:"
	tab1.add_child(exp_hdr)

	_cb_mw = CheckBox.new()
	_cb_mw.text = "Marine Worlds Expansion  (+54 new & 9 updated Zoo cards, +6 Final Scoring, +1 Conservation, 4th University & 7 Animal Unis, Aquariums, 4 Buildings, 6 Bonus Tiles, 20 Alt Action Cards)"
	_cb_mw.autowrap = true
	_cb_mw.pressed = false
	_cb_mw.connect("toggled", self, "_on_exp_toggled")
	tab1.add_child(_cb_mw)

	_cb_mp1 = CheckBox.new()
	_cb_mp1.text = "Map Pack 1  (Unlocks Map 9: Geographical Zoo & Map 10: Rescue Station)"
	_cb_mp1.pressed = false
	_cb_mp1.connect("toggled", self, "_on_exp_toggled")
	tab1.add_child(_cb_mp1)

	_cb_mp2 = CheckBox.new()
	_cb_mp2.text = "Map Pack 2  (Unlocks Map 11: Caves, Map 12: Artificial Intelligence, Map 13: Drawing Board, Map 14: Lagoon & Map T1)"
	_cb_mp2.pressed = false
	_cb_mp2.connect("toggled", self, "_on_exp_toggled")
	tab1.add_child(_cb_mp2)

	_cb_promo = CheckBox.new()
	_cb_promo.text = "Include Promo Card: 281 Arcade (+1 Sponsor card in Zoo Deck)"
	_cb_promo.pressed = false
	tab1.add_child(_cb_promo)

	tab1.add_child(HSeparator.new())

	var note_lbl = Label.new()
	note_lbl.text = "Tip: Click 'Apply Setup & Shuffle Decks' to rebuild the Main Board, Association Board, shuffled Zoo/Conservation/Final Scoring decks, Display cards, Bonus Tiles, Break Token, and active seats. Then pick Zoo Maps on the table or Tab 2!"
	note_lbl.autowrap = true
	tab1.add_child(note_lbl)

	var btn_row1 = HBoxContainer.new()
	btn_row1.add_constant_override("separation", 10)
	tab1.add_child(btn_row1)

	var apply_btn = Button.new()
	apply_btn.text = "Apply Setup & Shuffle Decks"
	apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_btn.connect("pressed", self, "_on_apply_setup")
	btn_row1.add_child(apply_btn)

	var all_btn = Button.new()
	all_btn.text = "Enable All Expansions"
	all_btn.connect("pressed", self, "_on_toggle_all", [true])
	btn_row1.add_child(all_btn)

	var base_btn = Button.new()
	base_btn.text = "Base Game Only"
	base_btn.connect("pressed", self, "_on_toggle_all", [false])
	btn_row1.add_child(base_btn)

	# ---------------- TAB 2: Zoo Maps & Player Seats ----------------
	var tab2 = VBoxContainer.new()
	tab2.name = "Zoo Maps & Seats"
	tab2.add_constant_override("separation", 8)
	_tabs.add_child(tab2)

	var m_hdr = Label.new()
	m_hdr.text = "Pick a Zoo Map for each active player seat (spawns the Zoo Map, 5 Action Cards with Animals in Slot 1, 25 Money, 4 Association Workers, 7 Map Cubes, Cube Supply, and Track Counters on the Main Board!):"
	m_hdr.autowrap = true
	tab2.add_child(m_hdr)

	var sc = ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab2.add_child(sc)

	var sbox = VBoxContainer.new()
	sbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sbox.add_constant_override("separation", 6)
	sc.add_child(sbox)

	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		var panel = PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbox.add_child(panel)
		_seat_rows[sid] = panel

		var hb = HBoxContainer.new()
		hb.add_constant_override("separation", 8)
		panel.add_child(hb)

		var lbl = Label.new()
		lbl.text = str(s["label"])
		lbl.rect_min_size = Vector2(215, 0)
		hb.add_child(lbl)

		var opt = OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(opt)
		_seat_opts[sid] = opt

		var sp_btn = Button.new()
		sp_btn.text = "Spawn Map"
		sp_btn.connect("pressed", self, "_on_spawn_seat_clicked", [sid])
		hb.add_child(sp_btn)

		var rnd_btn = Button.new()
		rnd_btn.text = "Random"
		rnd_btn.connect("pressed", self, "_on_random_seat_clicked", [sid])
		hb.add_child(rnd_btn)

		var rst_btn = Button.new()
		rst_btn.text = "Reset"
		rst_btn.connect("pressed", self, "_on_reset_seat_clicked", [sid])
		hb.add_child(rst_btn)

		var st = Label.new()
		st.text = ""
		st.rect_min_size = Vector2(72, 0)
		hb.add_child(st)
		_seat_status[sid] = st

	var btn_row2 = HBoxContainer.new()
	btn_row2.add_constant_override("separation", 10)
	tab2.add_child(btn_row2)

	var deal_all = Button.new()
	deal_all.text = "Deal Random Unique Zoo Maps to All Active Seats"
	deal_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deal_all.connect("pressed", self, "_on_deal_random_all")
	btn_row2.add_child(deal_all)

	var rst_all = Button.new()
	rst_all.text = "Reset All Seats"
	rst_all.connect("pressed", self, "_on_reset_all_seats")
	btn_row2.add_child(rst_all)

	_status_lbl = Label.new()
	_status_lbl.text = "Ready — configure Expansions & Player Count, or click any Seat Plaque to pick a Zoo Map!"
	root_vbox.add_child(_status_lbl)

	_refresh_seat_ui()


func _on_player_count_changed(idx: int) -> void:
	if _pc_opt != null:
		_player_count = _pc_opt.get_item_id(idx)
	_refresh_seat_ui()


func _on_exp_toggled(_pressed: bool) -> void:
	_refresh_seat_ui()


func _on_toggle_all(enable: bool) -> void:
	if _cb_mw != null:
		_cb_mw.pressed = enable
	if _cb_mp1 != null:
		_cb_mp1.pressed = enable
	if _cb_mp2 != null:
		_cb_mp2.pressed = enable
	if _cb_promo != null:
		_cb_promo.pressed = enable
	_refresh_seat_ui()


func _refresh_seat_ui() -> void:
	var maps: Array = _unlocked_maps()
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		if _seat_rows.has(sid):
			_seat_rows[sid].visible = (sid <= _player_count)
		if _seat_opts.has(sid):
			var opt: OptionButton = _seat_opts[sid]
			var prev_id: String = ""
			if opt.selected >= 0 and _seat_map_list.has(sid) and opt.selected < _seat_map_list[sid].size():
				prev_id = str(_seat_map_list[sid][opt.selected].get("id", ""))
			opt.clear()
			_seat_map_list[sid] = maps.duplicate()
			var sel_idx: int = 0
			for i in range(maps.size()):
				var m: Dictionary = maps[i]
				opt.add_item(str(m.get("name", "")), i)
				if str(m.get("id", "")) == prev_id:
					sel_idx = i
			if opt.get_item_count() > 0:
				opt.select(sel_idx)


func _clear_seat(sid: int) -> void:
	if _room == null:
		return
	var to_del: Array = []
	if _seat_spawned.has(sid):
		for nm in _seat_spawned[sid]:
			to_del.append(nm)
		_seat_spawned.erase(sid)
	_seat_chosen_map.erase(sid)
	var plaque_ep: String = "ArkNova/boards/Selector - Seat %d" % sid
	for nm in _room.root_find_by_entry(plaque_ep):
		if not (nm in to_del):
			to_del.append(nm)
	if not to_del.empty():
		_room.root_remove_names(to_del)
	if _seat_status.has(sid):
		_seat_status[sid].text = ""


func _reset_seat(sid: int, respawn_plaque: bool) -> void:
	_clear_seat(sid)
	if respawn_plaque and _room != null and sid <= _player_count:
		var s: Dictionary = _get_seat_info(sid)
		if not s.empty():
			var plaque_ep: String = "ArkNova/boards/Selector - Seat %d" % sid
			_room.root_spawn_piece(plaque_ep, _make_xform(float(s["x"]), 0.11, float(s["z"]), float(s["yaw"])), true)


func _spawn_seat_map(sid: int, map_dict: Dictionary) -> void:
	if _room == null or not _room.get_tree().is_network_server():
		_set_status("Only the host can spawn player setups.")
		return
	var s: Dictionary = _get_seat_info(sid)
	if s.empty():
		return
	_clear_seat(sid)
	_seat_chosen_map[sid] = str(map_dict.get("id", ""))

	var mx: float = float(s["x"])
	var mz: float = float(s["z"])
	var yaw: float = float(s["yaw"])
	var col: String = str(s["color"])
	var map_ep: String = str(map_dict.get("entry", "ArkNova/boards/Zoo Map - Map 0"))
	var map_top: float = 0.22

	# 1. Spawn locked Zoo Map
	_track_seat(sid, _room.root_spawn_piece(map_ep, _make_xform(mx, 0.11, mz, yaw), true))

	# 2. Spawn 5 Action Cards (Animals ALWAYS in Slot 1; other 4 shuffled into Slots 2-5!)
	var decks: Dictionary = _layout.get("decks", {})
	var use_mw: bool = (_cb_mw != null and _cb_mw.pressed)
	var act_map: Dictionary = decks.get("action_mw", {}) if use_mw else decks.get("action_base", {})
	var others: Array = ["BUILD", "CARDS", "ASSOCIATION", "SPONSORS"]
	randomize()
	others.shuffle()
	var slot_order: Array = ["ANIMALS"] + others
	var slot_offs: Array = _layout.get("action_slot_offsets", [])
	for k in range(min(5, slot_offs.size())):
		var off = slot_offs[k]
		var rvec: Vector2 = _rot_offset(float(off[0]), float(off[1]), yaw)
		var card_ep: String = str(act_map.get(slot_order[k], ""))
		if not card_ep.empty():
			_track_seat(sid, _room.root_spawn_piece(card_ep, _make_xform(mx + rvec.x, 0.05, mz + rvec.y, yaw), false))

	# 3. Spawn 7 Player Cubes on the 7 left-side Zoo Map bonus slots
	var cube_ep: String = "ArkNova/pieces/Cube - " + col
	for off in _layout.get("map_cube_offsets", []):
		var rvec: Vector2 = _rot_offset(float(off[0]), float(off[1]), yaw)
		_track_seat(sid, _room.root_spawn_piece(cube_ep, _make_xform(mx + rvec.x, map_top + 0.44, mz + rvec.y, yaw), false))

	# 4. Spawn 4 Association Workers (1 active on notepad + 3 locked on right column)
	var worker_ep: String = "ArkNova/pieces/Worker - " + col
	var w_act = _layout.get("map_worker_active_offset", [12.9, -5.3])
	var wa_r: Vector2 = _rot_offset(float(w_act[0]), float(w_act[1]), yaw)
	_track_seat(sid, _room.root_spawn_piece(worker_ep, _make_xform(mx + wa_r.x, map_top + 0.88, mz + wa_r.y, yaw), false))
	for off in _layout.get("map_worker_locked_offsets", []):
		var rvec: Vector2 = _rot_offset(float(off[0]), float(off[1]), yaw)
		_track_seat(sid, _room.root_spawn_piece(worker_ep, _make_xform(mx + rvec.x, map_top + 0.88, mz + rvec.y, yaw), false))

	# 5. Spawn Starting 25 Money (20 + 5) & Personal Cube Supply Bowl neatly on the OUTER edge of the Zoo Map!
	var side_x: float = -19.8 if (sid == 1 or sid == 4) else 19.8
	var c_off: Vector2 = _rot_offset(side_x, -4.5, yaw)
	_track_seat(sid, _room.root_spawn_container("ArkNova/containers/Supply - Cubes " + col, cube_ep, 18, _make_xform(mx + c_off.x, 0.45, mz + c_off.y, yaw), true))
	var m20_off: Vector2 = _rot_offset(side_x, 1.5, yaw)
	var m5_off: Vector2 = _rot_offset(side_x, 4.2, yaw)
	_track_seat(sid, _room.root_spawn_piece("ArkNova/pieces/Money - 20", _make_xform(mx + m20_off.x, 0.12, mz + m20_off.y, yaw), false))
	_track_seat(sid, _room.root_spawn_piece("ArkNova/pieces/Money - 5", _make_xform(mx + m5_off.x, 0.12, mz + m5_off.y, yaw), false))

	# 6. Spawn 3 Track Counters on the Main Game Board (Appeal 0/1/2/3 by seat, Conservation 0, Reputation 1)
	var main_top: float = 0.26
	var app_starts: Array = _layout.get("appeal_starts", [])
	var app_pt = app_starts[min(sid - 1, app_starts.size() - 1)] if not app_starts.empty() else [-46.0, 6.8]
	_track_seat(sid, _room.root_spawn_piece("ArkNova/pieces/Counter Appeal - " + col, _make_xform(float(app_pt[0]), main_top + 0.30, float(app_pt[1])), false))

	var cons_pt = _layout.get("cons_start", [-49.4, -9.3])
	_track_seat(sid, _room.root_spawn_piece("ArkNova/pieces/Counter Conservation - " + col, _make_xform(float(cons_pt[0]), main_top + 0.30 + (sid - 1) * 0.56, float(cons_pt[1])), false))

	var rep_pt = _layout.get("rep_start", [-34.2, -4.8])
	_track_seat(sid, _room.root_spawn_piece("ArkNova/pieces/Counter Reputation - " + col, _make_xform(float(rep_pt[0]), main_top + 0.30 + (sid - 1) * 0.56, float(rep_pt[1])), false))

	if _seat_status.has(sid):
		_seat_status[sid].text = "Ready"
	_set_status("Spawned %s for Seat %d (%s) with 5 Action Cards, 25 Money, 4 Workers, Cubes & Track Markers!" % [str(map_dict.get("name", "")), sid, col])


func _on_spawn_seat_clicked(sid: int) -> void:
	if not _seat_opts.has(sid) or not _seat_map_list.has(sid):
		return
	var opt: OptionButton = _seat_opts[sid]
	var idx: int = opt.selected
	if idx >= 0 and idx < _seat_map_list[sid].size():
		if not _is_server():
			_relay_action("spawn_seat_map", {"sid": sid, "map_id": str(_seat_map_list[sid][idx].get("id", ""))})
			_set_status("Requested Zoo Map spawn for Seat %d." % sid)
			return
		_spawn_seat_map(sid, _seat_map_list[sid][idx])


func _on_random_seat_clicked(sid: int) -> void:
	if not _is_server():
		_relay_action("random_seat", {"sid": sid})
		_set_status("Requested random Zoo Map for Seat %d." % sid)
		return
	var pool: Array = []
	for m in _unlocked_maps():
		var mid: String = str(m.get("id", ""))
		if mid == "map_A" or mid == "map_0":
			continue
		var in_use: bool = false
		for osid in _seat_chosen_map.keys():
			if int(osid) != sid and str(_seat_chosen_map[osid]) == mid:
				in_use = true
				break
		if not in_use:
			pool.append(m)
	if pool.empty():
		pool = _unlocked_maps()
	if pool.empty():
		return
	randomize()
	var pick: Dictionary = pool[randi() % pool.size()]
	_spawn_seat_map(sid, pick)


func _on_reset_seat_clicked(sid: int) -> void:
	if not _is_server():
		_relay_action("reset_seat", {"sid": sid})
		_set_status("Requested reset for Seat %d." % sid)
		return
	_reset_seat(sid, true)
	_set_status("Reset Seat %d back to Zoo Map Selector." % sid)


func _on_deal_random_all() -> void:
	if not _is_server():
		_relay_action("deal_random_all", {"player_count": _player_count})
		_set_status("Requested random Zoo Maps for all seats.")
		return
	var pool: Array = []
	for m in _unlocked_maps():
		var mid: String = str(m.get("id", ""))
		if mid != "map_A" and mid != "map_0":
			pool.append(m)
	randomize()
	pool.shuffle()
	var k: int = 0
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		if sid <= _player_count and k < pool.size():
			_spawn_seat_map(sid, pool[k])
			k += 1
	_set_status("Dealt random unique Zoo Maps to all %d active seats!" % _player_count)


func _on_reset_all_seats() -> void:
	if not _is_server():
		_relay_action("reset_all_seats", {"player_count": _player_count})
		_set_status("Requested reset for all seats.")
		return
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		_reset_seat(sid, sid <= _player_count)
	_set_status("Reset all active seats to Zoo Map Selectors.")


func _clear_center_dynamic() -> void:
	if _room == null:
		return
	var to_del: Array = []
	for nm in _center_spawned:
		to_del.append(nm)
	_center_spawned.clear()

	# Also remove initial .tc dynamic center objects (Association Board, Zoo/Cons/Final cards & stacks, Bonus Tiles, Universities, Break Token, Solo Board, MW Aquariums & MW Buildings)
	var prefixes = [
		"ArkNova/boards/Association Board - ",
		"ArkNova/boards/Solo Board",
		"ArkNova/cards/Zoo",
		"ArkNova/cards/Cons",
		"ArkNova/cards/Final",
		"ArkNova/cards/ActionAlt",
		"ArkNova/pieces/Bonus ",
		"ArkNova/pieces/University - ",
		"ArkNova/pieces/Break Token",
		"ArkNova/containers/Supply - Small Aquarium",
		"ArkNova/containers/Supply - Large Aquarium",
		"ArkNova/pieces/Building - Amazon House",
		"ArkNova/pieces/Building - Excavation Site",
		"ArkNova/pieces/Building - Underwater Tunnel",
		"ArkNova/pieces/Building - Mascot Statue",
	]
	for ch in _room.get_pieces():
		if not is_instance_valid(ch):
			continue
		var ep: String = str(ch.piece_entry.get("entry_path", "")) if ch.piece_entry is Dictionary else ""
		if ep.empty() and ch is Stack:
			var plist: Array = ch.get_pieces()
			if not plist.empty() and plist[0] is Dictionary:
				ep = str(plist[0].get("piece_entry", {}).get("entry_path", ""))
		for pref in prefixes:
			if ep.begins_with(pref):
				if not (ch.name in to_del):
					to_del.append(ch.name)
				break
	if not to_del.empty():
		_room.root_remove_names(to_del)


func _on_apply_setup() -> void:
	if _room == null:
		return
	if not _is_server():
		_relay_action("apply_setup", {
			"player_count": _player_count,
			"mw": (_cb_mw != null and _cb_mw.pressed),
			"mp1": (_cb_mp1 != null and _cb_mp1.pressed),
			"mp2": (_cb_mp2 != null and _cb_mp2.pressed),
			"promo": (_cb_promo != null and _cb_promo.pressed),
		})
		_set_status("Setup request sent to host!")
		hide()
		return
	var use_mw: bool = (_cb_mw != null and _cb_mw.pressed)
	var use_promo: bool = (_cb_promo != null and _cb_promo.pressed)
	var decks: Dictionary = _layout.get("decks", {})
	var pcs: Dictionary = _layout.get("pieces", {})

	_clear_center_dynamic()

	# 1. Update active seat plaques (hide unused seats to reduce clutter; preserve already-picked active seats!)
	for s in _layout.get("seats", []):
		var sid: int = int(s["id"])
		if sid > _player_count:
			_clear_seat(sid)
		elif not _seat_chosen_map.has(sid):
			var plaque_ep: String = "ArkNova/boards/Selector - Seat %d" % sid
			if _room.root_find_by_entry(plaque_ep).empty():
				_room.root_spawn_piece(plaque_ep, _make_xform(float(s["x"]), 0.11, float(s["z"]), float(s["yaw"])), true)

	# 2. Spawn Association Board (Base vs Marine Worlds) + Universities
	var ab: Dictionary = _layout.get("assoc_board", {"x": 48.0, "z": -2.0})
	var ab_ep: String = "ArkNova/boards/Association Board - Marine Worlds" if use_mw else "ArkNova/boards/Association Board - Base"
	_track_center(_room.root_spawn_piece(ab_ep, _make_xform(float(ab["x"]), 0.12, float(ab["z"])), true))

	var uni_slots: Dictionary = _layout.get("assoc_uni_mw_slots", {}) if use_mw else _layout.get("assoc_uni_base_slots", {})
	for uep in uni_slots.keys():
		var pt = uni_slots[uep]
		for k in range(4):
			_track_center(_room.root_spawn_piece(str(uep), _make_xform(float(pt[0]), 0.35 + k * 0.21, float(pt[1])), false))

	if use_mw:
		# Spawn shuffled stack of 7 Animal-Icon Universities on the 4th University slot!
		var mw_unis: Array = []
		for u in pcs.get("mw_universities", []):
			mw_unis.append(str(u))
		randomize()
		mw_unis.shuffle()
		var u4 = _layout.get("assoc_uni_mw_4th_slot", [57.75, -4.1])
		for k in range(mw_unis.size()):
			_track_center(_room.root_spawn_piece(mw_unis[k], _make_xform(float(u4[0]), 0.35 + k * 0.21, float(u4[1])), false))

	# 3. Build & shuffle Zoo Deck (Base 212 vs MW 266 with exact 9-card replacement + optional Arcade Promo!)
	var zoo_pool: Array = []
	for c in decks.get("zoo_base_core", []):
		zoo_pool.append(str(c))
	if use_mw:
		for c in decks.get("zoo_mw_rep", []):
			zoo_pool.append(str(c))
		for c in decks.get("zoo_mw_new", []):
			zoo_pool.append(str(c))
	else:
		for c in decks.get("zoo_base_rep", []):
			zoo_pool.append(str(c))
	if use_promo:
		for c in decks.get("zoo_promo", []):
			zoo_pool.append(str(c))
	randomize()
	zoo_pool.shuffle()

	# Deal 6 Display cards face-up on Main Board + remaining face-down Zoo Draw Deck
	var d_slots: Array = _layout.get("display_slots", [])
	for k in range(min(6, min(d_slots.size(), zoo_pool.size()))):
		var sp = d_slots[k]
		_track_center(_room.root_spawn_piece(zoo_pool[k], _make_xform(float(sp[0]), 0.30, float(sp[1])), false))
	if zoo_pool.size() > 6:
		var zrem: Array = zoo_pool.slice(6, zoo_pool.size() - 1)
		var zp = _layout.get("zoo_draw_pos", [21.8, 0.0])
		_track_center(_room.hts_spawn_card_stack(zrem, _make_xform(float(zp[0]), 0.30, float(zp[1])), true, false))

	# 4. Build & shuffle Base Conservation Projects (12 Base vs 13 MW with 2-card replacement) -> 3 face-up (1P/2P) or 4 face-up (3P/4P)
	var cons_pool: Array = []
	for c in decks.get("cons_base_core", []):
		cons_pool.append(str(c))
	if use_mw:
		for c in decks.get("cons_mw_rep", []):
			cons_pool.append(str(c))
		for c in decks.get("cons_mw_new", []):
			cons_pool.append(str(c))
	else:
		for c in decks.get("cons_base_rep", []):
			cons_pool.append(str(c))
	cons_pool.shuffle()
	var n_cons: int = 3 if _player_count <= 2 else 4
	var c_slots: Array = _layout.get("cons_project_slots", [])
	for k in range(min(n_cons, min(c_slots.size(), cons_pool.size()))):
		var cp = c_slots[k]
		_track_center(_room.root_spawn_piece(cons_pool[k], _make_xform(float(cp[0]), 0.05, float(cp[1])), false))
	if cons_pool.size() > n_cons:
		var crem: Array = cons_pool.slice(n_cons, cons_pool.size() - 1)
		var cdp = _layout.get("cons_deck_pos", [68.5, -5.5])
		_track_center(_room.hts_spawn_card_stack(crem, _make_xform(float(cdp[0]), 0.06, float(cdp[1])), true, false))

	# 5. Build & shuffle Final Scoring Deck (11 Base vs 17 MW with 7-card replacement)
	var fin_pool: Array = []
	for c in decks.get("final_base_core", []):
		fin_pool.append(str(c))
	if use_mw:
		for c in decks.get("final_mw_rep", []):
			fin_pool.append(str(c))
		for c in decks.get("final_mw_new", []):
			fin_pool.append(str(c))
	else:
		for c in decks.get("final_base_rep", []):
			fin_pool.append(str(c))
	var fdp = _layout.get("final_deck_pos", [68.5, 3.0])
	_track_center(_room.hts_spawn_card_stack(fin_pool, _make_xform(float(fdp[0]), 0.06, float(fdp[1])), true, true))

	# 6. Bonus Tiles (9 Base, or 9 Base + 6 MW = 15) -> place 5 randomly on Main Board!
	var b_pool: Array = []
	for b in pcs.get("base_bonus_tiles", []):
		b_pool.append(str(b))
	if use_mw:
		for b in pcs.get("mw_bonus_tiles", []):
			b_pool.append(str(b))
	b_pool.shuffle()
	var b_slots: Array = _layout.get("bonus_slots", [])
	for k in range(min(b_slots.size(), b_pool.size())):
		var bp = b_slots[k]
		_track_center(_room.root_spawn_piece(b_pool[k], _make_xform(float(bp[0]), 0.36, float(bp[1])), false))

	# 7. Break Token on exact player-count space
	var bpos_map: Dictionary = _layout.get("break_positions", {})
	var bpt = bpos_map.get(str(_player_count), bpos_map.get("4", [21.0, -7.5]))
	_track_center(_room.root_spawn_piece("ArkNova/pieces/Break Token", _make_xform(float(bpt[0]), 0.96, float(bpt[1])), false))

	# 8. Solo Mode Board when 1 Player selected
	if _player_count == 1:
		var sp_solo = _layout.get("solo_board_pos", [-66.0, 12.0])
		_track_center(_room.root_spawn_piece("ArkNova/boards/Solo Board", _make_xform(float(sp_solo[0]), 0.12, float(sp_solo[1])), true))

	# 9. Marine Worlds extra components (Aquariums, 4 MW Buildings, 20 Alternate Action Cards Draft Deck)
	if use_mw:
		var aq_pos: Array = _layout.get("mw_aquarium_pos", [[13.5, -19.5], [21.5, -19.5]])
		_track_center(_room.root_spawn_container("ArkNova/containers/Supply - Small Aquarium", "ArkNova/pieces/Special - Small Aquarium", 4, _make_xform(float(aq_pos[0][0]), 0.45, float(aq_pos[0][1])), true))
		_track_center(_room.root_spawn_container("ArkNova/containers/Supply - Large Aquarium", "ArkNova/pieces/Special - Large Aquarium", 4, _make_xform(float(aq_pos[1][0]), 0.45, float(aq_pos[1][1])), true))

		var b_orig = _layout.get("mw_buildings_origin", [52.0, 44.0])
		var mw_bldgs: Array = pcs.get("mw_sponsor_buildings", [])
		for k in range(mw_bldgs.size()):
			var bcol: int = k % 2
			var brow: int = k / 2
			_track_center(_room.root_spawn_piece(str(mw_bldgs[k]), _make_xform(float(b_orig[0]) + bcol * 11.5, 0.14, float(b_orig[1]) + brow * 5.8), false))

		var alt_cards: Array = []
		for ac in decks.get("action_alt", []):
			alt_cards.append(str(ac["id"]))
		var adp = _layout.get("alt_action_deck_pos", [68.5, 11.5])
		_track_center(_room.hts_spawn_card_stack(alt_cards, _make_xform(float(adp[0]), 0.06, float(adp[1])), false, true))

	_refresh_seat_ui()
	var mode_str: String = "Marine Worlds" if use_mw else "Base Game"
	_set_status("Setup applied! %dP %s — Zoo Deck: %d cards, Conservation: %d, Final Scoring: %d, Bonus Pool: %d." % [
		_player_count, mode_str, zoo_pool.size(), cons_pool.size(), fin_pool.size(), b_pool.size()
	])

func _is_server() -> bool:
	return _room != null and _room.is_inside_tree() and ((not _room.get_tree().has_network_peer()) or _room.get_tree().is_network_server())

func _relay_action(action: String, payload: Dictionary = {}) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_selector_action"):
			gui.send_selector_action("ark", action, payload)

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
		"spawn_seat_map":
			var m: Dictionary = _find_map_by_id(str(payload.get("map_id", "")))
			if not m.empty():
				_spawn_seat_map(int(payload.get("sid", 1)), m)
		"random_seat":
			_on_random_seat_clicked(int(payload.get("sid", 1)))
		"reset_seat":
			_on_reset_seat_clicked(int(payload.get("sid", 1)))
		"deal_random_all":
			if payload.has("player_count"):
				_player_count = int(clamp(int(payload["player_count"]), 1, 4))
			_on_deal_random_all()
		"reset_all_seats":
			if payload.has("player_count"):
				_player_count = int(clamp(int(payload["player_count"]), 1, 4))
			_on_reset_all_seats()
		"apply_setup":
			if payload.has("player_count"):
				_player_count = int(clamp(int(payload["player_count"]), 1, 4))
				if _pc_opt != null:
					for i in range(_pc_opt.get_item_count()):
						if _pc_opt.get_item_id(i) == _player_count:
							_pc_opt.select(i)
							break
			if _cb_mw != null and payload.has("mw"): _cb_mw.pressed = bool(payload["mw"])
			if _cb_mp1 != null and payload.has("mp1"): _cb_mp1.pressed = bool(payload["mp1"])
			if _cb_mp2 != null and payload.has("mp2"): _cb_mp2.pressed = bool(payload["mp2"])
			if _cb_promo != null and payload.has("promo"): _cb_promo.pressed = bool(payload["promo"])
			_refresh_seat_ui()
			_on_apply_setup()
