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

extends Spatial

enum {
	CONTEXT_CARDS_PUT_IN_HAND = 1,
	
	CONTEXT_PIECE_COPY,
	CONTEXT_PIECE_CUT,
	CONTEXT_PIECE_DELETE,
	CONTEXT_PIECE_DETAILS,
	CONTEXT_PIECE_LOCK,
	CONTEXT_PIECE_PASTE,
	CONTEXT_PIECE_UNLOCK,
	
	CONTEXT_PIECE_CONTAINER_ADD,
	CONTEXT_PIECE_CONTAINER_ADD_SELECTED,
	CONTEXT_PIECE_CONTAINER_PEEK,
	
	CONTEXT_STACK_COLLECT_ALL,
	CONTEXT_STACK_COLLECT_INDIVIDUALS,
	CONTEXT_STACK_ORIENT_ALL_DOWN,
	CONTEXT_STACK_ORIENT_ALL_UP,
	CONTEXT_STACK_SHUFFLE,
	
	CONTEXT_STACK_SORT_NAME,
	CONTEXT_STACK_SORT_SUIT,
	CONTEXT_STACK_SORT_VALUE,
	
	CONTEXT_STACKABLE_PIECE_COLLECT_SELECTED
}

enum {
	CONTEXT_TABLE_PASTE = 1,
	CONTEXT_TABLE_SET_SPAWN_POINT,
	CONTEXT_TABLE_SPAWN_OBJECT
}

enum {
	TOOL_CURSOR,
	TOOL_FLICK,
	TOOL_RULER,
	TOOL_HIDDEN_AREA,
	TOOL_PAINT,
	TOOL_ERASE
}

signal adding_cards_to_hand(cards, id) # If id is 0, add to nearest hand.
signal adding_pieces_to_container(container, pieces)
signal root_selector_clicked(entry_path, u, v, board_pos)
signal root_draw_one_card_requested(stack)
signal root_reset_seat_requested(board_pos)
signal root_corvid_claim_requested(claim)
signal clipboard_paste(position)
signal clipboard_yank(pieces)
signal collect_pieces_requested(pieces)
signal container_release_random_requested(container, n)
signal container_release_these_requested(container, names)
signal dealing_cards(stack, n)
signal erasing(pos1, pos2, size)
signal hover_piece_requested(piece, offset)
signal hover_pieces_requested(pieces, offsets)
signal painting(pos1, pos2, color, size)
signal placing_hidden_area(point1, point2)
signal pop_stack_requested(stack, n)
signal removing_hidden_area(hidden_area)
signal removing_pieces(pieces)
signal selecting_all_pieces()
signal setting_hidden_area_preview_points(point1, point2)
signal setting_hidden_area_preview_visible(is_visible)
signal setting_hover_position_multiple(position)
signal setting_spawn_point(position)
signal spawning_fast_circle()
signal spawning_piece_at(position)
signal spawning_piece_in_container(container_name)
signal stack_collect_all_requested(stack, collect_stacks)


onready var _box_selection_rect = $CanvasLayer/BoxSelectionRect
onready var _brush_color_picker = $CanvasLayer/PaintToolMenu/MarginContainer/VBoxContainer/BrushColorPickerButton
onready var _brush_size_label = $CanvasLayer/PaintToolMenu/MarginContainer/VBoxContainer/HBoxContainer/BrushSizeValueLabel
onready var _brush_size_slider = $CanvasLayer/PaintToolMenu/MarginContainer/VBoxContainer/HBoxContainer/BrushSizeValueSlider
onready var _camera = $Camera
onready var _camera_ui = $CanvasLayer/CameraUI
onready var _color_picker = $CanvasLayer/PieceContextMenu/ColorMenu/ColorPicker
onready var _container_content_dialog = $CanvasLayer/ContainerContentDialog
onready var _control_hint_label = $CanvasLayer/CameraUI/ControlHintLabel
onready var _cursors = $Cursors
onready var _deal_cards_spin_box_button = $CanvasLayer/PieceContextMenu/DealCardsMenu/DealCardsSpinBoxButton
onready var _debug_info_label = $CanvasLayer/CameraUI/DebugInfoLabel
onready var _details_dialog = $CanvasLayer/DetailsDialog
onready var _dice_value_button = $CanvasLayer/PieceContextMenu/DiceValueMenu/VBoxContainer/HBoxContainer/DiceValueButton
onready var _erase_tool_menu = $CanvasLayer/EraseToolMenu
onready var _eraser_size_label = $CanvasLayer/EraseToolMenu/MarginContainer/VBoxContainer/HBoxContainer/EraserSizeValueLabel
onready var _eraser_size_slider = $CanvasLayer/EraseToolMenu/MarginContainer/VBoxContainer/HBoxContainer/EraserSizeValueSlider
onready var _flick_line = $CanvasLayer/FlickLine
onready var _flick_strength_value_label = $CanvasLayer/FlickToolMenu/MarginContainer/VBoxContainer/HBoxContainer/FlickStrengthValueLabel
onready var _flick_strength_value_slider = $CanvasLayer/FlickToolMenu/MarginContainer/VBoxContainer/HBoxContainer/FlickStrengthValueSlider
onready var _flick_tool_menu = $CanvasLayer/FlickToolMenu
onready var _hand_preview_rect = $HandPreviewRect
onready var _mouse_grab = $MouseGrab
onready var _paint_tool_menu = $CanvasLayer/PaintToolMenu
onready var _piece_context_menu = $CanvasLayer/PieceContextMenu
onready var _ruler_scale_slider = $CanvasLayer/RulerToolMenu/MarginContainer/VBoxContainer/HBoxContainer/RulerScaleSlider
onready var _ruler_scale_spin_box = $CanvasLayer/RulerToolMenu/MarginContainer/VBoxContainer/HBoxContainer/RulerScaleSpinBox
onready var _ruler_system_button = $CanvasLayer/RulerToolMenu/MarginContainer/VBoxContainer/SystemButton
onready var _ruler_tool_menu = $CanvasLayer/RulerToolMenu
onready var _rulers = $CanvasLayer/Rulers
onready var _sort_menu = $CanvasLayer/PieceContextMenu/SortMenu
onready var _speaker_menu = $CanvasLayer/PieceContextMenu/SpeakerMenu
onready var _speaker_pause_button = $CanvasLayer/PieceContextMenu/SpeakerMenu/VBoxContainer/HBoxContainer/SpeakerPauseButton
onready var _speaker_play_stop_button = $CanvasLayer/PieceContextMenu/SpeakerMenu/VBoxContainer/HBoxContainer/SpeakerPlayStopButton
onready var _speaker_positional_button = $CanvasLayer/PieceContextMenu/SpeakerMenu/VBoxContainer/SpeakerPositionalButton
onready var _speaker_track_label = $CanvasLayer/PieceContextMenu/SpeakerMenu/VBoxContainer/SpeakerTrackLabel
onready var _speaker_volume_slider = $CanvasLayer/PieceContextMenu/SpeakerMenu/VBoxContainer/SpeakerVolumeSlider
onready var _table_context_menu = $CanvasLayer/TableContextMenu
onready var _take_off_top_spin_box_button = $CanvasLayer/PieceContextMenu/TakeOffTopMenu/TakeOffTopSpinBoxButton
onready var _timer_countdown_time = $CanvasLayer/PieceContextMenu/TimerMenu/VBoxContainer/CountdownContainer/TimerCountdownTime
onready var _timer_menu = $CanvasLayer/PieceContextMenu/TimerMenu
onready var _timer_pause_button = $CanvasLayer/PieceContextMenu/TimerMenu/VBoxContainer/TimerPauseButton
onready var _timer_start_stop_countdown_button = $CanvasLayer/PieceContextMenu/TimerMenu/VBoxContainer/CountdownContainer/StartStopCountdownButton
onready var _timer_start_stop_stopwatch_button = $CanvasLayer/PieceContextMenu/TimerMenu/VBoxContainer/StartStopStopwatchButton
onready var _timer_time_label = $CanvasLayer/PieceContextMenu/TimerMenu/VBoxContainer/TimerTimeLabel
onready var _track_dialog = $CanvasLayer/TrackDialog
onready var _transform_piece_pos_x = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/PositionContainer/PosXSpinBox
onready var _transform_piece_pos_y = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/PositionContainer/PosYSpinBox
onready var _transform_piece_pos_z = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/PositionContainer/PosZSpinBox
onready var _transform_piece_rot_x = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/RotationContainer/RotXSpinBox
onready var _transform_piece_rot_y = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/RotationContainer/RotYSpinBox
onready var _transform_piece_rot_z = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/RotationContainer/RotZSpinBox
onready var _transform_piece_sca_x = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/ScaleContainer/ScaXSpinBox
onready var _transform_piece_sca_y = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/ScaleContainer/ScaYSpinBox
onready var _transform_piece_sca_z = $CanvasLayer/PieceContextMenu/TransformMenu/VBoxContainer/ScaleContainer/ScaZSpinBox

const CURSOR_LERP_SCALE = 100.0
const CURSOR_MAX_DIST = 10000.0
const FLICK_MODIFIER = 10.0
const GRABBING_FAST_MIN_MOUSE_SPEED_SQ = 1000.0
const GRABBING_SLOW_TIME = 0.25
const HOVER_Y_MIN = 1.0
const MOVEMENT_ACCEL_SCALAR = 0.125
const MOVEMENT_DECEL_SCALAR = 0.25
const RAY_LENGTH = 1000
const ROTATION_Y_MAX = -0.2
const ROTATION_Y_MIN = -1.5
const TIMER_UPDATE_INTERVAL = 0.5
const ZOOM_ACCEL_SCALAR = 3.0
const ZOOM_CAMERA_NEAR_SCALAR = 0.01
const ZOOM_DISTANCE_MIN = 2.0
const ZOOM_DISTANCE_MAX = 200.0

export(bool) var hand_preview_enabled: bool = true
export(float) var hand_preview_delay: float = 0.5
export(bool) var hold_left_click_to_move: bool = false
export(float) var lift_sensitivity: float = 1.0
export(float) var max_speed: float = 10.0
export(bool) var piece_rotate_invert: bool = false
export(float) var rotation_sensitivity_x: float = -0.01
export(float) var rotation_sensitivity_y: float = -0.01
export(float) var zoom_sensitivity: float = 1.0

var clipboard_contents: Dictionary = {}
var clipboard_yank_position: Vector3 = Vector3()
var send_cursor_position: bool = false

var _box_select_init_pos = Vector2()
var _container_multi_context: PieceContainer = null
var _cursor_on_table = false
var _cursor_position = Vector3()
var _drag_camera_anchor = Vector3()
var _fast_circle_seq = []
var _flick_piece_origin = Vector3()
var _flick_placing_point2 = false
var _future_clipboard_position = Vector3()
var _grabbing_time = 0.0
var _hidden_area_mouse_is_over: HiddenArea = null
var _hidden_area_placing_point2 = false
var _hidden_area_point1 = Vector3()
var _hidden_area_point2 = Vector3()
var _hover_y_pos_base = 3.8
var _hover_y_pos_offset = 0.0
var _initial_transform = Transform.IDENTITY
var _initial_zoom = 0.0
const CONTEXT_DICE_ROLL = 9901
const CONTEXT_ROOT_RESET_SEAT = 9902
const CONTEXT_ROOT_CORVID_CLAIM = 9903
const CONTEXT_ROOT_CORVID_RELEASE = 9904
const CONTEXT_PIECE_TOGGLE_STAND = 9905
var _is_box_selecting = false
var root_auto_zoom_cards: bool = true
var root_corvid_owner_id: int = 0
var _root_zoom_panel: PanelContainer = null
var _root_zoom_vbox: VBoxContainer = null
var _root_zoom_label: Label = null
var _root_zoom_rect: TextureRect = null
var _root_card_2d_mat: ShaderMaterial = null
var _root_zoom_last_piece = null
var _root_zoom_last_manual: bool = false
var _root_zoom_last_flipped: bool = false
var _root_hover_piece = null
var _root_hover_time: float = 0.0
var _root_btn_layout: Dictionary = {}
var _root_btn_layout_loaded: bool = false
var _root_btn_hl: MeshInstance = null
var _root_btn_last_key: String = ""
var _root_btn_cursor_hand: bool = false
var _hts_btn_layout: Dictionary = {}
var _heg_btn_layout: Dictionary = {}
var _ark_btn_layout: Dictionary = {}
var _root_lmb_press_pos: Vector2 = Vector2.ZERO
var _root_lmb_press_stack = null
var _is_dragging_camera = false
var _is_erasing = false
var _is_grabbing_selected = false
var _is_hovering_selected = false
var _is_painting = false
var _last_paint_position = Vector3()
var _last_sent_cursor_position = Vector3()
var _move_down = false
var _move_left = false
var _move_right = false
var _move_up = false
var _moved_piece_this_frame = false
var _movement_accel = 0.0
var _movement_dir = Vector3()
var _movement_vel = Vector3()
var _perform_box_select = false
var _piece_mouse_is_over: Piece = null
var _piece_mouse_is_over_last: Piece = null
var _piece_mouse_is_over_time: float = 0.0
var _piece_rotation_amount = 1.0
var _right_click_pos = Vector2()
var _rotation = Vector2()
var _ruler_placing_point2 = false
var _ruler_scale_value_changed_lock = false
var _selected_pieces = []
var _send_erase_position = false
var _send_paint_position = false
var _spawn_point_position = Vector3()
var _speaker_connected: SpeakerPiece = null
var _speaker_ignore_control_signals = false
var _stackable_piece_multi_context: StackablePiece = null
var _target_zoom = 0.0
var _timer_connected: TimerPiece = null
var _timer_last_time_update = 0
var _tool = TOOL_CURSOR
var _use_last_paint_position = false
var _viewport_size_original = Vector2()
var _tts_hand_enabled: bool = true
var _tts_hand_root: Control = null
var _tts_hand_cards_layer: Control = null
var _tts_hand_preview_shadow: Panel = null
var _tts_hand_preview_rect: TextureRect = null
var _tts_drop_banner: PanelContainer = null
var _tts_drop_label: Label = null
var _tts_hidden_pill: Button = null
var _tts_hand_ctx: PopupMenu = null
var _tts_hand_order: Array = []
var _tts_card_widgets: Dictionary = {}
var _tts_hidden_hand_cards: Array = []
var _tts_hover_card: Card = null
var _tts_drag_card: Card = null
var _tts_drag_widget_name: String = ""
var _tts_drag_start_pos: Vector2 = Vector2.ZERO
var _tts_drag_mouse_x: float = 0.0
var _tts_drag_active: bool = false
var _tts_drag_started_3d: bool = false
var _tts_drag_started_ms: int = 0
var _tts_drag_press_ms: int = 0
var _tts_drag_reordered: bool = false
var _tts_click_pickup_3d: bool = false
var _tts_swallow_next_lmb_release: bool = false
var _tts_tex_cache: Dictionary = {}
var _tts_ctx_card: Card = null
var _tts_rmb_pressed: bool = false
var _tts_rmb_press_pos: Vector2 = Vector2.ZERO
var _tts_rmb_card: Card = null
var _tts_exiting_names: Dictionary = {}
var _tts_entering_names: Dictionary = {}

# Append an array of pieces to the list of selected pieces.
# pieces: The array of pieces to now be selected.
func append_selected_pieces(pieces: Array) -> void:
	for piece in pieces:
		if piece is Piece and (not piece in _selected_pieces):
			# If a piece is not visible (e.g. if it is in a hidden area), do
			# not allow for it to be selected, otherwise players could just
			# select it and drag it out of the hidden area.
			if piece.visible:
				_selected_pieces.append(piece)
				
				var color = Color.white
				var player = Lobby.get_player(get_tree().get_network_unique_id())
				if player.has("color"):
					color = player["color"]
				piece.set_outline_color(color)

# Apply options from the options menu.
# config: The options to apply.
func apply_options(config: ConfigFile) -> void:
	_camera.fov = config.get_value("video", "fov")
	
	rotation_sensitivity_x = -0.1 * config.get_value("controls", "mouse_horizontal_sensitivity")
	if config.get_value("controls", "mouse_horizontal_invert"):
		rotation_sensitivity_x *= -1
	
	rotation_sensitivity_y = -0.1 * config.get_value("controls", "mouse_vertical_sensitivity")
	if config.get_value("controls", "mouse_vertical_invert"):
		rotation_sensitivity_y *= -1
	
	max_speed = 10.0 + 190.0 * config.get_value("controls", "camera_movement_speed")
	
	hold_left_click_to_move = config.get_value("controls", "left_click_to_move")
	
	zoom_sensitivity = 1.0 + 15.0 * config.get_value("controls", "zoom_sensitivity")
	if config.get_value("controls", "zoom_invert"):
		zoom_sensitivity *= -1
	
	lift_sensitivity = 0.5 + 4.5 * config.get_value("controls", "piece_lift_sensitivity")
	if config.get_value("controls", "piece_lift_invert"):
		lift_sensitivity *= -1
	
	piece_rotate_invert = config.get_value("controls", "piece_rotation_invert")
	
	hand_preview_enabled = config.get_value("controls", "hand_preview_enabled")
	hand_preview_delay = config.get_value("controls", "hand_preview_delay")
	_hand_preview_rect.rect_size.y = int(50 + 250 * config.get_value("controls", "hand_preview_size"))
	
	_control_hint_label.visible = not config.get_value("controls", "hide_control_hints")
	_cursors.visible = not config.get_value("multiplayer", "hide_cursors")

# Clear the list of selected pieces.
func clear_selected_pieces() -> void:
	for piece in _selected_pieces:
		if is_instance_valid(piece):
			piece.set_outline_color(Color.transparent)
	
	_selected_pieces.clear()

# Erase a piece from the list of selected pieces.
# piece: The piece to erase from the list.
func erase_selected_pieces(piece: Piece) -> void:
	if _selected_pieces.has(piece):
		_selected_pieces.erase(piece)
		piece.set_outline_color(Color.transparent)

# Get the current position that pieces should hover at, given the camera and
# mouse positions.
# Returns: The position that hovering pieces should hover at.
func get_hover_position() -> Vector3:
	var mouse_pos = get_viewport().get_mouse_position()
	var hover_y = min(_hover_y_pos_base + _hover_y_pos_offset, _camera.global_transform.origin.y - HOVER_Y_MIN)
	hover_y = max(hover_y, HOVER_Y_MIN)
	return _calculate_hover_position(mouse_pos, hover_y)

# Get the list of selected pieces.
# Returns: The list of selected pieces.
func get_selected_pieces() -> Array:
	return _selected_pieces

# Nullify references to the given piece. Call this if you know a piece is about
# to be freed from memory.
# ref: The reference to remove.
func remove_piece_ref(ref: Piece) -> void:
	erase_selected_pieces(ref)
	
	# TODO: Check if there is a more elegant solution - it may be problamatic
	# relying on the room to tell us if a piece is about to go out of memory.
	if _container_multi_context == ref:
		_container_multi_context = null
	if _piece_mouse_is_over == ref:
		_piece_mouse_is_over = null
	if _piece_mouse_is_over_last == ref:
		_piece_mouse_is_over_last = null
	if _speaker_connected == ref:
		_speaker_connected = null
	if _stackable_piece_multi_context == ref:
		_stackable_piece_multi_context = null
	if _timer_connected == ref:
		_timer_connected = null
	if _tts_hover_card == ref:
		_tts_hover_card = null
	if _tts_drag_card == ref:
		_tts_drag_card = null
		_tts_drag_active = false
	if _tts_ctx_card == ref:
		_tts_ctx_card = null
	if _tts_rmb_card == ref:
		_tts_rmb_card = null
		_tts_rmb_pressed = false
	_tts_hidden_hand_cards.erase(ref)

# Request the server to set your cursor image on all other clients.
# cursor_type: The shape of the cursor to set, e.g. Input.CURSOR_ARROW.
master func request_set_cursor(cursor_shape: int) -> void:
	var id = get_tree().get_rpc_sender_id()
	rpc("set_player_cursor", id, cursor_shape)

# Request the server to set your 3D cursor position to all other players.
# position: Your new 3D cursor position.
# x_basis: The x-basis of your camera.
master func request_set_cursor_position(position: Vector3, x_basis: Vector3) -> void:
	var id = get_tree().get_rpc_sender_id()
	for other_id in Lobby.get_player_list():
		if other_id != id:
			rpc_unreliable_id(other_id, "set_player_cursor_position", id, position, x_basis)

# Set if the camera is hovering it's selected pieces.
# is_hovering: If the camera is hovering it's selected pieces.
func set_is_hovering(is_hovering: bool) -> void:
	_is_hovering_selected = is_hovering
	
	var cursor = Input.CURSOR_ARROW
	if is_hovering:
		cursor = Input.CURSOR_DRAG
		
		# If we have started hovering, we have stopped grabbing.
		_is_grabbing_selected = false
	
	_mouse_grab.mouse_default_cursor_shape = cursor
	rpc_id(1, "request_set_cursor", cursor)

# Set the height the controller hovers pieces at.
# hover_height: The height pieces are hovered at by the controller.
remotesync func set_hover_height(hover_height: float) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	_hover_y_pos_base = max(0, hover_height)
	_hover_y_pos_offset = 0.0

# Called by the server when a player changes their cursor shape.
# id: The ID of the player.
# cursor_shape: The cursor shape to display.
remotesync func set_player_cursor(id: int, cursor_shape: int) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	if id == get_tree().get_network_unique_id():
		return
	
	if not _cursors.has_node(str(id)):
		return
	
	var cursor = _cursors.get_node(str(id))
	if not cursor:
		return
	if not cursor is TextureRect:
		return
	
	cursor.texture = _create_player_cursor_texture(id, cursor_shape)

# Called by the server when a player updates their 3D cursor position.
# id: The ID of the player.
# position: The position of the player's 3D cursor.
# x_basis: The x-basis of the player's camera.
remotesync func set_player_cursor_position(id: int, position: Vector3, x_basis: Vector3) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	if id == get_tree().get_network_unique_id():
		return
	
	if not _cursors.has_node(str(id)):
		return
	
	var cursor = _cursors.get_node(str(id))
	if not cursor:
		return
	if not cursor is TextureRect:
		return
	
	if is_nan(position.x) or is_nan(position.y) or is_nan(position.z):
		return
	elif position.length_squared() > CURSOR_MAX_DIST * CURSOR_MAX_DIST:
		position = CURSOR_MAX_DIST * position.normalized()
	
	if is_nan(x_basis.x) or is_nan(x_basis.y) or is_nan(x_basis.z):
		return
	elif x_basis == Vector3.ZERO:
		x_basis = Vector3.RIGHT
	else:
		x_basis = x_basis.normalized()
	
	cursor.set_meta("cursor_position", position)
	cursor.set_meta("x_basis", x_basis)

# Set the controller's piece rotation amount.
# rotation_amount: The piece rotation amount in radians.
func set_piece_rotation_amount(rotation_amount: float) -> void:
	_piece_rotation_amount = min(max(rotation_amount, 0.0), 2 * PI)

# Set the list of selected pieces.
# pieces: The new list of selected pieces.
func set_selected_pieces(pieces: Array) -> void:
	clear_selected_pieces()
	append_selected_pieces(pieces)

func _ready():
	_viewport_size_original.x = ProjectSettings.get_setting("display/window/size/width")
	_viewport_size_original.y = ProjectSettings.get_setting("display/window/size/height")
	get_viewport().connect("size_changed", self, "_on_Viewport_size_changed")
	
	Lobby.connect("player_added", self, "_on_Lobby_player_added")
	Lobby.connect("player_modified", self, "_on_Lobby_player_modified")
	Lobby.connect("player_removed", self, "_on_Lobby_player_removed")
	
	# Get the initial transform and zoom of the camera so we can set it back
	# to these values later.
	_initial_transform = transform
	_initial_zoom = _camera.translation.z
	_reset_camera()
	
	_flick_line.set_label_visible(false)

func _process(delta):
	_moved_piece_this_frame = false
	
	_process_input(delta)
	_process_movement(delta)
	
	if _is_grabbing_selected:
		_grabbing_time += delta
		
		# Have we been grabbing this piece for a long time?
		if _grabbing_time > GRABBING_SLOW_TIME:
			_start_hovering_grabbed_piece(false)
	
	if _piece_mouse_is_over == _piece_mouse_is_over_last:
		_piece_mouse_is_over_time += delta
	else:
		_piece_mouse_is_over_time = 0.0
	_piece_mouse_is_over_last = _piece_mouse_is_over
	
	_hand_preview_rect.visible = false
	if hand_preview_enabled and not _tts_hand_enabled:
		if _piece_mouse_is_over_time > hand_preview_delay:
			if _piece_mouse_is_over is Card:
				if _piece_mouse_is_over.over_hands == [ get_tree().get_network_unique_id() ]:
					if not _selected_pieces.has(_piece_mouse_is_over):
						_hand_preview_rect.visible = true
	
	if _hand_preview_rect.visible:
		var card_entry = _piece_mouse_is_over.piece_entry
		
		var texture_path_key = "texture_path"
		if _piece_mouse_is_over.transform.basis.y.y < 0.0:
			texture_path_key = "texture_path_1"
		var texture_path = card_entry[texture_path_key]
		
		var texture_changed = true
		if _hand_preview_rect.texture:
			if _hand_preview_rect.texture.resource_path == texture_path:
				texture_changed = false
		
		if _hand_preview_rect.material == null:
			_hand_preview_rect.material = _get_root_card_2d_mat()
		if texture_changed:
			var _hp_tex = ResourceManager.load_res(texture_path)
			if _hp_tex is Texture:
				_hand_preview_rect.texture = ResourceManager.root_get_2d_preview_texture(_hp_tex)
			else:
				_hand_preview_rect.texture = _hp_tex
		
		var vp_size = get_viewport().size
		var preview_height = _hand_preview_rect.rect_size.y
		if bool(card_entry.get("large_zoom", false)):
			preview_height = min(max(preview_height, 260.0), vp_size.y * 0.34)
			_hand_preview_rect.rect_size.y = preview_height
		preview_height = min(preview_height, max(120.0, vp_size.y - 32.0))
		_hand_preview_rect.rect_size.y = preview_height
		var card_scale = card_entry["scale"]
		var aspect_ratio = card_scale.x / card_scale.z
		var preview_width = aspect_ratio * preview_height
		if preview_width > vp_size.x * 0.45:
			preview_width = vp_size.x * 0.45
			preview_height = preview_width / max(aspect_ratio, 0.01)
			_hand_preview_rect.rect_size.y = preview_height
		_hand_preview_rect.rect_size.x = preview_width
		
		var position = get_viewport().get_mouse_position()
		position.y -= preview_height
		position.x = clamp(position.x, 8.0, max(8.0, vp_size.x - preview_width - 8.0))
		position.y = clamp(position.y, 8.0, max(8.0, vp_size.y - preview_height - 8.0))
		_hand_preview_rect.rect_position = position
	
	# TODO: Only do this if the state of the camera changes.
	if _control_hint_label.visible:
		_set_control_hint_label()
	
	if _debug_info_label.visible:
		_set_debug_info_label()
	
	for cursor in _cursors.get_children():
		if cursor is TextureRect:
			if cursor.has_meta("cursor_position") and cursor.has_meta("x_basis"):
				var current_position = cursor.rect_position
				# We check if the cursor position is valid when it is sent to
				# us by the server.
				var target_position = _camera.unproject_position(cursor.get_meta("cursor_position"))
				var lerp_amount = min(CURSOR_LERP_SCALE * delta, 1.0)
				cursor.rect_position = current_position.linear_interpolate(target_position, lerp_amount)
				
				var our_basis = transform.basis.x.normalized()
				var their_basis = cursor.get_meta("x_basis")
				var cos_theta = our_basis.dot(their_basis)
				var cross = our_basis.cross(their_basis)
				
				# Since we normalise the vectors, this should always be true,
				# but just in case, since acos would give NaN otherwise!
				if cos_theta >= -1.0 and cos_theta <= 1.0:
					var target_theta = acos(cos_theta)
					# If the camera goes one way, the cursor needs to go the other
					# way. This is why the if statement isn't < 0.
					if cross.y > 0:
						target_theta = -target_theta
					var current_theta = deg2rad(cursor.rect_rotation)
					cursor.rect_rotation = rad2deg(lerp_angle(current_theta, target_theta, lerp_amount))
	
	if _flick_placing_point2:
		var flick_y = _flick_line.point1.y
		var point2 = _cursor_position
		point2.y = flick_y
		_flick_line.point2 = point2
		_flick_line.update_ruler(_camera)
	
	if _ruler_placing_point2:
		var num_rulers = _rulers.get_child_count()
		if num_rulers > 0:
			var last_ruler = _rulers.get_child(num_rulers - 1)
			last_ruler.point2 = _cursor_position
		else:
			push_error("Placing point two of ruler, but no rulers exist!")
	
	for ruler in _rulers.get_children():
		ruler.update_ruler(_camera)
	
	if _hidden_area_placing_point2:
		_hidden_area_point2 = _cursor_position
		var point1_v2 = Vector2(_hidden_area_point1.x, _hidden_area_point1.z)
		var point2_v2 = Vector2(_hidden_area_point2.x, _hidden_area_point2.z)
		emit_signal("setting_hidden_area_preview_points", point1_v2, point2_v2)
	
	if _timer_connected:
		if _timer_time_label:
			_timer_last_time_update += delta
			if _timer_last_time_update > TIMER_UPDATE_INTERVAL:
				_timer_time_label.text = _timer_connected.get_time_string()
				_timer_last_time_update -= TIMER_UPDATE_INTERVAL
	if _is_hovering_selected and not _moved_piece_this_frame and not _selected_pieces.empty():
		var _max_y = _camera.global_transform.origin.y - HOVER_Y_MIN
		_hover_y_pos_base = min(_hover_y_pos_base, _max_y)
		if _selected_pieces.size() == 1 and is_instance_valid(_selected_pieces[0]):
			_selected_pieces[0].rpc_unreliable_id(1, "request_set_hover_position", get_hover_position())
		elif _selected_pieces.size() > 1:
			emit_signal("setting_hover_position_multiple", get_hover_position())
	_tts_update_hand_hud(delta)
	_update_root_zoom_preview(delta)
	_update_root_button_hover()

func _physics_process(_delta):
	# Perform a raycast out into the world from the camera.
	var mouse_pos = get_viewport().get_mouse_position()
	var from = _camera.project_ray_origin(mouse_pos)
	var to = from + _camera.project_ray_normal(mouse_pos) * RAY_LENGTH
	
	var space_state = get_world().direct_space_state
	var result = space_state.intersect_ray(from, to, _tts_hidden_hand_cards)
	
	_cursor_on_table = result.has("collider")
	_hidden_area_mouse_is_over = null
	_piece_mouse_is_over = null
	
	if _cursor_on_table:
		_cursor_position = result["position"]
		if result.collider is Piece:
			_piece_mouse_is_over = result.collider
		
		var area_result = space_state.intersect_ray(from, to, [], 1, false, true)
		if area_result.has("collider"):
			if area_result.collider is HiddenArea:
				_hidden_area_mouse_is_over = area_result.collider
	else:
		_cursor_position = _calculate_hover_position(mouse_pos, 0.0)
	
	if send_cursor_position and _cursor_position:
		if _cursor_position != _last_sent_cursor_position:
			if _is_hovering_selected and (not _selected_pieces.empty()):
				if _piece_mouse_is_over and _selected_pieces.has(_piece_mouse_is_over):
					_cursor_position = _piece_mouse_is_over.transform.origin
				else:
					var total = Vector3()
					for piece in _selected_pieces:
						total += piece.transform.origin
					_cursor_position = total / _selected_pieces.size()
			rpc_unreliable_id(1, "request_set_cursor_position", _cursor_position,
				transform.basis.x)
			_last_sent_cursor_position = _cursor_position
	
	if _perform_box_select:
		var query_params = PhysicsShapeQueryParameters.new()
		
		var box_rect = Rect2(_box_selection_rect.rect_position, _box_selection_rect.rect_size)
		
		# Create a frustum from the box position and size.
		var shape = ConvexPolygonShape.new()
		var points = []
		
		var middle = box_rect.position + box_rect.size / 2
		var box_from = _camera.project_ray_origin(middle)
		points.append(box_from)
		
		for dx in [0, 1]:
			for dy in [0, 1]:
				var size = Vector2(box_rect.size.x * dx, box_rect.size.y * dy)
				var box_pos = box_rect.position + size
				var box_to = box_from + _camera.project_ray_normal(box_pos) * RAY_LENGTH
				points.append(box_to)
		
		shape.points = points
		query_params.set_shape(shape)
		
		var results = space_state.intersect_shape(query_params, 1024)
		
		for box_result in results:
			if box_result.has("collider"):
				if box_result.collider is Piece:
					append_selected_pieces([box_result.collider])
		
		_perform_box_select = false
	
	var paint_pos1 = _last_paint_position if _use_last_paint_position else _cursor_position
	
	if _send_paint_position:
		emit_signal("painting", paint_pos1, _cursor_position, _brush_color_picker.color,
			_brush_size_slider.value)
		_send_paint_position = false
		_use_last_paint_position = true
	
	if _send_erase_position:
		emit_signal("erasing", paint_pos1, _cursor_position, _eraser_size_slider.value)
		_send_erase_position = false
		_use_last_paint_position = true
	
	_last_paint_position = _cursor_position

func _process_input(_delta):
	
	# Calculating the direction the user wants to move parallel to the table.
	var movement_input = Vector2()
	
	if _move_left:
		movement_input.x -= 1
	if _move_right:
		movement_input.x += 1
	if _move_up:
		movement_input.y += 1
	if _move_down:
		movement_input.y -= 1
	
	movement_input = movement_input.normalized()
	
	_movement_dir = Vector3()
	
	# Moving side-to-side is fine, since the x basis should always be parallel
	# to the table...
	_movement_dir += transform.basis.x * movement_input.x
	
	# ... but we want to move forward along the horizontal plane parallel to
	# the table, and since we can move the camera to be looking at the table,
	# we need to adjust the z basis here.
	var z_basis = transform.basis.z
	z_basis.y = 0
	z_basis = z_basis.normalized()
	_movement_dir += -z_basis * movement_input.y
	
	var is_accelerating = _movement_dir.dot(_movement_vel) > 0
	
	_movement_accel = max_speed
	if is_accelerating:
		_movement_accel *= MOVEMENT_ACCEL_SCALAR
	else:
		_movement_accel *= MOVEMENT_DECEL_SCALAR

func _process_movement(delta):
	var target_vel = _movement_dir * max_speed
	var delta_vel = clamp(_movement_accel * delta, 0.0, 1.0)
	_movement_vel = _movement_vel.linear_interpolate(target_vel, delta_vel)
	
	# A global translation, as we want to move on the plane parallel to the
	# table, regardless of the direction we are facing.
	var old_translation = translation
	translation += _movement_vel * delta
	
	# If we ended up moving...
	if translation != old_translation:
		_on_moving()
	
	# Go towards the target zoom level.
	var target_offset = Vector3(0, 0, _target_zoom)
	var zoom_accel = zoom_sensitivity * ZOOM_ACCEL_SCALAR
	var zoom_delta = clamp(zoom_accel * delta, 0.0, 1.0)
	_camera.translation = _camera.translation.linear_interpolate(target_offset, zoom_delta)
	
	# Adjust the near value of the camera based on how far away the camera is
	# from the table. If the camera is really far away, it probably won't have
	# anything directly in front of it, so we can make the depth buffer more
	# accurate by having it cover a smaller area.
	_camera.near = clamp(ZOOM_CAMERA_NEAR_SCALAR * _target_zoom, 0.05, 2.0)

func _unhandled_input(event):
	if not (Input.is_key_pressed(KEY_CONTROL) or Input.is_key_pressed(KEY_META)):
		if event.is_action_pressed("game_left"):
			_move_left = true
		elif event.is_action_released("game_left"):
			_move_left = false
		
		elif event.is_action_pressed("game_right"):
			_move_right = true
		elif event.is_action_released("game_right"):
			_move_right = false
		
		elif event.is_action_pressed("game_up"):
			_move_up = true
		elif event.is_action_released("game_up"):
			_move_up = false
		
		elif event.is_action_pressed("game_down"):
			_move_down = true
		elif event.is_action_released("game_down"):
			_move_down = false
	
	if event.is_action_pressed("game_reset_camera"):
		_reset_camera()
	elif event.is_action_pressed("game_delete_piece"):
		_delete_selected_pieces()
	elif event.is_action_pressed("game_lock_piece"):
		var all_locked = true
		for piece in _selected_pieces:
			if piece is Piece:
				if not piece.is_locked():
					all_locked = false
					break
		if all_locked:
			_unlock_selected_pieces()
		else:
			_lock_selected_pieces()
	elif event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_H and not event.control and not event.alt and not event.meta:
		var _fo = _mouse_grab.get_focus_owner()
		if not (_fo is LineEdit or _fo is TextEdit):
			_on_tts_toggle_hand_visible()
			get_tree().set_input_as_handled()
	elif event.is_action_pressed("game_flip_piece"):
		if _tts_hand_enabled and _tts_hover_card != null and is_instance_valid(_tts_hover_card) and _selected_pieces.empty():
			var _froom = get_parent()
			if _froom != null:
				_froom.rpc_id(1, "tts_flip_hand_card", _tts_hover_card.name)
			get_tree().set_input_as_handled()
			return
		if _selected_pieces.empty():
			if _piece_mouse_is_over != null:
				if is_piece_allowed_modify(_piece_mouse_is_over):
					if _piece_mouse_is_over.is_hovering():
						_piece_mouse_is_over.rpc_id(1, "request_flip_vertically")
					else:
						_piece_mouse_is_over.rpc_id(1, "request_flip_vertically_on_ground")
		else:
			for piece in _selected_pieces:
				if piece is Piece:
					if is_piece_allowed_modify(piece):
						if piece.is_hovering():
							piece.rpc_id(1, "request_flip_vertically")
						else:
							piece.rpc_id(1, "request_flip_vertically_on_ground")
	elif event.is_action_pressed("game_rotate_piece"):
		var amount = _piece_rotation_amount
		if piece_rotate_invert:
				amount *= -1
		if _selected_pieces.empty():
			if _piece_mouse_is_over != null:
				if is_piece_allowed_modify(_piece_mouse_is_over, false):
					if _piece_mouse_is_over.is_hovering():
						_piece_mouse_is_over.rpc_id(1, "request_rotate_y", amount)
					else:
						_piece_mouse_is_over.rpc_id(1, "request_rotate_y_on_ground", amount)
		else:
			for piece in _selected_pieces:
				if piece is Piece:
					if is_piece_allowed_modify(piece, false):
						if piece.is_hovering():
							piece.rpc_id(1, "request_rotate_y", amount)
						else:
							piece.rpc_id(1, "request_rotate_y_on_ground", amount)
	elif event.is_action_pressed("game_reset_piece"):
		if _selected_pieces.empty():
			if _piece_mouse_is_over != null:
				if is_piece_allowed_modify(_piece_mouse_is_over):
					if _piece_mouse_is_over.is_hovering():
						_piece_mouse_is_over.rpc_id(1, "request_reset_orientation")
					else:
						_piece_mouse_is_over.rpc_id(1, "request_reset_orientation_on_ground")
		else:
			for piece in _selected_pieces:
				if piece is Piece:
					if is_piece_allowed_modify(piece):
						if piece.is_hovering():
							piece.rpc_id(1, "request_reset_orientation")
						else:
							piece.rpc_id(1, "request_reset_orientation_on_ground")
	elif event.is_action_pressed("game_shuffle_stack"):
		if _selected_pieces.empty():
			if _piece_mouse_is_over != null and _piece_mouse_is_over is Stack:
				_piece_mouse_is_over.rpc_id(1, "request_shuffle")
		else:
			for piece in _selected_pieces:
				if piece is Stack:
					piece.rpc_id(1, "request_shuffle")
	elif event.is_action_pressed("game_toggle_debug_info"):
		_debug_info_label.visible = not _debug_info_label.visible
	elif event.is_action_pressed("game_toggle_ui"):
		_camera_ui.visible = not _camera_ui.visible
	
	# Allow echo events for zooming in and out so the player doesn't have to
	# spam the input.
	elif event.is_action_pressed("game_zoom_in", true) or event.is_action_pressed("game_zoom_out", true):
		var delta = -1.0 if event.is_action_pressed("game_zoom_in", true) else 1.0
		var ctrl = false
		var alt = false
		
		if event is InputEventWithModifiers:
			ctrl = event.command if OS.get_name() == "OSX" else event.control
			alt = event.control if OS.get_name() == "OSX" else event.alt
		
		_on_scroll(delta, ctrl, alt)
	
						
	if event is InputEventKey:
		var ctrl = event.command if OS.get_name() == "OSX" else event.control
		if event.pressed and ctrl:
			if event.scancode == KEY_A:
				if not _is_hovering_selected:
					emit_signal("selecting_all_pieces")
			elif event.scancode == KEY_X:
				_future_clipboard_position = _cursor_position
				_cut_selected_pieces()
			elif event.scancode == KEY_C:
				_future_clipboard_position = _cursor_position
				_copy_selected_pieces()
			elif event.scancode == KEY_V:
				_future_clipboard_position = _cursor_position
				_paste_clipboard()
		
		if event.pressed:
			var add_true = false
			var add_false = false
			
			if event.scancode == KEY_1 or event.scancode == KEY_KP_1:
				add_false = true
			elif event.scancode == KEY_4 or event.scancode == KEY_KP_4:
				add_true = true
			
			if add_true or add_false:
				if _fast_circle_seq.size() < 7:
					_fast_circle_seq.append(add_true)
				else:
					for i in range(6):
						_fast_circle_seq[i] = _fast_circle_seq[i+1]
					_fast_circle_seq[6] = add_true
				
				if _fast_circle_seq == [true, true, true, false, true, true, true]:
					emit_signal("spawning_fast_circle")
					_fast_circle_seq = []
			elif not _fast_circle_seq.empty():
				_fast_circle_seq[-1] = false
	
	# NOTE: Mouse events are caught by the MouseGrab node, see
	# _on_MouseGrab_gui_input().

# Checks if a piece is allowed to be modified by the current player.
# E.g. to rotate, flip etc
# piece: The piece to check
# in_hand: If the piece is allowed to be modified if in hand
# Returns true if piece can be modified by current player
func is_piece_allowed_modify( piece: Piece, in_hand: bool = true ) -> bool:
	if piece.is_locked():
		return false
	
	var can_modify = not bool(piece is Card)
	if piece is Card:
		if piece.over_hands.empty():
			can_modify = true
		elif in_hand:
			can_modify = bool(piece.over_hands == [ get_tree().get_network_unique_id() ])
	return can_modify

# Calculate the hover position of a piece, given a mouse position on the screen.
# Returns: The hover position of a piece, based on the given mouse position.
# mouse_position: The mouse position on the screen.
# y_position: The y-position of the hover position.
func _calculate_hover_position(mouse_position: Vector2, y_position: float) -> Vector3:
	var from = _camera.project_ray_origin(mouse_position)
	var dir = _camera.project_ray_normal(mouse_position)
	# Guard against near-horizon or upward rays shooting pieces behind the camera!
	if dir.y > -0.05:
		dir.y = -0.05
		dir = dir.normalized()
	var t = clamp((y_position - from.y) / dir.y, 0.0, 250.0)
	return Vector3(from.x + t * dir.x, y_position, from.z + t * dir.z)

# Create a cursor texture representing a given player.
# Returns: A cursor texture representing a given player.
# id: The ID of the player.
# cursor_shape: The cursor shape to display.
func _create_player_cursor_texture(id: int, cursor_shape: int) -> ImageTexture:
	var cursor_image: Image = null
	match cursor_shape:
		Input.CURSOR_ARROW:
			cursor_image = preload("res://Images/ArrowCursor.png")
		Input.CURSOR_DRAG:
			cursor_image = preload("res://Images/GrabbingCursor.png")
		Input.CURSOR_POINTING_HAND:
			cursor_image = preload("res://Images/PointingCursor.png")
		Input.CURSOR_HSIZE:
			cursor_image = preload("res://Images/HResizeCursor.png")
		Input.CURSOR_FORBIDDEN:
			cursor_image = preload("res://Images/ForbiddenCursor.png")
		Input.CURSOR_CROSS:
			cursor_image = preload("res://Images/CrossCursor.png")
		_:
			push_error("Invalid index for cursor shape (%d)!" % cursor_shape)
			return null
	
	# Create a clone of the image, so we don't modify the original.
	var clone_image = Image.new()
	cursor_image.lock()
	clone_image.create_from_data(cursor_image.get_width(),
		cursor_image.get_height(), false, cursor_image.get_format(),
		cursor_image.get_data())
	cursor_image.unlock()
	
	# Get the player's color.
	var mask_color = Color.white
	if Lobby.player_exists(id):
		var player = Lobby.get_player(id)
		if player.has("color"):
			mask_color = player["color"]
			mask_color.a = 1.0
	
	# Perform a multiply operation on the image.
	clone_image.lock()
	for x in range(clone_image.get_width()):
		for y in range(clone_image.get_height()):
			var pixel = clone_image.get_pixel(x, y)
			clone_image.set_pixel(x, y, pixel * mask_color)
	clone_image.unlock()
	
	var new_texture = ImageTexture.new()
	new_texture.create_from_image(clone_image)
	return new_texture

# Copy the selected pieces to the clipboard.
func _copy_selected_pieces() -> void:
	_hide_context_menu()
	clipboard_yank_position = _future_clipboard_position
	
	# Adjust the y value of the yank position, such that we yank from the
	# lowest point of the selection - this way, when the objects are pasted on
	# the surface of the table (y = 0), they do not spawn in the ground.
	var min_y = clipboard_yank_position.y
	for piece in _selected_pieces:
		var height = piece.get_size().y
		var lowest_y = piece.translation.y - (height / 2.0)
		if lowest_y < min_y:
			if lowest_y < 0.0:
				min_y = 0.0
				break
			else:
				min_y = lowest_y
	
	clipboard_yank_position.y = min_y
	
	emit_signal("clipboard_yank", _selected_pieces)

# Cut the selected pieces to the clipboard.
func _cut_selected_pieces() -> void:
	_copy_selected_pieces()
	_delete_selected_pieces()

# Delete the currently selected pieces from the game.
func _delete_selected_pieces() -> void:
	_hide_context_menu()
	emit_signal("removing_pieces", _selected_pieces)

# Get the scale nessesary to make cursors appear the same size regardless of
# resolution.
# Returns: The scale.
func _get_cursor_scale() -> Vector2:
	var from = get_viewport().size
	var to = _viewport_size_original
	
	var out = Vector2(to.x / from.x, to.y / from.y)
	
	return out

# Get the inheritance of a piece, which is the array of classes represented as
# strings, that the piece is based on. The last element of the array should
# always represent the Piece class.
# Returns: The array of inheritance of the piece.
# piece: The piece to get the inheritance of.
func _get_piece_inheritance(piece: Piece) -> Array:
	var inheritance = []
	var script = piece.get_script()
	
	while script:
		inheritance.append(script.resource_path)
		script = script.get_base_script()
	
	return inheritance

# Hide the context menu.
func _hide_context_menu():
	_piece_context_menu.visible = false
	
	# Force submenus to hide as well.
	for child in _piece_context_menu.get_children():
		if child is PopupPanel:
			child.visible = false

# Check if an inheritance array has a particular class.
# Returns: If the queried class is in the inheritance array.
# inheritance: The inheritance array to check. Generated with
# _get_piece_inheritance.
# query: The class to query, as a string.
func _inheritance_has(inheritance: Array, query: String) -> bool:
	for piece_class in inheritance:
		if piece_class.ends_with("/" + query + ".gd"):
			return true
	return false

# Lock the currently selected pieces.
func _lock_selected_pieces() -> void:
	_hide_context_menu()
	for piece in _selected_pieces:
		if piece is Piece:
			piece.rpc_id(1, "request_lock")

func _on_speaker_is_positional_changed(_is_positional: bool) -> void:
	_set_speaker_controls()

func _on_speaker_started_playing() -> void:
	_set_speaker_controls()

func _on_speaker_stopped_playing() -> void:
	_set_speaker_controls()

func _on_speaker_track_changed(_track_entry: Dictionary, _music: bool) -> void:
	_set_speaker_controls()

func _on_speaker_track_paused() -> void:
	_set_speaker_controls()

func _on_speaker_track_resumed() -> void:
	_set_speaker_controls()

func _on_speaker_unit_size_changed(_unit_size: float) -> void:
	_set_speaker_controls()

func _on_timer_mode_changed(_new_mode: int) -> void:
	_set_timer_controls()

func _on_timer_paused() -> void:
	_set_timer_controls()

func _on_timer_resumed() -> void:
	_set_timer_controls()

# Paste the contents of the clipboard.
func _paste_clipboard() -> void:
	_hide_context_menu()
	
	if not clipboard_contents.empty():
		emit_signal("clipboard_paste", _future_clipboard_position)

# Popup the piece context menu.
func _popup_piece_context_menu() -> void:
	if _selected_pieces.empty():
		return
	
	# Get the inheritance (e.g. Dice <- Piece) of the first piece in the array,
	# then reduce the inheritance down to the most common inheritance of all of
	# the pieces in the array.
	var inheritance = _get_piece_inheritance(_selected_pieces[0])
	
	for i in range(1, _selected_pieces.size()):
		if inheritance.size() <= 1:
			break
		
		var other_inheritance = _get_piece_inheritance(_selected_pieces[i])
		var cut_off = 0
		for piece_class in inheritance:
			if other_inheritance.has(piece_class):
				break
			cut_off += 1
		inheritance = inheritance.slice(cut_off, inheritance.size() - 1)
	
	# Populate the context menu, given the inheritance.
	_piece_context_menu.clear()
	var prev_num_items = 0
	
	# TODO: Show size of stack, as well as general info like the description.
	
	################
	# MULTI-OBJECT #
	################
	
	_container_multi_context = null
	if _piece_mouse_is_over is PieceContainer:
		if _selected_pieces.size() > 1:
			_piece_context_menu.add_item(tr("Add selected objects..."), CONTEXT_PIECE_CONTAINER_ADD_SELECTED)
			_container_multi_context = _piece_mouse_is_over
	
	##############
	# STACK INFO #
	##############
	
	if _inheritance_has(inheritance, "StackablePiece"):
		var size = 0
		var value = 0
		var show_value = true
		
		for stack in _selected_pieces:
			if stack is Stack:
				size += stack.get_piece_count()
			else:
				size += 1
			
			if show_value:
				var piece_entry_list = []
				if stack is Stack:
					for piece_meta in stack.get_pieces():
						piece_entry_list.append(piece_meta["piece_entry"])
				else:
					piece_entry_list = [stack.piece_entry]
				
				for piece_entry in piece_entry_list:
					var piece_suit  = piece_entry["suit"]
					var piece_value = piece_entry["value"]
					
					var value_is_num = (typeof(piece_value) == TYPE_INT or
							typeof(piece_value) == TYPE_REAL)
					
					if typeof(piece_suit) == TYPE_NIL and value_is_num:
						value += piece_value
					else:
						show_value = false
						break
		
		_piece_context_menu.add_item(tr("Count: %d") % size)
		if show_value:
			_piece_context_menu.add_item(tr("Value: %d") % value)
	
	###########
	# LEVEL 2 #
	###########
	
	if _piece_context_menu.get_item_count() > prev_num_items:
		_piece_context_menu.add_separator()
	prev_num_items = _piece_context_menu.get_item_count()
	
	# If the pieces consist of both cards and stacks of cards, then the
	# inheritance should include the StackablePiece class.
	if _inheritance_has(inheritance, "StackablePiece"):
		var only_cards = true
		for piece in _selected_pieces:
			if not (piece is Card or (piece is Stack and piece.is_card_stack())):
				only_cards = false
				break
		
		if only_cards:
			_piece_context_menu.add_item(tr("Put in hand"), CONTEXT_CARDS_PUT_IN_HAND)
	
	if _inheritance_has(inheritance, "Stack"):
		if _selected_pieces.size() == 1:
			_piece_context_menu.add_item(tr("Collect individuals"), CONTEXT_STACK_COLLECT_INDIVIDUALS)
			_piece_context_menu.add_item(tr("Collect all"), CONTEXT_STACK_COLLECT_ALL)
			
			var stack = _selected_pieces[0]
			if stack.is_card_stack():
				_piece_context_menu.add_submenu_item(tr("Deal cards"), "DealCardsMenu")
				_deal_cards_spin_box_button.max_value = stack.get_piece_count()
			
			_piece_context_menu.add_submenu_item(tr("Take off top"), "TakeOffTopMenu")
			_take_off_top_spin_box_button.max_value = stack.get_piece_count()
		
		_piece_context_menu.add_item(tr("Orient all up"), CONTEXT_STACK_ORIENT_ALL_UP)
		_piece_context_menu.add_item(tr("Orient all down"), CONTEXT_STACK_ORIENT_ALL_DOWN)
		_piece_context_menu.add_item(tr("Shuffle"), CONTEXT_STACK_SHUFFLE)
		
		_sort_menu.clear()
		var optional_keys = [ "suit", "value" ]
		for stack in _selected_pieces:
			for piece_meta in stack.get_pieces():
				var piece_entry = piece_meta["piece_entry"]
				for key_index in range(optional_keys.size()-1, -1, -1):
					var key = optional_keys[key_index]
					var keep_key = false
					if piece_entry.has(key):
						if piece_entry[key] != null:
							keep_key = true
					
					if not keep_key:
						optional_keys.remove(key_index)
		
		_sort_menu.add_item(tr("Name"), CONTEXT_STACK_SORT_NAME)
		if optional_keys.has("suit"):
			_sort_menu.add_item(tr("Suit"), CONTEXT_STACK_SORT_SUIT)
		if optional_keys.has("value"):
			_sort_menu.add_item(tr("Value"), CONTEXT_STACK_SORT_VALUE)
		_sort_menu.set_as_minsize()
		_piece_context_menu.add_submenu_item(tr("Sort by"), "SortMenu")
	
	elif _inheritance_has(inheritance, "TimerPiece"):
		if _selected_pieces.size() == 1:
			_timer_connected = _selected_pieces[0]
			_timer_connected.connect("mode_changed", self, "_on_timer_mode_changed")
			_timer_connected.connect("timer_paused", self, "_on_timer_paused")
			_timer_connected.connect("timer_resumed", self, "_on_timer_resumed")
			
			_piece_context_menu.add_submenu_item(tr("Timer"), "TimerMenu")
			_set_timer_controls()
			
			# Start updating the time label in _process().
			_timer_last_time_update = 0
	
	###########
	# LEVEL 1 #
	###########
	
	_stackable_piece_multi_context = null
	
	if _piece_context_menu.get_item_count() > prev_num_items:
		_piece_context_menu.add_separator()
	prev_num_items = _piece_context_menu.get_item_count()
	
	if _inheritance_has(inheritance, "Dice"):
		_piece_context_menu.add_item("Roll Dice" if _selected_pieces.size() > 1 else "Roll Die", CONTEXT_DICE_ROLL)
		var single_dice_value := ""
		var total := 0.0
		var available_values := []
		for dice in _selected_pieces:
			var value: String = dice.get_face_value()
			single_dice_value = value
			if value.is_valid_float():
				total += float(value)
			
			var face_value_dict: Dictionary = dice.piece_entry["face_values"]
			for possible_value in face_value_dict.keys():
				if not available_values.has(possible_value):
					available_values.append(possible_value)
		available_values.sort()
		
		if len(_selected_pieces) == 1:
			# If there's a single piece, we should show value text (if any).
			# (There are various symbol dice that benefit, i.e. Zombie Dice)
			if single_dice_value == "":
				_piece_context_menu.add_item(tr("Value: (None)"))
			else:
				_piece_context_menu.add_item(tr("Value: %s") % single_dice_value)
		else:
			var is_int = (round(total) == total)
			if is_int:
				_piece_context_menu.add_item(tr("Total: %d") % total)
			else:
				_piece_context_menu.add_item(tr("Total: %f") % total)
		
		var prev_value := single_dice_value
		if _dice_value_button.selected >= 0:
			prev_value = _dice_value_button.get_item_metadata(
					_dice_value_button.selected)
		
		_dice_value_button.clear()
		for value in available_values:
			var new_index = _dice_value_button.get_item_count()
			_dice_value_button.add_item(str(value))
			_dice_value_button.set_item_metadata(new_index, value)
			if value == prev_value and typeof(value) == typeof(prev_value):
				_dice_value_button.select(new_index)
		_piece_context_menu.add_submenu_item(tr("Set value"), "DiceValueMenu")
	
	elif _inheritance_has(inheritance, "StackablePiece"):
		if _piece_mouse_is_over != null and _piece_mouse_is_over is StackablePiece:
			_stackable_piece_multi_context = _piece_mouse_is_over
		if _selected_pieces.size() > 1:
			_piece_context_menu.add_item(tr("Collect selected"), CONTEXT_STACKABLE_PIECE_COLLECT_SELECTED)
	
	elif _inheritance_has(inheritance, "PieceContainer"):
		if _selected_pieces.size() == 1:
			var _c_entry: Dictionary = _selected_pieces[0].piece_entry
			var _c_unlimited: bool = bool(_c_entry.get("unlimited", false))
			var _c_single: bool = bool(_c_entry.get("single_type", false))
			var _c_prefix: String = str(_c_entry.get("accept_prefix", ""))
			var _c_label: String = str(_c_entry.get("count_label", ""))
			if not (_c_unlimited or _c_single or not _c_prefix.empty() or not _c_label.empty()):
				_piece_context_menu.add_item(tr("Add objects..."), CONTEXT_PIECE_CONTAINER_ADD)
			elif _c_unlimited:
				_piece_context_menu.add_item("Supply Remaining: Unlimited", 0)
			elif not _c_label.empty():
				_piece_context_menu.add_item("%s: %d" % [_c_label, _selected_pieces[0].get_piece_count()], 0)
			else:
				_piece_context_menu.add_item("Supply Remaining: %d" % _selected_pieces[0].get_piece_count(), 0)
			_piece_context_menu.add_item(tr("Peek inside"), CONTEXT_PIECE_CONTAINER_PEEK)
			
			_piece_context_menu.add_submenu_item(tr("Take objects out"), "TakeOutMenu")
			# We don't set the maximum number of things we can take out here,
			# as we don't want the player knowing how many items are in the
			# container.
	
	elif _inheritance_has(inheritance, "SpeakerPiece"):
		if _selected_pieces.size() == 1:
			_speaker_connected = _selected_pieces[0]
			_speaker_connected.connect("is_positional_changed", self, "_on_speaker_is_positional_changed")
			_speaker_connected.connect("started_playing", self, "_on_speaker_started_playing")
			_speaker_connected.connect("stopped_playing", self, "_on_speaker_stopped_playing")
			_speaker_connected.connect("track_changed", self, "_on_speaker_track_changed")
			_speaker_connected.connect("track_paused", self, "_on_speaker_track_paused")
			_speaker_connected.connect("track_resumed", self, "_on_speaker_track_resumed")
			_speaker_connected.connect("unit_size_changed", self, "_on_speaker_unit_size_changed")
			
			_piece_context_menu.add_submenu_item(tr("Speaker"), "SpeakerMenu")
			_set_speaker_controls()
	
	###########
	# LEVEL 0 #
	###########
	
	if _piece_context_menu.get_item_count() > prev_num_items:
		_piece_context_menu.add_separator()
	prev_num_items = _piece_context_menu.get_item_count()
	
	if _inheritance_has(inheritance, "Piece"):
		var _hide_plot_details: bool = false
		for _sp_chk in _selected_pieces:
			if _is_corvid_plot(_sp_chk) and _sp_chk.global_transform.basis.y.y < 0.0 and not _is_local_corvid_owner():
				_hide_plot_details = true
				break
		if _selected_pieces.size() == 1:
			var _b_ep: String = str(_selected_pieces[0].piece_entry.get("entry_path", ""))
			if _b_ep == "Root/boards/Corvid Conspiracy Board":
				if _is_local_corvid_owner():
					_piece_context_menu.add_item("Release Corvid Secret Peek (Opponent View)", CONTEXT_ROOT_CORVID_RELEASE)
				elif root_corvid_owner_id == 0:
					_piece_context_menu.add_item("Claim Corvid Conspiracy (Secret Plot Peek)", CONTEXT_ROOT_CORVID_CLAIM)
				else:
					var _c_owner_name: String = "Player %d" % root_corvid_owner_id
					if Lobby.player_exists(root_corvid_owner_id):
						_c_owner_name = str(Lobby.get_player(root_corvid_owner_id).get("name", _c_owner_name))
					_piece_context_menu.add_item("Corvid Secret Peek: %s Only" % _c_owner_name, 0)
			if _b_ep.begins_with("Root/boards/") and not _b_ep.begins_with("Root/boards/Map - ") and not _b_ep.begins_with("Root/boards/Selector - "):
				_piece_context_menu.add_item("Return to Faction Selector (Reset Seat)", CONTEXT_ROOT_RESET_SEAT)
				_piece_context_menu.add_separator()
			elif _b_ep.begins_with("HereToSlay/boards/Player Mat - "):
				_piece_context_menu.add_item("Return to Leader Selector (Reset Seat)", CONTEXT_ROOT_RESET_SEAT)
				_piece_context_menu.add_separator()
			elif _b_ep.begins_with("Hegemony/boards/Player Board - "):
				_piece_context_menu.add_item("Return to Class Selector (Reset Seat)", CONTEXT_ROOT_RESET_SEAT)
				_piece_context_menu.add_separator()
			elif _b_ep.begins_with("ArkNova/boards/Zoo Map - "):
				_piece_context_menu.add_item("Return to Zoo Map Selector (Reset Seat)", CONTEXT_ROOT_RESET_SEAT)
				_piece_context_menu.add_separator()
		var _all_standable: bool = not _selected_pieces.empty()
		for _st_p in _selected_pieces:
			if not (_st_p is Piece and _st_p.has_method("is_standable") and _st_p.is_standable() and not _st_p.is_locked()):
				_all_standable = false
				break
		if _all_standable:
			var _st_label: String = "Lay Down" if _selected_pieces[0].is_standing() else "Stand Up"
			_piece_context_menu.add_item(_st_label, CONTEXT_PIECE_TOGGLE_STAND)
		if not _hide_plot_details:
			_piece_context_menu.add_item(tr("Details…"), CONTEXT_PIECE_DETAILS)
		
		var all_albedo_color_exposed = true
		for piece in _selected_pieces:
			if not piece.is_albedo_color_exposed():
				all_albedo_color_exposed = false
				break
		
		if all_albedo_color_exposed:
			_piece_context_menu.add_submenu_item(tr("Color"), "ColorMenu")
			_color_picker.color = _selected_pieces[0].get_albedo_color()
		
		_piece_context_menu.add_item(tr("Cut"), CONTEXT_PIECE_CUT)
		_piece_context_menu.add_item(tr("Copy"), CONTEXT_PIECE_COPY)
		
		_piece_context_menu.add_item(tr("Paste"), CONTEXT_PIECE_PASTE)
		var paste_idx = _piece_context_menu.get_item_count() - 1
		_piece_context_menu.set_item_disabled(paste_idx, clipboard_contents.empty())
		_future_clipboard_position = _cursor_position
		
		var num_locked = 0
		for piece in _selected_pieces:
			if piece.is_locked():
				num_locked += 1
		
		if num_locked == _selected_pieces.size():
			_piece_context_menu.add_item(tr("Unlock"), CONTEXT_PIECE_UNLOCK)
		else:
			_piece_context_menu.add_item(tr("Lock"), CONTEXT_PIECE_LOCK)
		
		_piece_context_menu.add_item(tr("Delete"), CONTEXT_PIECE_DELETE)
		
		_piece_context_menu.add_submenu_item(tr("Transform"), "TransformMenu")
		var first_transform: Transform = _selected_pieces[0].transform
		_transform_piece_pos_x.value = first_transform.origin.x
		_transform_piece_pos_y.value = first_transform.origin.y
		_transform_piece_pos_z.value = first_transform.origin.z
		var euler = first_transform.basis.get_euler()
		_transform_piece_rot_x.value = rad2deg(euler[0])
		_transform_piece_rot_y.value = rad2deg(euler[1])
		_transform_piece_rot_z.value = rad2deg(euler[2])
		var current_scale = _selected_pieces[0].get_current_scale()
		_transform_piece_sca_x.value = current_scale.x
		_transform_piece_sca_y.value = current_scale.y
		_transform_piece_sca_z.value = current_scale.z
	
	_piece_context_menu.rect_position = get_viewport().get_mouse_position()
	_piece_context_menu.set_as_minsize()
	_piece_context_menu.popup()

# Popup the table context menu.
func _popup_table_context_menu() -> void:
	_table_context_menu.clear()
	
	_table_context_menu.add_item(tr("Paste"), CONTEXT_TABLE_PASTE)
	var paste_idx = _table_context_menu.get_item_count() - 1
	_table_context_menu.set_item_disabled(paste_idx, clipboard_contents.empty())
	_future_clipboard_position = _cursor_position
	
	_table_context_menu.add_item(tr("Set spawn point here"), CONTEXT_TABLE_SET_SPAWN_POINT)
	_table_context_menu.add_item(tr("Spawn object here"), CONTEXT_TABLE_SPAWN_OBJECT)
	
	_table_context_menu.rect_position = get_viewport().get_mouse_position()
	_table_context_menu.set_as_minsize()
	_table_context_menu.popup()

# Reset the camera transform and zoom to their initial states.
func _reset_camera() -> void:
	transform = _initial_transform
	var euler = transform.basis.get_euler()
	_rotation = Vector2(euler.y, euler.x)
	
	_camera.translation.z = _initial_zoom
	_target_zoom = _initial_zoom

# Set the control hint label's text based on the camera's state.
func _set_control_hint_label() -> void:
	var text = "[right][table=2]"
	
	var alt     = tr("Alt + %s")
	var ctrl    = tr("Ctrl + %s")
	var cmd     = tr("Cmd + %s")
	var hold    = tr("Hold %s")
	var release = tr("Release %s")
	
	var hovering = _is_hovering_selected or _is_grabbing_selected
	
	############
	# MOVEMENT #
	############
	var sw = tr("Scroll Wheel")
	
	if not hold_left_click_to_move:
		text += _set_control_hint_label_row_actions(tr("Move camera"),
			["game_up", "game_left", "game_down", "game_right"])
	
	if not hovering:
		text += _set_control_hint_label_row_actions(tr("Rotate camera"),
			["game_rotate"], tr("Hold %s + Move Mouse"))
		
		# Only show the zoom in and zoom out actions when in the "default"
		# camera state - otherwise, the hint label will get quite large.
		var zi = BindManager.get_action_input_event_text("game_zoom_in")
		var zo = BindManager.get_action_input_event_text("game_zoom_out")
		var sw_extra = "%s / %s / %s" % [sw, zi, zo]
		
		text += _set_control_hint_label_row(tr("Zoom camera"), sw_extra)
	
	#####################
	# LEFT MOUSE BUTTON #
	#####################
	var lmb = tr("Left Mouse Button")
	
	if _tool == TOOL_CURSOR:
		
		if hovering:
			text += _set_control_hint_label_row(tr("Release selected"), lmb, release)
		elif _is_box_selecting:
			text += _set_control_hint_label_row(tr("Stop box selecting"), lmb, release)
		elif _piece_mouse_is_over:
			if not _piece_mouse_is_over in _selected_pieces:
				text += _set_control_hint_label_row(tr("Select object"), lmb)
				if not _selected_pieces.empty():
					text += _set_control_hint_label_row(tr("Add to selection"), lmb, ctrl)
			
			if _piece_mouse_is_over is PieceContainer:
				text += _set_control_hint_label_row(tr("Take random object"), lmb,
					tr("%s + Move Mouse"))
			elif _piece_mouse_is_over is Stack:
				text += _set_control_hint_label_row(tr("Take top object"), lmb,
					tr("%s + Move Mouse"))
			
			var name = tr("Grab selected") if _piece_mouse_is_over in _selected_pieces else tr("Grab object")
			text += _set_control_hint_label_row(name, lmb, hold)
		elif hold_left_click_to_move:
			var name = tr("Stop moving") if _is_dragging_camera else tr("Start moving")
			var mod  = release if _is_dragging_camera else hold
			text += _set_control_hint_label_row(name, lmb, mod)
		else:
			text += _set_control_hint_label_row(tr("Box select"), lmb, hold)
	
	elif _tool == TOOL_FLICK:
		if _flick_placing_point2:
			text += _set_control_hint_label_row(tr("Flick object"), lmb)
		elif _piece_mouse_is_over:
			text += _set_control_hint_label_row(tr("Prepare to flick"), lmb)
	
	elif _tool == TOOL_RULER:
		if _ruler_placing_point2:
			text += _set_control_hint_label_row(tr("Stop measuring"), lmb)
		else:
			text += _set_control_hint_label_row(tr("Start measuring"), lmb)
	
	elif _tool == TOOL_HIDDEN_AREA:
		if _hidden_area_placing_point2:
			text += _set_control_hint_label_row(tr("Create hidden area"), lmb)
		else:
			text += _set_control_hint_label_row(tr("Draw hidden area"), lmb)
	
	elif _tool == TOOL_PAINT:
		text += _set_control_hint_label_row(tr("Paint Table"), lmb, hold)
	
	elif _tool == TOOL_ERASE:
		text += _set_control_hint_label_row(tr("Erase Paint"), lmb, hold)
	
	######################
	# RIGHT MOUSE BUTTON #
	######################
	var rmb = tr("Right Mouse Button")
	
	if _tool == TOOL_CURSOR and (not hovering):
		
		if _piece_mouse_is_over:
			text += _set_control_hint_label_row(tr("Object menu"), rmb)
		elif _cursor_on_table:
			text += _set_control_hint_label_row(tr("Table menu"), rmb)
	
	elif _tool == TOOL_FLICK:
		if _flick_placing_point2:
			text += _set_control_hint_label_row(tr("Stop flicking"), rmb)
	
	elif _tool == TOOL_RULER:
		if _rulers.get_child_count() > 0:
			text += _set_control_hint_label_row(tr("Remove last ruler"), rmb)
	
	elif _tool == TOOL_HIDDEN_AREA:
		if _hidden_area_mouse_is_over:
			text += _set_control_hint_label_row(tr("Remove hidden area"), rmb)
	
	elif _tool == TOOL_PAINT:
		pass
	
	elif _tool == TOOL_ERASE:
		pass
	
	#########
	# OTHER #
	#########
	var is_card_in_hand = false
	if not _selected_pieces.empty():
		if _is_hovering_selected:
			text += _set_control_hint_label_row_actions(tr("Shuffle"), 
				["game_shuffle_stack"])
			
			var ctrl_mod = cmd if OS.get_name() == "OSX" else ctrl
			var alt_mod = ctrl if OS.get_name() == "OSX" else alt
			
			text += _set_control_hint_label_row(tr("Lift selected"), sw)
			text += _set_control_hint_label_row(tr("Zoom selected"), sw, ctrl_mod)
			text += _set_control_hint_label_row(tr("Rotate selected"), sw, alt_mod)
		
		var all_locked = true
		for piece in _selected_pieces:
			if is_instance_valid(piece):
				if piece is Piece:
					if not piece.is_locked():
						all_locked = false
						break
		var lock = tr("Unlock selected") if all_locked else tr("Lock selected")
		text += _set_control_hint_label_row_actions(lock, ["game_lock_piece"])
		
		text += _set_control_hint_label_row_actions(tr("Delete selected"),
			["game_delete_piece"])
		
		# Check if all pieces are in hand or if one piece is not in hand
		for piece in _selected_pieces:
			if piece is Card:
				if piece.over_hands == [ get_tree().get_network_unique_id() ]:
					is_card_in_hand = true
				else:
					is_card_in_hand = false
					break
		if is_card_in_hand:
			text += _set_control_hint_label_row_actions(tr("Reset orientation"),
				["game_reset_piece"])
			text += _set_control_hint_label_row_actions(tr("Flip orientation"),
				["game_flip_piece"])
	
	elif _piece_mouse_is_over != null and _piece_mouse_is_over is Card:
		if _piece_mouse_is_over.over_hands == [ get_tree().get_network_unique_id() ]:
			if not _piece_mouse_is_over.is_collisions_on():
				text += _set_control_hint_label_row_actions(tr("Flip card"),
						["game_flip_piece"])
				text += _set_control_hint_label_row_actions(tr("Face card up"),
						["game_reset_piece"])
				is_card_in_hand = true
	
	if (not _selected_pieces.empty() or _piece_mouse_is_over != null) and not is_card_in_hand:
		text += _set_control_hint_label_row_actions(tr("Rotate Piece"),
			["game_rotate_piece"])
		text += _set_control_hint_label_row_actions(tr("Reset orientation"),
			["game_reset_piece"])
		text += _set_control_hint_label_row_actions(tr("Flip orientation"),
			["game_flip_piece"])
	
	if _piece_mouse_is_over != null and _piece_mouse_is_over is Stack:
		text += _set_control_hint_label_row_actions(tr("Shuffle"),
				["game_shuffle_stack"])
	
	text += _set_control_hint_label_row_actions(tr("Reset camera"), ["game_reset_camera"])
	
	text += "[/table][/right]"
	
	# Make sure the label is flush with the bottom of the frame.
	var old_height = _control_hint_label.rect_size.y
	_control_hint_label.bbcode_text = ""
	# This doesn't actually set the height to 0, it just sets it to the
	# smallest height possible.
	_control_hint_label.rect_size.y = 0
	_control_hint_label.rect_position.y += old_height - _control_hint_label.rect_size.y
	_control_hint_label.bbcode_text = text

# Generate a row of text for the control hint label.
# Returns: A row of text formatted with BBCode.
# name: The name of the row.
# desc: The description of the row.
# mod: String to modify the row description - should contain one '%s'.
func _set_control_hint_label_row(name: String, desc: String, mod: String = "%s") -> String:
	return "[cell][b]%s:[/b][/cell][cell]%s[/cell]" % [name, mod % desc]

# Generate a row of text for the control hint label using an array of actions.
# Returns: A row of text formatted with BBCode.
# name: The name of the row.
# actions: An array of action strings, which will be converted into their input
# event bindings.
# mod: String to modify the row description - should contain one '%s'.
func _set_control_hint_label_row_actions(name: String, actions: Array,
	mod: String = "%s") -> String:
	
	var desc = ""
	var first = true
	for action in actions:
		if not first:
			desc += "/"
		desc += BindManager.get_action_input_event_text(action)
		first = false
	
	return _set_control_hint_label_row(name, desc, mod)

# Set the debug info label's text based on the state of the game.
func _set_debug_info_label() -> void:
	var text = ""
	
	#######################
	# GAME/ENGINE VERSION #
	#######################
	
	text += ProjectSettings.get_setting("application/config/name")
	if ProjectSettings.has_setting("application/config/version"):
		text += " " + ProjectSettings.get_setting("application/config/version")
	text += " (%s)\n" % ("Debug" if OS.is_debug_build() else "Release")
	
	text += "Godot %s\n" % Engine.get_version_info()["string"]
	
	##########
	# DEVICE #
	##########
	
	text += "Video Adapter: %s\n" % VisualServer.get_video_adapter_name()
	
	###############
	# PERFORMANCE #
	###############
	
	text += "FPS: %.0f\n" % Performance.get_monitor(Performance.TIME_FPS)
	text += "Frame Time: %.3fms\n" % (1000 * Performance.get_monitor(Performance.TIME_PROCESS))
	text += "Physics Frame Time: %.3fms\n" % (1000 * Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	
	###########
	# OBJECTS #
	###########
	
	text += "Objects: %.0f\n" % Performance.get_monitor(Performance.OBJECT_COUNT)
	text += "Resources: %.0f\n" % Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	text += "Nodes: %.0f\n" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	text += "Orphan Nodes: %.0f\n" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	
	###########
	# PHYSICS #
	###########
	
	text += "Physics Objects: %.0f\n" % Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)
	
	##########
	# MEMORY #
	##########
	
	if OS.is_debug_build():
		var static_used = Performance.get_monitor(Performance.MEMORY_STATIC)
		var static_max = Performance.get_monitor(Performance.MEMORY_STATIC_MAX)
		var dynamic_used = Performance.get_monitor(Performance.MEMORY_DYNAMIC)
		var dynamic_max = Performance.get_monitor(Performance.MEMORY_DYNAMIC_MAX)
		
		text += "Static Memory: %s/%s\n" % [String.humanize_size(static_used),
			String.humanize_size(static_max)]
		text += "Dynamic Memory: %s/%s\n" % [String.humanize_size(dynamic_used),
			String.humanize_size(dynamic_max)]
	
	var video_memory = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	text += "Video Memory: %s\n" % String.humanize_size(video_memory)
	
	###########
	# NETWORK #
	###########
	
	text += "Network ID: %d\n" % get_tree().get_network_unique_id()
	
	##########
	# CAMERA #
	##########
	
	var camera_pos = _camera.global_transform.origin
	text += "Camera Position: %s\n" % str(camera_pos)
	var camera_rot = (180.0 / PI) * _camera.global_transform.basis.get_euler()
	text += "Camera Rotation: %s\n" % str(camera_rot)
	text += "Cursor Position: %s\n" % str(_cursor_position)
	
	var cursor_over = "None"
	if _piece_mouse_is_over:
		var piece_name = _piece_mouse_is_over.name
		var piece_entry = _piece_mouse_is_over.piece_entry
		var entry_path: String = piece_entry["entry_path"]
		
		# Hide the identity of a card if it is in someone else's hand.
		if _piece_mouse_is_over is Card:
			var hand_id_arr = _piece_mouse_is_over.over_hands
			if not hand_id_arr.empty():
				if not get_tree().get_network_unique_id() in hand_id_arr:
					entry_path = "???"
		
		if _is_corvid_plot(_piece_mouse_is_over) and _piece_mouse_is_over.global_transform.basis.y.y < 0.0 and not _is_local_corvid_owner():
			entry_path = "Root/pieces/Corvid Plot (Secret)"
		cursor_over = "Piece %s (%s)" % [piece_name, entry_path]
	elif _hidden_area_mouse_is_over:
		var area_name = _hidden_area_mouse_is_over.name
		cursor_over = "Hidden Area %s" % area_name
	elif _cursor_on_table:
		cursor_over = "Table"
	text += "Cursor Over: %s\n" % cursor_over
	
	var hovering_text = "No"
	if _is_hovering_selected:
		hovering_text = "Yes %s" % str(get_hover_position())
	text += "Hovering: %s\n" % hovering_text
	
	_debug_info_label.text = text

# Set the properties of controls relating to the selected speaker.
func _set_speaker_controls() -> void:
	if _speaker_connected:
		_speaker_ignore_control_signals = true
		
		if _speaker_pause_button:
			_speaker_pause_button.disabled = true
			_speaker_pause_button.text = tr("Pause track")
			
			if _speaker_connected.is_playing_track():
				_speaker_pause_button.disabled = false
				if _speaker_connected.is_track_paused():
					_speaker_pause_button.text = tr("Resume track")
		
		if _speaker_play_stop_button:
			if _speaker_connected.is_playing_track():
				_speaker_play_stop_button.text = tr("Stop track")
			else:
				_speaker_play_stop_button.text = tr("Play track")
		
		if _speaker_track_label:
			var track_entry = _speaker_connected.get_track()
			if track_entry.empty():
				_speaker_track_label.text = tr("No track loaded")
			elif _speaker_connected.is_playing_track():
				_speaker_track_label.text = tr("Playing: %s") % track_entry["name"]
			else:
				_speaker_track_label.text = tr("Loaded: %s") % track_entry["name"]
		
		if _speaker_positional_button:
			_speaker_positional_button.pressed = _speaker_connected.is_positional()
		
		if _speaker_volume_slider:
			_speaker_volume_slider.editable = _speaker_connected.is_positional()
			_speaker_volume_slider.value = _speaker_connected.get_unit_size()
		
		_speaker_ignore_control_signals = false

# Set the properties of controls relating to the selected timer.
func _set_timer_controls() -> void:
	if _timer_connected:
		if _timer_pause_button:
			_timer_pause_button.disabled = false
			_timer_pause_button.text = tr("Pause timer")
			
			if _timer_connected.get_mode() == TimerPiece.MODE_SYSTEM_TIME:
				_timer_pause_button.disabled = true
			elif _timer_connected.is_timer_paused():
				_timer_pause_button.text = tr("Resume timer")
		
		if _timer_start_stop_countdown_button:
			if _timer_connected.get_mode() == TimerPiece.MODE_COUNTDOWN:
				_timer_start_stop_countdown_button.text = tr("Stop countdown")
			else:
				_timer_start_stop_countdown_button.text = tr("Start countdown")
		
		if _timer_start_stop_stopwatch_button:
			if _timer_connected.get_mode() == TimerPiece.MODE_STOPWATCH:
				_timer_start_stop_stopwatch_button.text = tr("Stop stopwatch")
			else:
				_timer_start_stop_stopwatch_button.text = tr("Start stopwatch")
		
		if _timer_time_label:
			_timer_time_label.text = _timer_connected.get_time_string()

# Set the tool used by the player.
# new_tool: The tool to be used. See the TOOL_* enum for possible values.
func _set_tool(new_tool: int) -> void:
	if new_tool < TOOL_CURSOR or new_tool > TOOL_ERASE:
		push_error("Invalid argument for _set_tool!")
		return
	
	if new_tool == _tool:
		return
	
	var cursor = Input.CURSOR_ARROW
	match new_tool:
		TOOL_CURSOR:
			cursor = Input.CURSOR_ARROW
		TOOL_FLICK:
			cursor = Input.CURSOR_POINTING_HAND
		TOOL_RULER:
			cursor = Input.CURSOR_HSIZE
		TOOL_HIDDEN_AREA:
			cursor = Input.CURSOR_FORBIDDEN
		TOOL_PAINT:
			cursor = Input.CURSOR_CROSS
		TOOL_ERASE:
			cursor = Input.CURSOR_CROSS
	
	_mouse_grab.mouse_default_cursor_shape = cursor
	rpc_id(1, "request_set_cursor", cursor)
	
	clear_selected_pieces()
	
	_flick_placing_point2 = false
	_flick_line.visible = false
	
	_ruler_placing_point2 = false
	for ruler in _rulers.get_children():
		_rulers.remove_child(ruler)
		ruler.queue_free()
	
	emit_signal("setting_hidden_area_preview_visible", false)
	_hidden_area_placing_point2 = false
	
	_tool = new_tool

# Start hovering the grabbed pieces.
# fast: Did the user hover them quickly after grabbing them? If so, this may
# have differing behaviour, e.g. if the piece is a stack.
func _start_hovering_grabbed_piece(fast: bool) -> void:
	if _is_grabbing_selected:
		# NOTE: The server might not accept our request to hover a particular
		# piece, so we'll clear the list of selected pieces, and add the pieces
		# that are accepted back in to the list. For this reason, we'll need to
		# make a copy of the list.
		var selected = []
		for piece in _selected_pieces:
			selected.append(piece)
		
		clear_selected_pieces()
		
		# Now that there are no selected pieces, it's possible that the hand
		# preview shows up again - this is a workaround to prevent that.
		_piece_mouse_is_over_time = 0.0
		
		if not selected.empty():
			var old_hover_y = _hover_y_pos_base + _hover_y_pos_offset
			
			# The old hover position might be too low, and cause pieces to
			# collide into the table. We can prevent this by determining a
			# minimum y-position.
			var min_hover_y_pos = 0.0
			var min_hover_y_pos_set = false
			for piece in selected:
				var from = piece.transform.origin
				var to = Vector3(from.x, -10.0, from.z)
				
				var space_state = get_world().direct_space_state
				var result = space_state.intersect_ray(from, to, [piece])
				
				if result.has("position"):
					# Calculate the minimum y-position the piece has to be in
					# in order to not be obstructed.
					var collision_point = result["position"]
					var min_y_pos = collision_point.y + (piece.get_size().y / 2)
					
					if min_hover_y_pos_set:
						min_hover_y_pos = max(min_hover_y_pos, min_y_pos)
					else:
						min_hover_y_pos = min_y_pos
						min_hover_y_pos_set = true
			
			# Try to keep the same vertical position we had before, but if it
			# was lower than the new minimum, we need to adjust for that.
			old_hover_y = max(min_hover_y_pos, old_hover_y)
			
			_hover_y_pos_base = max(min_hover_y_pos, _hover_y_pos_base)
			_hover_y_pos_offset = old_hover_y - _hover_y_pos_base
			
			var origin_piece = selected[0]
			if _piece_mouse_is_over:
				if selected.has(_piece_mouse_is_over):
					origin_piece = _piece_mouse_is_over
			var origin = origin_piece.transform.origin
			
			# Center picked-up piece cleanly under cursor so fast drags NEVER trail behind!
			var origin_offset = Vector3.ZERO
			
			if selected.size() == 1:
				var piece = selected[0]
				
				if piece is Stack and fast:
					emit_signal("pop_stack_requested", piece, 1)
				elif piece is PieceContainer and fast:
					if piece.get_piece_count() == 0:
						emit_signal("hover_piece_requested", piece, origin_offset)
					else:
						emit_signal("container_release_random_requested", piece, 1)
				else:
					emit_signal("hover_piece_requested", piece, origin_offset)
			else:
				var offsets = []
				for piece in selected:
					var offset = piece.transform.origin - origin + origin_offset
					offsets.append(offset)
				
				emit_signal("hover_pieces_requested", selected, offsets)
		
		_is_grabbing_selected = false

# Unlock the currently selected pieces.
func _unlock_selected_pieces() -> void:
	_hide_context_menu()
	for piece in _selected_pieces:
		if piece is Piece:
			piece.rpc_id(1, "request_unlock")

# Called when the camera starts moving either positionally or rotationally.
# mouse_speed_sq: The square of the speed the mouse is moving at in pixels/sec.
# This is used to stop micro-movements of the mouse from triggering events.
func _on_moving(mouse_speed_sq: float = 0.0) -> bool:
	# If we were grabbing a piece while moving...
	if _is_grabbing_selected:
		var _drag_dist = get_viewport().get_mouse_position().distance_to(_root_lmb_press_pos)
		var _is_single_normal = (_selected_pieces.size() == 1 and not (_selected_pieces[0] is Stack) and not (_selected_pieces[0] is PieceContainer))
		# Start dragging immediately once moved >6px on regular pieces, or on fast drag for stacks/containers
		if mouse_speed_sq > GRABBING_FAST_MIN_MOUSE_SPEED_SQ or (_is_single_normal and _drag_dist > 6.0):
			# ... then send out a signal to start hovering the piece fast.
			_start_hovering_grabbed_piece(true)
			return true
		else:
			return false
	
	# Or if we were hovering a piece already...
	if _is_hovering_selected:
		# This code may be run multiple times a frame depending on how fast the
		# user is moving the mouse, so limit ourselves to run this only once
		# per frame.
		if _moved_piece_this_frame:
			return true
		
		# Set the maximum hover y-position so the pieces don't go above and
		# behind the camera.
		var max_y_pos = _camera.global_transform.origin.y - HOVER_Y_MIN
		_hover_y_pos_base = min(_hover_y_pos_base, max_y_pos)
		
		# ... then send out a signal with the new hover position.
		if _selected_pieces.size() == 1:
			var piece = _selected_pieces[0]
			piece.rpc_unreliable_id(1, "request_set_hover_position", get_hover_position())
		elif _selected_pieces.size() > 1:
			# If we started hovering multiple pieces, the server should have
			# remembered the list of pieces we started hovering, so all we need
			# to do is send it the updated position.
			emit_signal("setting_hover_position_multiple", get_hover_position())
		
		_moved_piece_this_frame = true
		return true
	
	if _is_painting:
		_send_paint_position = true
		return true
	
	if _is_erasing:
		_send_erase_position = true
		return true
	
	return false

# Called when the player inputs a scroll event.
func _on_scroll(delta: float, ctrl: bool, alt: bool) -> void:
	if _is_hovering_selected:
		if alt:
			# Changing the rotation of the hovered pieces.
			var amount = _piece_rotation_amount * delta
			if piece_rotate_invert:
				amount *= -1
			for piece in _selected_pieces:
				piece.rpc_id(1, "request_rotate_y", amount)
		else:
			if ctrl:
				var new_y_base = _hover_y_pos_base + delta
				_hover_y_pos_base = max(new_y_base, HOVER_Y_MIN)
			else:
				_hover_y_pos_offset = _hover_y_pos_offset + delta
			
			_hover_y_pos_offset = max(_hover_y_pos_offset,
					HOVER_Y_MIN - _hover_y_pos_base)
			_on_moving()
	else:
		# Zooming the camera in and away from the controller.
		var offset = zoom_sensitivity * delta
		var new_zoom = _target_zoom + offset
		_target_zoom = max(min(new_zoom, ZOOM_DISTANCE_MAX), ZOOM_DISTANCE_MIN)
	
	get_tree().set_input_as_handled()

func _on_ApplyTransformButton_pressed():
	_hide_context_menu()
	var origin = Vector3(_transform_piece_pos_x.value,
			_transform_piece_pos_y.value, _transform_piece_pos_z.value)
	var angles = Vector3(deg2rad(_transform_piece_rot_x.value),
			deg2rad(_transform_piece_rot_y.value),
			deg2rad(_transform_piece_rot_z.value))
	var new_scale = Vector3(_transform_piece_sca_x.value,
			_transform_piece_sca_y.value, _transform_piece_sca_z.value)
	
	var new_basis = Basis(angles) * Basis.IDENTITY.scaled(new_scale)
	var new_transform = Transform(new_basis, origin)
	
	for piece in _selected_pieces:
		piece.rpc_id(1, "request_set_transform", new_transform)

func _on_BrushSizeValueSlider_value_changed(value: float):
	_brush_size_label.text = str(value)

func _on_ColorMenu_popup_hide():
	for piece in _selected_pieces:
		piece.rpc_id(1, "request_set_albedo_color", _color_picker.color, false)

func _on_ColorPicker_color_changed(color: Color):
	for piece in _selected_pieces:
		piece.rpc_unreliable_id(1, "request_set_albedo_color", color, true)

func _on_ContainerContentDialog_take_all_from(container: PieceContainer):
	_container_content_dialog.visible = false
	clear_selected_pieces()
	emit_signal("container_release_random_requested", container, container.get_piece_count())

func _on_ContainerContentDialog_take_from(container: PieceContainer, names: Array):
	_container_content_dialog.visible = false
	clear_selected_pieces()
	emit_signal("container_release_these_requested", container, names)

func _on_CursorToolButton_pressed():
	_set_tool(TOOL_CURSOR)

func _on_DealCardsSpinBoxButton_pressed(value: int):
	if _selected_pieces.empty():
		return
	
	_hide_context_menu()
	emit_signal("dealing_cards", _selected_pieces[0], value)

func _on_EraserSizeValueSlider_value_changed(value: float):
	_eraser_size_label.text = str(value)

func _on_EraseOKButton_pressed():
	_erase_tool_menu.visible = false

func _on_EraseToolButton_pressed():
	_set_tool(TOOL_ERASE)
	
	_erase_tool_menu.rect_position = get_viewport().get_mouse_position()
	_erase_tool_menu.rect_position.y -= _erase_tool_menu.rect_size.y
	_erase_tool_menu.popup()

func _on_FlickOKButton_pressed():
	_flick_tool_menu.visible = false

func _on_FlickStrengthValueSlider_value_changed(value: float):
	_flick_strength_value_label.text = "%.1f" % value

func _on_FlickToolButton_pressed():
	_set_tool(TOOL_FLICK)
	
	_flick_tool_menu.rect_position = get_viewport().get_mouse_position()
	_flick_tool_menu.rect_position.y -= _paint_tool_menu.rect_size.y
	_flick_tool_menu.popup()

func _on_HiddenAreaToolButton_pressed():
	_set_tool(TOOL_HIDDEN_AREA)

func _on_Lobby_player_added(id: int) -> void:
	if id == get_tree().get_network_unique_id():
		return
	
	if _cursors.has_node(str(id)):
		return
	
	var cursor = TextureRect.new()
	cursor.name = str(id)
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.rect_scale = _get_cursor_scale()
	cursor.texture = _create_player_cursor_texture(id, false)
	
	cursor.set_meta("cursor_position", Vector3())
	cursor.set_meta("x_basis", Vector3.RIGHT)
	
	_cursors.add_child(cursor)

func _on_Lobby_player_modified(id: int, _old: Dictionary) -> void:
	if id == get_tree().get_network_unique_id():
		return
	
	if not _cursors.has_node(str(id)):
		return
	
	var cursor = _cursors.get_node(str(id))
	if not cursor:
		return
	if not cursor is TextureRect:
		return
	
	cursor.texture = _create_player_cursor_texture(id, false)

func _on_Lobby_player_removed(id: int) -> void:
	if id == get_tree().get_network_unique_id():
		return
	
	if not _cursors.has_node(str(id)):
		return
	
	var cursor = _cursors.get_node(str(id))
	if cursor:
		_cursors.remove_child(cursor)
		cursor.queue_free()

func _on_MouseGrab_gui_input(event):
	if event is InputEventMouseButton:
		var ctrl = event.command if OS.get_name() == "OSX" else event.control
		
		if event.button_index == BUTTON_LEFT:
			
			if _tool == TOOL_CURSOR:
				if event.is_pressed():
					if _tts_click_pickup_3d and _is_hovering_selected:
						_tts_click_pickup_3d = false
						var _drop_ev = InputEventMouseButton.new()
						_drop_ev.button_index = BUTTON_LEFT
						_drop_ev.pressed = false
						_drop_ev.position = event.position
						_on_MouseGrab_gui_input(_drop_ev)
						_tts_swallow_next_lmb_release = true
						get_tree().set_input_as_handled()
						return
					_root_lmb_press_pos = event.position
					_root_lmb_press_stack = null
					var _r_from = _camera.project_ray_origin(event.position)
					var _r_to = _r_from + _camera.project_ray_normal(event.position) * RAY_LENGTH
					var _r_hit = get_world().direct_space_state.intersect_ray(_r_from, _r_to, _tts_hidden_hand_cards)
					if _r_hit.has("collider") and _r_hit["collider"] is Piece:
						var _hp: Piece = _r_hit["collider"]
						var _root_ep: String = str(_hp.piece_entry.get("entry_path", ""))
						if _root_ep.begins_with("Root/boards/Selector - ") or _root_ep.begins_with("HereToSlay/boards/Selector - ") or _root_ep.begins_with("Hegemony/boards/Selector - ") or _root_ep.begins_with("ArkNova/boards/Selector - ") or _root_ep.begins_with("TerraformingMars/boards/Selector - "):
							var _bsz: Vector3 = _hp.get_size()
							var _lp: Vector3 = _hp.global_transform.affine_inverse().xform(_r_hit["position"])
							var _bu: float = clamp(0.5 + _lp.x / max(_bsz.x, 0.1), 0.0, 1.0)
							var _bv: float = clamp(0.5 + _lp.z / max(_bsz.z, 0.1), 0.0, 1.0)
							emit_signal("root_selector_clicked", _root_ep, _bu, _bv, _hp.global_transform.origin)
							get_tree().set_input_as_handled()
							return
						_piece_mouse_is_over = _hp
					else:
						_piece_mouse_is_over = null
					if _piece_mouse_is_over:
						if not ctrl and _piece_mouse_is_over is Stack and _piece_mouse_is_over.is_card_stack():
							_root_lmb_press_stack = _piece_mouse_is_over
						if ctrl:
							if _piece_mouse_is_over in _selected_pieces:
								erase_selected_pieces(_piece_mouse_is_over)
							else:
								append_selected_pieces([_piece_mouse_is_over])
						else:
							if not _selected_pieces.has(_piece_mouse_is_over):
								set_selected_pieces([_piece_mouse_is_over])
							_is_grabbing_selected = true
							_grabbing_time = 0.0
					else:
						if not (ctrl or _is_hovering_selected):
							clear_selected_pieces()
						
						if hold_left_click_to_move:
							# Start dragging the camera with the mouse.
							_drag_camera_anchor = _calculate_hover_position(event.position, 0.0)
							_is_dragging_camera = true
						else:
							# Start box selecting.
							_box_select_init_pos = event.position
							_is_box_selecting = true
							
							_box_selection_rect.rect_position = _box_select_init_pos
							_box_selection_rect.rect_size = Vector2()
							_box_selection_rect.visible = true
				else:
					if _tts_swallow_next_lmb_release:
						_tts_swallow_next_lmb_release = false
						return
					var _clicked_deck = _root_lmb_press_stack
					_root_lmb_press_stack = null
					if _clicked_deck != null and is_instance_valid(_clicked_deck) and not _is_hovering_selected and not _is_box_selecting and not ctrl:
						if _grabbing_time < 0.30 and event.position.distance_to(_root_lmb_press_pos) < 8.0:
							emit_signal("root_draw_one_card_requested", _clicked_deck)
							clear_selected_pieces()
					_is_dragging_camera = false
					_is_grabbing_selected = false
					
					if _is_hovering_selected:
						var my_uid: int = get_tree().get_network_unique_id()
						var cards = []
						var adding_card_to_other_hand = false
						for piece in _selected_pieces:
							if piece is Card or (piece is Stack and piece.is_card_stack()):
								cards.append(piece)
								if not piece.over_hands.empty():
									if (not _tts_hand_enabled) or piece.over_hands != [my_uid]:
										adding_card_to_other_hand = true
							piece.rpc_id(1, "request_stop_hovering")
						
						set_is_hovering(false)
						
						var in_tts_drop: bool = (_tts_hand_enabled and not cards.empty() and event.position.y >= _tts_get_canvas_size().y - _tts_get_drop_zone_h())
						if in_tts_drop:
							var _tnow: int = OS.get_ticks_msec()
							for _cc in cards:
								if _cc is Card:
									_tts_entering_names[_cc.name] = _tnow
									_tts_exiting_names.erase(_cc.name)
							emit_signal("adding_cards_to_hand", cards, my_uid)
						elif adding_card_to_other_hand:
							emit_signal("adding_cards_to_hand", cards, 0)
					
					# Stop box selecting.
					if _is_box_selecting:
						_box_selection_rect.visible = false
						_is_box_selecting = false
						_perform_box_select = true
			
			elif _tool == TOOL_FLICK:
				if event.is_pressed() and _piece_mouse_is_over and (not _flick_placing_point2):
					set_selected_pieces([_piece_mouse_is_over])
					
					_flick_line.visible = true
					_flick_line.point1 = _cursor_position
					_flick_piece_origin = _piece_mouse_is_over.transform.origin
					_flick_placing_point2 = true
				
				elif not event.is_pressed():
					if not _selected_pieces.empty():
						var position = _flick_line.point1 - _flick_piece_origin
						var impulse = _flick_line.point1 - _flick_line.point2
						impulse *= FLICK_MODIFIER * _flick_strength_value_slider.value
						_selected_pieces[0].rpc_id(1, "request_impulse",
								position, impulse)
					
					set_selected_pieces([])
					_flick_line.visible = false
					_flick_placing_point2 = false
			
			elif _tool == TOOL_RULER:
				if event.is_pressed() and _cursor_on_table and (not _ruler_placing_point2):
					var ruler = preload("res://Scenes/Game/UI/RulerLine.tscn").instance()
					ruler.is_metric = (_ruler_system_button.selected == 0)
					ruler.point1 = _cursor_position
					ruler.point2 = ruler.point1
					ruler.scale = _ruler_scale_spin_box.value
					_rulers.add_child(ruler)
					
					_ruler_placing_point2 = true
				
				elif not event.is_pressed():
					_ruler_placing_point2 = false
			
			elif _tool == TOOL_HIDDEN_AREA:
				if event.is_pressed() and _cursor_on_table and (not _hidden_area_placing_point2):
					_hidden_area_point1 = _cursor_position
					_hidden_area_point2 = _hidden_area_point1
					
					_hidden_area_placing_point2 = true
				
				elif not event.is_pressed():
					var point1_v2 = Vector2(_hidden_area_point1.x, _hidden_area_point1.z)
					var point2_v2 = Vector2(_hidden_area_point2.x, _hidden_area_point2.z)
					emit_signal("placing_hidden_area", point1_v2, point2_v2)
					
					_hidden_area_placing_point2 = false
				
				emit_signal("setting_hidden_area_preview_visible", _hidden_area_placing_point2)
			
			elif _tool == TOOL_PAINT:
				var was_painting = _is_painting
				_is_painting = event.is_pressed()
				if (not was_painting) and _is_painting:
					_use_last_paint_position = false
			
			elif _tool == TOOL_ERASE:
				var was_erasing = _is_erasing
				_is_erasing = event.is_pressed()
				if (not was_erasing) and _is_erasing:
					_use_last_paint_position = false
		
		elif event.button_index == BUTTON_RIGHT:
			if _is_hovering_selected:
				# TODO: Consider doing something here, like randomizing dice
				# or shuffling stacks?
				pass
			else:
				# Only bring up the context menu if the mouse didn't drag
				# between the press and the release of the RMB.
				if event.is_pressed():
					_right_click_pos = event.position
					
					if _tool == TOOL_CURSOR:
						if _piece_mouse_is_over:
							if not _selected_pieces.has(_piece_mouse_is_over):
								if _piece_mouse_is_over is PieceContainer:
									append_selected_pieces([_piece_mouse_is_over])
								else:
									set_selected_pieces([_piece_mouse_is_over])
						else:
							clear_selected_pieces()
				else:
					if _tool == TOOL_CURSOR:
						var _rmb_click: bool = (event.position.distance_to(_right_click_pos) < 6.0)
						if _cursor_on_table and _rmb_click:
							if _selected_pieces.empty():
								_popup_table_context_menu()
								_spawn_point_position = _cursor_position
							else:
								_popup_piece_context_menu()
					
					elif _tool == TOOL_FLICK:
						if event.position == _right_click_pos:
							set_selected_pieces([])
							_flick_placing_point2 = false
							_flick_line.visible = false
					
					elif _tool == TOOL_RULER:
						if event.position == _right_click_pos:
							var num_rulers = _rulers.get_child_count()
							if num_rulers > 0:
								var last_ruler = _rulers.get_child(num_rulers - 1)
								_rulers.remove_child(last_ruler)
								last_ruler.queue_free()
							
							_ruler_placing_point2 = false
					
					elif _tool == TOOL_HIDDEN_AREA:
						if event.position == _right_click_pos:
							if _hidden_area_mouse_is_over:
								emit_signal("removing_hidden_area", _hidden_area_mouse_is_over)
					
					elif _tool == TOOL_PAINT:
						pass
					
					elif _tool == TOOL_ERASE:
						pass
		
		elif event.is_pressed() and (event.button_index == BUTTON_WHEEL_UP or
			event.button_index == BUTTON_WHEEL_DOWN):
			
			var delta = 1.0 if event.button_index == BUTTON_WHEEL_DOWN else -1.0
			var alt = event.control if OS.get_name() == "OSX" else event.alt
			_on_scroll(delta, ctrl, alt)
	
	elif event is InputEventMouseMotion:
		# Check if by moving the mouse, we either started hovering a piece, or
		# we have moved the hovered pieces position.
		if _on_moving(event.speed.length_squared()):
			pass
		
		elif Input.is_action_pressed("game_rotate"):
		
			# Rotating the controller-camera system to get the camera to rotate
			# around a point, where the controller is.
			_rotation.x += event.relative.x * rotation_sensitivity_x
			_rotation.y += event.relative.y * rotation_sensitivity_y
			
			# Bound the rotation along the X axis.
			_rotation.y = max(_rotation.y, ROTATION_Y_MIN)
			_rotation.y = min(_rotation.y, ROTATION_Y_MAX)
			
			transform.basis = Basis()
			rotate_x(_rotation.y)
			rotate_y(_rotation.x)
			
			get_tree().set_input_as_handled()
		
		elif _is_dragging_camera:
			var new_anchor = _calculate_hover_position(event.position, 0.0)
			var diff_anchor = new_anchor - _drag_camera_anchor
			translation -= diff_anchor
		
		elif _is_box_selecting:
			
			var pos = _box_select_init_pos
			var size = event.position - _box_select_init_pos
			
			if size.x < 0:
				pos.x += size.x
				size.x = -size.x
			
			if size.y < 0:
				pos.y += size.y
				size.y = -size.y
			
			_box_selection_rect.rect_position = pos
			_box_selection_rect.rect_size = size
			
			get_tree().set_input_as_handled()
	
	elif event is InputEventPanGesture:
		var ctrl = event.command if OS.get_name() == "OSX" else event.control
		var alt  = event.control if OS.get_name() == "OSX" else event.alt
		_on_scroll(event.delta.y, ctrl, alt)

func _on_PaintOKButton_pressed():
	_paint_tool_menu.visible = false

func _on_PaintToolButton_pressed():
	_set_tool(TOOL_PAINT)
	
	_paint_tool_menu.rect_position = get_viewport().get_mouse_position()
	_paint_tool_menu.rect_position.y -= _paint_tool_menu.rect_size.y
	_paint_tool_menu.popup()

func _on_PieceContextMenu_id_pressed(id: int):
	match id:
		CONTEXT_CARDS_PUT_IN_HAND:
			emit_signal("adding_cards_to_hand", _selected_pieces, get_tree().get_network_unique_id())
		
		CONTEXT_PIECE_COPY:
			_copy_selected_pieces()
		
		CONTEXT_PIECE_CUT:
			_cut_selected_pieces()
		
		CONTEXT_PIECE_DELETE:
			_delete_selected_pieces()
		
		CONTEXT_PIECE_DETAILS:
			_details_dialog.show_details(_selected_pieces)
		
		CONTEXT_PIECE_LOCK:
			_lock_selected_pieces()
		
		CONTEXT_PIECE_PASTE:
			_paste_clipboard()
		
		CONTEXT_PIECE_UNLOCK:
			_unlock_selected_pieces()
		
		CONTEXT_PIECE_CONTAINER_ADD:
			if _selected_pieces.size() == 1:
				var piece = _selected_pieces[0]
				if piece is PieceContainer:
					emit_signal("spawning_piece_in_container", piece.name)
		
		CONTEXT_PIECE_CONTAINER_ADD_SELECTED:
			if _container_multi_context == null:
				return
			
			var pieces = []
			for piece in _selected_pieces:
				if piece != _container_multi_context:
					pieces.append(piece)
			
			emit_signal("adding_pieces_to_container", _container_multi_context, pieces)
		
		CONTEXT_PIECE_CONTAINER_PEEK:
			if _selected_pieces.size() == 1:
				var piece = _selected_pieces[0]
				if piece is PieceContainer:
					_container_content_dialog.display_contents(piece)
					_container_content_dialog.popup_centered()
		
		CONTEXT_STACK_COLLECT_ALL:
			if _selected_pieces.size() == 1:
				var piece = _selected_pieces[0]
				if piece is Stack:
					emit_signal("stack_collect_all_requested", piece, true)
		
		CONTEXT_STACK_COLLECT_INDIVIDUALS:
			if _selected_pieces.size() == 1:
				var piece = _selected_pieces[0]
				if piece is Stack:
					emit_signal("stack_collect_all_requested", piece, false)
		
		CONTEXT_STACK_ORIENT_ALL_DOWN:
			for piece in _selected_pieces:
				if piece is Stack:
					piece.rpc_id(1, "request_orient_pieces", false)
		
		CONTEXT_STACK_ORIENT_ALL_UP:
			for piece in _selected_pieces:
				if piece is Stack:
					piece.rpc_id(1, "request_orient_pieces", true)
		
		CONTEXT_STACK_SHUFFLE:
			for piece in _selected_pieces:
				if piece is Stack:
					piece.rpc_id(1, "request_shuffle")
		
		CONTEXT_STACKABLE_PIECE_COLLECT_SELECTED:
			if _selected_pieces.size() > 1:
				# If a particular piece was right-clicked, add every other
				# piece onto that one by putting it at the front of the list.
				var pieces_to_collect = _selected_pieces.duplicate()
				if _stackable_piece_multi_context != null:
					pieces_to_collect.erase(_stackable_piece_multi_context)
					pieces_to_collect.push_front(_stackable_piece_multi_context)
				emit_signal("collect_pieces_requested", pieces_to_collect)
		
		CONTEXT_DICE_ROLL:
			for piece in _selected_pieces:
				if piece is Dice:
					piece.rpc_id(1, "root_roll_in_place")
		CONTEXT_ROOT_RESET_SEAT:
			if _selected_pieces.size() == 1 and is_instance_valid(_selected_pieces[0]):
				emit_signal("root_reset_seat_requested", _selected_pieces[0].global_transform.origin)
		CONTEXT_ROOT_CORVID_CLAIM:
			emit_signal("root_corvid_claim_requested", true)
		CONTEXT_ROOT_CORVID_RELEASE:
			emit_signal("root_corvid_claim_requested", false)
		CONTEXT_PIECE_TOGGLE_STAND:
			if not _selected_pieces.empty() and _selected_pieces[0].has_method("is_standing"):
				var _target_stand: bool = not _selected_pieces[0].is_standing()
				for piece in _selected_pieces:
					if piece is Piece and piece.has_method("is_standable") and piece.is_standable():
						if is_piece_allowed_modify(piece):
							piece.rpc_id(1, "request_set_standing", _target_stand)
		0: # Labels.
			pass
		
		_:
			push_error("Invalid PieceContextMenu item id (%d)!" % id)

func _on_PieceContextMenu_popup_hide():
	# Any variables that were potentially set if the object was a timer need
	# to be reset.
	if _timer_connected != null and is_instance_valid(_timer_connected):
		if _timer_connected.is_connected("mode_changed", self, "_on_timer_mode_changed"):
			_timer_connected.disconnect("mode_changed", self, "_on_timer_mode_changed")
		if _timer_connected.is_connected("timer_paused", self, "_on_timer_paused"):
			_timer_connected.disconnect("timer_paused", self, "_on_timer_paused")
		if _timer_connected.is_connected("timer_resumed", self, "_on_timer_resumed"):
			_timer_connected.disconnect("timer_resumed", self, "_on_timer_resumed")
	_timer_connected = null
	
	# Any variables that were potentially set if the object was a speaker need
	# to be reset.
	if _speaker_connected != null and is_instance_valid(_speaker_connected):
		if _speaker_connected.is_connected("is_positional_changed", self, "_on_speaker_is_positional_changed"):
			_speaker_connected.disconnect("is_positional_changed", self, "_on_speaker_is_positional_changed")
		if _speaker_connected.is_connected("started_playing", self, "_on_speaker_started_playing"):
			_speaker_connected.disconnect("started_playing", self, "_on_speaker_started_playing")
		if _speaker_connected.is_connected("stopped_playing", self, "_on_speaker_stopped_playing"):
			_speaker_connected.disconnect("stopped_playing", self, "_on_speaker_stopped_playing")
		if _speaker_connected.is_connected("track_changed", self, "_on_speaker_track_changed"):
			_speaker_connected.disconnect("track_changed", self, "_on_speaker_track_changed")
		if _speaker_connected.is_connected("track_paused", self, "_on_speaker_track_paused"):
			_speaker_connected.disconnect("track_paused", self, "_on_speaker_track_paused")
		if _speaker_connected.is_connected("track_resumed", self, "_on_speaker_track_resumed"):
			_speaker_connected.disconnect("track_resumed", self, "_on_speaker_track_resumed")
		if _speaker_connected.is_connected("unit_size_changed", self, "_on_speaker_unit_size_changed"):
			_speaker_connected.disconnect("unit_size_changed", self, "_on_speaker_unit_size_changed")
	_speaker_connected = null

func _on_RulerOKButton_pressed():
	_ruler_tool_menu.visible = false

func _on_RulerScaleSlider_value_changed(value: float):
	if _ruler_scale_value_changed_lock:
		return
	
	# Ensure that the slider and the spin box don't keep calling each other's
	# value_changed callbacks.
	_ruler_scale_value_changed_lock = true
	_ruler_scale_spin_box.value = value
	_ruler_scale_value_changed_lock = false

func _on_RulerScaleSpinBox_value_changed(value: float):
	if _ruler_scale_value_changed_lock:
		return
	
	_ruler_scale_value_changed_lock = true
	_ruler_scale_slider.value = value
	_ruler_scale_value_changed_lock = false

func _on_RulerToolButton_pressed():
	_set_tool(TOOL_RULER)
	
	_ruler_tool_menu.rect_position = get_viewport().get_mouse_position()
	_ruler_tool_menu.rect_position.y -= _ruler_tool_menu.rect_size.y
	_ruler_tool_menu.popup()

func _on_SetDiceValueButton_pressed():
	_hide_context_menu()
	
	if _dice_value_button.selected < 0:
		return
	
	var value_to_set = _dice_value_button.get_selected_metadata()
	var quat_result_cache: Dictionary = {}
	for piece in _selected_pieces:
		if piece is Dice:
			var face_value_dict: Dictionary = piece.piece_entry["face_values"]
			if not face_value_dict.has(value_to_set):
				continue
			
			var face_value_normal: Vector3 = face_value_dict[value_to_set][0]
			
			var rotation_quat: Quat
			if face_value_normal.is_equal_approx(Vector3.UP):
				rotation_quat = Quat.IDENTITY
			elif quat_result_cache.has(face_value_normal):
				rotation_quat = quat_result_cache[face_value_normal]
			else:
				# Come up with a basis where the y component is the normal
				# vector, invert it, and use it as a transform to get the face
				# we want to show pointed upwards.
				var offset = Vector3.UP
				if face_value_normal.abs().is_equal_approx(Vector3.UP):
					offset = Vector3.BACK
				
				var basis_x = face_value_normal.cross(face_value_normal + offset)
				var basis_z = basis_x.cross(face_value_normal)
				var inverse_basis = Basis(basis_x, face_value_normal, basis_z)
				rotation_quat = inverse_basis.get_rotation_quat().inverse()
				quat_result_cache[face_value_normal] = rotation_quat
			
			if piece.is_hovering():
				piece.rpc_id(1, "request_set_hover_rotation", rotation_quat)
			else:
				piece.rpc_id(1, "request_set_rotation_quat", rotation_quat)

func _on_SortMenu_id_pressed(id: int):
	var key = ""
	match id:
		CONTEXT_STACK_SORT_NAME:
			key = "name"
		CONTEXT_STACK_SORT_SUIT:
			key = "suit"
		CONTEXT_STACK_SORT_VALUE:
			key = "value"
	
	if not key.empty():
		for stack in _selected_pieces:
			if stack is Stack:
				stack.rpc_id(1, "request_sort", key)

func _on_SpeakerPauseButton_pressed():
	if _speaker_ignore_control_signals:
		return
	
	if _speaker_connected:
		if _speaker_connected.is_track_paused():
			_speaker_connected.rpc_id(1, "request_resume_track")
		else:
			_speaker_connected.rpc_id(1, "request_pause_track")

func _on_SpeakerPlayStopButton_pressed():
	if _speaker_ignore_control_signals:
		return
	
	if _speaker_connected:
		if _speaker_connected.is_playing_track():
			_speaker_connected.rpc_id(1, "request_stop_track")
		else:
			_speaker_connected.rpc_id(1, "request_play_track")

func _on_SpeakerPositionalButton_toggled(button_pressed: bool):
	if _speaker_ignore_control_signals:
		return
	
	if _speaker_connected:
		_speaker_connected.rpc_id(1, "request_set_positional", button_pressed)

func _on_SpeakerSelectTrackButton_pressed():
	_track_dialog.popup_centered()

func _on_SpeakerVolumeSlider_value_changed(value: float):
	if _speaker_ignore_control_signals:
		return
	
	if _speaker_connected:
		_speaker_connected.rpc_id(1, "request_set_unit_size", value)

func _on_StartStopCountdownButton_pressed():
	if _timer_connected:
		if _timer_connected.get_mode() == TimerPiece.MODE_COUNTDOWN:
			_timer_connected.rpc_id(1, "request_stop_timer")
		else:
			var time = _timer_countdown_time.get_seconds()
			_timer_connected.rpc_id(1, "request_start_countdown", time)

func _on_StartStopStopwatchButton_pressed():
	if _timer_connected:
		if _timer_connected.get_mode() == TimerPiece.MODE_STOPWATCH:
			_timer_connected.rpc_id(1, "request_stop_timer")
		else:
			_timer_connected.rpc_id(1, "request_start_stopwatch")

func _on_TableContextMenu_id_pressed(id: int):
	match id:
		CONTEXT_TABLE_PASTE:
			_paste_clipboard()
		
		CONTEXT_TABLE_SET_SPAWN_POINT:
			emit_signal("setting_spawn_point", _spawn_point_position)
		
		CONTEXT_TABLE_SPAWN_OBJECT:
			emit_signal("spawning_piece_at", _spawn_point_position)
		
		0: # Labels.
			pass
		
		_:
			push_error("Invalid TableContextMenu item id (%d)!" % id)

func _on_TakeOffTopSpinBoxButton_pressed(value: int):
	_hide_context_menu()
	if _selected_pieces.size() == 1:
		var piece = _selected_pieces[0]
		if piece is Stack:
			clear_selected_pieces()
			emit_signal("pop_stack_requested", piece, value)

func _on_TakeOutSpinBoxButton_pressed(value: int):
	_hide_context_menu()
	if _selected_pieces.size() == 1:
		var piece = _selected_pieces[0]
		if piece is PieceContainer:
			clear_selected_pieces()
			emit_signal("container_release_random_requested", piece, value)

func _on_TimerPauseButton_pressed():
	if _timer_connected:
		if _timer_connected.is_timer_paused():
			_timer_connected.rpc_id(1, "request_resume_timer")
		else:
			_timer_connected.rpc_id(1, "request_pause_timer")

func _on_TrackDialog_entry_requested(_pack: String, _type: String, entry: Dictionary):
	_track_dialog.visible = false
	if _speaker_connected:
		var entry_path: String = entry["entry_path"]
		var type_name: String = entry_path.split("/", false, 1)[1]
		var music: bool = (type_name.begins_with("music"))
		_speaker_connected.rpc_id(1, "request_set_track", entry, music)
	else:
		push_warning("Don't know which speaker to set track for, doing nothing.")

func _on_Viewport_size_changed():
	# Scale the cursors so they always appear the same size, regardless of the
	# window resolution.
	for cursor in _cursors.get_children():
		if cursor is TextureRect:
			cursor.rect_scale = _get_cursor_scale()

func _get_root_card_2d_mat() -> ShaderMaterial:
	if _root_card_2d_mat == null:
		var sh = Shader.new()
		sh.code = """shader_type canvas_item;
uniform float corner_radius = 0.055;
uniform float uv_inset = 0.025;
void fragment() {
	float aspect = clamp(TEXTURE_PIXEL_SIZE.x / max(TEXTURE_PIXEL_SIZE.y, 0.00001), 0.25, 4.0);
	vec2 sz = vec2(1.0, aspect);
	vec2 p = (UV - 0.5) * sz;
	vec2 b = 0.5 * sz - vec2(corner_radius);
	vec2 q = abs(p) - b;
	float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner_radius;
	if (dist > 0.0) {
		discard;
	}
	vec2 iuv = vec2(uv_inset) + UV * (1.0 - 2.0 * uv_inset);
	COLOR = texture(TEXTURE, iuv);
}
"""
		_root_card_2d_mat = ShaderMaterial.new()
		_root_card_2d_mat.shader = sh
	return _root_card_2d_mat

func _load_root_btn_layout() -> void:
	if _root_btn_layout_loaded:
		return
	_root_btn_layout_loaded = true
	var candidates = [
		ProjectSettings.globalize_path("res://../assets/Root/root_layout.json"),
		OS.get_executable_path().get_base_dir() + "/assets/Root/root_layout.json",
		OS.get_user_data_dir() + "/assets/Root/root_layout.json",
		"assets/Root/root_layout.json",
		OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS) + "/TabletopClub/assets/Root/root_layout.json",
	]
	for p in candidates:
		var f = File.new()
		if f.file_exists(p) and f.open(p, File.READ) == OK:
			var parsed = JSON.parse(f.get_as_text())
			f.close()
			if parsed.error == OK and parsed.result is Dictionary:
				_root_btn_layout = parsed.result
				return

func _ensure_root_btn_hl() -> void:
	if _root_btn_hl != null and is_instance_valid(_root_btn_hl):
		return
	_root_btn_hl = MeshInstance.new()
	_root_btn_hl.name = "RootButtonHoverHighlight"
	if "physics_interpolation_mode" in _root_btn_hl:
		_root_btn_hl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var qm = PlaneMesh.new()
	qm.size = Vector2(1.0, 1.0)
	_root_btn_hl.mesh = qm
	var mat = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.albedo_color = Color(1.0, 0.90, 0.52, 0.24)
	mat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	_root_btn_hl.material_override = mat
	_root_btn_hl.visible = false
	var par = get_parent()
	if par != null:
		par.add_child(_root_btn_hl)

func _update_root_button_hover() -> void:
	var over_btn: Dictionary = {}
	var board: Piece = null
	var hit_key: String = ""
	if not _is_hovering_selected and _piece_mouse_is_over != null and is_instance_valid(_piece_mouse_is_over):
		var ep: String = str(_piece_mouse_is_over.piece_entry.get("entry_path", ""))
		if ep.begins_with("HereToSlay/boards/Selector - "):
			if _hts_btn_layout.empty():
				for _hp in [ProjectSettings.globalize_path("res://../assets/HereToSlay/hts_layout.json"), OS.get_executable_path().get_base_dir() + "/assets/HereToSlay/hts_layout.json", OS.get_user_data_dir() + "/assets/HereToSlay/hts_layout.json", "assets/HereToSlay/hts_layout.json"]:
					var _hf = File.new()
					if _hf.file_exists(_hp) and _hf.open(_hp, File.READ) == OK:
						var _hr = JSON.parse(_hf.get_as_text())
						_hf.close()
						if _hr.error == OK and _hr.result is Dictionary:
							_hts_btn_layout = _hr.result
							break
			var _hbsz: Vector3 = _piece_mouse_is_over.get_size()
			var _hlp: Vector3 = _piece_mouse_is_over.global_transform.affine_inverse().xform(_cursor_position)
			var _hbu: float = clamp(0.5 + _hlp.x / max(_hbsz.x, 0.1), 0.0, 1.0)
			var _hbv: float = clamp(0.5 + _hlp.z / max(_hbsz.z, 0.1), 0.0, 1.0)
			if ep.begins_with("HereToSlay/boards/Selector - Seat "):
				var _hbtns: Array = _hts_btn_layout.get("seat_plaque_buttons", [])
				for idx in range(_hbtns.size()):
					var b = _hbtns[idx]
					if _hbu >= float(b["u0"]) and _hbu <= float(b["u1"]) and _hbv >= float(b["v0"]) and _hbv <= float(b["v1"]):
						over_btn = b
						board = _piece_mouse_is_over
						hit_key = ep + ":" + str(idx)
						break
			elif ep == "HereToSlay/boards/Selector - Setup and Expansions":
				over_btn = {"u0": 0.02, "v0": 0.04, "u1": 0.98, "v1": 0.96}
				board = _piece_mouse_is_over
				hit_key = ep + ":full"
		elif ep == "Hegemony/boards/Selector - Expansions":
			over_btn = {"u0": 0.02, "v0": 0.04, "u1": 0.98, "v1": 0.96}
			board = _piece_mouse_is_over
			hit_key = ep + ":full"
		elif ep == "ArkNova/boards/Selector - Setup and Expansions":
			over_btn = {"u0": 0.02, "v0": 0.04, "u1": 0.98, "v1": 0.96}
			board = _piece_mouse_is_over
			hit_key = ep + ":full"
		elif ep == "TerraformingMars/boards/Selector - Setup and Expansions":
			over_btn = {"u0": 0.02, "v0": 0.04, "u1": 0.98, "v1": 0.96}
			board = _piece_mouse_is_over
			hit_key = ep + ":full"
		elif ep.begins_with("ArkNova/boards/Selector - Seat "):
			if _ark_btn_layout.empty():
				for _akp in [ProjectSettings.globalize_path("res://../assets/ArkNova/ark_nova_layout.json"), OS.get_executable_path().get_base_dir() + "/assets/ArkNova/ark_nova_layout.json", OS.get_user_data_dir() + "/assets/ArkNova/ark_nova_layout.json", "assets/ArkNova/ark_nova_layout.json"]:
					var _akf = File.new()
					if _akf.file_exists(_akp) and _akf.open(_akp, File.READ) == OK:
						var _akr = JSON.parse(_akf.get_as_text())
						_akf.close()
						if _akr.error == OK and _akr.result is Dictionary:
							_ark_btn_layout = _akr.result
							break
			var _akbsz: Vector3 = _piece_mouse_is_over.get_size()
			var _aklp: Vector3 = _piece_mouse_is_over.global_transform.affine_inverse().xform(_cursor_position)
			var _akbu: float = clamp(0.5 + _aklp.x / max(_akbsz.x, 0.1), 0.0, 1.0)
			var _akbv: float = clamp(0.5 + _aklp.z / max(_akbsz.z, 0.1), 0.0, 1.0)
			var _akbtns: Array = _ark_btn_layout.get("seat_plaque_buttons", [])
			for idx in range(_akbtns.size()):
				var b = _akbtns[idx]
				if _akbu >= float(b["u0"]) and _akbu <= float(b["u1"]) and _akbv >= float(b["v0"]) and _akbv <= float(b["v1"]):
					over_btn = b
					board = _piece_mouse_is_over
					hit_key = ep + ":" + str(idx)
					break
		elif ep.begins_with("Hegemony/boards/Selector - Seat "):
			if _heg_btn_layout.empty():
				for _hgp in [ProjectSettings.globalize_path("res://../assets/Hegemony/heg_layout.json"), OS.get_executable_path().get_base_dir() + "/assets/Hegemony/heg_layout.json", OS.get_user_data_dir() + "/assets/Hegemony/heg_layout.json", "assets/Hegemony/heg_layout.json"]:
					var _hgf = File.new()
					if _hgf.file_exists(_hgp) and _hgf.open(_hgp, File.READ) == OK:
						var _hgr = JSON.parse(_hgf.get_as_text())
						_hgf.close()
						if _hgr.error == OK and _hgr.result is Dictionary:
							_heg_btn_layout = _hgr.result
							break
			var _rgbsz: Vector3 = _piece_mouse_is_over.get_size()
			var _rglp: Vector3 = _piece_mouse_is_over.global_transform.affine_inverse().xform(_cursor_position)
			var _rgbu: float = clamp(0.5 + _rglp.x / max(_rgbsz.x, 0.1), 0.0, 1.0)
			var _rgbv: float = clamp(0.5 + _rglp.z / max(_rgbsz.z, 0.1), 0.0, 1.0)
			var _rgbtns: Array = _heg_btn_layout.get("seat_plaque_buttons", [])
			for idx in range(_rgbtns.size()):
				var b = _rgbtns[idx]
				if _rgbu >= float(b["u0"]) and _rgbu <= float(b["u1"]) and _rgbv >= float(b["v0"]) and _rgbv <= float(b["v1"]):
					over_btn = b
					board = _piece_mouse_is_over
					hit_key = ep + ":" + str(idx)
					break
		elif ep.begins_with("Root/boards/Selector - "):
			_load_root_btn_layout()
			var bsz: Vector3 = _piece_mouse_is_over.get_size()
			var lp: Vector3 = _piece_mouse_is_over.global_transform.affine_inverse().xform(_cursor_position)
			var bu: float = clamp(0.5 + lp.x / max(bsz.x, 0.1), 0.0, 1.0)
			var bv: float = clamp(0.5 + lp.z / max(bsz.z, 0.1), 0.0, 1.0)
			var btns: Array = []
			if ep.begins_with("Root/boards/Selector - Seat "):
				btns = _root_btn_layout.get("seat_plaque_buttons", [])
			elif ep == "Root/boards/Selector - Vagabond Picker":
				btns = _root_btn_layout.get("vag_plaque_buttons", [])
			elif ep == "Root/boards/Selector - Knaves Picker":
				btns = _root_btn_layout.get("knaves_plaque_buttons", [])
			elif ep == "Root/boards/Selector - Map and Setup":
				btns = _root_btn_layout.get("setup_board_buttons", [])
			for idx in range(btns.size()):
				var b = btns[idx]
				if bu >= float(b["u0"]) and bu <= float(b["u1"]) and bv >= float(b["v0"]) and bv <= float(b["v1"]):
					over_btn = b
					board = _piece_mouse_is_over
					hit_key = ep + ":" + str(idx)
					break

	if not over_btn.empty() and board != null:
		_ensure_root_btn_hl()
		if _root_btn_hl != null:
			if hit_key != _root_btn_last_key or not _root_btn_hl.visible:
				_root_btn_last_key = hit_key
				var bsz: Vector3 = board.get_size()
				var u0 = float(over_btn["u0"]); var u1 = float(over_btn["u1"])
				var v0 = float(over_btn["v0"]); var v1 = float(over_btn["v1"])
				var cx = ((u0 + u1) * 0.5 - 0.5) * bsz.x
				var cz = ((v0 + v1) * 0.5 - 0.5) * bsz.z
				var bw = (u1 - u0) * bsz.x
				var bh = (v1 - v0) * bsz.z
				var local_xf = Transform(Basis().scaled(Vector3(bw, 1.0, bh)), Vector3(cx, bsz.y * 0.5 + 0.04, cz))
				_root_btn_hl.global_transform = board.global_transform * local_xf
				_root_btn_hl.visible = true
				if _root_btn_hl.has_method("reset_physics_interpolation"):
					_root_btn_hl.reset_physics_interpolation()
		if not _root_btn_cursor_hand:
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
			_root_btn_cursor_hand = true
	else:
		_root_btn_last_key = ""
		if _root_btn_hl != null and is_instance_valid(_root_btn_hl) and _root_btn_hl.visible:
			_root_btn_hl.visible = false
		if _root_btn_cursor_hand:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			_root_btn_cursor_hand = false

func _is_corvid_plot(piece) -> bool:
	if piece == null or not is_instance_valid(piece) or not (piece is Piece):
		return false
	var ep: String = str(piece.piece_entry.get("entry_path", ""))
	return ep == "Root/pieces/Plot" or ep == "Root/pieces/Plot 2" or ep == "Root/pieces/Plot 3" or ep == "Root/pieces/Plot 4"

func _corvid_plot_title(ep: String) -> String:
	match ep:
		"Root/pieces/Plot":
			return "RAID"
		"Root/pieces/Plot 2":
			return "SNARE"
		"Root/pieces/Plot 3":
			return "BOMB"
		"Root/pieces/Plot 4":
			return "EXTORTION"
	return "PLOT"

func _is_local_corvid_owner() -> bool:
	var tree = get_tree()
	if tree == null:
		return false
	var my_id: int = tree.get_network_unique_id()
	return root_corvid_owner_id != 0 and root_corvid_owner_id == my_id

func _ensure_root_zoom_ui() -> void:
	if _root_zoom_panel != null:
		return
	var cl = get_node_or_null("CanvasLayer")
	if cl == null:
		return
	_root_zoom_panel = PanelContainer.new()
	_root_zoom_panel.name = "RootZoomPreview"
	_root_zoom_panel.visible = false
	_root_zoom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_zoom_panel.anchor_left = 1.0
	_root_zoom_panel.anchor_right = 1.0
	_root_zoom_panel.anchor_top = 0.0
	_root_zoom_panel.anchor_bottom = 0.0
	_root_zoom_panel.add_stylebox_override("panel", StyleBoxEmpty.new())
	_root_zoom_vbox = VBoxContainer.new()
	_root_zoom_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_zoom_panel.add_child(_root_zoom_vbox)
	_root_zoom_label = Label.new()
	_root_zoom_label.align = Label.ALIGN_CENTER
	_root_zoom_label.visible = false
	_root_zoom_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_zoom_label.add_color_override("font_color", Color(0.98, 0.88, 1.0, 1.0))
	_root_zoom_label.add_color_override("font_color_shadow", Color(0.10, 0.04, 0.16, 0.95))
	_root_zoom_label.add_constant_override("shadow_offset_x", 1)
	_root_zoom_label.add_constant_override("shadow_offset_y", 1)
	_root_zoom_vbox.add_child(_root_zoom_label)
	_root_zoom_rect = TextureRect.new()
	_root_zoom_rect.expand = true
	_root_zoom_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_root_zoom_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_zoom_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_zoom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_zoom_vbox.add_child(_root_zoom_rect)
	cl.add_child(_root_zoom_panel)

func _extract_piece_preview_texture(piece: Piece, allow_back: bool = true, secret_corvid_peek: bool = false) -> Texture:
	if piece == null:
		return null
	var flipped = (piece.global_transform.basis.y.y < 0.0)
	if _is_corvid_plot(piece) and flipped:
		if not secret_corvid_peek:
			return null
		# Corvid owner secret peek: show the hidden Plot front face (Surface 0)!
		var p_meshes = piece.get_mesh_instances()
		for mi in p_meshes:
			if mi.mesh != null and mi.mesh.get_surface_count() > 0:
				var pmat = mi.get_surface_material(0)
				if pmat == null:
					pmat = mi.mesh.surface_get_material(0)
				if pmat is ShaderMaterial:
					var pst = pmat.get_shader_param("albedo_tex")
					if pst is Texture:
						return ResourceManager.root_get_2d_preview_texture(pst)
				elif pmat is SpatialMaterial and pmat.albedo_texture != null:
					return ResourceManager.root_get_2d_preview_texture(pmat.albedo_texture)
		return null
	if piece is Stack:
		var plist = piece.get_pieces()
		if plist.empty():
			return null
		var top_meta = plist[0] if flipped else plist[plist.size() - 1]
		var pe: Dictionary = top_meta.get("piece_entry", {})
		var top_flip = bool(top_meta.get("flip_y", false))
		var showing_back = (flipped != top_flip)
		if showing_back and not allow_back:
			return null
		var tp = str(pe.get("texture_path_1", "")) if showing_back else str(pe.get("texture_path", ""))
		if not tp.empty():
			var stex = ResourceManager.load_res(tp)
			if stex is Texture:
				return ResourceManager.root_get_2d_preview_texture(stex)
		return null
	if piece.piece_entry.has("texture_path") and piece.piece_entry["texture_path"] is String:
		if flipped and not allow_back:
			return null
		var tpath: String = str(piece.piece_entry["texture_path"])
		if flipped:
			var back_p: String = str(piece.piece_entry.get("texture_path_1", ""))
			if back_p.empty():
				return null
			tpath = back_p
		if not tpath.empty():
			var tex = ResourceManager.load_res(tpath)
			if tex is Texture:
				return ResourceManager.root_get_2d_preview_texture(tex)
		return null
	var meshes = piece.get_mesh_instances()
	for mi in meshes:
		if mi.mesh != null:
			var scount = mi.mesh.get_surface_count()
			var surf_idx = 1 if (flipped and scount > 1) else 0
			var mat = mi.get_surface_material(surf_idx)
			if mat == null:
				mat = mi.mesh.surface_get_material(surf_idx)
			if mat is ShaderMaterial:
				var st = mat.get_shader_param("albedo_tex")
				if st is Texture:
					return ResourceManager.root_get_2d_preview_texture(st)
			elif mat is SpatialMaterial and mat.albedo_texture != null:
				return ResourceManager.root_get_2d_preview_texture(mat.albedo_texture)
	return null

func _update_root_zoom_preview(delta: float) -> void:
	if _tts_hand_enabled and _tts_hover_card != null and is_instance_valid(_tts_hover_card):
		if _root_zoom_panel != null and _root_zoom_panel.visible:
			_root_zoom_panel.visible = false
		_root_zoom_last_piece = null
		return
	if _piece_mouse_is_over != _root_hover_piece:
		_root_hover_piece = _piece_mouse_is_over
		_root_hover_time = 0.0
	elif _piece_mouse_is_over != null:
		_root_hover_time += delta

	var manual_zoom = Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_SPACE)
	var valid_over = (_piece_mouse_is_over != null and is_instance_valid(_piece_mouse_is_over))
	var in_my_hand = (valid_over and _piece_mouse_is_over is Card and _piece_mouse_is_over.over_hands == [get_tree().get_network_unique_id()])
	var is_auto_zoom_board = (valid_over and bool(_piece_mouse_is_over.piece_entry.get("auto_zoom", false)))
	var is_large_card = (valid_over and bool(_piece_mouse_is_over.piece_entry.get("large_zoom", false)))
	var allow_back_zoom = manual_zoom or (valid_over and bool(_piece_mouse_is_over.piece_entry.get("auto_zoom_back", false)))
	var cur_flipped = (valid_over and _piece_mouse_is_over.global_transform.basis.y.y < 0.0)
	var is_card_like = (valid_over and (_piece_mouse_is_over is Card or (_piece_mouse_is_over is Stack and _piece_mouse_is_over.is_card_stack())))
	var is_secret_plot_peek = (valid_over and _is_corvid_plot(_piece_mouse_is_over) and cur_flipped and _is_local_corvid_owner() and not _is_hovering_selected and _root_hover_time >= 0.06)
	var auto_zoom = (root_auto_zoom_cards and (is_card_like or is_auto_zoom_board) and not in_my_hand and not _is_hovering_selected and _root_hover_time >= 0.22)

	if (not manual_zoom and not auto_zoom and not is_secret_plot_peek) or not valid_over:
		if _root_zoom_panel != null and _root_zoom_panel.visible:
			_root_zoom_panel.visible = false
		_root_zoom_last_piece = null
		return

	_ensure_root_zoom_ui()
	if _root_zoom_panel == null:
		return

	if _piece_mouse_is_over != _root_zoom_last_piece or manual_zoom != _root_zoom_last_manual or cur_flipped != _root_zoom_last_flipped or not _root_zoom_panel.visible:
		var tex = _extract_piece_preview_texture(_piece_mouse_is_over, allow_back_zoom, is_secret_plot_peek)
		if tex == null:
			_root_zoom_panel.visible = false
			_root_zoom_last_piece = _piece_mouse_is_over
			_root_zoom_last_manual = manual_zoom
			_root_zoom_last_flipped = cur_flipped
			return
		_root_zoom_last_piece = _piece_mouse_is_over
		_root_zoom_last_manual = manual_zoom
		_root_zoom_last_flipped = cur_flipped
		_root_zoom_rect.texture = tex
		_root_zoom_rect.material = _get_root_card_2d_mat() if is_card_like else null
		var vp_sz = get_viewport().get_visible_rect().size
		var tw = max(1.0, float(tex.get_width()))
		var th = max(1.0, float(tex.get_height()))
		var pw: float = 0.0
		var ph: float = 0.0
		var extra_h: float = 0.0
		if is_secret_plot_peek:
			var ep_plot: String = str(_piece_mouse_is_over.piece_entry.get("entry_path", ""))
			_root_zoom_label.text = "SECRET PLOT (Corvid Only): " + _corvid_plot_title(ep_plot)
			_root_zoom_label.visible = true
			pw = 156.0
			ph = 156.0
			extra_h = 28.0
		else:
			_root_zoom_label.visible = false
			if manual_zoom:
				var max_w = min(620.0, vp_sz.x * 0.46)
				var max_h = min(580.0, max(200.0, vp_sz.y - 88.0))
				var sc = min(max_w / tw, max_h / th)
				pw = tw * sc
				ph = th * sc
			elif is_auto_zoom_board:
				var aid_max = min(380.0, vp_sz.y * 0.44, vp_sz.x * 0.32, max(180.0, vp_sz.y - 88.0))
				var sc_a = min(aid_max / tw, aid_max / th)
				pw = tw * sc_a
				ph = th * sc_a
			elif is_large_card:
				var hc_h = min(310.0, vp_sz.y * 0.36, max(160.0, vp_sz.y - 88.0))
				var hc_w = min(380.0, vp_sz.x * 0.28)
				var sc_c = min(hc_w / tw, hc_h / th)
				pw = tw * sc_c
				ph = th * sc_c
			else:
				# Match Tabletop Club's native Hand Card Preview, safely clamped inside the viewport.
				var hand_h: float = _hand_preview_rect.rect_size.y if _hand_preview_rect != null else 175.0
				if hand_h < 60.0:
					hand_h = 175.0
				var max_auto_h = max(120.0, vp_sz.y - 88.0)
				var max_auto_w = vp_sz.x * 0.32
				if tw > th:
					pw = min(hand_h * 1.15, vp_sz.x * 0.24, max_auto_w)
					ph = pw * (th / tw)
					if ph > max_auto_h:
						ph = max_auto_h
						pw = ph * (tw / th)
				else:
					ph = min(hand_h, max_auto_h)
					pw = ph * (tw / th)
					if pw > max_auto_w:
						pw = max_auto_w
						ph = pw * (th / tw)
		_root_zoom_panel.margin_left = -max(pw, 210.0 if is_secret_plot_peek else pw) - 18.0
		_root_zoom_panel.margin_right = -18.0
		_root_zoom_panel.margin_top = 56.0
		_root_zoom_panel.margin_bottom = 56.0 + ph + extra_h
		_root_zoom_panel.visible = true

# ==============================================================================
# TABLETOP SIMULATOR-STYLE SCREEN-BOTTOM HAND HUD (NO GRAY BOX, ABOVE-CARD ZOOM)
# ==============================================================================
func _tts_get_canvas_size() -> Vector2:
	if _tts_hand_root != null and is_instance_valid(_tts_hand_root) and _tts_hand_root.rect_size.x > 10.0 and _tts_hand_root.rect_size.y > 10.0:
		return _tts_hand_root.rect_size
	return get_viewport().get_visible_rect().size

func _tts_get_drop_zone_h() -> float:
	var vp: Vector2 = _tts_get_canvas_size()
	return clamp(vp.y * 0.22, 115.0, 155.0)

func _tts_get_bar_card_h() -> float:
	var vp: Vector2 = _tts_get_canvas_size()
	return clamp(vp.y * 0.21, 108.0, 148.0)

func _tts_ensure_ui() -> void:
	if _tts_hand_root != null and is_instance_valid(_tts_hand_root):
		return
	var cl = get_node_or_null("CanvasLayer")
	if cl == null:
		return
	_tts_hand_root = Control.new()
	_tts_hand_root.name = "TTSHandHUD"
	_tts_hand_root.anchor_left = 0.0
	_tts_hand_root.anchor_top = 0.0
	_tts_hand_root.anchor_right = 1.0
	_tts_hand_root.anchor_bottom = 1.0
	_tts_hand_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_tts_hand_root)
	# Place behind PieceContextMenu & dialogs so popups always appear on top!
	var ctx_node = cl.get_node_or_null("PieceContextMenu")
	if ctx_node != null:
		cl.move_child(_tts_hand_root, int(max(0, ctx_node.get_index())))

	_tts_hand_cards_layer = Control.new()
	_tts_hand_cards_layer.name = "CardsLayer"
	_tts_hand_cards_layer.anchor_right = 1.0
	_tts_hand_cards_layer.anchor_bottom = 1.0
	_tts_hand_cards_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tts_hand_root.add_child(_tts_hand_cards_layer)

	# Hover preview directly ABOVE the hovered hand card (no gray box, soft drop shadow only!)
	_tts_hand_preview_shadow = Panel.new()
	_tts_hand_preview_shadow.name = "PreviewShadow"
	_tts_hand_preview_shadow.visible = false
	_tts_hand_preview_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psh = StyleBoxFlat.new()
	psh.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	psh.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	psh.shadow_size = 12
	psh.shadow_offset = Vector2(0.0, 4.0)
	psh.set_corner_radius_all(12)
	_tts_hand_preview_shadow.add_stylebox_override("panel", psh)
	_tts_hand_root.add_child(_tts_hand_preview_shadow)

	_tts_hand_preview_rect = TextureRect.new()
	_tts_hand_preview_rect.name = "PreviewCard"
	_tts_hand_preview_rect.visible = false
	_tts_hand_preview_rect.expand = true
	_tts_hand_preview_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_tts_hand_preview_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tts_hand_preview_rect.material = _get_root_card_2d_mat()
	_tts_hand_root.add_child(_tts_hand_preview_rect)

	# Subtle floating drop indicator ONLY while dragging a card down to the bottom edge
	_tts_drop_banner = PanelContainer.new()
	_tts_drop_banner.name = "DropBanner"
	_tts_drop_banner.visible = false
	_tts_drop_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb = StyleBoxFlat.new()
	dsb.bg_color = Color(0.08, 0.11, 0.16, 0.78)
	dsb.border_color = Color(0.95, 0.80, 0.36, 0.92)
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(14)
	dsb.content_margin_left = 18
	dsb.content_margin_right = 18
	dsb.content_margin_top = 6
	dsb.content_margin_bottom = 6
	_tts_drop_banner.add_stylebox_override("panel", dsb)
	_tts_drop_label = Label.new()
	_tts_drop_label.text = "Drop to add to hand"
	_tts_drop_label.align = Label.ALIGN_CENTER
	_tts_drop_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tts_drop_label.add_color_override("font_color", Color(1.0, 0.94, 0.74, 1.0))
	_tts_drop_banner.add_child(_tts_drop_label)
	_tts_hand_root.add_child(_tts_drop_banner)

	# Minimal unobtrusive pill shown ONLY when the user explicitly hides hand with [H]
	_tts_hidden_pill = Button.new()
	_tts_hidden_pill.name = "ShowHandPill"
	_tts_hidden_pill.visible = false
	_tts_hidden_pill.focus_mode = Control.FOCUS_NONE
	_tts_hidden_pill.text = "Show Hand [H]"
	var hsb = StyleBoxFlat.new()
	hsb.bg_color = Color(0.09, 0.11, 0.15, 0.72)
	hsb.border_color = Color(0.82, 0.76, 0.58, 0.55)
	hsb.set_border_width_all(1)
	hsb.set_corner_radius_all(10)
	hsb.content_margin_left = 12
	hsb.content_margin_right = 12
	hsb.content_margin_top = 4
	hsb.content_margin_bottom = 4
	_tts_hidden_pill.add_stylebox_override("normal", hsb)
	var hsb_h = hsb.duplicate()
	hsb_h.bg_color = Color(0.15, 0.18, 0.24, 0.88)
	_tts_hidden_pill.add_stylebox_override("hover", hsb_h)
	_tts_hidden_pill.add_stylebox_override("pressed", hsb_h)
	_tts_hidden_pill.add_color_override("font_color", Color(0.95, 0.92, 0.84, 1.0))
	_tts_hidden_pill.connect("pressed", self, "_on_tts_toggle_hand_visible")
	_tts_hand_root.add_child(_tts_hidden_pill)

	# Clean right-click menu for cards in the bottom hand
	_tts_hand_ctx = PopupMenu.new()
	_tts_hand_ctx.name = "TTSHandContextMenu"
	_tts_hand_ctx.add_item("Play to Table", 1)
	_tts_hand_ctx.add_item("Flip Card (F)", 2)
	_tts_hand_ctx.add_separator()
	_tts_hand_ctx.add_item("Sort Hand", 3)
	_tts_hand_ctx.add_item("Hide Hand (H)", 4)
	_tts_hand_ctx.connect("id_pressed", self, "_on_tts_hand_ctx_id_pressed")
	cl.add_child(_tts_hand_ctx)

func _on_tts_toggle_hand_visible() -> void:
	_tts_hand_enabled = not _tts_hand_enabled
	if not _tts_hand_enabled:
		for c in _tts_hidden_hand_cards:
			if is_instance_valid(c):
				c.visible = true
		_tts_hidden_hand_cards.clear()
		_tts_hover_card = null

func _on_tts_hand_ctx_id_pressed(id: int) -> void:
	var room = get_parent()
	if id == 1:
		if _tts_ctx_card != null and is_instance_valid(_tts_ctx_card) and room != null:
			var vp: Vector2 = _tts_get_canvas_size()
			var wpos: Vector3 = _calculate_hover_position(vp * 0.5, 3.0)
			_tts_exiting_names[_tts_ctx_card.name] = OS.get_ticks_msec()
			_tts_ctx_card.visible = true
			room.rpc_id(1, "tts_play_card_to_table", _tts_ctx_card.name, wpos, _rotation.x)
	elif id == 2:
		if _tts_ctx_card != null and is_instance_valid(_tts_ctx_card) and room != null:
			room.rpc_id(1, "tts_flip_hand_card", _tts_ctx_card.name)
	elif id == 3:
		_tts_sort_hand_order()
	elif id == 4:
		_on_tts_toggle_hand_visible()
	_tts_ctx_card = null

func _tts_sort_hand_order() -> void:
	var room = get_parent()
	if room == null:
		return
	var pieces_node = room.get_node_or_null("Pieces")
	if pieces_node == null:
		return
	var pairs: Array = []
	for nm in _tts_hand_order:
		var c = pieces_node.get_node_or_null(nm)
		if c != null and is_instance_valid(c) and c is Card:
			var ep: String = str(c.piece_entry.get("entry_path", nm))
			pairs.append([ep, nm])
	pairs.sort_custom(self, "_tts_sort_pair_cmp")
	var new_order: Array = []
	for pr in pairs:
		new_order.append(pr[1])
	_tts_hand_order = new_order

func _tts_sort_pair_cmp(a, b) -> bool:
	return str(a[0]) < str(b[0])

func _tts_sort_num_cmp(a, b) -> bool:
	return float(a[0]) < float(b[0])

func _tts_get_card_texture(card: Card) -> Texture:
	if card == null or not is_instance_valid(card):
		return null
	var entry: Dictionary = card.piece_entry
	var is_back: bool = (Basis(card.hover_quat).y.y < -0.1) if card.is_hovering() else (card.transform.basis.y.y < -0.1)
	var tkey: String = "texture_path_1" if is_back else "texture_path"
	if not entry.has(tkey):
		tkey = "texture_path"
	var tpath: String = str(entry.get(tkey, ""))
	if tpath.empty():
		return null
	if _tts_tex_cache.has(tpath):
		var cached = _tts_tex_cache[tpath]
		if cached is Texture:
			return cached
	var raw_tex = ResourceManager.load_res(tpath)
	if raw_tex is Texture:
		var prev_tex = ResourceManager.root_get_2d_preview_texture(raw_tex)
		_tts_tex_cache[tpath] = prev_tex
		return prev_tex
	return null

func _tts_create_card_widget(card_name: String) -> Dictionary:
	var wrap = Control.new()
	wrap.name = "TTSCard_" + card_name
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var sh = Panel.new()
	sh.name = "Shadow"
	sh.anchor_right = 1.0
	sh.anchor_bottom = 1.0
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbox = StyleBoxFlat.new()
	sbox.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sbox.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	sbox.shadow_size = 7
	sbox.shadow_offset = Vector2(0.0, 3.0)
	sbox.set_corner_radius_all(9)
	sh.add_stylebox_override("panel", sbox)
	wrap.add_child(sh)

	var tr = TextureRect.new()
	tr.name = "CardTex"
	tr.anchor_right = 1.0
	tr.anchor_bottom = 1.0
	tr.expand = true
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.material = _get_root_card_2d_mat()
	wrap.add_child(tr)

	var hl = Panel.new()
	hl.name = "Highlight"
	hl.anchor_right = 1.0
	hl.anchor_bottom = 1.0
	hl.visible = false
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hbox = StyleBoxFlat.new()
	hbox.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	hbox.border_color = Color(1.0, 0.87, 0.44, 0.92)
	hbox.set_border_width_all(2)
	hbox.set_corner_radius_all(9)
	hl.add_stylebox_override("panel", hbox)
	wrap.add_child(hl)

	wrap.connect("mouse_entered", self, "_on_tts_card_mouse_entered", [card_name])
	wrap.connect("mouse_exited", self, "_on_tts_card_mouse_exited", [card_name])
	wrap.connect("gui_input", self, "_on_tts_card_gui_input", [card_name])
	_tts_hand_cards_layer.add_child(wrap)

	return {
		"wrap": wrap,
		"shadow": sh,
		"tex": tr,
		"hl": hl,
		"lift": 0.0,
		"cur_x": 0.0,
		"inited": false,
		"cx": 0.0,
		"top_y": 0.0,
	}

func _tts_find_card_by_name(card_name: String) -> Card:
	var room = get_parent()
	if room == null:
		return null
	var pieces_node = room.get_node_or_null("Pieces")
	if pieces_node == null:
		return null
	var n = pieces_node.get_node_or_null(card_name)
	if n != null and is_instance_valid(n) and n is Card:
		return n
	return null

func _on_tts_card_mouse_entered(card_name: String) -> void:
	if _tts_drag_active or _tts_drag_started_3d or _is_hovering_selected:
		return
	var c: Card = _tts_find_card_by_name(card_name)
	if c != null:
		_tts_hover_card = c

func _on_tts_card_mouse_exited(card_name: String) -> void:
	if _tts_hover_card != null and is_instance_valid(_tts_hover_card) and _tts_hover_card.name == card_name:
		_tts_hover_card = null

func _on_tts_card_gui_input(event: InputEvent, card_name: String) -> void:
	# If this press already promoted into a live 3D drag, forward motion & release straight to MouseGrab!
	if _tts_drag_started_3d:
		if event is InputEventMouseMotion:
			_on_moving(event.speed.length_squared())
			return
		if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.is_pressed():
			_tts_drag_started_3d = false
			_tts_drag_active = false
			_tts_drag_card = null
			_tts_drag_widget_name = ""
			if _is_hovering_selected:
				var fwd: InputEventMouseButton = event.duplicate()
				fwd.position = get_viewport().get_mouse_position()
				_on_MouseGrab_gui_input(fwd)
			return

	if event is InputEventMouseButton:
		var ctrl = event.command if OS.get_name() == "OSX" else event.control
		if event.button_index == BUTTON_WHEEL_UP or event.button_index == BUTTON_WHEEL_DOWN:
			if event.is_pressed():
				var d = 1.0 if event.button_index == BUTTON_WHEEL_DOWN else -1.0
				var alt = event.control if OS.get_name() == "OSX" else event.alt
				_on_scroll(d, ctrl, alt)
			return
		if event.button_index == BUTTON_LEFT:
			if event.is_pressed():
				var c: Card = _tts_find_card_by_name(card_name)
				if c != null:
					_tts_drag_card = c
					_tts_drag_widget_name = card_name
					_tts_drag_start_pos = get_viewport().get_mouse_position()
					_tts_drag_press_ms = OS.get_ticks_msec()
					_tts_drag_reordered = false
					_tts_drag_mouse_x = _tts_drag_start_pos.x
					_tts_drag_active = true
					_tts_drag_started_3d = false
					_tts_hover_card = c
					get_tree().set_input_as_handled()
			else:
				var was_active: bool = _tts_drag_active
				var click_card: Card = _tts_drag_card
				var mp_rel: Vector2 = get_viewport().get_mouse_position()
				var elapsed: int = OS.get_ticks_msec() - _tts_drag_press_ms
				var was_reordered: bool = _tts_drag_reordered
				_tts_drag_active = false
				_tts_drag_card = null
				_tts_drag_widget_name = ""
				_tts_drag_reordered = false
				# Quick Left-Click (without dragging/reordering) -> pick card up onto cursor; Left-Click again to drop!
				if was_active and not _tts_drag_started_3d and not was_reordered and click_card != null and is_instance_valid(click_card):
					if elapsed < 350 and mp_rel.distance_to(_tts_drag_start_pos) < 8.0:
						var room_c = get_parent()
						if room_c != null:
							_tts_exiting_names[click_card.name] = OS.get_ticks_msec()
							_tts_entering_names.erase(click_card.name)
							click_card.visible = true
							_tts_hidden_hand_cards.erase(click_card)
							clear_selected_pieces()
							_hover_y_pos_base = 3.0
							_hover_y_pos_offset = 0.0
							var wpos_c: Vector3 = _calculate_hover_position(mp_rel, _hover_y_pos_base)
							_tts_click_pickup_3d = true
							_tts_hover_card = null
							if _tts_card_widgets.has(click_card.name):
								_tts_card_widgets[click_card.name]["wrap"].visible = false
							room_c.rpc_id(1, "tts_take_card_from_hand", click_card.name, wpos_c, _rotation.x)
				get_tree().set_input_as_handled()
		elif event.button_index == BUTTON_RIGHT:
			if event.is_pressed():
				_tts_rmb_pressed = true
				_tts_rmb_press_pos = get_viewport().get_mouse_position()
				_tts_rmb_card = _tts_find_card_by_name(card_name)
			else:
				var was_rmb: bool = _tts_rmb_pressed
				_tts_rmb_pressed = false
				var mp2: Vector2 = get_viewport().get_mouse_position()
				if was_rmb and mp2.distance_to(_tts_rmb_press_pos) < 6.0:
					var c2: Card = _tts_rmb_card if (_tts_rmb_card != null and is_instance_valid(_tts_rmb_card)) else _tts_find_card_by_name(card_name)
					if c2 != null and _tts_hand_ctx != null:
						_tts_ctx_card = c2
						var sz: Vector2 = _tts_hand_ctx.rect_size
						if sz.x < 120.0:
							sz = Vector2(150.0, 120.0)
						var vp: Vector2 = _tts_get_canvas_size()
						var pop_pos = Vector2(clamp(mp2.x, 8.0, vp.x - sz.x - 8.0), max(8.0, mp2.y - sz.y - 8.0))
						_tts_hand_ctx.rect_position = pop_pos
						_tts_hand_ctx.popup()
						get_tree().set_input_as_handled()
				_tts_rmb_card = null

	elif event is InputEventMouseMotion:
		if _tts_rmb_pressed and Input.is_action_pressed("game_rotate"):
			_on_MouseGrab_gui_input(event)
			return
		if _tts_drag_active and _tts_drag_card != null and is_instance_valid(_tts_drag_card):
			var mp: Vector2 = get_viewport().get_mouse_position()
			_tts_drag_mouse_x = mp.x
			var vp: Vector2 = _tts_get_canvas_size()
			var bar_h: float = _tts_get_bar_card_h()
			var exit_y: float = vp.y - bar_h - 18.0
			# Dragged UPWARD out of the bottom hand bar -> immediately pull card onto 3D table under cursor!
			if mp.y <= exit_y and mp.distance_to(_tts_drag_start_pos) > 10.0:
				var card: Card = _tts_drag_card
				var room = get_parent()
				if room != null:
					_tts_exiting_names[card.name] = OS.get_ticks_msec()
					_tts_entering_names.erase(card.name)
					card.visible = true
					_tts_hidden_hand_cards.erase(card)
					clear_selected_pieces()
					_hover_y_pos_base = 3.0
					_hover_y_pos_offset = 0.0
					var wpos: Vector3 = _calculate_hover_position(mp, _hover_y_pos_base)
					_tts_drag_active = false
					_tts_drag_started_3d = true
					_tts_drag_started_ms = OS.get_ticks_msec()
					_tts_hover_card = null
					if _tts_card_widgets.has(card.name):
						_tts_card_widgets[card.name]["wrap"].visible = false
					room.rpc_id(1, "tts_take_card_from_hand", card.name, wpos, _rotation.x)
					get_tree().set_input_as_handled()
					return
			else:
				# Reorder smoothly left/right inside the bottom hand bar!
				var cur_idx: int = _tts_hand_order.find(_tts_drag_card.name)
				if cur_idx >= 0:
					if cur_idx > 0:
						var left_nm: String = _tts_hand_order[cur_idx - 1]
						if _tts_card_widgets.has(left_nm) and mp.x < float(_tts_card_widgets[left_nm]["cx"]):
							_tts_hand_order[cur_idx] = left_nm
							_tts_hand_order[cur_idx - 1] = _tts_drag_card.name
							_tts_drag_reordered = true
					if cur_idx < _tts_hand_order.size() - 1:
						var right_nm: String = _tts_hand_order[cur_idx + 1]
						if _tts_card_widgets.has(right_nm) and mp.x > float(_tts_card_widgets[right_nm]["cx"]):
							_tts_hand_order[cur_idx] = right_nm
							_tts_hand_order[cur_idx + 1] = _tts_drag_card.name
							_tts_drag_reordered = true
			get_tree().set_input_as_handled()

func _tts_has_hovered_cards() -> bool:
	if not _is_hovering_selected:
		return false
	for p in _selected_pieces:
		if is_instance_valid(p) and (p is Card or (p is Stack and p.is_card_stack())):
			return true
	return false

func _tts_update_hand_hud(delta: float) -> void:
	_tts_ensure_ui()
	if _tts_hand_root == null:
		return

	var tree = get_tree()
	if tree == null or not tree.has_network_peer():
		return
	var my_id: int = tree.get_network_unique_id()
	var room = get_parent()
	if room == null:
		return
	var pieces_node = room.get_node_or_null("Pieces")
	if pieces_node == null:
		return

	var now_ms: int = OS.get_ticks_msec()
	for ek in _tts_exiting_names.keys():
		if now_ms - int(_tts_exiting_names[ek]) > 400:
			_tts_exiting_names.erase(ek)
	for ik in _tts_entering_names.keys():
		if now_ms - int(_tts_entering_names[ik]) > 500:
			_tts_entering_names.erase(ik)

	# If user released LMB anywhere after starting a drag (even after widget hid / lost gui_mouse_focus!), drop cleanly right away!
	if _tts_drag_active and not Input.is_mouse_button_pressed(BUTTON_LEFT):
		_tts_drag_active = false
		_tts_drag_card = null
		_tts_drag_widget_name = ""
	if _tts_drag_started_3d and not Input.is_mouse_button_pressed(BUTTON_LEFT):
		if _is_hovering_selected:
			_tts_drag_started_3d = false
			_tts_drag_active = false
			_tts_drag_card = null
			_tts_drag_widget_name = ""
			var _rel_ev = InputEventMouseButton.new()
			_rel_ev.button_index = BUTTON_LEFT
			_rel_ev.pressed = false
			_rel_ev.position = get_viewport().get_mouse_position()
			_on_MouseGrab_gui_input(_rel_ev)
			return
		elif now_ms - _tts_drag_started_ms > 500:
			_tts_drag_started_3d = false
			_tts_drag_card = null
			_tts_drag_widget_name = ""

	if _tts_click_pickup_3d and not _is_hovering_selected and now_ms - _tts_drag_press_ms > 500:
		_tts_click_pickup_3d = false

	# 1. Discover every Card currently belonging to our hand
	var active_map: Dictionary = {}
	for ch in pieces_node.get_children():
		if ch is Card and is_instance_valid(ch):
			var nm: String = ch.name
			if _tts_exiting_names.has(nm):
				continue
			if _is_hovering_selected and _selected_pieces.has(ch):
				continue
			var is_mine: bool = false
			if ch.hover_player == my_id and not ch.is_collisions_on():
				is_mine = true
			elif _tts_entering_names.has(nm):
				is_mine = true
			if is_mine:
				active_map[nm] = ch

	# 2. Sync ordered list (preserve user's drag-reordered positions; append newly drawn cards on right)
	var pruned: Array = []
	for nm in _tts_hand_order:
		if active_map.has(nm):
			pruned.append(nm)
	var newly_added: Array = []
	for nm in active_map.keys():
		if not (nm in pruned):
			newly_added.append(active_map[nm])
	if newly_added.size() > 1:
		var my_hand = room.get_node_or_null("Hands/" + str(my_id))
		if my_hand != null:
			var h_right: Vector3 = my_hand.transform.basis.x
			var h_org: Vector3 = my_hand.global_transform.origin
			var keyed: Array = []
			for nc in newly_added:
				keyed.append([(nc.transform.origin - h_org).dot(h_right), nc.name])
			keyed.sort_custom(self, "_tts_sort_num_cmp")
			for kv in keyed:
				pruned.append(kv[1])
		else:
			for nc in newly_added:
				pruned.append(nc.name)
	elif newly_added.size() == 1:
		pruned.append(newly_added[0].name)
	_tts_hand_order = pruned

	# 3. Hide local player's 3D hand duplicates cleanly while bottom HUD is active (multiplayer still sees 3D backs!)
	var next_hidden: Array = []
	for prev_c in _tts_hidden_hand_cards:
		if is_instance_valid(prev_c):
			if not _tts_hand_enabled or not active_map.has(prev_c.name):
				prev_c.visible = true
	if _tts_hand_enabled:
		for nm in _tts_hand_order:
			var c: Card = active_map[nm]
			if c.visible:
				c.visible = false
			next_hidden.append(c)
	_tts_hidden_hand_cards = next_hidden

	# 4. Handle hidden-mode toggle pill
	var vp: Vector2 = _tts_get_canvas_size()
	if not _tts_hand_enabled:
		_tts_hand_cards_layer.visible = false
		_tts_hand_preview_rect.visible = false
		_tts_hand_preview_shadow.visible = false
		_tts_drop_banner.visible = false
		if _tts_hand_order.size() > 0:
			_tts_hidden_pill.text = "Hand (%d) [H]" % _tts_hand_order.size()
			var psize: Vector2 = _tts_hidden_pill.get_combined_minimum_size()
			_tts_hidden_pill.rect_size = psize
			_tts_hidden_pill.rect_position = Vector2((vp.x - psize.x) * 0.5, vp.y - psize.y - 6.0)
			_tts_hidden_pill.visible = true
		else:
			_tts_hidden_pill.visible = false
		return

	_tts_hidden_pill.visible = false
	_tts_hand_cards_layer.visible = true

	# 5. Clean up removed widgets (never free an active 3D-dragged widget until mouse release!)
	for wnm in _tts_card_widgets.keys():
		if not active_map.has(wnm):
			if _tts_drag_started_3d and wnm == _tts_drag_widget_name:
				_tts_card_widgets[wnm]["wrap"].visible = false
				continue
			var wd: Dictionary = _tts_card_widgets[wnm]
			if is_instance_valid(wd["wrap"]):
				wd["wrap"].queue_free()
			_tts_card_widgets.erase(wnm)

	if _tts_hover_card != null and (not is_instance_valid(_tts_hover_card) or not active_map.has(_tts_hover_card.name)):
		_tts_hover_card = null

	# 6. Show subtle drop indicator when dragging 3D cards down to the bottom edge
	var mp: Vector2 = get_viewport().get_mouse_position()
	var drop_h: float = _tts_get_drop_zone_h()
	var dragging_cards: bool = _tts_has_hovered_cards()
	if dragging_cards and mp.y >= vp.y - drop_h:
		var dsz: Vector2 = _tts_drop_banner.get_combined_minimum_size()
		_tts_drop_banner.rect_size = dsz
		_tts_drop_banner.rect_position = Vector2((vp.x - dsz.x) * 0.5, vp.y - dsz.y - 16.0)
		_tts_drop_banner.visible = true
	else:
		_tts_drop_banner.visible = false

	# 7. Layout every card in the bottom-center strip (NO gray box!)
	var n: int = _tts_hand_order.size()
	var bar_h: float = _tts_get_bar_card_h()
	var pass_through: bool = (_is_hovering_selected or _is_dragging_camera or _is_box_selecting)

	var widths: Array = []
	var heights: Array = []
	var total_w: float = 0.0
	var gap: float = 8.0
	for i in range(n):
		var c: Card = active_map[_tts_hand_order[i]]
		var csc: Vector3 = c.piece_entry.get("scale", Vector3(5.8, 1.0, 8.1))
		var asp: float = clamp(csc.x / max(csc.z, 0.01), 0.45, 1.65)
		var ch: float = bar_h
		var cw: float = ch * asp
		if cw > bar_h * 1.18:
			cw = bar_h * 1.18
			ch = cw / asp
		widths.append(cw)
		heights.append(ch)
		total_w += cw

	var max_span: float = vp.x * 0.68
	var xs: Array = []
	if n == 1:
		xs.append((vp.x - widths[0]) * 0.5)
	elif n > 1:
		var full_w: float = total_w + gap * float(n - 1)
		if full_w <= max_span:
			var curx: float = (vp.x - full_w) * 0.5
			for i in range(n):
				xs.append(curx)
				curx += widths[i] + gap
		else:
			var avail: float = max(40.0, max_span - widths[n - 1])
			var step_x: float = avail / float(n - 1)
			var span_actual: float = step_x * float(n - 1) + widths[n - 1]
			var startx: float = (vp.x - span_actual) * 0.5
			for i in range(n):
				xs.append(startx + step_x * float(i))

	var hov_idx: int = -1
	var hov_cx: float = vp.x * 0.5
	var hov_top_y: float = vp.y - bar_h
	var hov_card: Card = null

	for i in range(n):
		var nm: String = _tts_hand_order[i]
		var c: Card = active_map[nm]
		if not _tts_card_widgets.has(nm):
			_tts_card_widgets[nm] = _tts_create_card_widget(nm)
		var wd: Dictionary = _tts_card_widgets[nm]
		var wrap: Control = wd["wrap"]
		wrap.visible = true
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE if pass_through else Control.MOUSE_FILTER_STOP

		var tex: Texture = _tts_get_card_texture(c)
		if tex != null and wd["tex"].texture != tex:
			wd["tex"].texture = tex

		var cw: float = widths[i]
		var ch: float = heights[i]
		var is_dragged: bool = (_tts_drag_active and _tts_drag_card == c)
		var is_hov: bool = (not pass_through and not _tts_drag_active and _tts_hover_card == c)
		var target_lift: float = 22.0 if (is_hov or is_dragged) else 0.0
		wd["lift"] = lerp(float(wd["lift"]), target_lift, clamp(18.0 * delta, 0.0, 1.0))

		var target_x: float = clamp(_tts_drag_mouse_x - cw * 0.5, 16.0, vp.x - cw - 16.0) if is_dragged else xs[i]
		if not bool(wd["inited"]):
			wd["cur_x"] = target_x
			wd["inited"] = true
		else:
			wd["cur_x"] = lerp(float(wd["cur_x"]), target_x, clamp(22.0 * delta, 0.0, 1.0))

		var rest_y: float = vp.y - ch * 0.86
		var py: float = rest_y - float(wd["lift"])
		wrap.rect_size = Vector2(cw, ch)
		wrap.rect_position = Vector2(float(wd["cur_x"]), py)
		wd["cx"] = float(wd["cur_x"]) + cw * 0.5
		wd["top_y"] = py
		wd["hl"].visible = (is_hov or is_dragged)

		_tts_hand_cards_layer.move_child(wrap, i)
		if is_hov:
			hov_idx = i
			hov_cx = float(wd["cx"])
			hov_top_y = py
			hov_card = c
		elif is_dragged:
			hov_idx = i

	# Raise hovered or dragged card cleanly to the front above neighbors
	if hov_idx >= 0 and hov_idx < n:
		var top_nm: String = _tts_hand_order[hov_idx]
		if _tts_card_widgets.has(top_nm):
			_tts_hand_cards_layer.move_child(_tts_card_widgets[top_nm]["wrap"], _tts_hand_cards_layer.get_child_count() - 1)

	# 8. Show slightly bigger, crystal-clear preview directly ABOVE the hovered card!
	var ctx_open: bool = (_tts_hand_ctx != null and _tts_hand_ctx.visible)
	if hov_card != null and not pass_through and not _tts_drag_active and not ctx_open:
		var ptex: Texture = _tts_get_card_texture(hov_card)
		if ptex != null:
			var csc2: Vector3 = hov_card.piece_entry.get("scale", Vector3(5.8, 1.0, 8.1))
			var asp2: float = clamp(csc2.x / max(csc2.z, 0.01), 0.45, 1.85)
			var zoom_held: bool = (Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_Z))
			var prev_h: float = clamp(vp.y * 0.68, 340.0, 440.0) if zoom_held else clamp(vp.y * 0.48, 240.0, 320.0)
			var max_pw: float = min(560.0, vp.x * 0.50) if zoom_held else min(420.0, vp.x * 0.38)
			var prev_w: float = prev_h * asp2
			if prev_w > max_pw:
				prev_w = max_pw
				prev_h = prev_w / asp2
			var px: float = clamp(hov_cx - prev_w * 0.5, 12.0, vp.x - prev_w - 12.0)
			var py2: float = max(12.0, hov_top_y - prev_h - 10.0)
			_tts_hand_preview_rect.texture = ptex
			_tts_hand_preview_rect.rect_size = Vector2(prev_w, prev_h)
			_tts_hand_preview_rect.rect_position = Vector2(px, py2)
			_tts_hand_preview_rect.visible = true
			_tts_hand_preview_shadow.rect_size = Vector2(prev_w, prev_h)
			_tts_hand_preview_shadow.rect_position = Vector2(px, py2)
			_tts_hand_preview_shadow.visible = true
		else:
			_tts_hand_preview_rect.visible = false
			_tts_hand_preview_shadow.visible = false
	else:
		_tts_hand_preview_rect.visible = false
		_tts_hand_preview_shadow.visible = false
