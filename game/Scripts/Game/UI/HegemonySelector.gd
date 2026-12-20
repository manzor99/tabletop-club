extends WindowDialog

var _room = null
var _layout: Dictionary = {}
var _ui_built: bool = false
var _tabs: TabContainer = null

var _seat_spawned: Dictionary = {}   # sid (1..4) -> Array of spawned piece/stack/container names
var _seat_class: Dictionary = {}     # sid (1..4) -> String ("wc","mc","cc","st")

var _cb_crisis_core: CheckBox = null
var _cb_crisis_agendas: CheckBox = null
var _cb_crisis_actions: CheckBox = null
var _cb_crisis_merge_actions: CheckBox = null
var _cb_crisis_alt_events: CheckBox = null
var _cb_crisis_replace_events: CheckBox = null
var _cb_automas: CheckBox = null
var _cb_historical: CheckBox = null
var _status_lbl: Label = null
var _role_status_lbl: Label = null

var _spawned_exp_names: Array = []

const CLASS_LABELS = {
	"wc": "Working Class",
	"mc": "Middle Class",
	"cc": "Capitalist Class",
	"st": "The State",
}


func _ready() -> void:
	window_title = "Hegemony — Class Seats & Expansions"
	resizable = true
	rect_min_size = Vector2(580, 500)
	rect_size = Vector2(600, 520)


func setup(room) -> void:
	_room = room
	_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true


func _hit_button(btns: Array, u: float, v: float) -> Dictionary:
	for b in btns:
		if u >= float(b["u0"]) and u <= float(b["u1"]) and v >= float(b["v0"]) and v <= float(b["v1"]):
			return b
	return {}


func handle_3d_board_click(entry_path: String, u: float, v: float, _board_pos: Vector3) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	if entry_path == "Hegemony/boards/Selector - Expansions":
		_open_tab(1)
	elif entry_path.begins_with("Hegemony/boards/Selector - Seat "):
		var num_str: String = entry_path.substr("Hegemony/boards/Selector - Seat ".length()).strip_edges()
		var sid: int = int(num_str) if num_str.is_valid_integer() else 1
		var btn: Dictionary = _hit_button(_layout.get("seat_plaque_buttons", []), u, v)
		if not btn.empty() and str(btn.get("action", "")) == "class":
			if not _is_server():
				_relay_3d_click(entry_path, u, v, _board_pos)
				return
			var cls_code: String = str(btn.get("value", "wc"))
			_spawn_class_at_seat(sid, cls_code)
			return
		_open_tab(0)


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


func _open_tab(tab_idx: int) -> void:
	if _tabs != null:
		_tabs.current_tab = tab_idx
	popup_centered(Vector2(600, 520))


func _load_layout() -> void:
	var candidates = [
		ProjectSettings.globalize_path("res://../assets/Hegemony/heg_layout.json"),
		OS.get_executable_path().get_base_dir() + "/assets/Hegemony/heg_layout.json",
		OS.get_user_data_dir() + "/assets/Hegemony/heg_layout.json",
		"assets/Hegemony/heg_layout.json",
	]
	for p in candidates:
		var f = File.new()
		if f.file_exists(p) and f.open(p, File.READ) == OK:
			var r = JSON.parse(f.get_as_text())
			f.close()
			if r.error == OK and r.result is Dictionary:
				_layout = r.result
				return


func _get_seat_info(sid: int) -> Dictionary:
	for s in _layout.get("seats", []):
		if int(s["id"]) == sid:
			return s
	return {}


func _make_xform(x: float, y: float, z: float, yaw_deg: float = 0.0) -> Transform:
	var b = Basis(Vector3.UP, deg2rad(yaw_deg))
	return Transform(b, Vector3(x, y, z))


func _track_seat(sid: int, pname: String) -> void:
	if pname.empty():
		return
	if not _seat_spawned.has(sid):
		_seat_spawned[sid] = []
	_seat_spawned[sid].append(pname)


func _clear_seat(sid: int) -> void:
	if _room == null:
		return
	var to_del: Array = []
	if _seat_spawned.has(sid):
		for nm in _seat_spawned[sid]:
			to_del.append(nm)
		_seat_spawned.erase(sid)
	_seat_class.erase(sid)
	var plaque_ep: String = "Hegemony/boards/Selector - Seat %d" % sid
	for nm in _room.root_find_by_entry(plaque_ep):
		if not (nm in to_del):
			to_del.append(nm)
	if not to_del.empty():
		_room.root_remove_names(to_del)


func _reset_seat(sid: int, respawn_plaque: bool) -> void:
	_clear_seat(sid)
	if respawn_plaque and _room != null:
		var s: Dictionary = _get_seat_info(sid)
		if not s.empty():
			var plaque_ep: String = "Hegemony/boards/Selector - Seat %d" % sid
			_room.root_spawn_piece(plaque_ep, _make_xform(float(s["x"]), 0.11, float(s["z"])), true)
	if _role_status_lbl != null:
		_role_status_lbl.text = "Reset Seat %d back to Class Selector." % sid


func _spawn_class_at_seat(sid: int, cls_code: String) -> void:
	if _room == null or not _room.is_inside_tree() or not _room.get_tree().is_network_server():
		if _role_status_lbl != null:
			_role_status_lbl.text = "Only the host can spawn class setups."
		return
	var s: Dictionary = _get_seat_info(sid)
	if s.empty():
		return
	_clear_seat(sid)
	_seat_class[sid] = cls_code

	var mx: float = float(s["x"])
	var mz: float = float(s["z"])
	var in_dir: float = float(s["in_dir"])    # +1 for left seats (toward center), -1 for right seats
	var out_dir: float = -in_dir              # outer side for Player Aid
	var z_sign: float = 1.0 if mz > 0.0 else -1.0
	var mat_top: float = 0.22
	var decks: Dictionary = _layout.get("decks", {})

	var want_extra_actions: bool = (_cb_crisis_actions != null and _cb_crisis_actions.pressed and _cb_crisis_merge_actions != null and _cb_crisis_merge_actions.pressed)
	var want_replace_events: bool = (_cb_crisis_alt_events != null and _cb_crisis_alt_events.pressed and _cb_crisis_replace_events != null and _cb_crisis_replace_events.pressed)

	# Helper offsets relative to Seat (mx, mz)
	var aid_x: float = mx + out_dir * 32.0
	var deck_x: float = mx + in_dir * 26.5
	var acc1_x: float = mx + in_dir * 33.5
	var acc2_x: float = mx + in_dir * 39.5
	var market_z: float = mz - z_sign * 18.5  # Clear strip between seat board and side tray!

	# Build Action Deck (base 40 + optional 5 Crisis & Control extra actions)
	var act_cards: Array = []
	for c in decks.get(cls_code + "_base_actions", []):
		act_cards.append(c)
	if want_extra_actions:
		for c in decks.get("cc_exp_" + cls_code + "_actions", []):
			act_cards.append(c)

	if cls_code == "wc":
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Board - Working Class", _make_xform(mx, 0.11, mz), true))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Aid - Working Class", _make_xform(aid_x, 0.08, mz), true))
		_track_seat(sid, _room.hts_spawn_card_stack(act_cards, _make_xform(deck_x, 0.06, mz - z_sign * 5.2), true, true))
		_track_seat(sid, _room.hts_spawn_card_stack(["Hegemony/cards/WC_Welfare_01", "Hegemony/cards/WC_Welfare_01"], _make_xform(deck_x, 0.06, mz + z_sign * 5.2), false, false))
		# Population Cube on 10, Prosperity on 0, 30V Income, 1 Influence (pixel-verified!)
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Marker Cube", _make_xform(mx - 16.56, mat_top + 0.50, mz - 4.42)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Track Marker - Working", _make_xform(mx - 17.62, mat_top + 0.14, mz + 2.43)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vardis 20", _make_xform(mx + 12.20, mat_top + 0.12, mz + 2.51)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vardis 10", _make_xform(mx + 15.80, mat_top + 0.12, mz + 2.51)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Influence Cube", _make_xform(mx + 13.92, mat_top + 0.50, mz + 7.87)))
		for k in range(3):
			_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Bill Marker - Working", _make_xform(acc1_x, 0.13, mz - z_sign * (8.0 - k * 2.4))))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vote Tile - Working", _make_xform(acc1_x, 0.10, mz + z_sign * 2.5)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Demonstration Token", _make_xform(acc2_x, 0.10, mz - z_sign * 4.5)))
		_track_seat(sid, _room.root_spawn_container("Hegemony/containers/Strike Token Supply", "Hegemony/pieces/Strike Token", 7, _make_xform(acc2_x, 0.45, mz + z_sign * 3.0), true))

	elif cls_code == "mc":
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Board - Middle Class", _make_xform(mx, 0.11, mz), true))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Aid - Middle Class", _make_xform(aid_x, 0.08, mz), true))
		_track_seat(sid, _room.hts_spawn_card_stack(act_cards, _make_xform(deck_x, 0.06, mz - z_sign * 5.2), true, true))
		# Shuffle 15 MC Companies: deal 3 face-up Market + 12 in draw deck!
		var mc_pool: Array = []
		for c in decks.get("mc_companies", []):
			mc_pool.append(c)
		randomize()
		mc_pool.shuffle()
		for k in range(min(3, mc_pool.size())):
			_track_seat(sid, _room.root_spawn_piece(mc_pool[k], _make_xform(mx - 7.5 + k * 7.2, 0.05, market_z)))
		var mc_rem: Array = mc_pool.slice(3, mc_pool.size() - 1) if mc_pool.size() > 3 else []
		_track_seat(sid, _room.hts_spawn_card_stack(mc_rem, _make_xform(deck_x, 0.06, mz + z_sign * 5.2), true, false))
		# Population 10, Prosperity 0, 4 Price Cubes (middle: 12/8/8/8), 40V, 1 Food, 1 Health, 1 Influence (pixel-verified!)
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Marker Cube", _make_xform(mx - 17.06, mat_top + 0.50, mz - 5.78)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Track Marker - Middle", _make_xform(mx - 17.90, mat_top + 0.14, mz - 0.33)))
		for px_off in [-15.96, -9.20, -2.44, 4.32]:
			_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Marker Cube", _make_xform(mx + px_off, mat_top + 0.50, mz + 8.85)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vardis 20", _make_xform(mx + 11.80, mat_top + 0.12, mz + 1.24)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vardis 20", _make_xform(mx + 15.80, mat_top + 0.12, mz + 1.24)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Food 1", _make_xform(mx - 15.96, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Health 1", _make_xform(mx - 2.44, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Influence Cube", _make_xform(mx + 13.84, mat_top + 0.50, mz + 7.76)))
		for k in range(3):
			_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Bill Marker - Middle", _make_xform(acc1_x, 0.13, mz - z_sign * (8.0 - k * 2.4))))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vote Tile - Middle", _make_xform(acc1_x, 0.10, mz + z_sign * 2.5)))

	elif cls_code == "cc":
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Board - Capitalist Class", _make_xform(mx, 0.11, mz), true))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Aid - Capitalist Class", _make_xform(aid_x, 0.08, mz), true))
		_track_seat(sid, _room.hts_spawn_card_stack(act_cards, _make_xform(deck_x, 0.06, mz - z_sign * 5.2), true, true))
		# Shuffle 24 Capitalist Companies: deal 4 face-up Market + 20 in draw deck!
		var cc_pool: Array = []
		for c in decks.get("cc_companies", []):
			cc_pool.append(c)
		randomize()
		cc_pool.shuffle()
		for k in range(min(4, cc_pool.size())):
			_track_seat(sid, _room.root_spawn_piece(cc_pool[k], _make_xform(mx - 10.8 + k * 7.2, 0.05, market_z)))
		var cc_rem: Array = cc_pool.slice(4, cc_pool.size() - 1) if cc_pool.size() > 4 else []
		_track_seat(sid, _room.hts_spawn_card_stack(cc_rem, _make_xform(deck_x, 0.06, mz + z_sign * 5.2), true, false))
		# 120V Revenue, Wealth Marker, 4 Price Cubes (12/8/8/8), Goods (1F, 2L, 2E, 1Inf) (pixel-verified!)
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vardis 100", _make_xform(mx - 12.20, mat_top + 0.09, mz - 3.71)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vardis 20", _make_xform(mx - 7.20, mat_top + 0.12, mz - 3.71)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Track Marker - Capitalist", _make_xform(mx - 18.08, mat_top + 0.14, mz + 0.15)))
		for px_off in [-15.70, -7.84, 0.00, 7.84]:
			_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Marker Cube", _make_xform(mx + px_off, mat_top + 0.50, mz + 8.85)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Food 1", _make_xform(mx - 15.70, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Luxury 1", _make_xform(mx - 9.00, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Luxury 1", _make_xform(mx - 6.68, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Education 1", _make_xform(mx + 6.60, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Education 1", _make_xform(mx + 9.08, mat_top + 0.10, mz + 5.74)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Influence Cube", _make_xform(mx + 15.76, mat_top + 0.50, mz + 6.30)))
		for k in range(3):
			_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Bill Marker - Capitalist", _make_xform(acc1_x, 0.13, mz - z_sign * (8.0 - k * 2.4))))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vote Tile - Capitalist", _make_xform(acc1_x, 0.10, mz + z_sign * 2.5)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Free Trade Zone", _make_xform(acc2_x, 0.10, mz - z_sign * 8.5)))
		_track_seat(sid, _room.root_spawn_container("Hegemony/containers/Machinery Token Supply", "Hegemony/pieces/Machinery Token", 6, _make_xform(acc2_x, 0.45, mz), true))
		for k in range(6):
			_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Storage Tile", _make_xform(acc2_x, 0.10 + k * 0.168, mz + z_sign * 7.5)))

	elif cls_code == "st":
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Board - State", _make_xform(mx, 0.11, mz), true))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Player Aid - State", _make_xform(aid_x, 0.08, mz), true))
		_track_seat(sid, _room.hts_spawn_card_stack(act_cards, _make_xform(deck_x, 0.06, mz - z_sign * 5.2), true, true))
		# Event Deck (Base remaining 23 or Alternative 25) + 1 face-up Political Agenda + 9 Agenda Deck
		var ev_list: Array = decks.get("alt_events", []) if want_replace_events else decks.get("base_events", [])
		_track_seat(sid, _room.hts_spawn_card_stack(ev_list, _make_xform(deck_x, 0.06, mz + z_sign * 5.5), true, true))
		var ag_pool: Array = []
		for c in decks.get("political_agendas", []):
			ag_pool.append(c)
		randomize()
		ag_pool.shuffle()
		if not ag_pool.empty():
			_track_seat(sid, _room.root_spawn_piece(ag_pool[0], _make_xform(mx - 8.0, 0.05, market_z)))
		if ag_pool.size() > 1:
			_track_seat(sid, _room.hts_spawn_card_stack(ag_pool.slice(1, ag_pool.size() - 1), _make_xform(mx + 1.0, 0.06, market_z), true, false))
		# 3 Legitimacy Track Markers on space 2 + 1 Personal Influence Cube (pixel-verified!)
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Track Marker - Working", _make_xform(mx - 13.06, mat_top + 0.14, mz - 4.20)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Track Marker - Middle", _make_xform(mx - 13.06, mat_top + 0.14, mz - 1.65)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Track Marker - Capitalist", _make_xform(mx - 13.06, mat_top + 0.14, mz + 0.87)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Influence Cube", _make_xform(mx + 12.16, mat_top + 0.50, mz + 7.54)))
		for k in range(3):
			_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Bill Marker - State", _make_xform(acc1_x, 0.13, mz - z_sign * (8.0 - k * 2.4))))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/pieces/Vote Tile - State", _make_xform(acc1_x, 0.10, mz + z_sign * 2.5)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Public Service - Healthcare", _make_xform(acc2_x, 0.10, mz - z_sign * 5.0)))
		_track_seat(sid, _room.root_spawn_piece("Hegemony/boards/Public Service - Education", _make_xform(acc2_x, 0.10, mz - z_sign * 1.0)))
		_track_seat(sid, _room.root_spawn_container("Hegemony/containers/Legitimacy Token - Working Supply", "Hegemony/pieces/Legitimacy Token - Working", 6, _make_xform(mx + 10.0, 0.45, market_z), true))
		_track_seat(sid, _room.root_spawn_container("Hegemony/containers/Legitimacy Token - Middle Supply", "Hegemony/pieces/Legitimacy Token - Middle", 6, _make_xform(mx + 14.0, 0.45, market_z), true))
		_track_seat(sid, _room.root_spawn_container("Hegemony/containers/Legitimacy Token - Capitalist Supply", "Hegemony/pieces/Legitimacy Token - Capitalist", 6, _make_xform(mx + 18.0, 0.45, market_z), true))

	# Move player's Hand to this seat!
	_room.rpc_id(1, "request_heg_claim_role", sid - 1)
	if _role_status_lbl != null:
		_role_status_lbl.text = "Spawned %s at Seat %d with all decks & starting resources!" % [CLASS_LABELS.get(cls_code, cls_code), sid]


func _build_ui() -> void:
	var m = MarginContainer.new()
	m.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	m.add_constant_override("margin_left", 14)
	m.add_constant_override("margin_right", 14)
	m.add_constant_override("margin_top", 10)
	m.add_constant_override("margin_bottom", 12)
	add_child(m)

	var root_vb = VBoxContainer.new()
	root_vb.add_constant_override("separation", 8)
	m.add_child(root_vb)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(_tabs)

	# =========================================================
	# TAB 1: SEATS & QUICK ACTIONS
	# =========================================================
	var tab_role = MarginContainer.new()
	tab_role.name = "Seats & Classes"
	tab_role.add_constant_override("margin_left", 12)
	tab_role.add_constant_override("margin_right", 12)
	tab_role.add_constant_override("margin_top", 12)
	tab_role.add_constant_override("margin_bottom", 12)
	_tabs.add_child(tab_role)

	var rvb = VBoxContainer.new()
	rvb.add_constant_override("separation", 10)
	tab_role.add_child(rvb)

	var rintro = Label.new()
	rintro.text = "Click any Class portrait directly on a Seat Plaque to spawn that Class's board, shuffled decks, and starting resources at that seat.\nOr use the quick buttons below:"
	rintro.autowrap = true
	rvb.add_child(rintro)

	var btn_def4 = Button.new()
	btn_def4.text = "Spawn Standard 4-Player Setup (WC / MC / CC / State)"
	btn_def4.rect_min_size = Vector2(0, 42)
	btn_def4.connect("pressed", self, "_on_spawn_all_4_standard")
	rvb.add_child(btn_def4)

	var btn_rand4 = Button.new()
	btn_rand4.text = "Assign All 4 Classes Randomly to Seats 1-4"
	btn_rand4.rect_min_size = Vector2(0, 38)
	btn_rand4.connect("pressed", self, "_on_spawn_all_4_random")
	rvb.add_child(btn_rand4)

	var btn_rst = Button.new()
	btn_rst.text = "Reset All 4 Seats Back to Class Selectors"
	btn_rst.rect_min_size = Vector2(0, 36)
	btn_rst.connect("pressed", self, "_on_reset_all_seats")
	rvb.add_child(btn_rst)

	_role_status_lbl = Label.new()
	_role_status_lbl.text = "Tip: Right-click any spawned Class Player Board anytime to reset that single seat."
	_role_status_lbl.autowrap = true
	_role_status_lbl.add_color_override("font_color", Color(0.68, 0.90, 0.74))
	rvb.add_child(_role_status_lbl)

	# =========================================================
	# TAB 2: EXPANSIONS & MODULES
	# =========================================================
	var tab_exp = MarginContainer.new()
	tab_exp.name = "Expansions"
	tab_exp.add_constant_override("margin_left", 12)
	tab_exp.add_constant_override("margin_right", 12)
	tab_exp.add_constant_override("margin_top", 10)
	tab_exp.add_constant_override("margin_bottom", 10)
	_tabs.add_child(tab_exp)

	var vb = VBoxContainer.new()
	vb.add_constant_override("separation", 6)
	tab_exp.add_child(vb)

	var lbl_cc = Label.new()
	lbl_cc.text = "CRISIS & CONTROL EXPANSION"
	lbl_cc.add_color_override("font_color", Color(0.95, 0.78, 0.35))
	vb.add_child(lbl_cc)

	_cb_crisis_core = CheckBox.new()
	_cb_crisis_core.text = "Crisis Response (10 cards) & Government Bonds (3 cards)"
	vb.add_child(_cb_crisis_core)

	_cb_crisis_agendas = CheckBox.new()
	_cb_crisis_agendas.text = "Hidden Agendas (20 cards: 5 per class, class-specific backs)"
	vb.add_child(_cb_crisis_agendas)

	_cb_crisis_actions = CheckBox.new()
	_cb_crisis_actions.text = "Extra Action Cards (+5 per class = 20 cards)"
	vb.add_child(_cb_crisis_actions)

	_cb_crisis_merge_actions = CheckBox.new()
	_cb_crisis_merge_actions.text = "    -> Shuffle Extra Action Cards directly into each class's Action Deck"
	_cb_crisis_merge_actions.pressed = true
	vb.add_child(_cb_crisis_merge_actions)

	_cb_crisis_alt_events = CheckBox.new()
	_cb_crisis_alt_events.text = "Alternative Events (25 cards)"
	vb.add_child(_cb_crisis_alt_events)

	_cb_crisis_replace_events = CheckBox.new()
	_cb_crisis_replace_events.text = "    -> Replace Base Event Deck when State spawns (uncheck to place on tray)"
	_cb_crisis_replace_events.pressed = false
	vb.add_child(_cb_crisis_replace_events)

	_cb_automas = CheckBox.new()
	_cb_automas.text = "Automa Module (Solo / Automated Working, Middle & Capitalist decks + Refs)"
	vb.add_child(_cb_automas)

	vb.add_child(HSeparator.new())

	var lbl_he = Label.new()
	lbl_he.text = "HISTORICAL EVENTS EXPANSION"
	lbl_he.add_color_override("font_color", Color(0.95, 0.78, 0.35))
	vb.add_child(lbl_he)

	_cb_historical = CheckBox.new()
	_cb_historical.text = "Historical Events (50 cards sorted into Setup [5] + Periods I-V [9 each])"
	vb.add_child(_cb_historical)

	vb.add_child(HSeparator.new())

	var qrow = HBoxContainer.new()
	qrow.add_constant_override("separation", 8)
	vb.add_child(qrow)

	var btn_all_cc = Button.new()
	btn_all_cc.text = "All Crisis & Control"
	btn_all_cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_all_cc.connect("pressed", self, "_on_select_all_cc")
	qrow.add_child(btn_all_cc)

	var btn_all = Button.new()
	btn_all.text = "Select Everything"
	btn_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_all.connect("pressed", self, "_on_select_everything")
	qrow.add_child(btn_all)

	var btn_none = Button.new()
	btn_none.text = "Base Game Only"
	btn_none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_none.connect("pressed", self, "_on_select_none")
	qrow.add_child(btn_none)

	var btn_apply = Button.new()
	btn_apply.text = "Apply Selected Expansions to Table"
	btn_apply.rect_min_size = Vector2(0, 36)
	btn_apply.connect("pressed", self, "_on_apply_expansions")
	vb.add_child(btn_apply)

	_status_lbl = Label.new()
	_status_lbl.text = "Ready. Base game is loaded on the table."
	_status_lbl.autowrap = true
	_status_lbl.add_color_override("font_color", Color(0.65, 0.90, 0.72))
	vb.add_child(_status_lbl)

	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.rect_min_size = Vector2(0, 30)
	close_btn.connect("pressed", self, "hide")
	root_vb.add_child(close_btn)


func _on_spawn_all_4_standard() -> void:
	if not _is_server():
		_relay_action("spawn_all_4_standard", {})
		_role_status_lbl.text = "Requested standard 4-player setup from host!"
		hide()
		return
	var order = ["wc", "mc", "cc", "st"]
	for i in range(4):
		_spawn_class_at_seat(i + 1, order[i])
	_role_status_lbl.text = "Spawned all 4 classes in standard seats (1:WC, 2:MC, 3:CC, 4:State)!"


func _on_spawn_all_4_random() -> void:
	if not _is_server():
		_relay_action("spawn_all_4_random", {})
		_role_status_lbl.text = "Requested random 4-class assignment from host!"
		hide()
		return
	var order = ["wc", "mc", "cc", "st"]
	randomize()
	order.shuffle()
	for i in range(4):
		_spawn_class_at_seat(i + 1, order[i])
	_role_status_lbl.text = "Randomly assigned all 4 classes to Seats 1-4!"


func _on_reset_all_seats() -> void:
	if not _is_server():
		_relay_action("reset_all_seats", {})
		_role_status_lbl.text = "Requested seat reset from host!"
		hide()
		return
	for sid in range(1, 5):
		_reset_seat(sid, true)
	_role_status_lbl.text = "Reset all 4 seats back to Class Selectors."


func _on_select_all_cc() -> void:
	_cb_crisis_core.pressed = true
	_cb_crisis_agendas.pressed = true
	_cb_crisis_actions.pressed = true
	_cb_crisis_alt_events.pressed = true


func _on_select_everything() -> void:
	_on_select_all_cc()
	_cb_automas.pressed = true
	_cb_historical.pressed = true


func _on_select_none() -> void:
	_cb_crisis_core.pressed = false
	_cb_crisis_agendas.pressed = false
	_cb_crisis_actions.pressed = false
	_cb_crisis_alt_events.pressed = false
	_cb_automas.pressed = false
	_cb_historical.pressed = false


func _clear_previous_expansions() -> void:
	if _room == null:
		return
	var to_del: Array = []
	for nm in _spawned_exp_names:
		to_del.append(nm)
	_spawned_exp_names.clear()
	for ep in [
		"Hegemony/boards/Zone - Crisis and Control",
		"Hegemony/boards/Zone - Historical Events",
		"Hegemony/boards/Zone - Automas",
	]:
		for nm in _room.root_find_by_entry(ep):
			if not (nm in to_del):
				to_del.append(nm)
	var pieces_node = _room.get_node_or_null("Pieces")
	if pieces_node != null:
		for ch in pieces_node.get_children():
			if ch is Stack or ch is Card:
				var p: Vector3 = ch.transform.origin
				var in_right_exp: bool = (p.x >= 100.0 and p.x <= 140.0 and abs(p.z) <= 34.0)
				var in_left_auto: bool = (p.x <= -96.0 and p.x >= -138.0 and p.z <= -10.0 and p.z >= -46.0)
				if in_right_exp or in_left_auto:
					if not (ch.name in to_del):
						to_del.append(ch.name)
	if not to_del.empty():
		_room.root_remove_names(to_del)


func _spawn_track(name_str: String) -> void:
	if not name_str.empty():
		_spawned_exp_names.append(name_str)


func _on_apply_expansions() -> void:
	if _room == null or not _room.is_inside_tree():
		return
	if not _is_server():
		_relay_action("apply_expansions", {
			"crisis_core": _cb_crisis_core.pressed,
			"crisis_agendas": _cb_crisis_agendas.pressed,
			"crisis_actions": _cb_crisis_actions.pressed,
			"merge_actions": _cb_crisis_merge_actions.pressed,
			"alt_events": _cb_crisis_alt_events.pressed,
			"replace_events": _cb_crisis_replace_events.pressed,
			"automas": _cb_automas.pressed,
			"historical": _cb_historical.pressed,
		})
		_status_lbl.text = "Expansion setup sent to host!"
		hide()
		return
	if _layout.empty():
		_load_layout()
	var decks: Dictionary = _layout.get("decks", {})
	_clear_previous_expansions()

	var want_cc_core: bool = _cb_crisis_core.pressed
	var want_cc_agendas: bool = _cb_crisis_agendas.pressed
	var want_cc_actions: bool = _cb_crisis_actions.pressed
	var merge_actions: bool = _cb_crisis_merge_actions.pressed
	var want_alt_events: bool = _cb_crisis_alt_events.pressed
	var replace_events: bool = _cb_crisis_replace_events.pressed
	var want_automas: bool = _cb_automas.pressed
	var want_hist: bool = _cb_historical.pressed

	var summary: Array = []

	# Refresh any already-spawned seats if extra actions or alt events merge/replace is active!
	var existing_seats: Dictionary = _seat_class.duplicate()
	for sid in existing_seats.keys():
		_spawn_class_at_seat(int(sid), str(existing_seats[sid]))

	if want_cc_actions and merge_actions:
		summary.append("Extra Actions enabled (+5 shuffled into each class deck)")
	if want_alt_events and replace_events:
		summary.append("Alternative Events enabled for State")

	var need_cc_zone: bool = want_cc_core or want_cc_agendas or (want_cc_actions and not merge_actions) or (want_alt_events and not replace_events)
	if need_cc_zone:
		var zx: float = 120.0
		var zz: float = -16.0
		var ztop: float = 0.24
		_spawn_track(_room.root_spawn_piece("Hegemony/boards/Zone - Crisis and Control", _make_xform(zx, 0.12, zz), true))
		if want_cc_core:
			_spawn_track(_room.hts_spawn_card_stack(decks.get("gov_bonds", []), _make_xform(zx - 12.5, ztop + 0.06, zz - 4.0), false, false))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("crisis_response", []), _make_xform(zx - 4.0, ztop + 0.06, zz - 4.0), true, true))
			summary.append("Crisis Response & Bonds")
		if want_alt_events and not replace_events:
			_spawn_track(_room.hts_spawn_card_stack(decks.get("alt_events", []), _make_xform(zx + 9.0, ztop + 0.06, zz - 4.0), true, true))
			summary.append("Alternative Events on tray")
		if want_cc_agendas:
			_spawn_track(_room.hts_spawn_card_stack(decks.get("hidden_agendas_wc", []), _make_xform(zx - 13.5, ztop + 0.06, zz + 7.2), true, true))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("hidden_agendas_mc", []), _make_xform(zx - 6.8,  ztop + 0.06, zz + 7.2), true, true))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("hidden_agendas_cc", []), _make_xform(zx - 0.1,  ztop + 0.06, zz + 7.2), true, true))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("hidden_agendas_st", []), _make_xform(zx + 6.6,  ztop + 0.06, zz + 7.2), true, true))
			summary.append("Hidden Agendas (4x5)")
		if want_cc_actions and not merge_actions:
			var ax_row_z: float = zz + 7.2 if not want_cc_agendas else zz + 16.5
			_spawn_track(_room.hts_spawn_card_stack(decks.get("cc_exp_wc_actions", []), _make_xform(zx - 12.0, ztop + 0.06, ax_row_z), true, false))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("cc_exp_mc_actions", []), _make_xform(zx - 4.0,  ztop + 0.06, ax_row_z), true, false))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("cc_exp_cc_actions", []), _make_xform(zx + 4.0,  ztop + 0.06, ax_row_z), true, false))
			_spawn_track(_room.hts_spawn_card_stack(decks.get("cc_exp_st_actions", []), _make_xform(zx + 12.0, ztop + 0.06, ax_row_z), true, false))
			summary.append("Extra Actions on tray")

	if want_hist:
		var hx: float = 120.0
		var hz: float = 16.0
		var htop: float = 0.24
		_spawn_track(_room.root_spawn_piece("Hegemony/boards/Zone - Historical Events", _make_xform(hx, 0.12, hz), true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("hist_setup", []), _make_xform(hx - 11.5, htop + 0.06, hz - 3.5), true, true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("hist_p1", []),    _make_xform(hx,        htop + 0.06, hz - 3.5), true, true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("hist_p2", []),    _make_xform(hx + 11.5, htop + 0.06, hz - 3.5), true, true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("hist_p3", []),    _make_xform(hx - 11.5, htop + 0.06, hz + 7.5), true, true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("hist_p4", []),    _make_xform(hx,        htop + 0.06, hz + 7.5), true, true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("hist_p5", []),    _make_xform(hx + 11.5, htop + 0.06, hz + 7.5), true, true))
		summary.append("Historical Events (50 cards in 6 Era Decks)")

	if want_automas:
		var ux: float = -116.0
		var uz: float = -28.0
		var utop: float = 0.24
		_spawn_track(_room.root_spawn_piece("Hegemony/boards/Zone - Automas", _make_xform(ux, 0.12, uz), true))
		var auto_cols = [
			[ux - 12.2, "auto_wc_actions", "auto_wc_spec", "auto_wc_prio", "auto_wc_policy"],
			[ux,        "auto_mc_actions", "auto_mc_spec", "auto_mc_prio", "auto_mc_policy"],
			[ux + 12.2, "auto_cc_actions", "auto_cc_spec", "auto_cc_prio", "auto_cc_policy"],
		]
		for ac in auto_cols:
			var cx: float = float(ac[0])
			_spawn_track(_room.hts_spawn_card_stack(decks.get(ac[1], []), _make_xform(cx - 2.6, utop + 0.06, uz - 4.0), true, true))
			_spawn_track(_room.hts_spawn_card_stack(decks.get(ac[2], []), _make_xform(cx + 3.0, utop + 0.06, uz - 4.0), true, true))
			_spawn_track(_room.hts_spawn_card_stack(decks.get(ac[3], []), _make_xform(cx - 2.6, utop + 0.06, uz + 6.5), true, true))
			_spawn_track(_room.hts_spawn_card_stack(decks.get(ac[4], []), _make_xform(cx + 3.0, utop + 0.06, uz + 6.5), true, true))
		_spawn_track(_room.hts_spawn_card_stack(decks.get("auto_refs", []), _make_xform(ux, 0.08, -9.5), false, false))
		summary.append("Automa Decks (WC/MC/CC + Refs)")

	if summary.empty():
		_status_lbl.text = "Reset to Base Game only (all expansion trays removed)."
	else:
		_status_lbl.text = "Applied: " + PoolStringArray(summary).join(", ") + "!"

func _is_server() -> bool:
	return _room != null and _room.is_inside_tree() and ((not _room.get_tree().has_network_peer()) or _room.get_tree().is_network_server())

func _relay_action(action: String, payload: Dictionary = {}) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_selector_action"):
			gui.send_selector_action("heg", action, payload)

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
		"spawn_all_4_standard":
			_on_spawn_all_4_standard()
		"spawn_all_4_random":
			_on_spawn_all_4_random()
		"reset_all_seats":
			_on_reset_all_seats()
		"apply_expansions":
			if payload.has("crisis_core"): _cb_crisis_core.pressed = bool(payload["crisis_core"])
			if payload.has("crisis_agendas"): _cb_crisis_agendas.pressed = bool(payload["crisis_agendas"])
			if payload.has("crisis_actions"): _cb_crisis_actions.pressed = bool(payload["crisis_actions"])
			if payload.has("merge_actions"): _cb_crisis_merge_actions.pressed = bool(payload["merge_actions"])
			if payload.has("alt_events"): _cb_crisis_alt_events.pressed = bool(payload["alt_events"])
			if payload.has("replace_events"): _cb_crisis_replace_events.pressed = bool(payload["replace_events"])
			if payload.has("automas"): _cb_automas.pressed = bool(payload["automas"])
			if payload.has("historical"): _cb_historical.pressed = bool(payload["historical"])
			_on_apply_expansions()
