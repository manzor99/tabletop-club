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

extends Node

# Loading resources from multiple threads at the same time is not supported -
# so make sure we load resources one at a time with a mutex.
var _res_mutex = Mutex.new()

var _free_queue = []

# Prevent two objects from being registered to be freed at the same time.
var _free_mutex = Mutex.new()

# OSX only: prevents StreamTextures from being freed from memory, since we keep
# a reference to them here.
var _stex_refs = {}
var _root_sharp_cache = {}
var _root_path_cache = {}
var _root_2d_cache = {}
var _root_sharp_shader: Shader = null

# Load the resource at the given path. This function will block if another
# thread is loading a resource at the same time.
# Returns: The resource at the given path.
# path: The path of the resource to load.
func load_res(path: String) -> Resource:
	_res_mutex.lock()
	if _root_path_cache.has(path):
		var _cached_res = _root_path_cache[path]
		_res_mutex.unlock()
		return _cached_res
	
	# Workaround for this issue:
	# https://github.com/godotengine/godot/issues/55566
	OS.delay_msec(1)
	
	var res: Resource = load(path)
	
	# On macOS, I came across a bug in GLES3 where a StreamTexture would be
	# freed (via normal means), but the material holding that texture would not
	# be updated - so instead of delving into graphics library code I decided
	# to be a coward and just use a workaround - just keep StreamTextures
	# hostage in memory :)
	if OS.get_name() == "OSX":
		if res is StreamTexture:
			_stex_refs[res.resource_path] = res
	
	if res is Texture:
		res = _root_sharpen_texture_unlocked(res, path)
	_res_mutex.unlock()
	
	return res

# Free an object in a thread-safe manner.
# object: The object to free.
func free_object(object: Object) -> void:
	# Lock the resource mutex here, just in case a resource used by the object
	# is being created as it is being freed here.
	_res_mutex.lock()
	if object is Node:
		# This is a workaround for a crash that sometimes happens when a
		# MeshInstance tries to disconnect its mesh's _mesh_changed signal.
		var node_stack = [object]
		while not node_stack.empty():
			var node: Node = node_stack.pop_back()
			for child in node.get_children():
				node_stack.push_back(child)
			
			if node is MeshInstance:
				node.mesh = null
		
		object.queue_free()
	else:
		object.free()
	_res_mutex.unlock()

# Queue an object to be freed in a thread-safe manner.
# object: The object to be freed.
func queue_free_object(object: Object) -> void:
	if object is Node:
		object.queue_free()
	else:
		object.free()
	
	# This used to work in Godot 3.4, but causes random crashes in Godot 3.6?
	#_free_mutex.lock()
	#_free_queue.push_back(object)
	#call_deferred("_clear_free_queue")
	#_free_mutex.unlock()

func _notification(what):
	match what:
		NOTIFICATION_PREDELETE:
			_clear_free_queue()

# Free all of the objects in the free queue.
func _clear_free_queue() -> void:
	_free_mutex.lock()
	while not _free_queue.empty():
		free_object(_free_queue.pop_back())
	_free_mutex.unlock()

func root_get_sharp_shader() -> Shader:
	if _root_sharp_shader == null:
		_root_sharp_shader = Shader.new()
		_root_sharp_shader.code = """shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_tex : hint_albedo;
uniform vec4 albedo_color : hint_color = vec4(1.0);
uniform vec3 uv_scale = vec3(1.0, 1.0, 1.0);
uniform float lod_bias = -1.45;
uniform float sharpness = 0.85;
void fragment() {
	vec2 uv = UV * uv_scale.xy;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	// 4-tap Rotated Grid Supersampling (RGSS) at sharper mip level (-1.45):
	// Crisp distant text with ZERO mipmap washout and ZERO aliasing shimmer!
	vec3 s1 = texture(albedo_tex, uv + dx * 0.125 + dy * 0.375, lod_bias).rgb;
	vec3 s2 = texture(albedo_tex, uv - dx * 0.125 - dy * 0.375, lod_bias).rgb;
	vec3 s3 = texture(albedo_tex, uv + dx * 0.375 - dy * 0.125, lod_bias).rgb;
	vec3 s4 = texture(albedo_tex, uv - dx * 0.375 + dy * 0.125, lod_bias).rgb;
	vec3 base = 0.25 * (s1 + s2 + s3 + s4);
	vec3 blur = 0.25 * (
		texture(albedo_tex, uv + dx * 0.85, lod_bias + 0.65).rgb +
		texture(albedo_tex, uv - dx * 0.85, lod_bias + 0.65).rgb +
		texture(albedo_tex, uv + dy * 0.85, lod_bias + 0.65).rgb +
		texture(albedo_tex, uv - dy * 0.85, lod_bias + 0.65).rgb
	);
	vec3 detail = base - blur;
	// Boost dark ink strokes stronger than bright highlights so black text stays crisp without white halos!
	vec3 boost = mix(vec3(sharpness * 1.35), vec3(sharpness * 0.75), step(vec3(0.0), detail));
	vec3 sharp = clamp(base + detail * boost, 0.0, 1.0);
	ALBEDO = sharp * albedo_color.rgb;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
	SPECULAR = 0.02;
}
"""
	return _root_sharp_shader

func root_make_sharp_material(tex: Texture, tint: Color = Color.white) -> ShaderMaterial:
	var sm = ShaderMaterial.new()
	sm.shader = root_get_sharp_shader()
	sm.set_shader_param("albedo_tex", root_sharpen_texture(tex))
	sm.set_shader_param("albedo_color", tint)
	sm.set_shader_param("uv_scale", Vector3.ONE)
	return sm

func root_sharpen_texture(tex: Texture, src_path: String = "") -> Texture:
	if tex == null:
		return null
	_res_mutex.lock()
	var res = _root_sharpen_texture_unlocked(tex, src_path)
	_res_mutex.unlock()
	return res

func root_resolve_disk_path(p: String) -> String:
	if p.empty():
		return ""
	var f = File.new()
	if p.begins_with("user://assets/"):
		var rel: String = p.substr(14)
		var exec_p: String = OS.get_executable_path().get_base_dir() + "/assets/" + rel
		if f.file_exists(exec_p):
			return exec_p
		var doc_p: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS) + "/TabletopClub/assets/" + rel
		if f.file_exists(doc_p):
			return doc_p
	if f.file_exists(p):
		return p
	return ""

func root_load_lossless_texture(path: String) -> Texture:
	if path.empty():
		return null
	_res_mutex.lock()
	var res = _root_load_lossless_unlocked(path)
	_res_mutex.unlock()
	return res

func _root_load_lossless_unlocked(path: String) -> Texture:
	if path.empty():
		return null
	if _root_path_cache.has(path):
		return _root_path_cache[path]
	var disk_p: String = root_resolve_disk_path(path)
	if disk_p.empty():
		return null
	var raw_img = Image.new()
	if raw_img.load(disk_p) != OK or raw_img.is_empty():
		return null
	if raw_img.is_compressed():
		raw_img.decompress()
	raw_img.generate_mipmaps()
	var want_flags: int = Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER | Texture.FLAG_ANISOTROPIC_FILTER | Texture.FLAG_CONVERT_TO_LINEAR
	var it_hi = ImageTexture.new()
	it_hi.create_from_image(raw_img, want_flags)
	_root_path_cache[path] = it_hi
	_root_sharp_cache[it_hi.get_instance_id()] = it_hi
	var it_2d = ImageTexture.new()
	it_2d.create_from_image(raw_img, Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER)
	_root_2d_cache[it_hi.get_instance_id()] = it_2d
	return it_hi

func _root_sharpen_texture_unlocked(tex: Texture, src_path: String = "") -> Texture:
	if tex == null:
		return null
	var tid: int = tex.get_instance_id()
	if _root_sharp_cache.has(tid):
		return _root_sharp_cache[tid]
	var want_flags: int = Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER | Texture.FLAG_ANISOTROPIC_FILTER | Texture.FLAG_CONVERT_TO_LINEAR
	var check_path: String = src_path if not src_path.empty() else tex.resource_path
	var is_root_hi_res: bool = ("/Root/boards/" in check_path) or ("/Root/cards/" in check_path)
	# For Root cards & boards, load directly from lossless PNG/WebP on disk (bypasses lossy S3TC/ETC VRAM compression!)
	if is_root_hi_res and (check_path.ends_with(".png") or check_path.ends_with(".webp")):
		var it_hi = _root_load_lossless_unlocked(check_path)
		if it_hi != null:
			_root_sharp_cache[tid] = it_hi
			if _root_2d_cache.has(it_hi.get_instance_id()):
				_root_2d_cache[tid] = _root_2d_cache[it_hi.get_instance_id()]
			return it_hi
	if tex is StreamTexture:
		var img: Image = tex.get_data()
		if img != null and not img.is_empty():
			var needs_rebuild: bool = ((tex.flags & Texture.FLAG_MIPMAPS) == 0) or ((tex.flags & Texture.FLAG_CONVERT_TO_LINEAR) == 0) or img.is_compressed()
			if needs_rebuild:
				if img.is_compressed():
					img.decompress()
				if not img.has_mipmaps():
					img.generate_mipmaps()
				var it = ImageTexture.new()
				it.create_from_image(img, want_flags)
				if not check_path.empty():
					_root_path_cache[check_path] = it
				_root_sharp_cache[tid] = it
				_root_sharp_cache[it.get_instance_id()] = it
				var it_2d = ImageTexture.new()
				it_2d.create_from_image(img, Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER)
				_root_2d_cache[tid] = it_2d
				_root_2d_cache[it.get_instance_id()] = it_2d
				return it
	var cur_want: int = tex.flags | Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER | Texture.FLAG_ANISOTROPIC_FILTER
	if tex.flags != cur_want:
		tex.flags = cur_want
	if not check_path.empty():
		_root_path_cache[check_path] = tex
	_root_sharp_cache[tid] = tex
	return tex

func root_get_2d_preview_texture(tex: Texture) -> Texture:
	if tex == null:
		return null
	_res_mutex.lock()
	var tid: int = tex.get_instance_id()
	if _root_2d_cache.has(tid):
		var cached = _root_2d_cache[tid]
		_res_mutex.unlock()
		return cached
	if (not (tex is StreamTexture)) and (tex.flags & Texture.FLAG_CONVERT_TO_LINEAR) == 0:
		_root_2d_cache[tid] = tex
		_res_mutex.unlock()
		return tex
	var img: Image = tex.get_data()
	var res_tex: Texture = tex
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		if not img.has_mipmaps():
			img.generate_mipmaps()
		var it = ImageTexture.new()
		it.create_from_image(img, Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER)
		res_tex = it
	_root_2d_cache[tid] = res_tex
	_res_mutex.unlock()
	return res_tex
