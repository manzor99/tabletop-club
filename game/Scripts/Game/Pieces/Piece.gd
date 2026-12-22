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

extends RigidBody

class_name Piece

signal client_set_hover_position(piece)
signal scale_changed()

const HARMONIC_DAMPENING = 0.5
const HELL_HEIGHT = -50.0
const HOVER_INACTIVE_DURATION = 5.0
const LINEAR_FORCE_SCALAR = 50.0
const ROTATION_LOCK_AT = 0.001
const ROTATION_SLERP_ALPHA = 0.5
const SHAKING_THRESHOLD = 1000.0
const SHAKE_WAIT_DURATION = 500
const TRANSFORM_LERP_ALPHA = 0.9

export(NodePath) var effect_player_path: String

# Set if you know where the mesh instance is, and if there is only one mesh
# instance. Otherwise, the game will try and find it automatically when it
# needs it (e.g. when using a custom piece).
export(NodePath) var mesh_instance_path: String

# TODO: export(RandomAudioSample)
# See: https://github.com/godotengine/godot/pull/44879
# NOTE: Contact reporting needs to be enabled for these sounds to be played.
export(Resource) var table_collide_fast_sounds
export(Resource) var table_collide_slow_sounds

# Exported so cached pieces save the piece entry, it is not expected to fill
# this manually.
export(Dictionary) var piece_entry: Dictionary = {}

# When setting these vectors, make sure you call set_angular_lock(false),
# otherwise the piece won't rotate towards the orientation!
var hover_offset = Vector3.ZERO
var hover_player = 0 # 0 = Not hovering, > 0 is the player ID.
var hover_position = Vector3.ZERO
var hover_quat = Quat.IDENTITY
var hover_start_time: int = 0
var last_drop_msec: int = 0
var _pending_snap_active: bool = false
var _pending_snap_xform: Transform = Transform.IDENTITY
var _root_board_deep_mode: int = 0
var _rest_settle_frames: int = 0

var srv_retrieve_from_hell: bool = true

# The physics state sent by the server is sent as a Basis and a Quat: The basis
# contains the angular velocity, linear velocity, and the origin - the Quat
# contains the rotation. This format reduces the size of the packets that are
# sent to the clients.
var _last_server_state_vecs: Basis
var _last_server_state_quat: Quat
var _last_server_state_invalid: bool = true
var _last_server_state_time: int = 0
var _last_slow_table_collision = 0.0

var _last_velocity = Vector3()
var _new_velocity = Vector3()

# For optimisation purposes, we rarely check if a Basis is orthonormalized
# before converting it into a Quat. Since the game uses frame interpolation,
# the "main thread" transform is not 100% reliable.
var _last_physics_state_transform: Transform = Transform.IDENTITY
var _last_physics_state_transform_set = false

var _outline_material: ShaderMaterial = null

var _expose_albedo_color = true

var _original_shape_scales = []
var _original_shape_scales_saved = false

# Apply a texture to the piece.
# texture: The texture to apply.
# surface: The index of the surface to apply the texture to.
func apply_texture(texture: Texture, surface: int = 0) -> void:
	for mesh_instance in get_mesh_instances():
		var material = ResourceManager.root_make_sharp_material(texture, Color.white)
		mesh_instance.set_surface_material(surface, material)

# Get the current albedo colour in the piece's material.
# Returns: The current albedo colour.
func get_albedo_color() -> Color:
	if not _expose_albedo_color:
		push_error("Albedo color is not exposed!")
		return Color.white
	
	var current_color = Color.white
	var original_color = Color.white
	for mesh_instance in get_mesh_instances():
		if mesh_instance.get_surface_material_count() > 0:
			var material = mesh_instance.get_surface_material(0)
			
			# Skip if the first surface does not have a material.
			if material == null:
				push_warning("Mesh instance %s has no material for surface 0, ignoring." % mesh_instance.name)
				continue
			
			current_color = material.get_shader_param("albedo_color") if material is ShaderMaterial else material.albedo_color
			if current_color == null:
				current_color = Color.white
			original_color = _get_original_albedo(material)
			break
	
	# When we set the albedo colour, it is always relative to the original
	# colour - so we need this to be relative to the original colour as well.
	var r = 1.0 if original_color.r == 0.0 else current_color.r / original_color.r
	var g = 1.0 if original_color.g == 0.0 else current_color.g / original_color.g
	var b = 1.0 if original_color.b == 0.0 else current_color.b / original_color.b
	
	r = min(max(0.0, r), 1.0)
	g = min(max(0.0, g), 1.0)
	b = min(max(0.0, b), 1.0)
	
	return Color(r, g, b)

# Get the piece's collision shapes.
# Returns: An array of the piece's collision shapes.
func get_collision_shapes() -> Array:
	var out = []
	for child in get_children():
		if child is CollisionShape:
			out.append(child)
	return out

# Get the current scale of the piece relative to it's original size.
# Returns: A Vector3 representing the scale in all three axes.
func get_current_scale() -> Vector3:
	if _original_shape_scales_saved:
		var collision_shapes = get_collision_shapes()
		if not collision_shapes.empty():
			# The scale should be consistent across all of the collision shapes,
			# so just compare it against the first one.
			var shape: CollisionShape = collision_shapes[0]
			# We want the local scale, ignoring any rotation from the parent.
			var true_scale = shape.transform.basis.get_scale()
			var x = true_scale.x / _original_shape_scales[0].x
			var y = true_scale.y / _original_shape_scales[0].y
			var z = true_scale.z / _original_shape_scales[0].z
			return Vector3(x, y, z)
		else:
			return Vector3.ZERO
	else:
		return Vector3.ONE

# Get the piece's effect player.
# Returns: The piece's effect player if it exists, null if it doesn't.
func get_effect_player() -> AudioStreamPlayer3D:
	if effect_player_path:
		var effect_player = get_node(effect_player_path)
		if effect_player is AudioStreamPlayer3D:
			return effect_player
	
	return null

# Get the piece's mesh instances.
# Returns: An array of the piece's mesh instances.
func get_mesh_instances() -> Array:
	if mesh_instance_path:
		var mesh_instance = get_node(mesh_instance_path)
		if mesh_instance is MeshInstance:
			return [mesh_instance as MeshInstance]
	
	var out = []
	for collision_shape in get_collision_shapes():
		for child in collision_shape.get_children():
			if child is MeshInstance:
				out.append(child)
	return out

# Get the radius of the bounding sphere of the piece.
# Returns: The radius of the bounding sphere.
func get_radius() -> float:
	var size = get_size()
	var diameter = max(size.x, max(size.y, size.z))
	
	return diameter / 2.0

# Get the size of the piece.
# NOTE: If you know the piece is not a custom piece, then you can just use the
# "scale" key in the piece entry.
# Returns: A Vector3 representing the size of the piece in all three axes.
func get_size() -> Vector3:
	if piece_entry.has("bounding_box"):
		return piece_entry["bounding_box"][1] - piece_entry["bounding_box"][0]
	if self.has_method("is_collisions_on"):
		var _csz: Vector3 = piece_entry["scale"]
		return Vector3(_csz.x, 0.07, _csz.z)
	
	return piece_entry["scale"]

# Is the albedo colour of the piece able to be changed?
# Returns: If the albedo colour can be changed.
func is_albedo_color_exposed() -> bool:
	return _expose_albedo_color

# Determines if the piece is being shaked.
# Returns: If the piece is being shaked.
func is_being_shaked() -> bool:
	if not is_hovering(): return false
	if hovering_duration() < SHAKE_WAIT_DURATION: return false
	if _last_velocity.length_squared() <= 1.0: return false
	if _new_velocity.dot(_last_velocity) >= 0: return false
	
	return (_new_velocity - _last_velocity).length_squared() > SHAKING_THRESHOLD

# Duration the piece is being hovered
# Returns: Time the piece is being hovered for in msec
func hovering_duration() -> int:
	if hover_player == 0: return 0
	return OS.get_ticks_msec() - hover_start_time

# Is the piece being hovered?
# Returns: If the piece is being hovered.
func is_hovering() -> bool:
	return hover_player > 0

# Is the piece locked, i.e. unable to move?
# Returns: If the piece is locked.
func is_locked() -> bool:
	return mode == MODE_STATIC

# Called by the server to lock the piece on all clients, with the given
# transform.
puppet func lock_client(locked_transform: Transform) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	mode = MODE_STATIC
	transform = locked_transform
	_root_sync_board_collider_depth(true)

# Play a sound effect from the effect player, if it exists.
# sound: The sound effect to play.
func play_effect(sound: AudioStream) -> void:
	if sound == null:
		return
	
	var effect_player = get_effect_player()
	if effect_player == null:
		return
	
	if effect_player.playing:
		return
	
	effect_player.stream = sound
	effect_player.play()

# Can this piece toggle between lying flat and standing upright?
func is_standable() -> bool:
	return bool(piece_entry.get("standable", false))

# Is this standable piece currently oriented upright?
func is_standing() -> bool:
	return is_standable() and _is_standing_basis(transform.basis)

func _is_standing_basis(b: Basis) -> bool:
	return abs(b.y.y) < 0.5

func _get_standable_yaw(b: Basis) -> float:
	var bo: Basis = b.orthonormalized()
	if _is_standing_basis(bo):
		var h_fwd: Vector3 = Vector3(bo.y.x, 0.0, bo.y.z)
		if h_fwd.length_squared() > 1e-6:
			return atan2(h_fwd.x, h_fwd.z)
		return 0.0
	var h_z: Vector3 = Vector3(bo.z.x, 0.0, bo.z.z)
	if h_z.length_squared() > 1e-6:
		return atan2(h_z.x, h_z.z)
	return 0.0

func _make_standable_quat(yaw: float, standing: bool) -> Quat:
	var b: Basis = Basis(Vector3.UP, yaw)
	if standing:
		b = b * Basis(Vector3.RIGHT, PI * 0.5)
	return b.get_rotation_quat()

func _srv_apply_stand_on_ground(standing: bool, override_yaw: bool = false, forced_yaw: float = 0.0) -> void:
	if is_hovering() or is_locked():
		return
	var cur_b: Basis = transform.basis.orthonormalized()
	var was_standing: bool = _is_standing_basis(cur_b)
	var yaw: float = forced_yaw if override_yaw else _get_standable_yaw(cur_b)
	var new_quat: Quat = _make_standable_quat(yaw, standing)
	var sz: Vector3 = get_size()
	var half_flat: float = sz.y * 0.5
	var half_stand: float = sz.z * 0.5
	var new_origin: Vector3 = transform.origin
	if standing and not was_standing:
		new_origin.y += max(0.0, half_stand - half_flat) + 0.02
	elif (not standing) and was_standing:
		new_origin.y = max(half_flat + 0.02, new_origin.y - max(0.0, half_stand - half_flat) + 0.02)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_rest_settle_frames = 0
	rpc("set_translation", new_origin)
	rpc("set_rotation_quat", new_quat)

# Request the server to set a standable piece upright (true) or flat (false).
master func request_set_standing(standing: bool) -> void:
	if not is_standable() or is_locked():
		return
	if is_hovering():
		if get_tree().get_rpc_sender_id() == hover_player:
			var yaw: float = _get_standable_yaw(Basis(hover_quat))
			srv_set_hover_rotation(_make_standable_quat(yaw, standing))
	else:
		_srv_apply_stand_on_ground(standing)

# If you are not hovering this piece, ask the server to flip the piece vertically.
master func request_flip_vertically_on_ground() -> void:
	if is_standable():
		_srv_apply_stand_on_ground(not _is_standing_basis(transform.basis))
		return
	var current_quat = transform.basis.get_rotation_quat()
	var modify_quat = Quat(transform.basis.z, PI)
	request_set_rotation_quat(modify_quat * current_quat)

# If you are hovering this piece, ask the server to flip the piece vertically.
master func request_flip_vertically() -> void:
	if is_standable():
		var hb: Basis = Basis(hover_quat)
		var yaw: float = _get_standable_yaw(hb)
		request_set_hover_rotation(_make_standable_quat(yaw, not _is_standing_basis(hb)))
		return
	var back_basis = hover_quat * Vector3.BACK
	var modify_quat = Quat(back_basis, PI)
	request_set_hover_rotation(modify_quat * hover_quat)

# Request the server to apply an impulse to the piece.
# position: The position to apply the impulse, relative to the piece's origin.
# impulse: The impulse to apply, using the global rotation.
master func request_impulse(position: Vector3, impulse: Vector3) -> void:
	if not (is_hovering() or is_locked()):
		apply_impulse(position, impulse)

# Request the server to lock the piece.
master func request_lock() -> void:
	srv_lock()

# If you are not hovering the piece, ask the server to reset the 
# orientation of the piece.
master func request_reset_orientation_on_ground() -> void:
	if is_standable():
		_srv_apply_stand_on_ground(false, true, 0.0)
		return
	request_set_rotation_quat(Quat.IDENTITY)

# If you are hovering the piece, ask the server to reset the orientation of the
# piece.
master func request_reset_orientation() -> void:
	request_set_hover_rotation(Quat.IDENTITY)

# If you are hovering the piece, request the server to rotate it
# around the y-axis by the given rotation.
# rot: The amount to rotate it by in radians.
master func request_rotate_y(rot: float) -> void:
	if is_zero_approx(rot):
		return

	if is_standable():
		var hb: Basis = Basis(hover_quat)
		var standing_now: bool = _is_standing_basis(hb)
		var cur_yaw: float = _get_standable_yaw(hb)
		var cur_scale: float = cur_yaw / abs(rot)
		var offset_s: float = 1.001
		var tgt_scale: float = floor(cur_scale + offset_s) if rot > 0.0 else ceil(cur_scale - offset_s)
		var tgt_yaw: float = wrapf(tgt_scale * abs(rot), -PI, PI)
		request_set_hover_rotation(_make_standable_quat(tgt_yaw, standing_now))
		return

	var current_euler = hover_quat.get_euler()
	var current_y_scale = current_euler.y / abs(rot)
	# The .001 is to avoid floating point errors.
	var offset = 1.001
	var target_y_scale = current_y_scale
	if rot > 0.0:
		target_y_scale = floor(current_y_scale + offset)
	else:
		target_y_scale = ceil(current_y_scale - offset)
	var target_y_euler = current_euler
	target_y_euler.y = wrapf(target_y_scale * abs(rot), -PI, PI)
	
	request_set_hover_rotation(Quat(target_y_euler))

# If you are not hovering the piece, request the server to
# rotate it around the y-axis by the given rotation.
# rot: The amount to rotate it by in radians.
master func request_rotate_y_on_ground(rot: float) -> void:
	if is_standable():
		var cb: Basis = transform.basis.orthonormalized()
		var standing_now: bool = _is_standing_basis(cb)
		var tgt_yaw: float = wrapf(_get_standable_yaw(cb) + rot, -PI, PI)
		request_set_rotation_quat(_make_standable_quat(tgt_yaw, standing_now))
		return
	var current_quat = transform.basis.get_rotation_quat()
	var modify_quat = Quat(transform.basis.y, rot)
	request_set_rotation_quat(modify_quat * current_quat)

# Request the server to set the material's albedo color.
# color: The new albedo color.
# unreliable: Should the server send the RPC unreliably?
master func request_set_albedo_color(color: Color, unreliable: bool = false) -> void:
	if not _expose_albedo_color:
		push_error("Albedo color is not exposed!")
		return
	
	if unreliable:
		rpc_unreliable("set_albedo_color", color)
	else:
		rpc("set_albedo_color", color)

# Request the server to set the hover rotation if you are the client hovering
# the piece.
# new_hover_quat: The quaternion the hovering piece will go towards.
master func request_set_hover_rotation(new_hover_quat: Quat) -> void:
	if get_tree().get_rpc_sender_id() == hover_player:
		srv_set_hover_rotation(new_hover_quat)

# Request the server to set the hover position if you are the client hovering
# the piece.
# new_hover_position: The position the hovering piece will go towards.
master func request_set_hover_position(new_hover_position: Vector3) -> void:
	if get_tree().get_rpc_sender_id() == hover_player:
		srv_set_hover_position(new_hover_position)
		emit_signal("client_set_hover_position", self)

# Request the server to set the rotation of this piece.
# new_rotation: The piece's new rotation.
master func request_set_rotation_quat(new_rotation: Quat) -> void:
	if not is_hovering():
		rpc("set_rotation_quat", new_rotation)

# Request the server to set the transform of this piece.
# new_transform: The piece's new transform.
master func request_set_transform(new_transform: Transform) -> void:
	if not is_hovering():
		rpc("set_transform", new_transform)

# Request the server to set the translation of this piece.
# new_translation: The piece's new translation.
master func request_set_translation(new_translation: Vector3) -> void:
	if not is_hovering():
		rpc("set_translation", new_translation)

# Request the server to start hovering the piece.
master func request_start_hovering(init_pos: Vector3, offset_pos: Vector3) -> void:
	srv_start_hovering(get_tree().get_rpc_sender_id(), init_pos, offset_pos)

# If you are hovering the piece, request the server to stop hovering it.
master func request_stop_hovering() -> void:
	var player_id = get_tree().get_rpc_sender_id()
	if player_id == hover_player or player_id == 1:
		rpc("stop_hovering")

# Request the server to unlock the piece.
master func request_unlock() -> void:
	rpc("unlock")

# Called by the server to set the material's albedo color.
# color: The new albedo color.
remotesync func set_albedo_color(color: Color) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	set_albedo_color_client(color)

# Set the material's albedo color.
# color: The new albedo color.
func set_albedo_color_client(color: Color) -> void:
	if not _expose_albedo_color:
		push_error("Albedo color is not exposed!")
		return
	
	for mesh_instance in get_mesh_instances():
		for surface in range(mesh_instance.get_surface_material_count()):
			var material = mesh_instance.get_surface_material(surface)
			
			# There's a chance the surface does not have a material - if this is
			# the case, then skip this surface.
			if material == null:
				push_warning("Mesh instance %s has no material for surface %d, ignoring." % [
						mesh_instance.name, surface])
				continue
			
			# Some materials will already have an albedo colour set, so keep
			# this colour saved so that we don't overwrite and lose it.
			var original_color = _get_original_albedo(material)
			if material is ShaderMaterial:
				material.set_shader_param("albedo_color", original_color * color)
			else:
				material.albedo_color = original_color * color

# Set the current scale of the piece.
# new_scale: The scale of the piece in all three axes.
func set_current_scale(new_scale: Vector3) -> void:
	var collision_shapes = get_collision_shapes()
	if not _original_shape_scales_saved:
		var original_scales = []
		for collision_shape in collision_shapes:
			var this_scale = collision_shape.scale
			# Avoid divide-by-zero errors.
			if is_zero_approx(this_scale.x):
				this_scale.x = 1.0
			if is_zero_approx(this_scale.y):
				this_scale.y = 1.0
			if is_zero_approx(this_scale.z):
				this_scale.z = 1.0
			original_scales.append(collision_shape.scale)
		_original_shape_scales = original_scales
		_original_shape_scales_saved = true
	
	var modified_scale = new_scale
	var current_scale = get_current_scale()
	if not is_zero_approx(current_scale.x):
		modified_scale.x /= current_scale.x
	if not is_zero_approx(current_scale.y):
		modified_scale.y /= current_scale.y
	if not is_zero_approx(current_scale.z):
		modified_scale.z /= current_scale.z
	
	for i in range(collision_shapes.size()):
		# Like in get_current_scale, we want to modify the scale locally.
		var old_basis = collision_shapes[i].transform.basis
		if not (old_basis.get_scale().is_equal_approx(new_scale)):
			collision_shapes[i].transform.basis = old_basis.scaled(modified_scale)
	
	emit_signal("scale_changed")

# Set the hover rotation of the piece.
# new_hover_quat: The quaternion the hovering piece will go towards.
remotesync func set_hover_rotation(new_hover_quat: Quat) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	var quat_length_sq = new_hover_quat.length_squared()
	if is_zero_approx(quat_length_sq):
		return
	elif not is_equal_approx(quat_length_sq, 1.0): # is_normalized()
		new_hover_quat = new_hover_quat.normalized()
	
	hover_quat = new_hover_quat
	sleeping = false

# Set the hover position of the piece.
# new_hover_position: The position the hovering piece will go towards.
remotesync func set_hover_position(new_hover_position: Vector3) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	hover_position = new_hover_position
	sleeping = false

# Called by the server to store the server's physics state locally.
# NOTE: "ss" stands for "set state", the reason for the short name is to reduce
# the size of the packet that is sent to the clients.
# vecs: The angular velocity, the linear velocity, and the transform origin.
# quat: The rotation.
puppet func ss(vecs: Basis, quat: Quat) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	var quat_length_sq = quat.length_squared()
	if is_zero_approx(quat_length_sq):
		return
	elif not is_equal_approx(quat_length_sq, 1.0): # is_normalized()
		quat = quat.normalized()
	
	_last_server_state_vecs = vecs
	_last_server_state_quat = quat
	_last_server_state_invalid = false
	_last_server_state_time = OS.get_ticks_msec()
	sleeping = false

# Set the color of the piece's outline.
# NOTE: This requires setup_outline_material() to be called first.
# color: The color of the outline.
func set_outline_color(color: Color) -> void:
	if _outline_material:
		_outline_material.set_shader_param("OutlineColor", color)
	else:
		push_error("Outline material has not been created!")

# Called by the server to set the rotation of the piece.
# new_rotation: The piece's new rotation.
remotesync func set_rotation_quat(new_rotation: Quat) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	var quat_length_sq = new_rotation.length_squared()
	if is_zero_approx(quat_length_sq):
		return
	elif not is_equal_approx(quat_length_sq, 1.0): # is_normalized()
		new_rotation = new_rotation.normalized()
	
	transform.basis = Basis(new_rotation)
	if _last_physics_state_transform_set:
		_last_physics_state_transform.basis = transform.basis
	sleeping = false

# Called by the server to set the transform of the piece.
# new_transform: The piece's new transform.
remotesync func set_transform(new_transform: Transform) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	set_translation(new_transform.origin)
	set_rotation_quat(new_transform.basis.get_rotation_quat())
	set_current_scale(new_transform.basis.get_scale())

# Called by the server to set the translation of the piece.
# new_translation: The new translation.
remotesync func set_translation(new_translation: Vector3) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	translation = new_translation
	if _last_physics_state_transform_set:
		_last_physics_state_transform.origin = new_translation
	sleeping = false

# Add the outline material to all mesh instances in this piece.
func setup_outline_material():
	var outline_shader = preload("res://Shaders/OutlineShader.shader")
	
	_outline_material = ShaderMaterial.new()
	_outline_material.shader = outline_shader
	_outline_material.set_shader_param("OutlineColor", Color.transparent)
	
	for mesh_instance in get_mesh_instances():
		if mesh_instance is MeshInstance:
			for surface in range(mesh_instance.get_surface_material_count()):
				var material = mesh_instance.get_surface_material(surface)
				if material:
					material.next_pass = _outline_material

# Called by the server to start hovering the piece.
# player_id: The ID of the player hovering the piece.
# init_pos: The initial hover position.
# offset_pos: The hover position offset.
remotesync func start_hovering(player_id: int, init_pos: Vector3, offset_pos: Vector3) -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	# There is a chance this function could be called immediately after the
	# piece was added to the scene, before a physics pass could be completed.
	# If that is the case, we need to manually orthonormalize the current
	# transform.
	if not _last_physics_state_transform_set:
		_last_physics_state_transform = transform.orthonormalized()
	
	# Auto-reset orientation upright on pickup (preserve yaw, and preserve face-down flip for cards/flat tokens, or standing state for standable pieces)
	var _pick_basis: Basis = _last_physics_state_transform.basis.orthonormalized()
	if not self.has_method("get_face_value"):
		if is_standable():
			hover_quat = _make_standable_quat(_get_standable_yaw(_pick_basis), _is_standing_basis(_pick_basis))
		else:
			var _yaw: float = atan2(_pick_basis.z.x, _pick_basis.z.z)
			var _is_flat: bool = (get_size().y < 0.6)
			if _is_flat and _pick_basis.y.y < -0.1:
				hover_quat = Quat(Basis(Vector3.UP, _yaw) * Basis(Vector3.FORWARD, PI))
			else:
				hover_quat = Quat(Basis(Vector3.UP, _yaw))
	else:
		hover_quat = Quat(_pick_basis)
	hover_position = init_pos
	
	hover_offset = offset_pos
	hover_player = player_id
	
	hover_start_time = OS.get_ticks_msec()
	_pending_snap_active = false
	_rest_settle_frames = 0
	if is_inside_tree() and get_tree().is_network_server():
		_wake_supported_above()
	
	sleeping = false
	gravity_scale = 0.0
	continuous_cd = false
	linear_damp = -1.0
	angular_damp = -1.0
	collision_layer = 2
	collision_mask = 4

func _wake_supported_above() -> void:
	var par = get_parent()
	if par == null:
		return
	var my_pos: Vector3 = transform.origin
	var my_sz: Vector3 = get_size()
	var my_r: float = max(my_sz.x, my_sz.z) * 0.55 + 0.35
	for sib in par.get_children():
		if sib == self or not sib.has_method("is_hovering") or sib.is_locked() or sib.is_hovering():
			continue
		var sp: Vector3 = sib.transform.origin
		if sp.y < my_pos.y - 0.15 or sp.y > my_pos.y + 12.0:
			continue
		var ssz: Vector3 = sib.get_size()
		var sr: float = my_r + max(ssz.x, ssz.z) * 0.55
		var dx: float = sp.x - my_pos.x
		var dz: float = sp.z - my_pos.z
		if dx * dx + dz * dz <= sr * sr:
			sib._rest_settle_frames = 0
			sib.sleeping = false

# Called by the server to stop hovering the piece.
remotesync func stop_hovering() -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	hover_player = 0
	last_drop_msec = OS.get_ticks_msec()
	continuous_cd = false
	gravity_scale = 1.0
	collision_layer = 1
	collision_mask = 1
	angular_velocity = Vector3.ZERO
	if not self.has_method("get_face_value"):
		linear_damp = 1.8
		angular_damp = 10.0
		linear_velocity.x = clamp(linear_velocity.x * 0.02, -0.8, 0.8)
		linear_velocity.z = clamp(linear_velocity.z * 0.02, -0.8, 0.8)
		linear_velocity.y = -2.0
	else:
		linear_damp = -1.0
		linear_velocity.x = clamp(linear_velocity.x * 0.12, -6.0, 6.0)
		linear_velocity.z = clamp(linear_velocity.z * 0.12, -6.0, 6.0)
		linear_velocity.y = 0.0
	_rest_settle_frames = 0
	sleeping = false
	
	# The last server state will be out of date, so reset it here.
	_last_server_state_invalid = true

# Lock the piece server-side.
func srv_lock() -> void:
	mode = MODE_STATIC
	_root_sync_board_collider_depth(true)
	rpc("lock_client", transform)

# As the server, set the hover rotation of the piece.
# new_hover_quat: The quaternion the hovering piece will go towards.
func srv_set_hover_rotation(new_hover_quat: Quat) -> void:
	rpc_unreliable("set_hover_rotation", new_hover_quat)

# As the server, set the hover position of the piece.
# new_hover_position: The position the hovering piece will go towards.
func srv_set_hover_position(new_hover_position: Vector3) -> void:
	rpc_unreliable("set_hover_position", new_hover_position)

# As the server, start hovering the piece.
# Returns: If the piece started hovering.
# player_id: The ID of the player hovering the piece.
# init_pos: The initial hover position.
# offset_pos: The hover position offset.
func srv_start_hovering(player_id: int, init_pos: Vector3, offset_pos: Vector3) -> bool:
	if (not is_hovering() or hover_player == player_id) and (not is_locked()):
		rpc("start_hovering", player_id, init_pos, offset_pos)
		return true
	
	return false

# Called by the server to unlock the piece.
remotesync func unlock() -> void:
	if get_tree().get_rpc_sender_id() != 1:
		return
	
	mode = MODE_RIGID
	_root_sync_board_collider_depth(false)
	sleeping = false

func snap_flat_transform_now(xf: Transform) -> void:
	transform = xf
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_pending_snap_xform = xf
	_pending_snap_active = true
	if is_inside_tree():
		PhysicsServer.body_set_state(get_rid(), PhysicsServer.BODY_STATE_TRANSFORM, xf)
		PhysicsServer.body_set_state(get_rid(), PhysicsServer.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
		PhysicsServer.body_set_state(get_rid(), PhysicsServer.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
		call_deferred("_apply_deferred_snap")

func _apply_deferred_snap() -> void:
	if _pending_snap_active and not is_hovering() and is_inside_tree():
		transform = _pending_snap_xform
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		PhysicsServer.body_set_state(get_rid(), PhysicsServer.BODY_STATE_TRANSFORM, _pending_snap_xform)
		PhysicsServer.body_set_state(get_rid(), PhysicsServer.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
		PhysicsServer.body_set_state(get_rid(), PhysicsServer.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)

func _ready():
	if not get_tree().is_network_server():
		# The clients are at the mercy of the server.
		custom_integrator = true
	
	continuous_cd = false
	gravity_scale = 1.0
	if self.has_method("matches") and contacts_reported < 6:
		contact_monitor = true
		contacts_reported = 6
	var _p_ep: String = str(piece_entry.get("entry_path", ""))
	var _use_exact_box: bool = bool(piece_entry.get("box_collider", false))
	for _cs in get_collision_shapes():
		if _cs.shape != null:
			if _use_exact_box and _cs.shape is ConvexPolygonShape and piece_entry.has("bounding_box"):
				var _rbx = BoxShape.new()
				_rbx.extents = (piece_entry["bounding_box"][1] - piece_entry["bounding_box"][0]) * 0.5
				_rbx.margin = min(0.015, max(0.004, _rbx.extents.y * 0.12))
				_cs.shape = _rbx
			elif self.has_method("is_collisions_on") and _cs.shape is BoxShape:
				_cs.shape.extents.y = 0.035
				_cs.shape.margin = 0.008
				for _mi in get_mesh_instances():
					_mi.scale.y = 0.02
			elif _cs.shape is BoxShape:
				_cs.shape.margin = min(0.015, max(0.004, _cs.shape.extents.y * 0.12))
			elif _p_ep.begins_with("TabletopClub/dice/d6/") and _cs.shape is ConvexPolygonShape and piece_entry.has("bounding_box"):
				var _dsc: Vector3 = _cs.transform.basis.get_scale()
				var _dsz: Vector3 = piece_entry["bounding_box"][1] - piece_entry["bounding_box"][0]
				var _dbx = BoxShape.new()
				_dbx.extents = Vector3(_dsz.x * 0.5 / max(_dsc.x, 0.01), _dsz.y * 0.5 / max(_dsc.y, 0.01), _dsz.z * 0.5 / max(_dsc.z, 0.01))
				_dbx.margin = 0.04
				_cs.shape = _dbx
			elif "margin" in _cs.shape:
				_cs.shape.margin = 0.012
	if not self.has_method("get_face_value"):
		linear_damp = 1.8
		angular_damp = 10.0
		if physics_material_override == null:
			var pm = PhysicsMaterial.new()
			pm.bounce = 0.0
			pm.friction = 1.0
			physics_material_override = pm
	_root_sync_board_collider_depth(is_locked())
	connect("body_entered", self, "_on_body_entered")
	connect("tree_entered", self, "_on_tree_entered")

func _process(delta):
	_last_slow_table_collision += delta

func _physics_process(_delta):
	_last_velocity = _new_velocity
	_new_velocity  = linear_velocity
	
	if is_inside_tree() and get_tree().is_network_server():
		if not sleeping and not is_hovering() and not is_locked() and not self.has_method("get_face_value"):
			if _rest_settle_frames >= 24:
				sleeping = true
				_rest_settle_frames = 0
		if Engine.get_physics_frames() % Global.srv_num_physics_frames_per_state_update == 0:
			if not _last_server_state_invalid:
				if not (sleeping or is_hovering() or is_locked()):
					for id in Lobby.get_player_list():
						if id != 1 and (not id in Global.srv_state_update_blacklist):
							rpc_unreliable_id(id, "ss", _last_server_state_vecs,
									_last_server_state_quat)

# Apply forces to the piece to get it to the desired hover position and
# orientation.
# state: The direct physics state of the piece.
func _apply_hover_to_state(state: PhysicsDirectBodyState) -> void:
	# Pure Bullet-native velocity tracking (zero transform teleport/CCD glitches, zero gravity fight, step-safe!)
	var pos = state.transform.origin
	var linear_dir = hover_position + hover_offset - pos
	var gain = min(52.0, 0.90 / max(state.step, 0.001))
	state.linear_velocity = gain * linear_dir
	
	# Force the piece to the given quaternion.
	var current_quat = Quat(state.transform.basis)
	var new_quat = hover_quat
	if not current_quat.is_equal_approx(hover_quat):
		new_quat = current_quat.slerp(hover_quat, ROTATION_SLERP_ALPHA).normalized()
	state.transform.basis = Basis(new_quat)
	
	state.angular_velocity = Vector3.ZERO

func _integrate_forces(state):
	# Overwrite the physics forces if the piece is hovering, so we can control
	# where the piece goes.
	if is_hovering():
		_pending_snap_active = false
		_rest_settle_frames = 0
		_apply_hover_to_state(state)
	else:
		if _pending_snap_active:
			_pending_snap_active = false
			_rest_settle_frames = 0
			state.transform = _pending_snap_xform
			state.linear_velocity = Vector3.ZERO
			state.angular_velocity = Vector3.ZERO
		if is_inside_tree() and get_tree().is_network_server():
			# Prevent thin flat tokens, cards, and stacks from tunneling past tables/boards!
			if state.linear_velocity.y < -8.0 and not self.has_method("get_face_value") and (self.has_method("is_collisions_on") or self.has_method("is_card_stack") or get_size().y < 2.5):
				state.linear_velocity.y = -8.0
			if (self.has_method("is_collisions_on") or self.has_method("is_card_stack")) and not is_locked():
				var _is_single_card: bool = self.has_method("is_collisions_on")
				var _half_h: float = 0.035 if _is_single_card else max(0.035, get_size().y * 0.5)
				var _recently_dropped: bool = (last_drop_msec > 0 and (OS.get_ticks_msec() - last_drop_msec) < 1500)
				if (state.linear_velocity.y < -1.8 or _recently_dropped) and abs(state.transform.basis.y.y) > 0.70:
					var _wld = get_world()
					if _wld != null:
						var _sp = _wld.direct_space_state
						var _step_dt: float = max(state.step, 0.001)
						var _cur_y: float = state.transform.origin.y
						var _pred_fall: float = max(0.0, (-state.linear_velocity.y + 1.8) * _step_dt)
						# Start center ray slightly above only to detect static boards if buried; NEVER accept a dynamic body above _cur_y!
						var _ray_from_dyn: Vector3 = state.transform.origin
						var _ray_from_st: Vector3 = state.transform.origin + Vector3(0.0, 0.35, 0.0)
						var _ray_to: Vector3 = state.transform.origin - Vector3(0.0, _half_h + _pred_fall + 0.12, 0.0)
						var _hit: Dictionary = _sp.intersect_ray(_ray_from_dyn, _ray_to, [self], 1, true, false)
						var _best_surf_y: float = -1e9
						var _best_is_static: bool = false
						if not _hit.empty() and _hit["normal"].y > 0.85 and _hit["position"].y <= _cur_y:
							var _hc = _hit["collider"]
							var _hc_static: bool = (_hc is StaticBody) or (_hc is RigidBody and _hc.mode == RigidBody.MODE_STATIC)
							_best_surf_y = _hit["position"].y
							_best_is_static = _hc_static
						# If no static surface was found from _cur_y (e.g. already buried in a locked board), probe downward for static boards only!
						if not _best_is_static:
							var _hs: Dictionary = _sp.intersect_ray(_ray_from_st, _ray_to, [self], 1, true, false)
							if not _hs.empty() and _hs["normal"].y > 0.85:
								var _hsc = _hs["collider"]
								if (_hsc is StaticBody) or (_hsc is RigidBody and _hsc.mode == RigidBody.MODE_STATIC):
									if _hs["position"].y > _best_surf_y:
										_best_surf_y = _hs["position"].y
										_best_is_static = true
						# Also check 4 inset corners against locked boards/mats so overhanging cards never clip board edges!
						if _is_single_card:
							var _csz: Vector3 = get_size()
							var _bx: Vector3 = state.transform.basis.x * (_csz.x * 0.35)
							var _bz: Vector3 = state.transform.basis.z * (_csz.z * 0.35)
							for _off in [_bx + _bz, _bx - _bz, -_bx + _bz, -_bx - _bz]:
								var _ch: Dictionary = _sp.intersect_ray(_ray_from_st + _off, _ray_to + _off, [self], 1, true, false)
								if not _ch.empty() and _ch["normal"].y > 0.90:
									var _chc = _ch["collider"]
									if (_chc is RigidBody and _chc.mode == RigidBody.MODE_STATIC and _chc.has_method("is_locked") and ("/boards/" in str(_chc.piece_entry.get("entry_path", "")))):
										if _ch["position"].y > _best_surf_y:
											_best_surf_y = _ch["position"].y
											_best_is_static = true
						if _best_surf_y > -1e8:
							var _land_y: float = _best_surf_y + _half_h
							var _grav_dv: float = state.total_gravity.y * _step_dt
							var _eff_vy: float = state.linear_velocity.y + _grav_dv
							var _next_y: float = _cur_y + _eff_vy * _step_dt
							# Level tiny tilt before touching static board/mat so card corners never dip below surface!
							if _best_is_static and abs(state.transform.basis.y.y) < 0.999 and (_cur_y - _land_y) < 0.50:
								var _bo: Basis = state.transform.basis.orthonormalized()
								var _fy: Vector3 = Vector3(_bo.z.x, 0.0, _bo.z.z)
								var _yaw_l: float = atan2(_fy.x, _fy.z) if _fy.length_squared() > 1e-6 else 0.0
								var _fb: Basis = Basis(Vector3.UP, _yaw_l)
								if _bo.y.y < 0.0:
									_fb = _fb * Basis(Vector3.FORWARD, PI)
								state.transform.basis = _fb
								state.angular_velocity = Vector3.ZERO
							if _cur_y < _land_y - 0.008 and _best_is_static:
								state.transform.origin.y = _land_y - 0.0005
								state.linear_velocity.y = max(state.linear_velocity.y, -_grav_dv - 0.15)
							elif _next_y <= _land_y + 0.002 and state.linear_velocity.y < -0.40 and (state.get_contact_count() == 0 or state.linear_velocity.y < -1.8):
								# Strictly downward-braking gravity-compensated touch (NEVER imparts upward velocity!)
								var _want_eff_vy: float = min((_land_y - 0.001 - _cur_y) / _step_dt - (0.12 if _best_is_static else 0.35), -0.04)
								var _want_vy: float = _want_eff_vy - _grav_dv
								if state.linear_velocity.y < _want_vy:
									state.linear_velocity.y = _want_vy
			if srv_retrieve_from_hell and (self.has_method("is_collisions_on") or self.has_method("is_card_stack")):
				var _min_cy: float = 0.035 if self.has_method("is_collisions_on") else max(0.035, get_size().y * 0.5)
				if abs(state.transform.origin.x) < 142.0 and abs(state.transform.origin.z) < 98.0 and state.transform.origin.y < _min_cy - 0.005:
					state.transform.origin.y = _min_cy
					if state.linear_velocity.y < 0.0:
						state.linear_velocity.y = 0.0
			# Tabletop planar grip, anti-jitter damping & clean resting sleep
			# Only damp significant motion; NEVER touch state velocities when near-rest so Bullet can sleep cleanly!
			if not self.has_method("get_face_value") and not is_locked() and not state.sleeping:
				var _lv: Vector3 = state.linear_velocity
				var _av: Vector3 = state.angular_velocity
				var _h2: float = _lv.x * _lv.x + _lv.z * _lv.z
				var _a2: float = _av.length_squared()
				if self.has_method("is_collisions_on"):
					if state.get_contact_count() > 0 and abs(state.transform.basis.y.y) > 0.90 and abs(_lv.y) < 1.5:
						if _h2 >= 0.04 or _a2 >= 0.04:
							state.linear_velocity.x *= 0.45
							state.linear_velocity.z *= 0.45
							state.angular_velocity *= 0.45
				elif self.has_method("is_card_stack"):
					if state.get_contact_count() > 0 and abs(state.transform.basis.y.y) > 0.92 and abs(_lv.y) < 1.8:
						if _h2 >= 0.04 or _a2 >= 0.04:
							state.linear_velocity.x *= 0.45
							state.linear_velocity.z *= 0.45
							state.angular_velocity *= 0.35
				else:
					if abs(_lv.y) < 1.2:
						if _h2 >= 0.04 or _a2 >= 0.04:
							state.linear_velocity.x *= 0.72
							state.linear_velocity.z *= 0.72
							state.angular_velocity *= 0.70
				# Track sustained rest on a supporting surface so _physics_process can put settled stacks cleanly to sleep
				var _has_support: bool = (state.get_contact_count() > 0) or (not contact_monitor and abs(_lv.y) < 0.05 and abs(_last_velocity.y) < 0.05)
				if _has_support and _h2 < 0.04 and _a2 < 0.04 and abs(_lv.y) < 0.15:
					_rest_settle_frames += 1
				else:
					_rest_settle_frames = 0
			# If the piece has fallen off the table and decended into hell, recover
			# it so the devil doesn't tickle it to death.
			if srv_retrieve_from_hell and state.transform.origin.y < HELL_HEIGHT:
				state.transform = Transform.IDENTITY
				state.transform.origin.y = get_size().y / 2.0
				
				state.angular_velocity = Vector3.ZERO
				state.linear_velocity = Vector3.ZERO
			
			# The server piece needs to keep track of its physics properties in
			# order to send it to the client.
			_last_server_state_vecs = Basis(state.angular_velocity,
				state.linear_velocity, state.transform.origin)
			_last_server_state_quat = Quat(state.transform.basis)
			_last_server_state_invalid = false
			_last_server_state_time = OS.get_ticks_msec()
		
		else:
			# The client, if it has received a new physics state from the
			# server, needs to update it here.
			if not _last_server_state_invalid:
				state.angular_velocity = _last_server_state_vecs.x
				state.linear_velocity = _last_server_state_vecs.y
				
				# For the transform, we want to lerp into the new state to make
				# it as smooth as possible, even if the server fails to send
				# the state.
				var server_origin = _last_server_state_vecs.z
				var lerp_origin = state.transform.origin.linear_interpolate(
						server_origin, TRANSFORM_LERP_ALPHA)
				
				var client_quat = Quat(state.transform.basis)
				var lerp_quat = client_quat.slerp(_last_server_state_quat,
						TRANSFORM_LERP_ALPHA).normalized()
				
				var new_transform = Transform(lerp_quat)
				new_transform.origin = lerp_origin
				state.transform = new_transform
				
				_last_server_state_invalid = true
	
	_last_physics_state_transform = state.transform
	_last_physics_state_transform_set = true

# Get the starting albedo colour of a given material.
# Returns: The starting albedo of the material.
# material: The material to get the albedo from.
func _get_original_albedo(material: Material) -> Color:
	var original_color = Color.white
	if material is ShaderMaterial:
		var sc = material.get_shader_param("albedo_color")
		original_color = sc if sc is Color else Color.white
	elif material is SpatialMaterial:
		original_color = material.albedo_color
	
	if material.has_meta("original_color"):
		original_color = material.get_meta("original_color")
	else:
		material.set_meta("original_color", original_color)
	
	return original_color

func _on_body_entered(body):
	# If we collided with another object...
	if body is RigidBody:
		# ... play a sound effect depending on our angular velocity.
		if angular_velocity.length_squared() > 100.0:
			if table_collide_fast_sounds != null:
				play_effect(table_collide_fast_sounds.random_stream())
		
		# Workaround for slow collisions being set off multiple times if the
		# piece "floats" down to the table.
		elif _last_slow_table_collision > 1.0 and (linear_velocity.length_squared() > 2.25 or angular_velocity.length_squared() > 2.25):
			_last_slow_table_collision = 0.0
			if table_collide_slow_sounds != null:
				play_effect(table_collide_slow_sounds.random_stream())

func _on_tree_entered() -> void:
	# If the piece just entered the tree, then reset the last server state,
	# because it's very likely that it's wrong now.
	_last_server_state_invalid = true

func _root_sync_board_collider_depth(use_deep: bool) -> void:
	var ep: String = str(piece_entry.get("entry_path", ""))
	if not ("/boards/" in ep) or not piece_entry.has("bounding_box") or piece_entry.get("collision_mode", PieceBuilder.COLLISION_CONVEX) != PieceBuilder.COLLISION_CONVEX:
		return
	var cshapes: Array = get_collision_shapes()
	if cshapes.size() != 1:
		return
	var cs: CollisionShape = cshapes[0]
	var bb_min: Vector3 = piece_entry["bounding_box"][0]
	var bb_max: Vector3 = piece_entry["bounding_box"][1]
	var bsz: Vector3 = bb_max - bb_min
	if not has_meta("_root_base_cs_y"):
		set_meta("_root_base_cs_y", cs.transform.origin.y)
	var base_cs_y: float = float(get_meta("_root_base_cs_y"))
	var want_mode: int = 0
	if use_deep:
		var up_y: float = transform.basis.y.y
		if up_y >= 0.5:
			want_mode = 1
		elif up_y <= -0.5:
			want_mode = -1
	if want_mode == _root_board_deep_mode and cs.shape != null:
		return
	_root_board_deep_mode = want_mode
	var target_h: float = 2.4 if want_mode != 0 else bsz.y
	var dy_shift: float = 0.0
	if want_mode == 1:
		dy_shift = bsz.y * 0.5 - target_h * 0.5
	elif want_mode == -1:
		dy_shift = -(bsz.y * 0.5 - target_h * 0.5)
	if "burrow" in ep.to_lower():
		var cyl_sh = CylinderShape.new()
		cyl_sh.radius = max(bsz.x, bsz.z) * 0.5
		cyl_sh.height = target_h
		cyl_sh.margin = min(0.04, target_h * 0.25)
		cs.shape = cyl_sh
	else:
		var box_sh = BoxShape.new()
		box_sh.extents = Vector3(bsz.x * 0.5, target_h * 0.5, bsz.z * 0.5)
		box_sh.margin = min(0.04, target_h * 0.25)
		cs.shape = box_sh
	cs.transform.origin.y = base_cs_y + dy_shift
	for ch in cs.get_children():
		if ch is Spatial:
			if not ch.has_meta("_root_base_y"):
				ch.set_meta("_root_base_y", ch.transform.origin.y)
			ch.transform.origin.y = float(ch.get_meta("_root_base_y")) - dy_shift

master func root_roll_in_place() -> void:
	if is_locked():
		rpc("unlock")
	if is_hovering():
		rpc("stop_hovering")
	sleeping = false
	var _rng = RandomNumberGenerator.new()
	_rng.randomize()
	var _orig_sc: Vector3 = transform.basis.get_scale()
	var _rb: Basis = Basis(Vector3(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU))).orthonormalized()
	transform.basis = _rb.scaled(_orig_sc)
	var sx = _rng.randf_range(7.0, 13.0) * (1.0 if _rng.randf() > 0.5 else -1.0)
	var sy = _rng.randf_range(5.0, 10.0) * (1.0 if _rng.randf() > 0.5 else -1.0)
	var sz = _rng.randf_range(7.0, 13.0) * (1.0 if _rng.randf() > 0.5 else -1.0)
	transform.origin.y = min(max(transform.origin.y, 1.2) + 0.35, 5.5)
	linear_velocity = Vector3(0.0, 32.0, 0.0)
	angular_velocity = Vector3(sx, sy, sz)
	if "shake_sounds" in self and self.shake_sounds != null:
		play_effect(self.shake_sounds.random_stream())
