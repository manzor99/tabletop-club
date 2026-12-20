extends WindowDialog

# Terraforming Mars interactive Map, Player Count, Mode & Expansions Selector for Tabletop Club v0.1.5 (Godot 3.6.3)

var _room = null
var _layout: Dictionary = {}
var _ui_built: bool = false
var _status_lbl: Label = null

var _map_opt: OptionButton = null
var _pc_opt: OptionButton = null
var _cb_corp_era: CheckBox = null
var _cb_beg_corps: CheckBox = null
var _cb_prelude: CheckBox = null
var _cb_prelude2: CheckBox = null
var _cb_venus: CheckBox = null
var _cb_colonies: CheckBox = null
var _cb_all_colonies: CheckBox = null
var _cb_turmoil: CheckBox = null
var _cb_promos: CheckBox = null

var _map_ids: Array = ["tharsis", "hellas", "elysium"]


func _ready() -> void:
	window_title = "Terraforming Mars — Map, Mode & Expansion Setup"
	resizable = true
	rect_min_size = Vector2(700, 560)
	rect_size = Vector2(740, 600)


func setup(room) -> void:
	_room = room
	_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true


func _load_layout() -> void:
	for p in [
		ProjectSettings.globalize_path("res://../assets/TerraformingMars/terraforming_mars_layout.json"),
		OS.get_executable_path().get_base_dir() + "/assets/TerraformingMars/terraforming_mars_layout.json",
		OS.get_user_data_dir() + "/assets/TerraformingMars/terraforming_mars_layout.json",
		"assets/TerraformingMars/terraforming_mars_layout.json",
	]:
		var f = File.new()
		if f.file_exists(p) and f.open(p, File.READ) == OK:
			var r = JSON.parse(f.get_as_text())
			f.close()
			if r.error == OK and r.result is Dictionary:
				_layout = r.result
				return


func handle_3d_board_click(entry_path: String, _u: float, _v: float, _board_pos: Vector3) -> void:
	if _layout.empty():
		_load_layout()
	if not _ui_built:
		_build_ui()
		_ui_built = true
	if entry_path == "TerraformingMars/boards/Selector - Setup and Expansions":
		popup_centered(Vector2(740, 600))


func _set_status(msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg


func _make_xform(x: float, y: float, z: float, yaw_deg: float = 0.0, flip_z: bool = false) -> Transform:
	var b: Basis = Basis(Vector3.UP, deg2rad(yaw_deg))
	if flip_z:
		b = b * Basis(Vector3.FORWARD, PI)
	return Transform(b, Vector3(x, y, z))


func _uv_on_board(bx: float, bz: float, bw: float, bd: float, u: float, v: float, yaw_deg: float = 0.0) -> Vector2:
	var dx: float = (u - 0.5) * bw
	var dz: float = (v - 0.5) * bd
	var r: float = deg2rad(yaw_deg)
	var c: float = cos(r)
	var s: float = sin(r)
	return Vector2(bx + c * dx + s * dz, bz - s * dx + c * dz)


func _build_ui() -> void:
	var vb = VBoxContainer.new()
	vb.anchor_right = 1.0
	vb.anchor_bottom = 1.0
	vb.margin_left = 14
	vb.margin_top = 10
	vb.margin_right = -14
	vb.margin_bottom = -12
	vb.add_constant_override("separation", 8)
	add_child(vb)

	# Row 1: Map + Player Count
	var top_grid = GridContainer.new()
	top_grid.columns = 2
	top_grid.add_constant_override("hseparation", 14)
	top_grid.add_constant_override("vseparation", 8)
	vb.add_child(top_grid)

	var map_lbl = Label.new()
	map_lbl.text = "Mars Map:"
	top_grid.add_child(map_lbl)
	_map_opt = OptionButton.new()
	_map_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_opt.add_item("Tharsis  (Base Game)", 0)
	_map_opt.add_item("Hellas  (Hellas & Elysium Expansion)", 1)
	_map_opt.add_item("Elysium  (Hellas & Elysium Expansion)", 2)
	_map_opt.select(0)
	top_grid.add_child(_map_opt)

	var pc_lbl = Label.new()
	pc_lbl.text = "Player Count:"
	top_grid.add_child(pc_lbl)
	_pc_opt = OptionButton.new()
	_pc_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pc_opt.add_item("1 Player  (Solo Mode — Starts at TR 14)", 1)
	_pc_opt.add_item("2 Players  (TR 20 — Red, Green)", 2)
	_pc_opt.add_item("3 Players  (TR 20 — Red, Blue, Green)", 3)
	_pc_opt.add_item("4 Players  (TR 20 — Red, Blue, Yellow, Black)", 4)
	_pc_opt.add_item("5 Players  (TR 20 — All 5 Colors)", 5)
	_pc_opt.select(3)
	top_grid.add_child(_pc_opt)

	vb.add_child(HSeparator.new())

	# Rules Mode
	var mode_hdr = Label.new()
	mode_hdr.text = "Game Mode:"
	vb.add_child(mode_hdr)

	_cb_corp_era = CheckBox.new()
	_cb_corp_era.text = "Corporate Era  (Standard Rules: start at 0 production + 75 Corporate Era projects & 2 corporations; uncheck for Basic Game at 1 production)"
	_cb_corp_era.autowrap = true
	_cb_corp_era.pressed = true
	vb.add_child(_cb_corp_era)

	_cb_beg_corps = CheckBox.new()
	_cb_beg_corps.text = "Include Beginner Corporations  (5 Beginner Corporation cards on the side)"
	_cb_beg_corps.pressed = false
	vb.add_child(_cb_beg_corps)

	vb.add_child(HSeparator.new())

	# Expansions
	var exp_hdr = Label.new()
	exp_hdr.text = "Official Expansions:"
	vb.add_child(exp_hdr)

	_cb_prelude = CheckBox.new()
	_cb_prelude.text = "Prelude  (35 Prelude cards, 7 Prelude projects, 5 corporations)"
	_cb_prelude.pressed = false
	vb.add_child(_cb_prelude)

	_cb_prelude2 = CheckBox.new()
	_cb_prelude2.text = "Prelude 2  (+17 Preludes, +14 Projects, +7 Corps; auto-includes Expansion Preludes/Projects for enabled expansions)"
	_cb_prelude2.autowrap = true
	_cb_prelude2.pressed = false
	vb.add_child(_cb_prelude2)

	_cb_venus = CheckBox.new()
	_cb_venus.text = "Venus Next  (Venus Board + 0% Marker, Hoverlord & Venuphile tiles, 49 projects, 5 corporations)"
	_cb_venus.autowrap = true
	_cb_venus.pressed = false
	vb.add_child(_cb_venus)

	_cb_colonies = CheckBox.new()
	_cb_colonies.text = "Colonies  (Trade Fleets Board + player fleets, official random Colony Tiles + starting cubes, 49 projects, 5 corporations)"
	_cb_colonies.autowrap = true
	_cb_colonies.pressed = false
	_cb_colonies.connect("toggled", self, "_on_colonies_toggled")
	vb.add_child(_cb_colonies)

	var col_sub = HBoxContainer.new()
	var spc = Control.new()
	spc.rect_min_size = Vector2(26, 0)
	col_sub.add_child(spc)
	_cb_all_colonies = CheckBox.new()
	_cb_all_colonies.text = "Spawn all 11 Colony Tiles instead of official random draw (4 Solo / 5 for 2-3P / 6 for 4P / 7 for 5P)"
	_cb_all_colonies.pressed = false
	_cb_all_colonies.disabled = true
	col_sub.add_child(_cb_all_colonies)
	vb.add_child(col_sub)

	_cb_turmoil = CheckBox.new()
	_cb_turmoil.text = "Turmoil  (Turmoil & Global Event Boards, auto Gen 1 Global Events + Neutral Chairman/Leaders + Dominant Marker, Lobby Delegates, 28 projects, 8 corps)"
	_cb_turmoil.autowrap = true
	_cb_turmoil.pressed = false
	vb.add_child(_cb_turmoil)

	_cb_promos = CheckBox.new()
	_cb_promos.text = "Official Promos  (+31 Promo projects, +5 Promo corps, +5 Promo Preludes when Prelude is enabled)"
	_cb_promos.autowrap = true
	_cb_promos.pressed = false
	vb.add_child(_cb_promos)

	vb.add_child(HSeparator.new())

	# Quick Preset Buttons
	var preset_row = HBoxContainer.new()
	preset_row.add_constant_override("separation", 8)
	vb.add_child(preset_row)

	var b_base = Button.new()
	b_base.text = "Base + Corp Era"
	b_base.connect("pressed", self, "_apply_preset", ["base"])
	preset_row.add_child(b_base)

	var b_prel = Button.new()
	b_prel.text = "Base + Prelude"
	b_prel.connect("pressed", self, "_apply_preset", ["prelude"])
	preset_row.add_child(b_prel)

	var b_all = Button.new()
	b_all.text = "Enable All Expansions"
	b_all.connect("pressed", self, "_apply_preset", ["all"])
	preset_row.add_child(b_all)

	# Main Apply + Close row
	var act_row = HBoxContainer.new()
	act_row.add_constant_override("separation", 10)
	vb.add_child(act_row)

	var apply_btn = Button.new()
	apply_btn.text = "Apply Setup & Shuffle Decks"
	apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_btn.rect_min_size = Vector2(0, 36)
	apply_btn.connect("pressed", self, "_on_apply_setup")
	act_row.add_child(apply_btn)

	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.rect_min_size = Vector2(96, 36)
	close_btn.connect("pressed", self, "hide")
	act_row.add_child(close_btn)

	_status_lbl = Label.new()
	_status_lbl.text = "Choose your map, player count, and expansions, then click Apply Setup & Shuffle Decks."
	_status_lbl.autowrap = true
	vb.add_child(_status_lbl)


func _on_colonies_toggled(on: bool) -> void:
	if _cb_all_colonies != null:
		_cb_all_colonies.disabled = not on
		if not on:
			_cb_all_colonies.pressed = false


func _apply_preset(kind: String) -> void:
	if kind == "base":
		_cb_corp_era.pressed = true
		_cb_beg_corps.pressed = false
		_cb_prelude.pressed = false
		_cb_prelude2.pressed = false
		_cb_venus.pressed = false
		_cb_colonies.pressed = false
		_cb_all_colonies.pressed = false
		_cb_turmoil.pressed = false
		_cb_promos.pressed = false
		_set_status("Preset selected: Base Game + Corporate Era. Click Apply Setup & Shuffle Decks!")
	elif kind == "prelude":
		_cb_corp_era.pressed = true
		_cb_beg_corps.pressed = false
		_cb_prelude.pressed = true
		_cb_prelude2.pressed = false
		_cb_venus.pressed = false
		_cb_colonies.pressed = false
		_cb_all_colonies.pressed = false
		_cb_turmoil.pressed = false
		_cb_promos.pressed = false
		_set_status("Preset selected: Base + Corporate Era + Prelude. Click Apply Setup & Shuffle Decks!")
	elif kind == "all":
		_cb_corp_era.pressed = true
		_cb_beg_corps.pressed = false
		_cb_prelude.pressed = true
		_cb_prelude2.pressed = true
		_cb_venus.pressed = true
		_cb_colonies.pressed = true
		_cb_turmoil.pressed = true
		_cb_promos.pressed = true
		_set_status("Preset selected: All Official Expansions + Promos! Click Apply Setup & Shuffle Decks!")
	_on_colonies_toggled(_cb_colonies.pressed)


func _is_static_permanent(ep: String) -> bool:
	if ep == "TerraformingMars/boards/Selector - Setup and Expansions":
		return true
	if ep == "TerraformingMars/boards/Symbols Reference":
		return true
	if ep == "TerraformingMars/boards/Hellas Elysium Rules":
		return true
	if ep == "TerraformingMars/containers/Supply - Bronze 1":
		return true
	if ep == "TerraformingMars/containers/Supply - Silver 5":
		return true
	if ep == "TerraformingMars/containers/Supply - Gold 10":
		return true
	if ep == "TerraformingMars/containers/Supply - Greenery Tiles":
		return true
	if ep == "TerraformingMars/containers/Supply - City Tiles":
		return true
	# Keep the 14 Special Hex Tiles on the West tray if untouched? Better to cleanly respawn/keep them!
	if ep.begins_with("TerraformingMars/pieces/") and ep.ends_with(" Tile") and ep != "TerraformingMars/pieces/Ocean Tile" and ep != "TerraformingMars/pieces/Greenery Tile" and ep != "TerraformingMars/pieces/City Tile":
		return true
	return false


func _clear_dynamic_table() -> void:
	if _room == null:
		return
	var to_del: Array = []
	for ch in _room.get_pieces():
		if not is_instance_valid(ch):
			continue
		var ep: String = ""
		if ch.piece_entry is Dictionary:
			ep = str(ch.piece_entry.get("entry_path", ""))
		if ep.empty() and ch.has_method("get_pieces"):
			var pl: Array = ch.get_pieces()
			if not pl.empty() and pl[0] is Dictionary:
				ep = str(pl[0].get("piece_entry", {}).get("entry_path", ""))
		if ep.begins_with("TerraformingMars/") and not _is_static_permanent(ep):
			to_del.append(ch.name)
	if not to_del.empty():
		_room.root_remove_names(to_del)


func _tr_offsets_for_count(n: int) -> Array:
	# Clean non-overlapping offsets strictly INSIDE Mars's TR 20 square (1.51 x 1.65) for 0.62 cubes!
	if n <= 1:
		return [[0.0, 0.0, 0.0]]
	elif n == 2:
		return [[-0.34, 0.0, 0.0], [0.34, 0.0, 0.0]]
	elif n == 3:
		return [[-0.34, 0.0, -0.32], [0.34, 0.0, -0.32], [0.0, 0.0, 0.34]]
	elif n == 4:
		return [[-0.34, 0.0, -0.34], [0.34, 0.0, -0.34], [-0.34, 0.0, 0.34], [0.34, 0.0, 0.34]]
	else:
		# 5 players: 2x2 base + 5th centered neatly on top!
		return [[-0.34, 0.0, -0.34], [0.34, 0.0, -0.34], [-0.34, 0.0, 0.34], [0.34, 0.0, 0.34], [0.0, 0.52, 0.0]]


func _on_apply_setup() -> void:
	if _room == null or _layout.empty():
		return
	if not _is_server():
		_relay_action("apply_setup", {
			"map_idx": _map_opt.selected if _map_opt != null else 0,
			"pcount": _pc_opt.get_selected_id() if _pc_opt != null else 4,
			"corp_era": (_cb_corp_era != null and _cb_corp_era.pressed),
			"beg_corps": (_cb_beg_corps != null and _cb_beg_corps.pressed),
			"prelude": (_cb_prelude != null and _cb_prelude.pressed),
			"prelude2": (_cb_prelude2 != null and _cb_prelude2.pressed),
			"venus": (_cb_venus != null and _cb_venus.pressed),
			"colonies": (_cb_colonies != null and _cb_colonies.pressed),
			"all_colonies": (_cb_all_colonies != null and _cb_all_colonies.pressed),
			"turmoil": (_cb_turmoil != null and _cb_turmoil.pressed),
			"promos": (_cb_promos != null and _cb_promos.pressed),
		})
		_set_status("Setup request sent to host!")
		hide()
		return
	randomize()
	_clear_dynamic_table()

	var map_idx: int = _map_opt.selected if _map_opt != null else 0
	var map_id: String = _map_ids[clamp(map_idx, 0, _map_ids.size() - 1)]
	var pcount: int = _pc_opt.get_selected_id() if _pc_opt != null else 4
	if pcount < 1 or pcount > 5:
		pcount = 4

	var use_corp_era: bool = (_cb_corp_era != null and _cb_corp_era.pressed)
	var use_beg: bool      = (_cb_beg_corps != null and _cb_beg_corps.pressed)
	var use_prel: bool     = (_cb_prelude != null and _cb_prelude.pressed)
	var use_prel2: bool    = (_cb_prelude2 != null and _cb_prelude2.pressed)
	var use_venus: bool    = (_cb_venus != null and _cb_venus.pressed)
	var use_col: bool      = (_cb_colonies != null and _cb_colonies.pressed)
	var use_all_col: bool  = (use_col and _cb_all_colonies != null and _cb_all_colonies.pressed)
	var use_turm: bool     = (_cb_turmoil != null and _cb_turmoil.pressed)
	var use_promos: bool   = (_cb_promos != null and _cb_promos.pressed)

	var maps_dict: Dictionary = _layout.get("maps", {})
	var m: Dictionary = maps_dict.get(map_id, maps_dict.get("tharsis", {}))
	var mw: float = float(m["w"])
	var md: float = float(m["d"])
	var mh: float = float(m["h"])
	var cont_h: Dictionary = _layout.get("containers_h", {})
	var mh_dict: Dictionary = _layout.get("marker_heights", {})
	var cube_half: float = float(_layout.get("cube_h", 0.50)) / 2.0

	# 1. Center Mars Map + Ocean Supply Bowl + Global Parameter Markers
	_room.root_spawn_piece(str(m["entry_path"]), _make_xform(0.0, mh / 2.0, 0.0), true)

	var oc_uv: Array = m["ocean9"]
	var oc_pt: Vector2 = _uv_on_board(0.0, 0.0, mw, md, float(oc_uv[0]), float(oc_uv[1]))
	var oc_bh: float = float(cont_h.get("Supply - Ocean Tiles", 0.72))
	_room.root_spawn_container("TerraformingMars/containers/Supply - Ocean Tiles", "TerraformingMars/pieces/Ocean Tile", 9, _make_xform(oc_pt.x, mh + oc_bh / 2.0, oc_pt.y), true)

	var t_uv: Array = m["temp_m30"]
	var t_pt: Vector2 = _uv_on_board(0.0, 0.0, mw, md, float(t_uv[0]), float(t_uv[1]))
	_room.root_spawn_piece("TerraformingMars/pieces/Temperature Marker", _make_xform(t_pt.x, mh + float(mh_dict.get("temp", 0.64)) / 2.0 + 0.03, t_pt.y), false)

	var o2_uv: Array = m["o2_0"]
	var o2_pt: Vector2 = _uv_on_board(0.0, 0.0, mw, md, float(o2_uv[0]), float(o2_uv[1]))
	_room.root_spawn_piece("TerraformingMars/pieces/Oxygen Marker", _make_xform(o2_pt.x, mh + float(mh_dict.get("o2", 0.62)) / 2.0 + 0.03, o2_pt.y), false)

	var g_uv: Array = m["gen1"]
	var g_pt: Vector2 = _uv_on_board(0.0, 0.0, mw, md, float(g_uv[0]), float(g_uv[1]))
	_room.root_spawn_piece("TerraformingMars/pieces/Generation Marker", _make_xform(g_pt.x, mh + float(mh_dict.get("gen", 0.68)) / 2.0 + 0.03, g_pt.y), false)

	# 2. Active Player Stations (1..5 players) with exact 0 (Corp Era) or 1 (Basic) Production & TR 14 (Solo) / 20 (Multi)!
	var pb: Dictionary = _layout.get("player_board", {})
	var pb_w: float = float(pb["w"])
	var pb_d: float = float(pb["d"])
	var pb_h: float = float(pb["h"])
	var prod_uvs: Array = pb["prod_0"] if use_corp_era else pb["prod_1"]

	var tr_uv: Array = m["tr14"] if pcount == 1 else m["tr20"]
	var tr_pt: Vector2 = _uv_on_board(0.0, 0.0, mw, md, float(tr_uv[0]), float(tr_uv[1]))
	var tr_offs: Array = _tr_offsets_for_count(pcount)

	var players: Array = _layout.get("players", [])
	var seat_indices: Array = _layout.get("player_count_seats", {}).get(str(pcount), [0, 1, 3, 4])
	var active_colors: Array = []

	for idx_i in range(seat_indices.size()):
		var pl: Dictionary = players[int(seat_indices[idx_i])]
		var col: String = str(pl["color"])
		active_colors.append(col)
		var bx: float = float(pl["bx"])
		var bz: float = float(pl["bz"])
		var yaw: float = float(pl["yaw"])
		var cube_ep: String = "TerraformingMars/pieces/" + col + " Player Cube"

		_room.root_spawn_piece(str(pb["entry_path"]), _make_xform(bx, pb_h / 2.0, bz, yaw), true)
		for puv in prod_uvs:
			var pt: Vector2 = _uv_on_board(bx, bz, pb_w, pb_d, float(puv[0]), float(puv[1]), yaw)
			_room.root_spawn_piece(cube_ep, _make_xform(pt.x, pb_h + cube_half + 0.03, pt.y, yaw), false)

		# TR marker cleanly inside TR 14 (Solo) or TR 20 (Multiplayer)
		var toff: Array = tr_offs[min(idx_i, tr_offs.size() - 1)]
		_room.root_spawn_piece(cube_ep, _make_xform(tr_pt.x + float(toff[0]), mh + cube_half + 0.03 + float(toff[1]), tr_pt.y + float(toff[2])), false)

		# Player Cube Bowl (33 cubes + 7 on board = 40 official cubes!)
		var cbh: float = float(cont_h.get("Supply - " + col + " Cubes", 0.88))
		_room.root_spawn_container("TerraformingMars/containers/Supply - " + col + " Cubes", cube_ep, 33, _make_xform(float(pl["cbx"]), cbh / 2.0, float(pl["cbz"])), true)

		# Turmoil Delegate Reserve Bowl (6 reserve + 1 in Lobby = 7 official delegates!)
		if use_turm:
			var dbh: float = float(cont_h.get("Supply - " + col + " Delegates", 0.88))
			_room.root_spawn_container("TerraformingMars/containers/Supply - " + col + " Delegates", "TerraformingMars/pieces/" + col + " Delegate", 6, _make_xform(float(pl["dbx"]), dbh / 2.0, float(pl["dbz"])), true)

	# First Player Token in front of first active player
	if not seat_indices.empty():
		var p0: Dictionary = players[int(seat_indices[0])]
		var fpz: float = float(p0["bz"]) - 14.5 if float(p0["bz"]) > 0.0 else float(p0["bz"]) + 14.5
		_room.root_spawn_piece("TerraformingMars/pieces/First Player Token", _make_xform(float(p0["bx"]), 0.14, fpz), false)

	# 3. VENUS NEXT EXPANSION
	if use_venus:
		var vcfg: Dictionary = _layout.get("venus", {})
		var vx: float = float(vcfg["x"])
		var vz: float = float(vcfg["z"])
		var vw: float = float(vcfg["w"])
		var vd: float = float(vcfg["d"])
		var vh: float = float(vcfg["h"])
		_room.root_spawn_piece(str(vcfg["entry_path"]), _make_xform(vx, vh / 2.0, vz), true)
		var vpt: Vector2 = _uv_on_board(vx, vz, vw, vd, float(vcfg["zero_uv"][0]), float(vcfg["zero_uv"][1]))
		_room.root_spawn_piece("TerraformingMars/pieces/Venus Marker", _make_xform(vpt.x, vh + float(mh_dict.get("venus", 0.62)) / 2.0 + 0.03, vpt.y), false)
		var hpos: Array = vcfg["hoverlord_pos"]
		var vpos: Array = vcfg["venuphile_pos"]
		_room.root_spawn_piece("TerraformingMars/boards/Milestone - Hoverlord", _make_xform(float(hpos[0]), 0.11, float(hpos[1])), false)
		_room.root_spawn_piece("TerraformingMars/boards/Award - Venuphile",     _make_xform(float(vpos[0]), 0.11, float(vpos[1])), false)

	# 4. TURMOIL EXPANSION (100% Official Gen 1 Setup!)
	var ge_count: int = 0
	if use_turm:
		var tcfg: Dictionary = _layout.get("turmoil", {})
		var tx: float = float(tcfg["x"])
		var tz: float = float(tcfg["z"])
		var tw: float = float(tcfg["w"])
		var td: float = float(tcfg["d"])
		var th: float = float(tcfg["h"])
		var del_half: float = float(_layout.get("delegate_h", 1.36)) / 2.0

		_room.root_spawn_piece(str(tcfg["entry_path"]), _make_xform(tx, th / 2.0, tz), true)

		# Tharsis Terraformer 26 TR milestone overlay (only on Tharsis map!)
		if m.get("terraformer26") != null:
			var t26_uv: Array = m["terraformer26"]
			var t26_pt: Vector2 = _uv_on_board(0.0, 0.0, mw, md, float(t26_uv[0]), float(t26_uv[1]))
			_room.root_spawn_piece("TerraformingMars/boards/Milestone - Terraformer 26", _make_xform(t26_pt.x, mh + 0.11 + 0.03, t26_pt.y), false)

		# Greens Policy starts ruling on Policy slot; 5 other policies neatly fanned left
		var pol_pt: Vector2 = _uv_on_board(tx, tz, tw, td, float(tcfg["policy_uv"][0]), float(tcfg["policy_uv"][1]))
		_room.root_spawn_piece("TerraformingMars/boards/Policy - Greens", _make_xform(pol_pt.x, th + 0.11 + 0.03, pol_pt.y), false)
		var other_pols: Array = ["Kelvinists", "Mars First", "Reds", "Scientists", "Unity"]
		var pzs: Array = tcfg["policy_stack_zs"]
		var px_col: float = float(tcfg["policy_stack_x"])
		for pi in range(other_pols.size()):
			_room.root_spawn_piece("TerraformingMars/boards/Policy - " + other_pols[pi], _make_xform(px_col, 0.11, float(pzs[pi])), false)

		# 1 Neutral Delegate in Chairman seat
		var ch_pt: Vector2 = _uv_on_board(tx, tz, tw, td, float(tcfg["chair_uv"][0]), float(tcfg["chair_uv"][1]))
		_room.root_spawn_piece("TerraformingMars/pieces/Neutral Delegate", _make_xform(ch_pt.x, th + del_half + 0.03, ch_pt.y), false)

		# 1 Player Delegate per active player centered in printed Lobby boxes
		var lobby_uvs: Array = tcfg["lobby_uvs"]
		for li in range(active_colors.size()):
			var luv: Array = lobby_uvs[min(li, lobby_uvs.size() - 1)]
			var lpt: Vector2 = _uv_on_board(tx, tz, tw, td, float(luv[0]), float(luv[1]))
			_room.root_spawn_piece("TerraformingMars/pieces/" + str(active_colors[li]) + " Delegate", _make_xform(lpt.x, th + del_half + 0.03, lpt.y), false)

		# Global Event Board + Official Gen 1 Global Event Reveal (Coming + Distant + Neutral Leaders + Dominant Party!)
		var ge: Dictionary = tcfg["ge_board"]
		var gex: float = float(ge["x"])
		var gez: float = float(ge["z"])
		var gew: float = float(ge["w"])
		var ged: float = float(ge["d"])
		var geh: float = float(ge["h"])
		_room.root_spawn_piece(str(ge["entry_path"]), _make_xform(gex, geh / 2.0, gez), true)

		var decks: Dictionary = _layout.get("decks", {})
		var ev_pool: Array = []
		for c in decks.get("turmoil_events", []):
			ev_pool.append(str(c))
		if use_col:
			for c in decks.get("col_events", []):
				ev_pool.append(str(c))
			if use_venus:
				for c in decks.get("venus_col_events", []):
					ev_pool.append(str(c))
		ev_pool.shuffle()
		ge_count = ev_pool.size()

		var ev_parties: Dictionary = _layout.get("event_parties", {})
		var parties_geo: Dictionary = tcfg.get("parties", {})
		var neutral_used: int = 1  # Chairman already placed

		if ev_pool.size() >= 2:
			var ev_coming: String = ev_pool[0]
			var ev_distant: String = ev_pool[1]
			var ev_rest: Array = ev_pool.slice(2, ev_pool.size() - 1)

			var com_pt: Vector2 = _uv_on_board(gex, gez, gew, ged, float(ge["coming_uv"][0]), float(ge["coming_uv"][1]))
			var dist_pt: Vector2 = _uv_on_board(gex, gez, gew, ged, float(ge["distant_uv"][0]), float(ge["distant_uv"][1]))

			# Event #1 face-up in COMING slot, Event #2 face-up in DISTANT slot, remaining face-down deck right beside board!
			_room.root_spawn_piece(ev_coming, _make_xform(com_pt.x, geh + 0.06, com_pt.y), false)
			_room.root_spawn_piece(ev_distant, _make_xform(dist_pt.x, geh + 0.06, dist_pt.y), false)
			_room.hts_spawn_card_stack(ev_rest, _make_xform(gex - gew / 2.0 - 4.2, 0.02, gez + 3.0), true, false)

			# Place Neutral Delegate #1 as Party Leader of Coming event's Distant Party + Dominant Party Marker!
			var p1_key: String = str(ev_parties.get(ev_coming, "Greens"))
			var p2_key: String = str(ev_parties.get(ev_distant, "Greens"))
			var p1_geo: Dictionary = parties_geo.get(p1_key, parties_geo["Greens"])
			var p2_geo: Dictionary = parties_geo.get(p2_key, parties_geo["Greens"])

			var n1_pt: Vector2 = _uv_on_board(tx, tz, tw, td, float(p1_geo["leader"][0]), float(p1_geo["leader"][1]))
			_room.root_spawn_piece("TerraformingMars/pieces/Neutral Delegate", _make_xform(n1_pt.x, th + del_half + 0.03, n1_pt.y), false)
			neutral_used += 1

			# Dominant Party Marker in Event #1's party (wins tie if p1 != p2, or strictly dominates with 2 if p1 == p2!)
			var dm_pt: Vector2 = _uv_on_board(tx, tz, tw, td, float(p1_geo["dom"][0]), float(p1_geo["dom"][1]))
			_room.root_spawn_piece("TerraformingMars/pieces/Dominant Party Marker", _make_xform(dm_pt.x, th + float(mh_dict.get("dominant", 0.76)) / 2.0 + 0.03, dm_pt.y), false)

			# Place Neutral Delegate #2 into Distant event's Distant Party (seat2 if same party as #1, leader if different!)
			var n2_uv: Array = p2_geo["seat2"] if (p2_key == p1_key) else p2_geo["leader"]
			var n2_pt: Vector2 = _uv_on_board(tx, tz, tw, td, float(n2_uv[0]), float(n2_uv[1]))
			_room.root_spawn_piece("TerraformingMars/pieces/Neutral Delegate", _make_xform(n2_pt.x, th + del_half + 0.03, n2_pt.y), false)
			neutral_used += 1

		# Remaining Neutral Delegates in Supply - Neutral Delegates (14 total official neutral delegates!)
		var nd_rem: int = max(1, 14 - neutral_used)
		var nd_pos: Array = tcfg["neutral_bowl_pos"]
		var nd_h: float = float(cont_h.get("Supply - Neutral Delegates", 0.90))
		_room.root_spawn_container("TerraformingMars/containers/Supply - Neutral Delegates", "TerraformingMars/pieces/Neutral Delegate", nd_rem, _make_xform(float(nd_pos[0]), nd_h / 2.0, float(nd_pos[1])), true)

	# 5. COLONIES EXPANSION (Official Colony Count & Exact Track/Moon Cube Placement!)
	var active_colonies: int = 0
	if use_col:
		var ccfg: Dictionary = _layout.get("colonies", {})
		var fb: Dictionary = ccfg["fleets_board"]
		var fbx: float = float(fb["x"])
		var fbz: float = float(fb["z"])
		var fbh: float = float(fb["h"])
		_room.root_spawn_piece(str(fb["entry_path"]), _make_xform(fbx, fbh / 2.0, fbz), true)

		var f_offs: Array = ccfg["fleet_offsets"]
		var fleet_half: float = float(_layout.get("fleet_h", 0.64)) / 2.0
		for fi in range(active_colors.size()):
			var foff: Array = f_offs[min(fi, f_offs.size() - 1)]
			_room.root_spawn_piece("TerraformingMars/pieces/" + str(active_colors[fi]) + " Trade Fleet", _make_xform(fbx + float(foff[0]), fbh + fleet_half + 0.03, fbz + float(foff[1])), false)

		# Official Colony Tile draw count: Solo=4, 2P=5, 3P=5, 4P=6, 5P=7 (or all 11 if checked!)
		var draw_n: int = 11 if use_all_col else (4 if pcount == 1 else (5 if pcount <= 3 else pcount + 2))
		var tile_pool: Array = []
		for t in ccfg.get("tiles", []):
			tile_pool.append(t)
		if not use_all_col:
			tile_pool.shuffle()
		active_colonies = min(draw_n, tile_pool.size())

		var gx0: float = float(ccfg["grid_origin"][0])
		var gz0: float = float(ccfg["grid_origin"][1])
		var stepx: float = float(ccfg["grid_step"][0])
		var stepz: float = float(ccfg["grid_step"][1])
		var gcols: int = int(ccfg["grid_cols"])
		var tstart_uv: Array = ccfg["track_start_uv"]
		var mwait_uv: Array  = ccfg["moon_wait_uv"]
		var cc_half: float = float(_layout.get("colony_cube_h", 0.52)) / 2.0

		for ci in range(active_colonies):
			var ct: Dictionary = tile_pool[ci]
			var cx: float = gx0 + float(ci % gcols) * stepx
			var cz: float = gz0 + float(int(ci / gcols)) * stepz
			var ctw: float = float(ct["w"])
			var ctd: float = float(ct["d"])
			var cth: float = float(ct["h"])
			_room.root_spawn_piece(str(ct["entry_path"]), _make_xform(cx, cth / 2.0, cz), true)
			# Titan/Enceladus/Miranda start on moon image; all others start on white-outlined step 1 (2nd box)!
			var cuv: Array = mwait_uv if bool(ct.get("wait_on_moon", false)) else tstart_uv
			var cpt: Vector2 = _uv_on_board(cx, cz, ctw, ctd, float(cuv[0]), float(cuv[1]))
			_room.root_spawn_piece("TerraformingMars/pieces/Colony Track Cube", _make_xform(cpt.x, cth + cc_half + 0.03, cpt.y), false)

	# 6. BUILD & SHUFFLE CARD DECKS
	var decks_all: Dictionary = _layout.get("decks", {})
	var proj_pool: Array = []
	var corp_pool: Array = []
	var prel_pool: Array = []

	for c in decks_all.get("base_projects", []):
		proj_pool.append(str(c))
	for c in decks_all.get("base_corps", []):
		corp_pool.append(str(c))

	if use_corp_era:
		for c in decks_all.get("corp_era_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("corp_era_corps", []):
			corp_pool.append(str(c))

	if use_prel:
		for c in decks_all.get("prelude_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("prelude_corps", []):
			corp_pool.append(str(c))
		for c in decks_all.get("prelude_preludes", []):
			prel_pool.append(str(c))

	if use_venus:
		for c in decks_all.get("venus_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("venus_corps", []):
			corp_pool.append(str(c))

	if use_col:
		for c in decks_all.get("colonies_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("colonies_corps", []):
			corp_pool.append(str(c))

	if use_turm:
		for c in decks_all.get("turmoil_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("turmoil_corps", []):
			corp_pool.append(str(c))

	if use_prel2:
		for c in decks_all.get("prel2_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("prel2_corps", []):
			corp_pool.append(str(c))
		for c in decks_all.get("prel2_preludes", []):
			prel_pool.append(str(c))
		if use_venus or use_col or use_turm:
			for c in decks_all.get("prel2_exp_projects", []):
				proj_pool.append(str(c))
			for c in decks_all.get("prel2_exp_preludes", []):
				prel_pool.append(str(c))

	if use_promos:
		for c in decks_all.get("promo_projects", []):
			proj_pool.append(str(c))
		for c in decks_all.get("promo_corps", []):
			corp_pool.append(str(c))
		if use_prel or use_prel2:
			for c in decks_all.get("promo_preludes", []):
				prel_pool.append(str(c))

	var dp: Dictionary = _layout.get("deck_positions", {})
	var pp: Array = dp.get("projects", [35.0, -18.0])
	var cp: Array = dp.get("corporations", [36.0, -8.0])
	var prp: Array = dp.get("preludes", [45.5, -8.0])
	var bp: Array = dp.get("beginner_corps", [36.0, -0.5])

	_room.hts_spawn_card_stack(proj_pool, _make_xform(float(pp[0]), 0.02, float(pp[1])), true, true)
	_room.hts_spawn_card_stack(corp_pool, _make_xform(float(cp[0]), 0.02, float(cp[1])), true, true)
	if not prel_pool.empty():
		_room.hts_spawn_card_stack(prel_pool, _make_xform(float(prp[0]), 0.02, float(prp[1])), true, true)
	if use_beg:
		_room.hts_spawn_card_stack(decks_all.get("beginner_corps", []), _make_xform(float(bp[0]), 0.02, float(bp[1])), false, false)

	var summary: String = "%s | %dP (%s, prod=%d, TR=%d) | %d Projects, %d Corps" % [
		str(m["name"]), pcount, "Corp Era" if use_corp_era else "Basic", 0 if use_corp_era else 1, 14 if pcount == 1 else 20, proj_pool.size(), corp_pool.size()
	]
	if not prel_pool.empty():
		summary += ", %d Preludes" % prel_pool.size()
	if use_venus:
		summary += " | Venus"
	if use_col:
		summary += " | %d Colonies" % active_colonies
	if use_turm:
		summary += " | Turmoil (%d Events)" % ge_count
	_set_status("Ready! " + summary)
	hide()

func _is_server() -> bool:
	return _room != null and _room.is_inside_tree() and ((not _room.get_tree().has_network_peer()) or _room.get_tree().is_network_server())

func _relay_action(action: String, payload: Dictionary = {}) -> void:
	if has_meta("_game_ui"):
		var gui = get_meta("_game_ui")
		if gui != null and gui.has_method("send_selector_action"):
			gui.send_selector_action("tm", action, payload)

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
	if action == "apply_setup":
		if _map_opt != null and payload.has("map_idx"):
			_map_opt.select(int(clamp(int(payload["map_idx"]), 0, _map_opt.get_item_count() - 1)))
		if _pc_opt != null and payload.has("pcount"):
			var want_pc = int(payload["pcount"])
			for i in range(_pc_opt.get_item_count()):
				if _pc_opt.get_item_id(i) == want_pc:
					_pc_opt.select(i)
					break
		if _cb_corp_era != null and payload.has("corp_era"): _cb_corp_era.pressed = bool(payload["corp_era"])
		if _cb_beg_corps != null and payload.has("beg_corps"): _cb_beg_corps.pressed = bool(payload["beg_corps"])
		if _cb_prelude != null and payload.has("prelude"): _cb_prelude.pressed = bool(payload["prelude"])
		if _cb_prelude2 != null and payload.has("prelude2"): _cb_prelude2.pressed = bool(payload["prelude2"])
		if _cb_venus != null and payload.has("venus"): _cb_venus.pressed = bool(payload["venus"])
		if _cb_colonies != null and payload.has("colonies"):
			_cb_colonies.pressed = bool(payload["colonies"])
			_on_colonies_toggled(_cb_colonies.pressed)
		if _cb_all_colonies != null and payload.has("all_colonies"): _cb_all_colonies.pressed = bool(payload["all_colonies"])
		if _cb_turmoil != null and payload.has("turmoil"): _cb_turmoil.pressed = bool(payload["turmoil"])
		if _cb_promos != null and payload.has("promos"): _cb_promos.pressed = bool(payload["promos"])
		_on_apply_setup()
