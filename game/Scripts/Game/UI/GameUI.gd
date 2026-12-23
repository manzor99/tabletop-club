# tabletop-club
# Copyright (c) 2020-2026 Benjamin 'drwhut' Beddows.
# Copyright (c) 2021-2026 Tabletop Club contributors (see game/CREDITS.tres).
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

extends Control

enum {
	PLAYER_CONTEXT_VIEW_NOTEBOOK
}

signal about_to_save_table()
signal applying_options(config)
signal clear_paint()
signal clear_pieces()
signal flipping_table()
signal leaving_room()
signal lighting_requested(lamp_color, lamp_intensity, lamp_sunlight)
signal load_table(path)
signal piece_requested(piece_entry, position)
signal piece_requested_in_container(piece_entry, container_name)
signal requesting_room_details()
signal rotation_amount_updated(rotation_amount)
signal save_table(path)
signal skybox_requested(skybox_entry)
signal stopped_saving_table()
signal table_requested(table_entry)
signal undo_state()

onready var _chat_box = $HideableUI/ChatBox
onready var _clear_table_button = $HideableUI/TopPanel/ClearTableButton
onready var _clear_table_dialog = $CanvasLayer/ClearTableConfirmDialog
onready var _flip_table_button = $HideableUI/TopPanel/FlipTableButton
onready var _game_menu_background = $CanvasLayer/GameMenuBackground
onready var _games_dialog = $CanvasLayer/GamesDialog
onready var _hideable_ui = $HideableUI
onready var _multiplayer_container = $HideableUI/MultiplayerContainer
onready var _notebook_dialog = $CanvasLayer/NotebookDialog
onready var _objects_dialog = $CanvasLayer/ObjectsDialog
onready var _options_menu = $CanvasLayer/OptionsMenu
onready var _player_context_menu = $HideableUI/PlayerContextMenu
onready var _player_list_container = $HideableUI/MultiplayerContainer/PlayerListContainer
onready var _room_code_label = $HideableUI/MultiplayerContainer/RoomCodeLabel
onready var _room_code_toggle_button = $HideableUI/MultiplayerContainer/RoomCodeVisibleContainer/RoomCodeToggleButton
onready var _room_dialog = $CanvasLayer/RoomDialog
onready var _rotation_option = $HideableUI/TopPanel/RotationOption
onready var _save_dialog = $CanvasLayer/GameMenuBackground/SaveDialog
onready var _undo_button = $HideableUI/TopPanel/UndoButton

export(bool) var show_errors: bool = true
export(bool) var show_warnings: bool = true

var spawn_point_container_name: String = ""
var spawn_point_origin: Vector3 = Vector3.ZERO
var spawn_point_temp_offset: Vector3 = Vector3.ZERO

var _room_code: String = ""
var _room_code_visible: bool = true

var _player_context_menu_id: int = -1
var _root_selector = null
var _hts_selector = null
var _heg_selector = null
var _ark_selector = null
var _tm_selector = null
var _root_room = null
var _root_auto_zoom_btn: Button = null

func add_notification_info(message: String) -> void:
	_chat_box.add_raw_message("[color=aqua][INFO][/color] %s" % message, true)

func add_notification_warning(message: String) -> void:
	if show_warnings:
		_chat_box.add_raw_message("[color=yellow][WARN] %s[/color]" % message, false)

func add_notification_error(message: String) -> void:
	if show_errors:
		_chat_box.add_raw_message("[color=red][ERROR] %s[/color]" % message, false)

# Apply options from the options menu.
# config: The options to apply.
func apply_options(config: ConfigFile) -> void:
	_chat_box.apply_options(config)
	
	var old_show_errors   = show_errors
	var old_show_warnings = show_warnings
	show_errors   = config.get_value("general", "show_errors")
	show_warnings = config.get_value("general", "show_warnings")
	var show_errors_changed   = (show_errors != old_show_errors)
	var show_warnings_changed = (show_warnings != old_show_warnings)
	
	if show_errors_changed and (not show_errors):
		_chat_box.clear_tag("color=red")
	
	if show_warnings_changed and (not show_warnings):
		_chat_box.clear_tag("color=yellow")

# Hide the multiplayer section of the UI.
func hide_multiplayer_ui() -> void:
	_multiplayer_container.visible = false

# Popup the objects menu dialog.
func popup_objects_dialog() -> void:
	_objects_dialog.popup_centered()

# Re-configure all of the asset dialogs, forcing them to read the AssetDB again.
# Use this if you know the AssetDB contents have changed.
func reconfigure_asset_dialogs() -> void:
	_objects_dialog.reconfigure()
	_games_dialog.reconfigure()
	_room_dialog.reconfigure()

# Set the room code that is displayed in the UI.
# room_code: The room code to display.
func set_room_code(room_code: String) -> void:
	_room_code = room_code
	_update_room_code_display()

# Set the room details in the room dialog.
# table_entry: The table's asset DB entry.
# skybox_entry: The skybox's asset DB entry.
# lamp_color: The color of the room lamp.
# lamp_intensity: The intensity of the room lamp.
# lamp_sunlight: If the room lamp is emitting sunlight.
func set_room_details(table_entry: Dictionary, skybox_entry: Dictionary,
	lamp_color: Color, lamp_intensity: float, lamp_sunlight: bool) -> void:
	
	_room_dialog.set_room_details(table_entry, skybox_entry, lamp_color,
		lamp_intensity, lamp_sunlight)

# Set the table flipped status, so the flip table button can be updated.
# flip_table_status: If true, the table is assumed to have been flipped, and
# the flip table button is disabled. Otherwise, the table is assumed to be in
# it's normal state, and the button is enabled.
func set_flip_table_status(flip_table_status: bool) -> void:
	_flip_table_button.disabled = flip_table_status
	_clear_table_button.disabled = flip_table_status

func _ready():
	_clear_table_dialog.add_button(tr("Clear Paint"), false, "clear_paint")
	
	Lobby.connect("player_added", self, "_on_Lobby_player_added")
	Lobby.connect("player_modified", self, "_on_Lobby_player_modified")
	Lobby.connect("player_removed", self, "_on_Lobby_player_removed")
	
	if Global.error_reporter != null:
		Global.error_reporter.connect("error_received", self, "_on_error_received")
		Global.error_reporter.connect("warning_received", self, "_on_warning_received")
	else:
		push_warning("ErrorReporter does not exist! Make sure to install the TabletopClub Godot module.")
	
	Global.connect("censor_changed", self, "_on_Global_censor_changed")
	
	# Make sure we emit the signal when all of the nodes are ready:
	call_deferred("_set_rotation_amount")
	
	# Make the save dialog point to the default "saves" folder.
	_save_dialog.save_dir = Global.get_output_subdir("saves").get_current_dir()
	
	add_notification_info(tr("Welcome to Tabletop Club!"))
	add_notification_info(tr("To view a list of commands, type /? or /help in this chat box."))
	_init_root_zoom_button()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		_game_menu_background.visible = not _game_menu_background.visible
		if not _game_menu_background.visible:
			_options_menu.visible = false
	
	elif event.is_action_pressed("game_toggle_ui"):
		_hideable_ui.visible = not _hideable_ui.visible

# Popup the save dialog in the given mode.
# save_mode: If the save dialog should open in save mode.
func _popup_save_dialog(save_mode: bool) -> void:
	_save_dialog.save_mode = save_mode
	_save_dialog.popup_centered()
	
	if save_mode:
		emit_signal("about_to_save_table")

# Call to emit a signal for the camera to set it's piece rotation amount.
func _set_rotation_amount() -> void:
	if _rotation_option.selected >= 0:
		var deg_id = _rotation_option.get_item_id(_rotation_option.selected)
		var deg_text = _rotation_option.get_item_text(deg_id)
		deg_text = deg_text.replace("°", "")
		var rad = deg2rad(float(deg_text))
		emit_signal("rotation_amount_updated", rad)

# Update the player list based on what is in the Lobby.
func _update_player_list() -> void:
	var player_id_list: Array = Lobby.get_player_list()
	
	# Before setting the names, check if there are any labels for players who
	# have since left the game.
	for label in _player_list_container.get_children():
		if label.name.is_valid_integer():
			if not int(label.name) in player_id_list:
				if label.is_connected("meta_clicked", self, "_on_player_label_clicked"):
					label.disconnect("meta_clicked", self, "_on_player_label_clicked")
				
				_player_list_container.remove_child(label)
				label.queue_free()
		else:
			push_warning("Player label name %s is not an integer, ignoring." % label.name)
	
	for player_id in player_id_list:
		var player_id_str = str(player_id)
		var label: RichTextLabel = null
		
		if _player_list_container.has_node(player_id_str):
			label = _player_list_container.get_node(player_id_str)
		else:
			label = RichTextLabel.new()
			label.name = player_id_str
			label.rect_min_size.y = 20
			label.bbcode_enabled = true
			label.scroll_active = false
			
			label.meta_underlined = false
			label.connect("meta_clicked", self, "_on_player_label_clicked")
			
			_player_list_container.add_child(label)
		
		if label == null:
			push_error("Label for player %d could not be created!" % player_id)
			continue
		
		label.bbcode_text = "[right][url=%d]%s[/url][/right]" % [player_id,
				Lobby.get_name_bb_code(player_id)]

# Update the room code display.
func _update_room_code_display() -> void:
	var room_code_display = _room_code
	if not _room_code_visible:
		room_code_display = "*".repeat(_room_code.length())
	
	var text = "[right]" + tr("Room Code: [b]%s[/b]") % room_code_display + " [/right]"
	_room_code_label.bbcode_text = text
	
	if _room_code_visible:
		_room_code_toggle_button.text = tr("Hide Room Code")
	else:
		_room_code_toggle_button.text = tr("Show Room Code")

func _on_BackToGameButton_pressed():
	_game_menu_background.visible = false

func _on_ClearTableButton_pressed():
	_clear_table_dialog.popup_centered()

func _on_ClearTableConfirmDialog_confirmed():
	emit_signal("clear_pieces")

func _on_ClearTableConfirmDialog_custom_action(action: String):
	if action == "clear_paint":
		_clear_table_dialog.visible = false
		emit_signal("clear_paint")
	else:
		push_error("Unknown custom action '%s'!" % action)

func _on_DesktopButton_pressed():
	emit_signal("leaving_room")
	get_tree().quit()

func _on_error_received(function: String, file: String, line: int,
	error: String, _errorexp: String):
	
	# In the event that an error is caused by this code, disconnect the signal
	# so that a stack overflow does not occur.
	if Global.error_reporter != null and Global.error_reporter.is_connected("error_received", self, "_on_error_received"):
		Global.error_reporter.disconnect("error_received", self, "_on_error_received")
	
	# An error could occur while the chat box was in the middle of drawing (in
	# another thread), so wait until a time where the chat box is guaranteed
	# to not be in the middle of it's _draw().
	call_deferred("add_notification_error", "%s:%d %s: %s" % [file, line,
			function, error])
	
	if Global.error_reporter != null and not Global.error_reporter.is_connected("error_received", self, "_on_error_received"):
		Global.error_reporter.connect("error_received", self, "_on_error_received")

func _on_FlipTableButton_pressed():
	emit_signal("flipping_table")

func _on_GameMenuButton_pressed():
	_game_menu_background.visible = true

func _on_GamesButton_pressed():
	_games_dialog.popup_centered()

func _on_GamesDialog_entry_requested(_pack: String, _type: String, entry: Dictionary):
	_games_dialog.visible = false
	emit_signal("load_table", entry["table_path"])

func _on_GameUI_tree_exiting():
	if Global.error_reporter != null:
		if Global.error_reporter.is_connected("error_received", self, "_on_error_received"):
			Global.error_reporter.disconnect("error_received", self, "_on_error_received")
		
		if Global.error_reporter.is_connected("warning_received", self, "_on_warning_received"):
			Global.error_reporter.disconnect("warning_received", self, "_on_warning_received")

func _on_Global_censor_changed():
	_update_player_list()

func _on_LoadGameButton_pressed():
	_popup_save_dialog(false)

func _on_Lobby_player_added(id: int):
	var name = Lobby.get_name_bb_code(id)
	add_notification_info(tr("%s has joined the game.") % name)
	_update_player_list()

func _on_Lobby_player_modified(id: int, old: Dictionary):
	if not old.empty():
		var old_name = Lobby.get_name_bb_code_custom(old)
		var new_name = Lobby.get_name_bb_code(id)
		add_notification_info(tr("%s changed their name to %s") % [old_name, new_name])
	_update_player_list()

func _on_Lobby_player_removed(id: int):
	var name = Lobby.get_name_bb_code(id)
	add_notification_info(tr("%s has left the game.") % name)
	call_deferred("_update_player_list")
	
	# Hide the context menu if it was for the player that just left.
	if _player_context_menu_id == id:
		_player_context_menu.visible = false

func _on_MainMenuButton_pressed():
	emit_signal("leaving_room")
	Global.start_main_menu()

func _on_NotebookButton_pressed():
	_notebook_dialog.popup_edit_mode()

func _on_ObjectsButton_pressed():
	spawn_point_container_name = ""
	spawn_point_temp_offset = Vector3()
	popup_objects_dialog()

func _on_ObjectsDialog_entry_requested(_pack: String, _type: String, entry: Dictionary):
	if spawn_point_container_name.empty():
		emit_signal("piece_requested", entry, spawn_point_origin + spawn_point_temp_offset)
	else:
		emit_signal("piece_requested_in_container", entry, spawn_point_container_name)

func _on_OptionsButton_pressed():
	_options_menu.visible = true

func _on_OptionsMenu_applying_options(config: ConfigFile):
	emit_signal("applying_options", config)

func _on_PlayerContextMenu_id_pressed(id: int):
	match id:
		PLAYER_CONTEXT_VIEW_NOTEBOOK:
			_notebook_dialog.popup_view_mode(_player_context_menu_id)
		_:
			push_error("Invalid ID for PlayerContextMenu (%d)!" % id)
			return

func _on_player_label_clicked(player_id_str: String) -> void:
	if not player_id_str.is_valid_integer():
		push_error("Invalid player ID from label!")
		return
	
	_player_context_menu_id = int(player_id_str)
	
	if not Lobby.player_exists(_player_context_menu_id):
		push_error("Player with ID %d does not exist!" % _player_context_menu_id)
		return
	
	# For now, do not open the context menu for self.
	if _player_context_menu_id == get_tree().get_network_unique_id():
		return
	
	_player_context_menu.clear()
	_player_context_menu.add_item(tr("View notebook"), PLAYER_CONTEXT_VIEW_NOTEBOOK)
	
	_player_context_menu.rect_position = get_viewport().get_mouse_position()
	_player_context_menu.set_as_minsize()
	_player_context_menu.popup()

func _on_Room_undo_stack_empty():
	_undo_button.disabled = true

func _on_Room_undo_stack_pushed():
	_undo_button.disabled = false

func _on_RoomButton_pressed():
	_room_dialog.popup_centered()

func _on_RoomCodeToggleButton_pressed():
	_room_code_visible = not _room_code_visible
	_update_room_code_display()

func _on_RoomDialog_requesting_room_details():
	emit_signal("requesting_room_details")

func _on_RoomDialog_setting_lighting(lamp_color: Color, lamp_intensity: float,
	lamp_sunlight: bool):
	
	_room_dialog.visible = false
	emit_signal("lighting_requested", lamp_color, lamp_intensity, lamp_sunlight)

func _on_RoomDialog_setting_skybox(skybox_entry: Dictionary):
	_room_dialog.visible = false
	emit_signal("skybox_requested", skybox_entry)

func _on_RoomDialog_setting_table(table_entry: Dictionary):
	_room_dialog.visible = false
	emit_signal("table_requested", table_entry)

func _on_RotationOption_item_selected(_index: int):
	_set_rotation_amount()

func _on_SaveDialog_load_file(path: String):
	emit_signal("load_table", path)
	_game_menu_background.visible = false

func _on_SaveDialog_popup_hide():
	if _save_dialog.save_mode:
		emit_signal("stopped_saving_table")

func _on_SaveDialog_save_file(path: String):
	emit_signal("save_table", path)
	_game_menu_background.visible = false

func _on_SaveGameButton_pressed():
	_popup_save_dialog(true)

func _on_UndoButton_pressed():
	emit_signal("undo_state")

func _on_warning_received(function: String, file: String, line: int,
	error: String, _errorexp: String):
	
	# Do not show any warnings that are generated by physics interpolation -
	# the code sets RigidBody transforms outside of the physics thread a lot,
	# and it may end up spamming the chat box.
	if error.begins_with("[Physics interpolation]"):
		return
	
	# Do not show this specific warning from the WebRTC library, as it has been
	# confirmed by the developers that it is harmless (may be generated if e.g.
	# could not connect via IPv6).
	elif error.ends_with("juice: Send failed, errno=10051"):
		return
	
	# In the event that a warning is caused by this code, disconnect the signal
	# so that a stack overflow does not occur.
	if Global.error_reporter != null and Global.error_reporter.is_connected("warning_received", self, "_on_warning_received"):
		Global.error_reporter.disconnect("warning_received", self, "_on_warning_received")
	
	# An error could occur while the chat box was in the middle of drawing (in
	# another thread), so wait until a time where the chat box is guaranteed
	# to not be in the middle of it's _draw().
	call_deferred("add_notification_warning", "%s:%d %s: %s" % [file, line,
			function, error])
	
	if Global.error_reporter != null and not Global.error_reporter.is_connected("warning_received", self, "_on_warning_received"):
		Global.error_reporter.connect("warning_received", self, "_on_warning_received")

func _init_root_zoom_button() -> void:
	var top_panel = $HideableUI/TopPanel
	if top_panel != null and not top_panel.has_node("RootAutoZoomButton"):
		var zbtn = Button.new()
		zbtn.name = "RootAutoZoomButton"
		zbtn.toggle_mode = true
		zbtn.pressed = true
		zbtn.text = "Card Zoom: ON"
		zbtn.hint_tooltip = "Toggle card hover preview (Hold Alt or Z over any board/card anytime to magnify)"
		zbtn.connect("toggled", self, "_on_RootAutoZoom_toggled")
		top_panel.add_child(zbtn)
		top_panel.move_child(zbtn, 2)
		_root_auto_zoom_btn = zbtn

func _on_RootAutoZoom_toggled(pressed: bool) -> void:
	if _root_auto_zoom_btn != null:
		_root_auto_zoom_btn.text = "Card Zoom: ON" if pressed else "Card Zoom: OFF"
	if _root_room != null:
		_root_room.root_set_auto_zoom_cards(pressed)

func init_root_selector(room) -> void:
	_root_room = room
	if _root_selector == null:
		var cls = load("res://Scripts/Game/UI/RootSelector.gd")
		if cls != null:
			_root_selector = cls.new()
			$CanvasLayer.add_child(_root_selector)
	if _root_selector != null:
		_root_selector.set_meta("_game_ui", self)
		_root_selector.setup(room)
	if _hts_selector == null:
		var hcls = load("res://Scripts/Game/UI/HereToSlaySelector.gd")
		if hcls != null:
			_hts_selector = hcls.new()
			$CanvasLayer.add_child(_hts_selector)
	if _hts_selector != null:
		_hts_selector.set_meta("_game_ui", self)
		_hts_selector.setup(room)
	if _heg_selector == null:
		var heg_cls = load("res://Scripts/Game/UI/HegemonySelector.gd")
		if heg_cls != null:
			_heg_selector = heg_cls.new()
			$CanvasLayer.add_child(_heg_selector)
	if _heg_selector != null:
		_heg_selector.set_meta("_game_ui", self)
		_heg_selector.setup(room)
	if _ark_selector == null:
		var ark_cls = load("res://Scripts/Game/UI/ArkNovaSelector.gd")
		if ark_cls != null:
			_ark_selector = ark_cls.new()
			$CanvasLayer.add_child(_ark_selector)
	if _ark_selector != null:
		_ark_selector.set_meta("_game_ui", self)
		_ark_selector.setup(room)
	if _tm_selector == null:
		var tm_cls = load("res://Scripts/Game/UI/TerraformingMarsSelector.gd")
		if tm_cls != null:
			_tm_selector = tm_cls.new()
			$CanvasLayer.add_child(_tm_selector)
	if _tm_selector != null:
		_tm_selector.set_meta("_game_ui", self)
		_tm_selector.setup(room)

func is_selector_server() -> bool:
	return (not get_tree().has_network_peer()) or get_tree().is_network_server()

func send_3d_selector_click(entry_path: String, u: float, v: float, board_pos: Vector3) -> void:
	if is_selector_server():
		_apply_3d_selector_click_on_server(entry_path, u, v, board_pos)
	else:
		rpc_id(1, "request_3d_selector_click", entry_path, u, v, board_pos)

func send_selector_action(selector_key: String, action: String, payload: Dictionary = {}) -> void:
	if is_selector_server():
		_apply_selector_action_on_server(selector_key, action, payload)
	else:
		rpc_id(1, "request_selector_action", selector_key, action, payload)

master func request_3d_selector_click(entry_path: String, u: float, v: float, board_pos: Vector3) -> void:
	if get_tree().is_network_server():
		_apply_3d_selector_click_on_server(entry_path, u, v, board_pos, true, get_tree().get_rpc_sender_id())

master func request_reset_seat(board_pos: Vector3) -> void:
	if get_tree().is_network_server():
		_apply_reset_seat_on_server(board_pos)

master func request_selector_action(selector_key: String, action: String, payload: Dictionary) -> void:
	if get_tree().is_network_server():
		_apply_selector_action_on_server(selector_key, action, payload)

func request_selector_layout_from_server(selector_key: String) -> void:
	if not is_selector_server():
		rpc_id(1, "request_selector_layout", selector_key)

master func request_selector_layout(selector_key: String) -> void:
	if not get_tree().is_network_server():
		return
	var sender_id: int = get_tree().get_rpc_sender_id()
	if sender_id <= 1:
		return
	if selector_key == "hts" and _hts_selector != null and _hts_selector.has_method("get_client_layout_payload"):
		rpc_id(sender_id, "receive_selector_layout", selector_key, _hts_selector.get_client_layout_payload())

puppet func receive_selector_layout(selector_key: String, layout_data: Dictionary) -> void:
	if selector_key == "hts" and _hts_selector != null and _hts_selector.has_method("apply_synced_layout"):
		_hts_selector.apply_synced_layout(layout_data)

func send_open_hts_dialog_to_client(peer_id: int, initial_tab: int, focus_seat: int) -> void:
	if get_tree().is_network_server() and peer_id > 1:
		rpc_id(peer_id, "client_open_hts_dialog", initial_tab, focus_seat)

puppet func client_open_hts_dialog(initial_tab: int, focus_seat: int) -> void:
	if _hts_selector != null:
		_hts_selector.open_dialog(initial_tab, focus_seat)

func _apply_3d_selector_click_on_server(entry_path: String, u: float, v: float, board_pos: Vector3, from_remote_client: bool = false, remote_sender_id: int = 0) -> void:
	if entry_path.begins_with("HereToSlay/"):
		if _hts_selector != null:
			_hts_selector.handle_3d_board_click(entry_path, u, v, board_pos, from_remote_client, remote_sender_id)
		return
	on_root_selector_clicked(entry_path, u, v, board_pos)

func _apply_selector_action_on_server(selector_key: String, action: String, payload: Dictionary) -> void:
	var sel = null
	match selector_key:
		"root":
			sel = _root_selector
		"hts":
			sel = _hts_selector
		"heg":
			sel = _heg_selector
		"ark":
			sel = _ark_selector
		"tm":
			sel = _tm_selector
	if sel != null and sel.has_method("srv_execute_action"):
		sel.srv_execute_action(action, payload)

func on_root_selector_clicked(entry_path: String, u: float, v: float, board_pos: Vector3) -> void:
	if entry_path.begins_with("HereToSlay/"):
		if _hts_selector != null:
			_hts_selector.handle_3d_board_click(entry_path, u, v, board_pos)
		return
	# If we are a multiplayer client clicking a direct 3D seat/picker plaque, relay directly to the host
	# so clients don't need local *_layout.json files for 3D portrait clicks to work!
	if not is_selector_server():
		if ("/boards/Selector - Seat " in entry_path) or ("/boards/Selector - Vagabond Picker" in entry_path) or ("/boards/Selector - Knaves Picker" in entry_path):
			send_3d_selector_click(entry_path, u, v, board_pos)
			return
	if entry_path.begins_with("Hegemony/"):
		if _heg_selector != null:
			_heg_selector.handle_3d_board_click(entry_path, u, v, board_pos)
		return
	if entry_path.begins_with("ArkNova/"):
		if _ark_selector != null:
			_ark_selector.handle_3d_board_click(entry_path, u, v, board_pos)
		return
	if entry_path.begins_with("TerraformingMars/"):
		if _tm_selector != null:
			_tm_selector.handle_3d_board_click(entry_path, u, v, board_pos)
		return
	if _root_selector == null:
		return
	_root_selector.handle_3d_board_click(entry_path, u, v, board_pos)

func on_root_reset_seat_requested(board_pos: Vector3) -> void:
	if is_selector_server():
		_apply_reset_seat_on_server(board_pos)
	else:
		rpc_id(1, "request_reset_seat", board_pos)

func _apply_reset_seat_on_server(board_pos: Vector3) -> void:
	if _root_room != null and not _root_room.root_find_by_entry("HereToSlay/boards/Center Playmat").empty():
		if _hts_selector != null:
			_hts_selector.reset_seat_near(board_pos)
		return
	if _root_room != null and not _root_room.root_find_by_entry("Hegemony/boards/Main Game Board").empty():
		if _heg_selector != null:
			_heg_selector.reset_seat_near(board_pos)
		return
	if _root_room != null and not _root_room.root_find_by_entry("ArkNova/boards/Main Game Board").empty():
		if _ark_selector != null:
			_ark_selector.reset_seat_near(board_pos)
		return
	if _root_selector == null:
		return
	_root_selector.reset_seat_near(board_pos)
