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

signal completed(dir_found)
signal importing_file(file, files_imported, files_total)

enum {
	ASSET_AUDIO,
	ASSET_SCENE,
	ASSET_SKYBOX,
	ASSET_TABLE,
	ASSET_TEMPLATE,
	ASSET_TEXTURE
}

const ASSET_DIR_PREFIXES = [
	"{BASE_ASSET_DIR}",
	"{EXEC_DIR}/../Resources", # macOS workaround.
	"{DOWNLOADS}/TabletopClub",
	"{DOCUMENTS}/TabletopClub",
	"{DESKTOP}/TabletopClub"
]

const ASSET_PACK_SUBFOLDERS = {
	"boards": { "type": ASSET_SCENE, "scene": "" },
	"cards": { "type": ASSET_TEXTURE, "scene": "res://Pieces/Card.tscn" },
	"containers": { "type": ASSET_SCENE, "scene": "" },
	"dice/d4": { "type": ASSET_SCENE, "scene": "" },
	"dice/d6": { "type": ASSET_SCENE, "scene": "" },
	"dice/d8": { "type": ASSET_SCENE, "scene": "" },
	"dice/d10": { "type": ASSET_SCENE, "scene": "" },
	"dice/d12": { "type": ASSET_SCENE, "scene": "" },
	"dice/d20": { "type": ASSET_SCENE, "scene": "" },
	"games": { "type": ASSET_TABLE, "scene": "" },
	"music": { "type": ASSET_AUDIO, "scene": "" },
	"pieces": { "type": ASSET_SCENE, "scene": "" },
	"skyboxes": { "type": ASSET_SKYBOX, "scene": "" },
	"sounds": { "type": ASSET_AUDIO, "scene": "" },
	"speakers": { "type": ASSET_SCENE, "scene": "" },
	"tables": { "type": ASSET_SCENE, "scene": "" },
	"templates": { "type": ASSET_TEMPLATE, "scene": "" },
	"timers": { "type": ASSET_SCENE, "scene": "" },
	"tokens/cube": { "type": ASSET_TEXTURE, "scene": "res://Pieces/Tokens/Cube.tscn" },
	"tokens/cylinder": { "type": ASSET_TEXTURE, "scene": "res://Pieces/Tokens/Cylinder.tscn" }
}

const VALID_AUDIO_EXTENSIONS = ["mp3", "ogg", "wav"]
const VALID_SCENE_EXTENSIONS = ["dae", "glb", "gltf", "obj"]
const VALID_TABLE_EXTENSIONS = ["tc"]

# List taken from:
# https://docs.godotengine.org/en/3.2/getting_started/workflow/assets/importing_images.html
const VALID_TEXTURE_EXTENSIONS = ["bmp", "dds", "exr", "hdr", "jpeg", "jpg",
	"png", "tga", "svg", "svgz", "webp"]

# The list of extensions that require us to use the TabletopImporter.
const EXTENSIONS_TO_IMPORT = VALID_AUDIO_EXTENSIONS + VALID_SCENE_EXTENSIONS + VALID_TEXTURE_EXTENSIONS

const VALID_SUPPORT_EXTENSIONS = ["bin", "mtl", "txt"]
const VALID_EXTENSIONS = EXTENSIONS_TO_IMPORT + VALID_TABLE_EXTENSIONS + VALID_SUPPORT_EXTENSIONS

const SFX_AUDIO_STREAMS = {
	"generic": {
		"fast": preload("res://Sounds/Generic/GenericFastSounds.tres"),
		"slow": preload("res://Sounds/Generic/GenericSlowSounds.tres")
	},
	"glass": {
		"fast": preload("res://Sounds/Glass/GlassFastSounds.tres"),
		"slow": preload("res://Sounds/Glass/GlassSlowSounds.tres")
	},
	"glass_heavy": {
		"fast": preload("res://Sounds/GlassHeavy/GlassHeavyFastSounds.tres"),
		"slow": preload("res://Sounds/GlassHeavy/GlassHeavySlowSounds.tres")
	},
	"glass_light": {
		"fast": preload("res://Sounds/GlassLight/GlassLightFastSounds.tres"),
		"slow": preload("res://Sounds/GlassLight/GlassLightSlowSounds.tres")
	},
	"metal": {
		"fast": preload("res://Sounds/Metal/MetalFastSounds.tres"),
		"slow": preload("res://Sounds/Metal/MetalSlowSounds.tres")
	},
	"metal_heavy": {
		"fast": preload("res://Sounds/MetalHeavy/MetalHeavyFastSounds.tres"),
		"slow": preload("res://Sounds/MetalHeavy/MetalHeavySlowSounds.tres")
	},
	"metal_light": {
		"fast": preload("res://Sounds/MetalLight/MetalLightFastSounds.tres"),
		"slow": preload("res://Sounds/MetalLight/MetalLightSlowSounds.tres")
	},
	"soft": {
		"fast": preload("res://Sounds/Soft/SoftFastSounds.tres"),
		"slow": preload("res://Sounds/Soft/SoftSlowSounds.tres")
	},
	"soft_heavy": {
		"fast": preload("res://Sounds/SoftHeavy/SoftHeavyFastSounds.tres"),
		"slow": preload("res://Sounds/SoftHeavy/SoftHeavySlowSounds.tres")
	},
	"tin": {
		"fast": preload("res://Sounds/Tin/TinFastSounds.tres"),
		"slow": preload("res://Sounds/Tin/TinSlowSounds.tres")
	},
	"wood": {
		"fast": preload("res://Sounds/Wood/WoodFastSounds.tres"),
		"slow": preload("res://Sounds/Wood/WoodSlowSounds.tres")
	},
	"wood_heavy": {
		"fast": preload("res://Sounds/WoodHeavy/WoodHeavyFastSounds.tres"),
		"slow": preload("res://Sounds/WoodHeavy/WoodHeavySlowSounds.tres")
	},
	"wood_light": {
		"fast": preload("res://Sounds/WoodLight/WoodLightFastSounds.tres"),
		"slow": preload("res://Sounds/WoodLight/WoodLightSlowSounds.tres")
	}
}

# NOTE: All assets are stored in the database in a directory structure, where
# the first level is the pack name, and the second level is the type name (the
# subfolder within the asset pack). For example, an asset in the
# "TabletopClub/dice/d6" folder would be in _db["TabletopClub"]["dice/d6"].
var _db = {}
var _db_mutex = Mutex.new()

# A temporary copy of the AssetDB in the event that the host and client's assets
# differ from one another - in that event, the temporary database is used.
var _temp_db = {}

var _import_dir_found = false
var _import_file_path = ""
var _import_files_imported = 0
var _import_files_total = 0
var _import_mutex = Mutex.new()
var _import_send_signal = false
var _import_stop = false
var _import_thread = Thread.new()

var _import_err_dict: Dictionary = {}
var _import_err_source: String = ""
var _import_err_mutex = Mutex.new()

# Keep track of which locales we've translated to, so we don't re-parse them.
var _tr_locales = []

const ASSETDB_CACHE_VERSION = 3
const ASSETDB_CACHE_FILENAME = "_assetdb_cache_v2.dat"
const MAX_IMPORT_WORKERS = 8
const MAX_SCENE_IMPORT_WORKERS = 1
const PROGRESS_SIGNAL_INTERVAL_MSEC = 40

var _geo_load_mutex = Mutex.new()
var _svg_import_mutex = Mutex.new()
var _last_signal_msec = 0

# Clear the AssetDB.
func clear_db() -> void:
	_db_mutex.lock()
	_db.clear()
	_db_mutex.unlock()

# Clear the temporary AssetDB, and stop it from being used.
func clear_temp_db() -> void:
	_temp_db.clear()

# Get the list of asset directory paths the game will scan.
# Returns: The list of asset directory paths.
func get_asset_paths() -> Array:
	var out = []
	var exec_dir = OS.get_executable_path().get_base_dir()
	var downloads_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	var documents_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	var desktop_dir = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if downloads_dir.empty():
		downloads_dir = "."
	if documents_dir.empty():
		documents_dir = "."
	if desktop_dir.empty():
		desktop_dir = "."
	
	var args = OS.get_cmdline_args()
	var base_asset_dir_index = -1
	for index in range(args.size()):
		if args[index] == "--base-asset-dir":
			base_asset_dir_index = index
			break
	
	var base_asset_dir: String = "."
	if base_asset_dir_index >= 0:
		if base_asset_dir_index < args.size() - 1:
			var dir_path: String = args[base_asset_dir_index + 1]
			
			var dir_test = Directory.new()
			if dir_test.dir_exists(dir_path):
				dir_path = dir_path.trim_suffix("/")
				dir_path = dir_path.trim_suffix("\\")
				base_asset_dir = dir_path
			else:
				push_error("Directory '%s' does not exist!" % dir_path)
		else:
			push_error("No path given for --base-asset-dir!")
	
	for prefix in ASSET_DIR_PREFIXES:
		var path = prefix + "/assets"
		path = path.replace("{BASE_ASSET_DIR}", base_asset_dir)
		path = path.replace("{EXEC_DIR}", exec_dir)
		path = path.replace("{DOWNLOADS}", downloads_dir)
		path = path.replace("{DOCUMENTS}", documents_dir)
		path = path.replace("{DESKTOP}", desktop_dir)
		out.append(path)
	return out

# Get the asset database.
# Returns: The asset database.
func get_db() -> Dictionary:
	if _temp_db.empty():
		return _db
	else:
		return _temp_db

# Get the dictionary of import errors and warnings.
# Returns: The errors and warnings generated while importing assets.
func get_error_dict() -> Dictionary:
	_import_err_mutex.lock()
	var dict = _import_err_dict.duplicate(true)
	_import_err_mutex.unlock()
	
	return dict

# Check if the import thread is currently running.
# Returns: If the import thread is running.
func is_importing() -> bool:
	return _import_thread.is_alive()

# Parse translation config files in the assets directory for the given locale.
# NOTE: This must be run AFTER the assets have been imported.
# locale: The locale to parse the config files for.
func parse_translations(locale: String) -> void:
	if locale in _tr_locales:
		return
	
	if _import_thread.is_active():
		_import_thread.wait_to_finish()
	
	if _db.empty():
		return
	
	_tr_locales.append(locale)
	
	var catalog = _catalog_assets()
	for pack_name in catalog["packs"]:
		var pack_catalog = catalog["packs"][pack_name]
		var pack_path = pack_catalog["path"]
		for type in pack_catalog["types"]:
			var cfg_path = pack_path + "/" + type + "/" + "config.%s.cfg" % locale
			var file = File.new()
			if file.file_exists(cfg_path):
				var cfg_file = ConfigFile.new()
				var err = cfg_file.load(cfg_path)
				if err == OK:
					print("Loading translations: %s" % cfg_path)
					_parse_tr_file(pack_name, type, cfg_file, locale)
				else:
					push_error("Could not load '%s'! (error: %d)" % [cfg_path, err])

# Get a random asset from a pack's type directory.
# Returns: A random asset from the given type directory, empty if there are no
# assets to select from.
# pack: The asset pack to search.
# type: The type directory to search.
# default: If true, only assets with the property "default" = true are
# considered.
func random_asset(pack: String, type: String, default: bool = false) -> Dictionary:
	if _db.has(pack):
		if _db[pack].has(type):
			var array: Array = _db[pack][type]
			if default:
				var filtered = []
				for entry in array:
					if entry.has("default"):
						if entry["default"] == true:
							filtered.append(entry)
				array = filtered
			
			if not array.empty():
				randomize()
				return array[randi() % array.size()]
	
	return {}

# Search a pack's type directory for an asset with the given name.
# Returns: The asset's entry in the DB if it exists, empty otherwise.
# pack: The asset pack to search.
# type: The type directory to search.
# asset: The name of the asset to query.
func search_type(pack: String, type: String, asset: String) -> Dictionary:
	var db = get_db() # We may use the temporary DB here!
	if db.has(pack):
		if db[pack].has(type):
			# The array of assets should be sorted by name, so we can use
			# binary search!
			var array: Array = db[pack][type]
			var index = array.bsearch_custom(asset, self, "_search_assets")
			if index < array.size():
				if array[index]["name"] == asset:
					return array[index]
	
	return {}

# Search for an asset in the DB with it's path.
# Returns: The asset's entry in the DB if it exists, empty otherwise.
# path: The path of the asset.
func search_path(path: String) -> Dictionary:
	var pack_split = path.split("/", false, 1)
	if pack_split.size() != 2:
		push_error("Invalid path format: %s" % path)
		return {}
	
	var pack = pack_split[0]
	var asset_split = pack_split[1].rsplit("/", false, 1)
	if asset_split.size() != 2:
		push_error("Invalid path format: %s" % path)
		return {}
	
	var type = asset_split[0]
	var asset = asset_split[1]
	return search_type(pack, type, asset)

# Start the importing thread.
func start_importing() -> void:
	if _import_thread.is_active():
		_import_thread.wait_to_finish()
	
	_import_err_mutex.lock()
	_import_err_dict.clear()
	_import_err_source = ""
	_import_err_mutex.unlock()
	
	_import_mutex.lock()
	_import_stop = false
	_import_mutex.unlock()
	
	_import_thread.start(self, "_import_all")
	
	_tr_locales = []

# Temporarily add an entry to the AssetDB.
# pack: The pack the entry belongs to.
# type: The type of entry.
# entry: The entry to add in the type's array.
func temp_add_entry(pack: String, type: String, entry: Dictionary) -> void:
	if not _is_valid_entry(pack, type, entry):
		push_error("Cannot add entry to AssetDB, entry is invalid!")
		return
	
	if _temp_db.empty():
		_temp_db = _db.duplicate(true)
	
	if not _temp_db.has(pack):
		_temp_db[pack] = {}
	
	if not _temp_db[pack].has(type):
		_temp_db[pack][type] = []
	
	# Insert the entry in the type list, making sure the names of each entry are
	# still in order.
	var type_arr: Array = _temp_db[pack][type]
	var insert_index = type_arr.bsearch_custom(entry, self, "_order_assets")
	
	if insert_index < type_arr.size():
		if type_arr[insert_index]["name"] == entry["name"]:
			# Overwrite entries with the same name.
			type_arr[insert_index] = entry
			return
	
	type_arr.insert(insert_index, entry)

# Temporarily remove an entry from the AssetDB.
# pack: The pack the entry belongs to.
# type: The type of entry.
# index: The index of the entry in the type's array.
func temp_remove_entry(pack: String, type: String, index: int) -> void:
	if _db.empty():
		push_error("Attempted to remove an entry from the AssetDB while it is empty!")
		return
	
	if _temp_db.empty():
		_temp_db = _db.duplicate(true)
	
	if not _temp_db.has(pack):
		push_error("Temporary AssetDB does not contain pack %s!" % pack)
		return
	
	if not _temp_db[pack].has(type):
		push_error("Temporary AssetDB does not contain type %s/%s!" % [pack, type])
		return
	
	var arr_size = _temp_db[pack][type].size()
	if index < 0 or index >= arr_size:
		push_error("Invalid index to temporary AssetDB (index = %d, size = %d)" % [index, arr_size])
		return
	
	_temp_db[pack][type].remove(index)

func _ready():
	connect("tree_exiting", self, "_on_exiting_tree")

func _process(_delta):
	_import_mutex.lock()
	if _import_send_signal:
		if _import_file_path.empty():
			emit_signal("completed", _import_dir_found)
		else:
			emit_signal("importing_file", _import_file_path,
				_import_files_imported, _import_files_total)
		_import_send_signal = false
	_import_mutex.unlock()

# Import assets from all directories.
# _userdata: Ignored, required for it to be run by a thread.
func _import_all(_userdata) -> void:
	var t_all_start = OS.get_ticks_msec()
	var catalog = _catalog_assets()
	
	if _is_stop_requested():
		return
	
	# Step 1: Check pack versions and evaluate per-pack startup cache fingerprints.
	var pack_fps = {}
	var cached_packs = {}
	var any_cache_miss = false
	
	for pack in catalog["packs"]:
		if _is_stop_requested():
			return
		var pack_catalog = catalog["packs"][pack]
		var pack_path = pack_catalog["path"]
		_root_check_pack_version(pack, pack_path)
		
		var fp = _compute_pack_fingerprint(pack, pack_catalog)
		pack_fps[pack] = fp
		
		var cached_db = _try_load_pack_cache(pack, fp)
		if not cached_db.empty():
			cached_packs[pack] = cached_db
		else:
			any_cache_miss = true
	
	# Check if any previously imported pack directory was deleted from assets/.
	var has_removed_pack = _has_removed_user_pack(catalog)
	
	# Only scan/clean old assets when something actually changed or was removed.
	if any_cache_miss or has_removed_pack:
		_send_importing_file_signal(tr("Cleaning old files..."), 0, 1, true)
		_remove_old_assets(catalog)
	
	var files_imported_state = {
		"count": 0,
		"total": catalog["file_count"],
		"mutex": Mutex.new()
	}
	
	for pack in catalog["packs"]:
		if _is_stop_requested():
			return
		
		var pack_t0 = OS.get_ticks_msec()
		var pack_catalog = catalog["packs"][pack]
		var pack_path = pack_catalog["path"]
		
		# Fast path: unchanged pack loads directly from persistent cache!
		if cached_packs.has(pack):
			var pack_db: Dictionary = cached_packs[pack]
			_db_mutex.lock()
			_db[pack] = pack_db
			_db_mutex.unlock()
			
			# Ensure any multi-convex PieceCache files still exist (fast check).
			var cached_entries = 0
			for type in pack_db:
				var type_arr: Array = pack_db[type]
				cached_entries += type_arr.size()
				for entry in type_arr:
					if PieceCache.should_cache(entry):
						var ep: String = entry["entry_path"]
						var pc = PieceCache.new(ep, false)
						if not pc.exists():
							pc.cache()
						var tc = PieceCache.new(ep, true)
						if not tc.exists():
							tc.cache()
			
			files_imported_state["count"] += pack_catalog["file_count"]
			_send_importing_file_signal(pack_path, files_imported_state["count"],
				catalog["file_count"], true)
			print("Loaded pack '%s' from cache (%d entries in %d ms)." % [
				pack, cached_entries, OS.get_ticks_msec() - pack_t0])
			continue
		
		# Cold / modified pack: parallel import across worker threads!
		_import_err_mutex.lock()
		var err_count_before = _count_import_errors_unlocked()
		_import_err_mutex.unlock()
		
		# Clear any previous entries for this pack before re-importing.
		_db_mutex.lock()
		_db[pack] = {}
		_db_mutex.unlock()
		
		for type in pack_catalog["types"]:
			if _is_stop_requested():
				return
			
			var type_catalog = pack_catalog["types"][type]
			var type_path = pack_path + "/" + type
			
			_import_err_mutex.lock()
			_import_err_source = type_path
			_import_err_mutex.unlock()
			
			var config_file = ConfigFile.new()
			var new_config_md5 = ""
			
			if type_catalog["config_file"]:
				var config_file_path = type_path + "/config.cfg"
				var err = config_file.load(config_file_path)
				if err == OK:
					var md5_check = File.new()
					new_config_md5 = md5_check.get_md5(config_file_path)
				else:
					_log_error("Failed to load '%s' (error %d)!" % [config_file_path, err], type_path)
			
			var cfg_index = _build_config_index(config_file)
			
			var old_config_md5 = "?" # if .md5 file does not exist, will differ from new.
			var old_config_md5_file = File.new()
			
			var md5_file_path = "user://assets/%s/%s/config.cfg.md5" % [pack, type]
			if old_config_md5_file.file_exists(md5_file_path):
				var err = old_config_md5_file.open(md5_file_path, File.READ)
				if err == OK:
					old_config_md5 = old_config_md5_file.get_line()
					old_config_md5_file.close()
				else:
					_log_error("Failed to load '%s' (error %d)!" % [md5_file_path, err], type_path)
			
			var config_changed = (new_config_md5 != old_config_md5)
			if config_changed:
				var md5_dir = Directory.new()
				var md5_dir_path = md5_file_path.get_base_dir()
				if not md5_dir.dir_exists(md5_dir_path):
					var err = md5_dir.make_dir_recursive(md5_dir_path)
					if err != OK:
						_log_error("Failed to create directory at '%s'!" % md5_dir_path, type_path)
				
				var err = old_config_md5_file.open(md5_file_path, File.WRITE)
				if err == OK:
					old_config_md5_file.store_line(new_config_md5)
					old_config_md5_file.close()
				else:
					_log_error("Failed to load '%s' (error %d)!" % [md5_file_path, err], type_path)
			
			# Ensure destination folder exists once before spawning workers.
			var dst_dir_obj = _get_asset_dir(pack, type)
			var dst_dir_path = dst_dir_obj.get_current_dir()
			
			_import_type_parallel(pack, type, type_path, dst_dir_path, type_catalog,
				cfg_index, config_changed, files_imported_state)
			
			if _is_stop_requested():
				return
			
			_import_err_mutex.lock()
			_import_err_source = type_path
			_import_err_mutex.unlock()
			
			if type_catalog["config_file"]:
				_add_inheriting_assets(pack_path, pack, type, config_file)
			
			if type_catalog["stacks_file"]:
				var type_meta = ASSET_PACK_SUBFOLDERS[type]
				var asset_scene = type_meta["scene"]
				var is_stackable = false
				if not asset_scene.empty():
					var piece = load(asset_scene).instance()
					is_stackable = piece is StackablePiece
					piece.free()
				if is_stackable:
					var stacks_file_path = type_path + "/stacks.cfg"
					var stacks_config = ConfigFile.new()
					var err = stacks_config.load(stacks_file_path)
					if err == OK:
						_import_stack_config(pack, type, stacks_config)
					else:
						_log_error("Failed to load '%s' (error %d)!" % [stacks_file_path, err], type_path)
		
		# Save persistent pack cache if this pack imported cleanly with no errors.
		_import_err_mutex.lock()
		var err_count_after = _count_import_errors_unlocked()
		_import_err_mutex.unlock()
		
		var imported_entries = 0
		_db_mutex.lock()
		var pack_db_out = _db.get(pack, {})
		for t in pack_db_out:
			imported_entries += pack_db_out[t].size()
		if pack_db_out.empty():
			_db.erase(pack)
		_db_mutex.unlock()
		
		if err_count_after == err_count_before and not _is_stop_requested():
			_save_pack_cache(pack, pack_fps[pack], pack_db_out)
		
		print("Imported pack '%s' (%d entries in %d ms)." % [
			pack, imported_entries, OS.get_ticks_msec() - pack_t0])
	
	print("AssetDB import complete in %d ms (%d packs)." % [
		OS.get_ticks_msec() - t_all_start, catalog["packs"].size()])
	_send_completed_signal(catalog["asset_dir_exists"])

func _is_stop_requested() -> bool:
	_import_mutex.lock()
	var stop = _import_stop
	_import_mutex.unlock()
	return stop

func _count_import_errors_unlocked() -> int:
	var n = 0
	for k in _import_err_dict:
		n += _import_err_dict[k].size()
	return n

func _get_worker_count(job_count: int, max_workers: int = MAX_IMPORT_WORKERS) -> int:
	if job_count <= 2:
		return 1
	var cores = OS.get_processor_count()
	var target = int(clamp(cores - 2, 2, max_workers))
	return int(min(target, job_count))

func _has_removed_user_pack(catalog: Dictionary) -> bool:
	var d = Directory.new()
	if not d.dir_exists("user://assets"):
		return false
	if d.open("user://assets") != OK:
		return true
	d.list_dir_begin(true, true)
	var folder = d.get_next()
	while not folder.empty():
		if d.current_is_dir() and not catalog["packs"].has(folder):
			d.list_dir_end()
			return true
		folder = d.get_next()
	d.list_dir_end()
	return false

func _compute_pack_fingerprint(pack: String, pack_catalog: Dictionary) -> String:
	var parts = PoolStringArray()
	parts.append("v=%d" % ASSETDB_CACHE_VERSION)
	var app_ver = ""
	if ProjectSettings.has_setting("application/config/version"):
		app_ver = str(ProjectSettings.get_setting("application/config/version"))
	parts.append("app=%s" % app_ver)
	var pack_path: String = pack_catalog["path"]
	parts.append("pack=%s|path=%s" % [pack, pack_path])
	
	var f = File.new()
	var rv_path = pack_path + "/.root_pack_version"
	if f.file_exists(rv_path) and f.open(rv_path, File.READ) == OK:
		parts.append("rv=%s" % f.get_as_text().strip_edges())
		f.close()
	
	var type_keys = pack_catalog["types"].keys()
	type_keys.sort()
	for type in type_keys:
		var tc = pack_catalog["types"][type]
		var type_path = pack_path + "/" + type
		var cfg_sig = ""
		if tc["config_file"]:
			cfg_sig = f.get_md5(type_path + "/config.cfg")
		var stk_sig = ""
		if tc["stacks_file"]:
			stk_sig = f.get_md5(type_path + "/stacks.cfg")
		parts.append("T:%s|c=%s|s=%s" % [type, cfg_sig, stk_sig])
		
		var files_sorted = tc["files"].duplicate()
		files_sorted.sort()
		for fn in files_sorted:
			var mtime = f.get_modified_time(type_path + "/" + fn)
			parts.append("%s:%d" % [fn, mtime])
	
	return parts.join("\n").md5_text()

func _try_load_pack_cache(pack: String, expected_fp: String) -> Dictionary:
	var cache_path = "user://assets/%s/%s" % [pack, ASSETDB_CACHE_FILENAME]
	var f = File.new()
	if not f.file_exists(cache_path):
		return {}
	if f.open(cache_path, File.READ) != OK:
		return {}
	var data = f.get_var(false)
	f.close()
	if not (data is Dictionary):
		return {}
	if data.get("version", -1) != ASSETDB_CACHE_VERSION:
		return {}
	if data.get("fingerprint", "") != expected_fp:
		return {}
	var pack_db = data.get("db", null)
	if not (pack_db is Dictionary):
		return {}
	
	# Verify imported files & user://.import still exist (guards against manual .import wipes).
	var d = Directory.new()
	var checked_import = false
	for type in pack_db:
		var arr = pack_db[type]
		if not (arr is Array):
			return {}
		for entry in arr:
			if not (entry is Dictionary) or entry.has("entry_names"):
				continue
			var sample_path = ""
			if entry.has("texture_path") and entry["texture_path"] is String and not entry["texture_path"].empty():
				sample_path = entry["texture_path"]
			elif entry.has("scene_path") and entry["scene_path"] is String and entry["scene_path"].begins_with("user://"):
				sample_path = entry["scene_path"]
			elif entry.has("audio_path") and entry["audio_path"] is String and not entry["audio_path"].empty():
				sample_path = entry["audio_path"]
			if not sample_path.empty() and EXTENSIONS_TO_IMPORT.has(sample_path.get_extension()):
				if not f.file_exists(sample_path) or not f.file_exists(sample_path + ".import"):
					return {}
				if not checked_import:
					if not d.dir_exists("user://.import"):
						return {}
					checked_import = true
				break
	
	return pack_db

func _save_pack_cache(pack: String, fp: String, pack_db: Dictionary) -> void:
	var dir = Directory.new()
	var pack_user_dir = "user://assets/%s" % pack
	if not dir.dir_exists(pack_user_dir):
		dir.make_dir_recursive(pack_user_dir)
	var cache_path = "%s/%s" % [pack_user_dir, ASSETDB_CACHE_FILENAME]
	var f = File.new()
	if f.open(cache_path, File.WRITE) == OK:
		f.store_var({
			"version": ASSETDB_CACHE_VERSION,
			"fingerprint": fp,
			"db": pack_db
		}, false)
		f.close()

func _import_type_parallel(pack: String, type: String, type_path: String,
	dst_dir_path: String, type_catalog: Dictionary, cfg_index: Dictionary,
	config_changed: bool, progress_state: Dictionary) -> void:
	
	var phase1_files: Array = type_catalog["non_scene_files"]
	var phase2_files: Array = type_catalog["scene_files"]
	
	# For cards, pre-import unique back_face textures ONCE so workers never race
	# writing shared back faces or re-import the same back texture hundreds of times.
	var back_face_results = {}
	if type == "cards":
		var unique_backs = {}
		for fn in phase1_files:
			if _get_indexed_config_value(cfg_index, fn, "ignore", false, true, type_path + "/" + fn):
				continue
			var bp: String = _get_indexed_config_value(cfg_index, fn, "back_face", "", true, type_path + "/" + fn)
			if not bp.empty() and not ("/" in bp or "\\" in bp):
				unique_backs[bp] = true
		
		var back_list = unique_backs.keys()
		if not back_list.empty():
			var b_workers = _get_worker_count(back_list.size(), MAX_IMPORT_WORKERS)
			if b_workers <= 1:
				var imp = _make_worker_importer()
				for bp in back_list:
					if _is_stop_requested():
						return
					var b_from = type_path + "/" + bp
					var b_to = dst_dir_path + "/" + bp.get_file()
					back_face_results[bp] = _import_file(b_from, b_to, imp, b_from)
			else:
				var b_state = {
					"files": back_list,
					"idx": 0,
					"mutex": Mutex.new(),
					"results": back_face_results,
					"type_path": type_path,
					"dst_dir_path": dst_dir_path
				}
				var b_threads = []
				for _i in range(b_workers):
					var th = Thread.new()
					th.start(self, "_back_face_worker", b_state)
					b_threads.append(th)
				for th in b_threads:
					th.wait_to_finish()
	
	var collected_entries = []
	
	# Phase 1: Non-scene assets (textures, .mtl, .bin, .tc, audio, etc.)
	if not phase1_files.empty():
		var p1_results = _run_asset_batch(phase1_files, pack, type, type_path,
			dst_dir_path, cfg_index, config_changed, back_face_results,
			progress_state, MAX_IMPORT_WORKERS)
		collected_entries.append_array(p1_results)
	
	if _is_stop_requested():
		return
	
	# Phase 2: Scene assets (.obj, .gltf, .glb, .dae) after textures & .mtl are ready.
	if not phase2_files.empty():
		var p2_results = _run_asset_batch(phase2_files, pack, type, type_path,
			dst_dir_path, cfg_index, config_changed, back_face_results,
			progress_state, MAX_SCENE_IMPORT_WORKERS)
		collected_entries.append_array(p2_results)
	
	if _is_stop_requested():
		return
	
	# Merge all collected entries into _db[pack][type] and sort once (O(N log N)).
	if not collected_entries.empty():
		var cache_jobs = []
		_db_mutex.lock()
		if not _db.has(pack):
			_db[pack] = {}
		if not _db[pack].has(type):
			_db[pack][type] = []
		var type_arr: Array = _db[pack][type]
		var existing_names = {}
		for ex in type_arr:
			existing_names[ex["name"]] = true
		for item in collected_entries:
			var entry: Dictionary = item["entry"]
			var ename: String = entry["name"]
			if existing_names.has(ename):
				_log_error("Cannot add %s/%s/%s to AssetDB, already exists!" % [pack, type, ename], item["source"])
			else:
				existing_names[ename] = true
				type_arr.append(entry)
				if PieceCache.should_cache(entry):
					cache_jobs.append(item)
		type_arr.sort_custom(self, "_order_assets")
		_db_mutex.unlock()
		
		# Build multi-convex PieceCache sequentially now that _db[pack][type] is sorted.
		for item in cache_jobs:
			if _is_stop_requested():
				return
			var entry_path: String = item["entry"]["entry_path"]
			var change_detected: bool = item["changed"]
			var piece_cache = PieceCache.new(entry_path, false)
			if change_detected or (not piece_cache.exists()):
				piece_cache.cache()
			var thumbnail_cache = PieceCache.new(entry_path, true)
			if change_detected or (not thumbnail_cache.exists()):
				thumbnail_cache.cache()

func _make_worker_importer():
	if ClassDB.class_exists("TabletopImporter"):
		var inst = ClassDB.instance("TabletopImporter")
		if inst != null:
			return inst
	return Global.tabletop_importer

func _back_face_worker(state: Dictionary) -> void:
	var imp = _make_worker_importer()
	var files: Array = state["files"]
	var m: Mutex = state["mutex"]
	var type_path: String = state["type_path"]
	var dst_dir_path: String = state["dst_dir_path"]
	while true:
		if _is_stop_requested():
			return
		m.lock()
		var i: int = state["idx"]
		state["idx"] = i + 1
		m.unlock()
		if i >= files.size():
			break
		var bp: String = files[i]
		var b_from = type_path + "/" + bp
		var b_to = dst_dir_path + "/" + bp.get_file()
		var err = _import_file(b_from, b_to, imp, b_from)
		m.lock()
		state["results"][bp] = err
		m.unlock()

func _run_asset_batch(files: Array, pack: String, type: String, type_path: String,
	dst_dir_path: String, cfg_index: Dictionary, config_changed: bool,
	back_face_results: Dictionary, progress_state: Dictionary,
	max_workers: int) -> Array:
	
	var worker_count = _get_worker_count(files.size(), max_workers)
	var state = {
		"files": files,
		"idx": 0,
		"mutex": Mutex.new(),
		"pack": pack,
		"type": type,
		"type_path": type_path,
		"dst_dir_path": dst_dir_path,
		"cfg_index": cfg_index,
		"config_changed": config_changed,
		"back_face_results": back_face_results,
		"progress_state": progress_state,
		"results_by_worker": []
	}
	
	if worker_count <= 1:
		state["results_by_worker"].append([])
		_asset_batch_worker({"state": state, "slot": 0})
		return state["results_by_worker"][0]
	
	var threads = []
	for slot in range(worker_count):
		state["results_by_worker"].append([])
	for slot in range(worker_count):
		var th = Thread.new()
		th.start(self, "_asset_batch_worker", {"state": state, "slot": slot})
		threads.append(th)
	for th in threads:
		th.wait_to_finish()
	
	var merged = []
	for arr in state["results_by_worker"]:
		merged.append_array(arr)
	return merged

func _asset_batch_worker(arg: Dictionary) -> void:
	var state: Dictionary = arg["state"]
	var slot: int = arg["slot"]
	var local_out: Array = state["results_by_worker"][slot]
	var files: Array = state["files"]
	var m: Mutex = state["mutex"]
	var pack: String = state["pack"]
	var type: String = state["type"]
	var type_path: String = state["type_path"]
	var dst_dir_path: String = state["dst_dir_path"]
	var cfg_index: Dictionary = state["cfg_index"]
	var config_changed: bool = state["config_changed"]
	var back_face_results: Dictionary = state["back_face_results"]
	var progress_state: Dictionary = state["progress_state"]
	var prog_mutex: Mutex = progress_state["mutex"]
	var prog_total: int = progress_state["total"]
	
	var imp = _make_worker_importer()
	
	while true:
		if _is_stop_requested():
			return
		m.lock()
		var i: int = state["idx"]
		state["idx"] = i + 1
		m.unlock()
		if i >= files.size():
			break
		
		var file_name: String = files[i]
		var file_path = type_path + "/" + file_name
		
		var res = _import_asset_worker(file_path, dst_dir_path, pack, type,
			cfg_index, config_changed, back_face_results, imp)
		if res["err"] != OK:
			_log_error("Failed to import '%s' (error %d)!" % [file_path, res["err"]], file_path)
		elif res["has_entry"]:
			local_out.append({
				"entry": res["entry"],
				"changed": res["changed"],
				"source": file_path
			})
		
		prog_mutex.lock()
		progress_state["count"] += 1
		var done_count: int = progress_state["count"]
		prog_mutex.unlock()
		_send_importing_file_signal(file_path, done_count, prog_total, false)

# Add an asset entry to the database.
# pack: The name of the pack.
# type: The type of the asset.
# entry: The entry to add.
func _add_entry_to_db(pack: String, type: String, entry: Dictionary) -> void:
	var entry_path = "%s/%s/%s" % [pack, type, entry["name"]]
	entry["entry_path"] = entry_path
	
	if not _is_valid_entry(pack, type, entry):
		_log_error("Cannot add entry to AssetDB, entry is invalid!")
		return
	
	_db_mutex.lock()
	
	if not _db.has(pack):
		_db[pack] = {}
	
	if not _db[pack].has(type):
		_db[pack][type] = []
	
	var type_arr: Array = _db[pack][type]
	var index = type_arr.bsearch_custom(entry, self, "_order_assets")
	
	var is_duplicate = false
	if index < type_arr.size():
		if type_arr[index]["name"] == entry["name"]:
			is_duplicate = true
	
	if not is_duplicate:
		type_arr.insert(index, entry)
	else:
		_log_error("Cannot add %s/%s/%s to AssetDB, already exists!" % [pack, type, entry["name"]])
	
	_db_mutex.unlock()

# Add assets to the database that inherit properties from existing assets.
# pack_path: The path to the asset pack.
# pack_name: The name of the asset pack in the AssetDB. NOTE: This may differ
# from the directory name!
# type: The type of the assets to add.
func _add_inheriting_assets(pack_path: String, pack_name: String, type: String,
	preloaded_config: ConfigFile = null) -> void:
	var type_path = pack_path + "/" + type
	var config_file: ConfigFile = preloaded_config
	if config_file == null:
		var config_file_path = type_path + "/config.cfg"
		config_file = ConfigFile.new()
		if config_file.load(config_file_path) != OK:
			return
	
	var children = []
	var file = File.new()
	for section in config_file.get_sections():
		if not "*" in section:
			if not file.file_exists(type_path + "/" + section):
				var parent = config_file.get_value(section, "parent", "")
				if not parent.empty():
					var inherit = search_type(pack_name, type, parent)
					if not inherit.empty():
						var child = inherit.duplicate()
						child["name"] = section
						child["entry_path"] = "%s/%s/%s" % [pack_name, type, section]
						for key in config_file.get_section_keys(section):
							if child.has(key):
								child[key] = config_file.get_value(section, key)
								
								if key == "color":
									child[key] = Color(child[key])
									child[key].a = 1.0
								
								elif key == "face_values":
									for face_value in child[key]:
										var face_rot = child[key][face_value]
										child[key][face_value] = _precalculate_face_value_normal(face_rot)
						
						children.append(child)
					else:
						_log_error("Parent '%s' for object '%s' does not exist!" % [parent, section], type_path)
				else:
					_log_error("Unknown object '%s' has no 'parent' key!" % section, type_path)
	
	if not children.empty():
		for child in children:
			_add_entry_to_db(pack_name, type, child)

# A class holding useful information about geometry.
class GeometryMetadata:
	var box_max: Vector3
	var box_min: Vector3
	
	var vertex_count: int = 0
	var vertex_sum: Vector3 = Vector3.ZERO

# Calculate the geometry metadata of a custom 3D scene.
# Returns: The geometry metadata for the scene.
# scene: The scene to calculate the metadata from.
func _calculate_geometry_metadata(scene: Spatial) -> GeometryMetadata:
	return _calculate_geometry_metadata_recursive(scene, Transform.IDENTITY)

# A helper function for calculating the geometry metadata of a 3D scene.
# Returns: The geometry metadata for the sub-scene.
# scene: The scene to calculate the metadata from.
# transform: The transform of the scene up to this point.
func _calculate_geometry_metadata_recursive(scene: Spatial,
	transform: Transform) -> GeometryMetadata:
	
	var new_basis     = scene.transform.basis * transform.basis
	var new_origin    = scene.transform.origin + transform.origin
	var new_transform = Transform(new_basis, new_origin)
	
	var metadata: GeometryMetadata = GeometryMetadata.new()
	var set_box = true
	
	if scene is MeshInstance:
		var mesh: Mesh = scene.mesh
		for surface in range(mesh.get_surface_count()):
			var vert_arr: Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			metadata.vertex_count += vert_arr.size()
			
			for vertex in vert_arr:
				var adj_vertex: Vector3 = new_transform * vertex
				metadata.vertex_sum += adj_vertex
				
				if set_box:
					metadata.box_max = adj_vertex
					metadata.box_min = adj_vertex
					set_box = false
				else:
					metadata.box_max.x = max(metadata.box_max.x, adj_vertex.x)
					metadata.box_max.y = max(metadata.box_max.y, adj_vertex.y)
					metadata.box_max.z = max(metadata.box_max.z, adj_vertex.z)
					
					metadata.box_min.x = min(metadata.box_min.x, adj_vertex.x)
					metadata.box_min.y = min(metadata.box_min.y, adj_vertex.y)
					metadata.box_min.z = min(metadata.box_min.z, adj_vertex.z)
	
	for child in scene.get_children():
		if child is Spatial:
			var child_meta = _calculate_geometry_metadata_recursive(child, new_transform)
			if child_meta.vertex_count <= 0:
				continue
			
			metadata.vertex_count += child_meta.vertex_count
			metadata.vertex_sum += child_meta.vertex_sum
			
			if set_box:
				metadata.box_max = child_meta.box_max
				metadata.box_min = child_meta.box_min
				set_box = false
			else:
				metadata.box_max.x = max(metadata.box_max.x, child_meta.box_max.x)
				metadata.box_max.y = max(metadata.box_max.y, child_meta.box_max.y)
				metadata.box_max.z = max(metadata.box_max.z, child_meta.box_max.z)
				
				metadata.box_min.x = min(metadata.box_min.x, child_meta.box_min.x)
				metadata.box_min.y = min(metadata.box_min.y, child_meta.box_min.y)
				metadata.box_min.z = min(metadata.box_min.z, child_meta.box_min.z)
	
	return metadata

# Catalog all the assets from every asset directory.
# Returns: A catalog of all asset files.
func _catalog_assets() -> Dictionary:
	var dir = Directory.new()
	
	var scanned_asset_dirs = []
	var asset_dir_exists = false
	var file_count = 0
	var packs = {}
	for asset_dir in get_asset_paths():
		var err = dir.open(asset_dir)
		if err == OK:
			asset_dir_exists = true
			
			# Don't scan the same asset directory twice!
			if dir.get_current_dir() in scanned_asset_dirs:
				continue
			
			dir.list_dir_begin(true, true)
			
			var folder = dir.get_next()
			while folder:
				if dir.current_is_dir():
					var pack_path = dir.get_current_dir() + "/" + folder
					
					_import_err_mutex.lock()
					_import_err_source = pack_path
					_import_err_mutex.unlock()
					
					var pack_dir = Directory.new()
					err = pack_dir.open(pack_path)
					if err == OK:
						var pack_catalog = _catalog_pack_dir(pack_dir)
						var pack_name = folder
						
						if packs.has(pack_name):
							var new_pack = pack_name
							var i = 1
							while packs.has(new_pack):
								new_pack = "%s (%d)" % [pack_name, i]
								i += 1
							print("Pack %s already exists, renaming to %s." % [pack_name, new_pack])
							pack_name = new_pack
						
						packs[pack_name] = pack_catalog
						file_count += pack_catalog["file_count"]
					else:
						_log_error("Failed to open '%s' (error %d)!" % [pack_path, err])
				
				folder = dir.get_next()
			
			scanned_asset_dirs.append(dir.get_current_dir())
		elif err == ERR_INVALID_PARAMETER:
			# The folder doesn't exist.
			pass
		else:
			_log_error("Failed to open '%s' (error %d)!" % [asset_dir, err])
	
	return {
		"asset_dir_exists": asset_dir_exists,
		"packs": packs,
		"file_count": file_count
	}

# Catalog the assets in a pack directory.
# Returns: A catalog of the pack directory.
# pack_dir: The pack directory to catalog.
func _catalog_pack_dir(pack_dir: Directory) -> Dictionary:
	print("Scanning pack '%s'..." % pack_dir.get_current_dir())
	
	var file_count = 0
	var types = {}
	for type in ASSET_PACK_SUBFOLDERS:
		if pack_dir.dir_exists(type):
			var type_dir = Directory.new()
			var type_path = pack_dir.get_current_dir() + "/" + type
			var err = type_dir.open(type_path)
			if err == OK:
				var type_catalog = _catalog_type_dir(type_dir)
				types[type] = type_catalog
				file_count += type_catalog["file_count"]
			else:
				_log_error("Failed to open '%s' (error %d)!" % [type_path, err])
	
	return {
		"path": pack_dir.get_current_dir(),
		"types": types,
		"file_count": file_count
	}

# Catalog the assets in a type directory.
# Returns: A catalog of the type directory.
# type_dir: The type directory to catalog.
func _catalog_type_dir(type_dir: Directory) -> Dictionary:
	var config_file = type_dir.file_exists("config.cfg")
	var stacks_file = type_dir.file_exists("stacks.cfg")
	
	var non_scene_files = []
	var scene_files = []
	type_dir.list_dir_begin(true, true)
	
	var file = type_dir.get_next()
	while file:
		if not (file == "config.cfg" or file == "stacks.cfg"):
			var ext = file.get_extension()
			if VALID_EXTENSIONS.has(ext):
				# Make sure that scenes are imported last, since they can
				# depend on other files like textures and binary files.
				if VALID_SCENE_EXTENSIONS.has(ext):
					scene_files.append(file)
				else:
					non_scene_files.append(file)
		
		file = type_dir.get_next()
	type_dir.list_dir_end()
	
	var files = non_scene_files + scene_files
	return {
		"config_file": config_file,
		"stacks_file": stacks_file,
		"files": files,
		"non_scene_files": non_scene_files,
		"scene_files": scene_files,
		"file_count": files.size()
	}

# Get the directory of a pack's type in the user://assets directory.
# Returns: The directory as a Directory object.
# pack: The name of the pack.
# type_dir: The relative path from the pack directory.
func _get_asset_dir(pack: String, type_dir: String) -> Directory:
	var dir = Directory.new()
	var dir_error = dir.open("user://")
	
	if dir_error == OK:
		var path = "assets/" + pack + "/" + type_dir
		dir.make_dir_recursive(path)
		dir.change_dir(path)
	else:
		print("Cannot open user:// directory (error ", dir_error, ")")
	
	return dir

# Custom sorter class for _get_file_config_value
# Sorts by string length. Largest to smallest
class AssetDBSorter:
	static func sort_length(a: String, b: String):
		if a.length() > b.length():
			return true
		return false

	static func sort_wildcard_entry(a: Array, b: Array):
		if a[0] > b[0]:
			return true
		return false

# Pre-index a ConfigFile once per folder so per-file queries are O(1) instead of O(sections).
func _build_config_index(config: ConfigFile) -> Dictionary:
	var exact = {}
	var wildcards = []
	var star = {}
	for section in config.get_sections():
		var kv = {}
		for k in config.get_section_keys(section):
			kv[k] = config.get_value(section, k)
		if section == "*":
			star = kv
		else:
			var wf = section.begins_with("*")
			var we = section.ends_with("*")
			if not wf and not we and not ("*" in section):
				exact[section] = kv
			else:
				var term = section.replace("*", "")
				wildcards.append([section.length(), wf, we, term, kv])
	if wildcards.size() > 1:
		wildcards.sort_custom(AssetDBSorter, "sort_wildcard_entry")
	return {
		"exact": exact,
		"wildcards": wildcards,
		"star": star
	}

func _get_indexed_config_value(cfg_index: Dictionary, query: String, key: String,
	default, force_type: bool = true, err_source: String = ""):
	
	var value = default
	var found = false
	var exact_dict = cfg_index["exact"].get(query, null)
	var wildcards: Array = cfg_index["wildcards"]
	
	if wildcards.empty():
		if exact_dict != null and exact_dict.has(key):
			value = exact_dict[key]
			found = true
		elif cfg_index["star"].has(key):
			value = cfg_index["star"][key]
			found = true
	else:
		var qlen = query.length()
		var checked_exact = (exact_dict == null)
		for w in wildcards:
			var wlen: int = w[0]
			if not checked_exact and wlen <= qlen:
				checked_exact = true
				if exact_dict.has(key):
					value = exact_dict[key]
					found = true
					break
			var wf: bool = w[1]
			var we: bool = w[2]
			var term: String = w[3]
			if ((term == query) \
				or (wf and query.ends_with(term)) \
				or (we and query.begins_with(term)) \
				or (wf and we and term in query)):
				var kv: Dictionary = w[4]
				if kv.has(key):
					value = kv[key]
					found = true
					break
		if not found and not checked_exact:
			if exact_dict.has(key):
				value = exact_dict[key]
				found = true
		if not found and cfg_index["star"].has(key):
			value = cfg_index["star"][key]
			found = true
	
	if not force_type:
		return value
	
	var type_value = typeof(value)
	var type_default = typeof(default)
	
	if type_value == type_default:
		return value
	elif type_value == TYPE_INT and type_default == TYPE_REAL:
		return float(value)
	else:
		_log_error("Value of key %s for %s is incorrect type! (expected %d, got %d)" % [
				key, query, type_default, type_value], err_source)
		return default

# Get an asset's config value (kept for compatibility).
func _get_file_config_value(config: ConfigFile, query: String, key: String,
	default, force_type: bool = true):
	return _get_indexed_config_value(_build_config_index(config), query, key,
		default, force_type)

# Worker-safe asset import returning { "err": int, "has_entry": bool, "entry": Dictionary, "changed": bool }.
func _import_asset_worker(from: String, dst_dir_path: String, pack: String,
	type: String, cfg_index: Dictionary, config_changed: bool,
	back_face_results: Dictionary, importer) -> Dictionary:
	
	var file_name = from.get_file()
	var ignore: bool = _get_indexed_config_value(cfg_index, file_name, "ignore",
		false, true, from)
	
	if ignore:
		return {"err": OK, "has_entry": false, "entry": {}, "changed": false}
	
	var to = dst_dir_path + "/" + file_name
	var import_err = _import_file(from, to, importer, from)
	if not (import_err == OK or import_err == ERR_ALREADY_EXISTS):
		return {"err": import_err, "has_entry": false, "entry": {}, "changed": false}
	
	var type_meta = ASSET_PACK_SUBFOLDERS[type]
	var asset_scene = type_meta["scene"]
	var asset_type = type_meta["type"]
	
	var scale: Vector3
	if type == "cards":
		var scale_config = _get_indexed_config_value(cfg_index, file_name,
			"scale", Vector2.ONE, false, from)
		if typeof(scale_config) == TYPE_VECTOR2:
			scale = Vector3(scale_config.x, 1.0, scale_config.y)
		elif typeof(scale_config) == TYPE_VECTOR3:
			_log_warning("Scale for cards must be Vector2! Default height will be used instead.", from)
			scale = scale_config
			scale.y = 1.0
		else:
			_log_error("Scale for cards must be Vector2!", from)
			scale = Vector3.ONE
	else:
		scale = _get_indexed_config_value(cfg_index, file_name, "scale",
			Vector3.ONE, true, from)
	
	var entry = {}
	var to_ext = to.get_extension()
	if asset_type == ASSET_AUDIO:
		if VALID_AUDIO_EXTENSIONS.has(to_ext):
			entry = { "audio_path": to }
	elif asset_type == ASSET_SCENE:
		if VALID_SCENE_EXTENSIONS.has(to_ext):
			var collision_mode: int = _get_indexed_config_value(cfg_index,
				file_name, "collision_mode", PieceBuilder.COLLISION_CONVEX, true, from)
			
			if collision_mode < PieceBuilder.COLLISION_CONVEX or collision_mode > PieceBuilder.COLLISION_CONCAVE:
				_log_error("Collision mode is invalid!", from)
				collision_mode = PieceBuilder.COLLISION_CONVEX
			
			if type == "tables" and collision_mode == PieceBuilder.COLLISION_CONCAVE:
				_log_error("Tables do not support the concave collision mode!", from)
				collision_mode = PieceBuilder.COLLISION_CONVEX
			
			var com_adjust_str: String = _get_indexed_config_value(cfg_index,
				file_name, "com_adjust", "volume", true, from)
			var com_adjust: int = PieceBuilder.COM_ADJUST_VOLUME
			
			match com_adjust_str:
				"off":
					com_adjust = PieceBuilder.COM_ADJUST_OFF
				"volume":
					com_adjust = PieceBuilder.COM_ADJUST_VOLUME
				"geometry":
					com_adjust = PieceBuilder.COM_ADJUST_GEOMETRY
				_:
					_log_error("Value '%s' is invalid for property 'com_adjust'!" % com_adjust_str, from)
			
			var geo_file_path = to + ".box"
			var geo_file = File.new()
			var file_was_read = false
			
			var avg_point: Vector3 = Vector3.ZERO
			var bounding_box_min: Vector3 = Vector3.ZERO
			var bounding_box_max: Vector3 = Vector3.ZERO
			
			if import_err == ERR_ALREADY_EXISTS and geo_file.file_exists(geo_file_path):
				var err = geo_file.open(geo_file_path, File.READ)
				if err == OK:
					var data: Array = geo_file.get_var()
					geo_file.close()
					if data.size() == 3:
						avg_point = data[0]
						bounding_box_min = data[1]
						bounding_box_max = data[2]
						file_was_read = true
					else:
						_log_error("Geometry data in '%s' is not length 3!" % geo_file_path, from)
				else:
					_log_error("Failed to open '%s'! (error: %d)" % [geo_file_path, err], from)
			
			if not file_was_read:
				_geo_load_mutex.lock()
				var custom_scene = load(to).instance()
				var geo_data = _calculate_geometry_metadata(custom_scene)
				custom_scene.free()
				_geo_load_mutex.unlock()
				
				bounding_box_max = geo_data.box_max
				bounding_box_min = geo_data.box_min
				avg_point = (1.0 / geo_data.vertex_count) * geo_data.vertex_sum
				
				var err = geo_file.open(geo_file_path, File.WRITE)
				if err == OK:
					geo_file.store_var([ avg_point, bounding_box_min, bounding_box_max ])
					geo_file.close()
				else:
					_log_error("Failed to open '%s'! (error: %d)" % [geo_file_path, err], from)
			
			avg_point *= scale
			bounding_box_min *= scale
			bounding_box_max *= scale
			
			entry = {
				"avg_point": avg_point,
				"bounding_box": [ bounding_box_min, bounding_box_max ],
				"collision_mode": collision_mode,
				"com_adjust": com_adjust,
				"scene_path": to,
				"texture_path": null
			}
	elif asset_type == ASSET_SKYBOX:
		if VALID_TEXTURE_EXTENSIONS.has(to_ext):
			entry = { "texture_path": to }
	elif asset_type == ASSET_TABLE:
		if VALID_TABLE_EXTENSIONS.has(to_ext):
			entry = { "table_path": to }
	elif asset_type == ASSET_TEMPLATE:
		if to_ext == "txt" or VALID_TEXTURE_EXTENSIONS.has(to_ext):
			entry = { "template_path": to }
	elif asset_type == ASSET_TEXTURE:
		if asset_scene and VALID_TEXTURE_EXTENSIONS.has(to_ext):
			entry = { "scene_path": asset_scene, "texture_path": to }
	
	if entry.empty():
		return {"err": OK, "has_entry": false, "entry": {}, "changed": false}
	
	entry["name"] = _get_indexed_config_value(cfg_index, file_name, "name",
		to.get_basename().get_file(), true, from)
	entry["desc"] = _get_indexed_config_value(cfg_index, file_name, "desc", "", true, from)
	
	entry["author"] = _get_indexed_config_value(cfg_index, file_name, "author", "", true, from)
	entry["license"] = _get_indexed_config_value(cfg_index, file_name, "license", "", true, from)
	entry["modified_by"] = _get_indexed_config_value(cfg_index, file_name, "modified_by", "", true, from)
	entry["url"] = _get_indexed_config_value(cfg_index, file_name, "url", "", true, from)
	
	if type == "games":
		var check_file = File.new()
		for ext in VALID_TEXTURE_EXTENSIONS:
			var from_image_path = from.get_basename() + "." + ext
			if check_file.file_exists(from_image_path):
				var to_image_path = to.get_base_dir() + "/" + from_image_path.get_file()
				entry["texture_path"] = to_image_path
				break
	elif type == "music":
		entry["main_menu"] = _get_indexed_config_value(cfg_index, file_name,
			"main_menu", false, true, from)
	elif type == "skyboxes":
		var default: bool = _get_indexed_config_value(cfg_index, file_name,
			"default", false, true, from)
		var rotation: Vector3 = _get_indexed_config_value(cfg_index, file_name,
			"rotation", Vector3.ZERO, true, from)
		var strength: float = _get_indexed_config_value(cfg_index, file_name,
			"strength", 1.0, true, from)
		
		if strength < 0.0:
			_log_error("Skybox ambient light strength cannot be negative!", from)
			strength = 1.0
		
		entry["default"] = default
		entry["rotation"] = rotation
		entry["strength"] = strength
	elif type == "sounds":
		pass
	elif type == "tables":
		entry["color"] = Color.white
		entry["mass"] = 1.0
		entry["scale"] = Vector3.ONE
		
		var bounce: float = _get_indexed_config_value(cfg_index, file_name,
			"bounce", 0.5, true, from)
		
		if bounce < 0.0 or bounce > 1.0:
			_log_error("Table bounce value must be between 0.0 and 1.0!", from)
			bounce = 0.5
		
		var default: bool = _get_indexed_config_value(cfg_index, file_name,
			"default", false, true, from)
		var hands: Array = _get_indexed_config_value(cfg_index, file_name,
			"hands", [], true, from)
		
		if hands.empty():
			_log_warning("No hand positions have been configured!", from)
		else:
			for hand in hands:
				if hand is Dictionary:
					if hand.has("pos"):
						if not hand["pos"] is Vector3:
							_log_error("'pos' key in hand position is not a Vector3!", from)
					else:
						_log_error("Hand position missing 'pos' key!", from)
					
					if hand.has("dir"):
						if not (hand["dir"] is float or hand["dir"] is int):
							_log_error("'dir' key in hand position is not a number!", from)
					else:
						_log_error("Hand position missing 'dir' key!", from)
				else:
					_log_error("Hand position is not a dictionary!", from)
		
		var paint_plane: Vector2 = _get_indexed_config_value(cfg_index, file_name,
			"paint_plane", 100.0 * Vector2.ONE, true, from)
		
		if paint_plane.x <= 0.0 or paint_plane.y <= 0.0:
			_log_error("Paint plane size must be positive!", from)
			paint_plane = 100.0 * Vector2.ONE
		
		entry["bounce"] = bounce
		entry["default"] = default
		entry["hands"] = hands
		entry["paint_plane"] = paint_plane
	elif type == "templates":
		var textbox_dict: Dictionary = _get_indexed_config_value(cfg_index,
			file_name, "textboxes", {}, true, from)
		
		for textbox_id in textbox_dict:
			var entry_dict = textbox_dict[textbox_id]
			if entry_dict is Dictionary:
				if not entry_dict.has("x"):
					entry_dict["x"] = 0
				if not entry_dict.has("y"):
					entry_dict["y"] = 0
				if not entry_dict.has("w"):
					entry_dict["w"] = 300
				if not entry_dict.has("h"):
					entry_dict["h"] = 60
				if not entry_dict.has("rot"):
					entry_dict["rot"] = 0.0
				if not entry_dict.has("text"):
					entry_dict["text"] = ""
				if not entry_dict.has("lines"):
					entry_dict["lines"] = 1
		
		entry["textboxes"] = textbox_dict
	else: # Objects.
		var color_str: String = _get_indexed_config_value(cfg_index, file_name,
			"color", "#ffffff", true, from)
		
		var color = Color(color_str)
		color.a = 1.0
		
		var mass: float = 10.0 * _get_indexed_config_value(cfg_index, file_name,
			"mass", 1.0, true, from)
		
		if mass < 0.0:
			_log_error("Mass cannot be negative!", from)
			mass = 10.0
		
		var sfx: String = _get_indexed_config_value(cfg_index, file_name, "sfx", "", true, from)
		if not sfx.empty():
			if not sfx in SFX_AUDIO_STREAMS:
				_log_error("SFX value does not match any existing preset!", from)
				sfx = ""
		if sfx.empty():
			if not (type == "cards" or type.begins_with("dice") or type.begins_with("tokens")):
				sfx = "generic"
		
		entry["color"] = color
		entry["mass"] = mass
		entry["scale"] = scale
		entry["sfx"] = sfx
		
		entry["main_menu"] = _get_indexed_config_value(cfg_index, file_name,
			"main_menu", false, true, from)
		
		if type == "boards":
			entry["auto_zoom"] = _get_indexed_config_value(cfg_index, file_name,
				"auto_zoom", false, true, from)
		
		elif type == "cards":
			entry["auto_zoom_back"] = _get_indexed_config_value(cfg_index, file_name,
				"auto_zoom_back", false, true, from)
			entry["large_zoom"] = _get_indexed_config_value(cfg_index, file_name,
				"large_zoom", false, true, from)
			var back_path: String = _get_indexed_config_value(cfg_index,
				file_name, "back_face", "", true, from)
			
			if not back_path.empty():
				if "/" in back_path or "\\" in back_path:
					_log_error("'%s' is invalid - back_face cannot point to another folder!" % back_path, from)
				else:
					var full_back_path = from.get_base_dir() + "/" + back_path
					var back_to = dst_dir_path + "/" + back_path.get_file()
					var back_err: int
					if back_face_results.has(back_path):
						back_err = back_face_results[back_path]
					else:
						back_err = _import_file(full_back_path, back_to, importer, from)
					
					if back_err == OK or back_err == ERR_ALREADY_EXISTS:
						entry["texture_path_1"] = back_to
					else:
						_log_error("Failed to import '%s' (error %d)!" % [full_back_path, back_err], from)
			else:
				entry["texture_path_1"] = ""
		
		elif type.begins_with("containers"):
			entry["shakable"] = _get_indexed_config_value(cfg_index, file_name,
				"shakable", false, true, from)
			entry["unlimited"] = _get_indexed_config_value(cfg_index, file_name,
				"unlimited", false, true, from)
			entry["single_type"] = _get_indexed_config_value(cfg_index, file_name,
				"single_type", false, true, from)
			entry["accept_prefix"] = _get_indexed_config_value(cfg_index, file_name,
				"accept_prefix", "", true, from)
			entry["count_label"] = _get_indexed_config_value(cfg_index, file_name,
				"count_label", "", true, from)
		
		elif type == "pieces":
			entry["box_collider"] = _get_indexed_config_value(cfg_index, file_name,
				"box_collider", false, true, from)
			entry["standable"] = _get_indexed_config_value(cfg_index, file_name,
				"standable", false, true, from)
		
		elif type.begins_with("dice"):
			var num_faces = 0
			if type.ends_with("d4"):
				num_faces = 4
			elif type.ends_with("d6"):
				num_faces = 6
			elif type.ends_with("d8"):
				num_faces = 8
			elif type.ends_with("d10"):
				num_faces = 10
			elif type.ends_with("d12"):
				num_faces = 12
			elif type.ends_with("d20"):
				num_faces = 20
			
			var face_values: Dictionary = _get_indexed_config_value(cfg_index,
				file_name, "face_values", {}, true, from)
			var face_values_entry := {}
			var num_normals := 0
			
			if not face_values.empty():
				for key in face_values:
					var value = face_values[key]
					var fv_angle: Vector2
					var fv_value: String
					if key is Vector2:
						if not ((value == null) or value is int or value is float or value is String):
							_log_error("New-style value in face_values entry is not a number, string, or null! (%s)" % str(key), from)
							return {"err": ERR_INVALID_DATA, "has_entry": false, "entry": {}, "changed": false}
						fv_angle = key
						fv_value = str(value)
					else:
						if not (key is int or key is float):
							_log_error("Old-style key in face_values entry is not a number! (%s)" % str(key), from)
							return {"err": ERR_INVALID_DATA, "has_entry": false, "entry": {}, "changed": false}
						if not value is Vector2:
							_log_error("Old-style value in face_values entry is not a Vector2! (%s)" % str(key), from)
							return {"err": ERR_INVALID_DATA, "has_entry": false, "entry": {}, "changed": false}
						fv_value = str(key)
						fv_angle = value
					
					if not fv_value in face_values_entry:
						face_values_entry[fv_value] = []
					face_values_entry[fv_value].append(_precalculate_face_value_normal(fv_angle))
					num_normals += 1
			
			entry["face_values"] = face_values_entry
			
			if num_normals != num_faces:
				_log_warning("face_values describes less normals (%d) than the dice should have faces (%d)" % [num_normals, num_faces], from)
		
		if type == "cards" or type.begins_with("tokens"):
			var value = _get_indexed_config_value(cfg_index, file_name, "value",
				Reference.new(), false, from)
			var suit = _get_indexed_config_value(cfg_index, file_name, "suit",
				Reference.new(), false, from)
			
			if value is Reference:
				value = null
			elif not (value is int or value is float or value is String):
				_log_error("Value must be a number or a string!", from)
				return {"err": ERR_INVALID_DATA, "has_entry": false, "entry": {}, "changed": false}
			
			if suit is Reference:
				suit = null
			elif not (suit is int or suit is float or suit is String):
				_log_error("Suit must be a number or a string!", from)
				return {"err": ERR_INVALID_DATA, "has_entry": false, "entry": {}, "changed": false}
			
			entry["value"] = value
			entry["suit"] = suit
	
	var entry_path = "%s/%s/%s" % [pack, type, entry["name"]]
	entry["entry_path"] = entry_path
	if not _is_valid_entry(pack, type, entry):
		_log_error("Cannot add entry to AssetDB, entry is invalid!", from)
		return {"err": OK, "has_entry": false, "entry": {}, "changed": false}
	
	var change_detected = (import_err != ERR_ALREADY_EXISTS or config_changed)
	return {"err": OK, "has_entry": true, "entry": entry, "changed": change_detected}

# Import a generic file (thread-safe when passed a per-worker TabletopImporter).
func _import_file(from: String, to: String, importer = null, err_source: String = "") -> int:
	var imp = importer if importer != null else Global.tabletop_importer
	if imp == null:
		return ERR_UNAVAILABLE
	
	var force_copy = true
	var src_file = File.new()
	if src_file.file_exists(to + ".src"):
		var err = src_file.open(to + ".src", File.READ)
		if err == OK:
			var src = src_file.get_line()
			src_file.close()
			if src == from:
				force_copy = false
		else:
			_log_error("Failed to open %s (error %d)" % [to + ".src", err], err_source)
	
	var from_ext = from.get_extension().to_lower()
	var needs_import = EXTENSIONS_TO_IMPORT.has(from_ext)
	var copy_err = imp.copy_file(from, to, force_copy)
	
	if copy_err:
		# Self-heal files from an interrupted/crashed previous import where the source
		# was copied (and .src written) before imp.import(to) finished writing .import.
		if copy_err == ERR_ALREADY_EXISTS and needs_import and not src_file.file_exists(to + ".import"):
			pass
		else:
			return copy_err
	else:
		if force_copy:
			var err = src_file.open(to + ".src", File.WRITE)
			if err == OK:
				src_file.store_line(from)
				src_file.close()
			else:
				_log_error("Failed to open %s (error %d)" % [to + ".src", err], err_source)
		
		var to_ext = to.get_extension()
		if to_ext == "obj":
			var obj_file = File.new()
			var open_err = obj_file.open(to, File.READ)
			if open_err == OK:
				var obj_contents = obj_file.get_as_text()
				obj_file.close()
				
				obj_contents = obj_contents.replace("mtllib ", "mtllib " + to.get_base_dir() + "/")
				
				open_err = obj_file.open(to, File.WRITE)
				if open_err == OK:
					obj_file.store_string(obj_contents)
					obj_file.close()
				else:
					_log_error("Could not write to file at '%s'." % to, err_source)
			else:
				_log_error("Could not read file at '%s'." % to, err_source)
		
		elif to_ext == "mtl":
			var mtl_file = File.new()
			var open_err = mtl_file.open(to, File.READ)
			if open_err == OK:
				var mtl_contents = mtl_file.get_as_text()
				mtl_file.close()
				
				mtl_contents = mtl_contents.replace("Ka ", "#Ka ")
				
				open_err = mtl_file.open(to, File.WRITE)
				if open_err == OK:
					mtl_file.store_string(mtl_contents)
					mtl_file.close()
				else:
					_log_error("Could not write to file at '%s'." % to, err_source)
			else:
				_log_error("Could not read file at '%s'." % to, err_source)
	
	if needs_import:
		# Godot 3's ImageLoaderSVG (nanosvg) deadlocks if rasterized concurrently across threads
		# during a cold import (e.g. TabletopClub's 28 Domino *.svg files). Serialize SVG & scene imports.
		if from_ext == "svg" or from_ext == "svgz" or VALID_SCENE_EXTENSIONS.has(from_ext):
			_svg_import_mutex.lock()
			var ser_err = imp.import(to)
			_svg_import_mutex.unlock()
			return ser_err
		return imp.import(to)
	else:
		return OK

# Import a stack configuration file.
# pack: The name of the pack.
# type: The type of the assets.
# stack_config: The stack config file.
func _import_stack_config(pack: String, type: String, stack_config: ConfigFile) -> void:
	var stack_entries = []
	for stack_name in stack_config.get_sections():
		var desc = stack_config.get_value(stack_name, "desc", "")
		var items = stack_config.get_value(stack_name, "items")
		
		if items != null:
			if items is Array:
				# The only unknown at this point is the scale of one of the
				# objects - which should also be the same for all of them.
				var scale = null
				
				var entry_names = []
				for item in items:
					var entry = search_type(pack, type, item)
					if not entry.empty():
						if scale == null:
							scale = entry["scale"]
						else:
							if entry["scale"] != scale:
								_log_error("'%s' has inconsistent scale in stack '%s'!" % [item, stack_name])
								continue
						entry_names.append(item)
					else:
						_log_error("Item '%s' in stack '%s' does not exist!" % [item, stack_name])
				
				if scale != null:
					var type_meta = ASSET_PACK_SUBFOLDERS[type]
					var type_scene = type_meta["scene"]
					
					var stack_entry = {
						"desc": desc,
						"entry_names": entry_names,
						"name": stack_name,
						"scene_path": type_scene
					}
					
					# For us to read the DB efficiently it needs to be kept in
					# order, so add all of the stacks after we're done.
					stack_entries.append(stack_entry)
				else:
					_log_error("Could not determine the scale of stack '%s'!" % stack_name)
			else:
				_log_error("Items property of '%s' is not an array!" % stack_name)
		else:
			_log_error("'%s' has no 'items' property!" % stack_name)
	
	if not stack_entries.empty():
		for stack_entry in stack_entries:
			_add_entry_to_db(pack, type, stack_entry)

# Check if the given piece entry is valid, given the pack and type. Throws an
# error if it is not valid.
# Returns: If the piece entry is valid.
# pack: The asset pack containing the entry.
# type: The type of entry.
# entry: The entry to check.
func _is_valid_entry(pack: String, type: String, entry: Dictionary) -> bool:
	if not type in ASSET_PACK_SUBFOLDERS:
		_log_error("Type %s is invalid!" % type)
		return false
	
	var asset_type: int     = ASSET_PACK_SUBFOLDERS[type]["type"]
	var asset_scene: String = ASSET_PACK_SUBFOLDERS[type]["scene"]
	
	# Figure out based on the type which keys should be in the entry - we'll
	# check later if all of the keys were in here.
	var expected_keys = ["desc", "entry_path", "name"]
	
	if entry.has("entry_names"): # A stack entry.
		expected_keys.append_array(["entry_names", "scene_path"])
	else:
		expected_keys.append_array(["author", "license", "modified_by", "url"])
		
		if asset_type == ASSET_AUDIO:
			expected_keys.append("audio_path")
			if type == "music":
				expected_keys.append("main_menu")
		
		elif asset_type == ASSET_SKYBOX:
			expected_keys.append_array(["default", "rotation", "strength",
				"texture_path"])
		
		elif asset_type == ASSET_TABLE:
			expected_keys.append_array(["table_path", "texture_path"])
		
		elif asset_type == ASSET_TEMPLATE:
			expected_keys.append_array(["template_path", "textboxes"])
		
		else: # Objects.
			expected_keys.append_array(["color", "mass", "scale", "scene_path",
				"texture_path"])
			
			if asset_type == ASSET_SCENE:
				expected_keys.append_array(["avg_point", "bounding_box",
					"collision_mode", "com_adjust"])
			
			if type == "tables":
				expected_keys.append_array(["bounce", "default", "hands",
					"paint_plane"])
			else:
				expected_keys.append_array(["main_menu", "sfx"])
				
				if type == "boards":
					expected_keys.append("auto_zoom")
				elif type == "cards":
					expected_keys.append_array(["auto_zoom_back", "large_zoom", "texture_path_1"])
				elif type == "containers":
					expected_keys.append_array(["accept_prefix", "count_label",
						"shakable", "single_type", "unlimited"])
				elif type == "pieces":
					expected_keys.append_array(["box_collider", "standable"])
				elif type.begins_with("dice"):
					expected_keys.append("face_values")
				
				if type == "cards" or type.begins_with("tokens"):
					expected_keys.append_array(["suit", "value"])
	
	expected_keys.sort()
	var entry_keys = entry.keys()
	entry_keys.sort()
	
	if entry_keys.hash() != expected_keys.hash():
		for key in expected_keys:
			if not key in entry_keys:
				_log_error("Key '%s' not found in entry!" % key)
		for key in entry_keys:
			if not key in expected_keys:
				_log_error("Key '%s' was not expected!" % key)
		return false
	
	for key in entry:
		# Very unlikely to ever be the case, but just in case!
		if typeof(key) != TYPE_STRING:
			_log_error("Key in entry is not a string!")
			return false
		
		var value = entry[key]
		
		match key:
			"accept_prefix":
				if typeof(value) != TYPE_STRING:
					_log_error("'accept_prefix' in entry is not a string!")
					return false
			"auto_zoom":
				if typeof(value) != TYPE_BOOL:
					_log_error("'auto_zoom' in entry is not a boolean!")
					return false
			"auto_zoom_back":
				if typeof(value) != TYPE_BOOL:
					_log_error("'auto_zoom_back' in entry is not a boolean!")
					return false
			"box_collider":
				if typeof(value) != TYPE_BOOL:
					_log_error("'box_collider' in entry is not a boolean!")
					return false
			"count_label":
				if typeof(value) != TYPE_STRING:
					_log_error("'count_label' in entry is not a string!")
					return false
			"large_zoom":
				if typeof(value) != TYPE_BOOL:
					_log_error("'large_zoom' in entry is not a boolean!")
					return false
			"single_type":
				if typeof(value) != TYPE_BOOL:
					_log_error("'single_type' in entry is not a boolean!")
					return false
			"standable":
				if typeof(value) != TYPE_BOOL:
					_log_error("'standable' in entry is not a boolean!")
					return false
			"unlimited":
				if typeof(value) != TYPE_BOOL:
					_log_error("'unlimited' in entry is not a boolean!")
					return false
			"audio_path":
				if typeof(value) != TYPE_STRING:
					_log_error("'audio_path' in entry is not a string!")
					return false
				
				if not _is_valid_path(value, VALID_AUDIO_EXTENSIONS):
					_log_error("'audio_path' in entry is not a valid path!")
					return false
			"author":
				if typeof(value) != TYPE_STRING:
					_log_error("'author' in entry is not a string!")
					return false
			"avg_point":
				if typeof(value) != TYPE_VECTOR3:
					_log_error("'avg_point' in entry is not a Vector3!")
					return false
			"bounce":
				if typeof(value) != TYPE_REAL:
					_log_error("'bounce' in entry is not a float!")
					return false
				
				if value < 0.0 or value > 1.0:
					_log_error("'bounce' in entry must be between 0.0 and 1.0!")
					return false
			"bounding_box":
				if typeof(value) != TYPE_ARRAY:
					_log_error("'bounding_box' in entry is not an array!")
					return false
				
				if value.size() != 2:
					_log_error("'bounding_box' array in entry is not of size 2!")
					return false
				
				if typeof(value[0]) != TYPE_VECTOR3:
					_log_error("First element of 'bounding_box' in entry is not a Vector3!")
					return false
				
				if typeof(value[1]) != TYPE_VECTOR3:
					_log_error("Second element of 'bounding_box' in entry is not a Vector3!")
					return false
				
				if (value[1] - value[0]).sign() != Vector3.ONE:
					_log_error("'bounding_box' in entry is invalid!")
					return false
			"collision_mode":
				if typeof(value) != TYPE_INT:
					_log_error("'collision_mode' in entry is not an integer!")
					return false
				
				if value < PieceBuilder.COLLISION_CONVEX or value > PieceBuilder.COLLISION_CONCAVE:
					_log_error("'collision_mode' in entry is invalid!")
					return false
				
				if type == "tables" and value == PieceBuilder.COLLISION_CONCAVE:
					_log_error("'collision_mode' in entry is concave, but entry is for a table!")
					return false
			"com_adjust":
				if typeof(value) != TYPE_INT:
					_log_error("'com_adjust' in entry is not an integer!")
					return false
				
				if value < PieceBuilder.COM_ADJUST_OFF or value > PieceBuilder.COM_ADJUST_GEOMETRY:
					_log_error("'com_adjust' in entry is invalid!")
					return false
			"color":
				if typeof(value) != TYPE_COLOR:
					_log_error("'color' in entry is not a color!")
					return false
			
				if value.a != 1.0:
					_log_error("'color' in entry cannot be transparent!")
					return false
			"default":
				if typeof(value) != TYPE_BOOL:
					_log_error("'default' in entry is not a boolean!")
					return false
			"desc":
				if typeof(value) != TYPE_STRING:
					_log_error("'desc' in entry is not a string!")
					return false
			"entry_names":
				if typeof(value) != TYPE_ARRAY:
					_log_error("'entry_names' in entry is not an array!")
					return false
				
				if value.size() < 2:
					_log_error("'entry_names' in entry must have at least two items!")
					return false
				
				for element in value:
					if typeof(element) != TYPE_STRING:
						_log_error("'entry_names' element in entry is not a string!")
						return false
					
					var db = get_db()
					if not db.has(pack):
						_log_error("Pack '%s' does not exist in the AssetDB!" % pack)
						return false
					if not db[pack].has(type):
						_log_error("Type '%s/%s' does not exist in the AssetDB!" % [pack, type])
						return false
					
					var type_arr: Array = db[pack][type]
					# TODO: Re-work _sort_assets function?
					var element_index = type_arr.bsearch_custom({"name": element}, self, "_order_assets")
					var element_valid = false
					if element_index < type_arr.size():
						if type_arr[element_index]["name"] == element:
							element_valid = true
					
					if not element_valid:
						_log_error("Element '%s' in stack entry was not found in '%s/%s'!" % [element, pack, type])
			"entry_path":
				if typeof(value) != TYPE_STRING:
					_log_error("'entry_path' in entry is not a string!")
					return false
				# We'll check if it's the value we expect later!
			"face_values":
				if typeof(value) != TYPE_DICTIONARY:
					_log_error("'face_values' in entry is not a dictionary!")
					return false
				
				for element_key in value:
					if typeof(element_key) != TYPE_STRING:
						_log_error("'face_values' key in entry is not a string!")
						return false
					
					var element_value = value[element_key]
					if typeof(element_value) != TYPE_ARRAY:
						_log_error("'face_values' value in entry is not an Array!")
						return false
					
					if len(element_value) == 0:
						_log_error("'face_values' value in entry is empty!")
						return false
					
					for normal in element_value:
						if typeof(normal) != TYPE_VECTOR3:
							_log_error("'face_values' sub-value in entry is not a Vector3!")
							return false
						
						if not is_equal_approx(normal.length_squared(), 1.0):
							_log_error("'face_values' vector in entry is not unit length!")
							return false
			"hands":
				if typeof(value) != TYPE_ARRAY:
					_log_error("'hands' in entry is not an array!")
					return false
				
				for element in value:
					if typeof(element) != TYPE_DICTIONARY:
						_log_error("'hands' element is not a dictionary!")
						return false
					
					if element.size() != 2:
						_log_error("'hands' element must be size 2 (is %d)!" % [element.size()])
						return false
					
					if not element.has("pos"):
						_log_error("'hands' does not contain 'pos' key!")
						return false
					
					if not element.has("dir"):
						_log_error("'hands' does not contain 'dir' key!")
						return false
					
					var pos = element["pos"]
					if typeof(pos) != TYPE_VECTOR3:
						_log_error("'pos' element in 'hands' is not a Vector3!")
						return false
					
					var dir = element["dir"]
					if not (typeof(dir) == TYPE_INT or typeof(dir) == TYPE_REAL):
						_log_error("'dir' element in 'hands' is not a number!")
						return false
			"license":
				if typeof(value) != TYPE_STRING:
					_log_error("'license' in entry is not a string!")
					return false
			"main_menu":
				if typeof(value) != TYPE_BOOL:
					_log_error("'main_menu' in entry is not a boolean!")
					return false
			"mass":
				if not (typeof(value) == TYPE_INT or typeof(value) == TYPE_REAL):
					_log_error("'mass' in entry is not a number!")
					return false
				
				if value <= 0:
					_log_error("'mass' in entry cannot be negative or zero!")
					return false
			"modified_by":
				if typeof(value) != TYPE_STRING:
					_log_error("'modified_by' in entry is not a string!")
					return false
			"name":
				if typeof(value) != TYPE_STRING:
					_log_error("'name' in entry is not a string!")
					return false
				
				if value.empty():
					_log_error("'name' in entry is empty!")
					return false
				
				if not value.is_valid_filename():
					_log_error("'name' in entry is not a valid name!")
					return false
			"paint_plane":
				if typeof(value) != TYPE_VECTOR2:
					_log_error("'paint_plane' is not a Vector2!")
					return false
				
				if value.sign() != Vector2.ONE:
					_log_error("'paint_plane' elements cannot be negative!")
					return false
			"rotation":
				if typeof(value) != TYPE_VECTOR3:
					_log_error("'rotation' in entry is not a Vector3!")
					return false
			"scale":
				if typeof(value) != TYPE_VECTOR3:
					_log_error("'scale' in entry is not a Vector3!")
					return false
				
				if value.sign() != Vector3.ONE:
					_log_error("'scale' element in entry cannot be negative!")
					return false
			"scene_path":
				if typeof(value) != TYPE_STRING:
					_log_error("'scene_path' in entry is not a string!")
					return false
				
				if asset_type == ASSET_TEXTURE:
					if value != asset_scene:
						_log_error("'scene_path' value in entry is not expected value!")
						return false
				else:
					if not _is_valid_path(value, VALID_SCENE_EXTENSIONS):
						_log_error("'scene_path' in entry is not a valid path!")
						return false
			"sfx":
				if typeof(value) != TYPE_STRING:
					_log_error("'sfx' in entry is not a string!")
					return false
				
				if type == "cards" or type.begins_with("dice") or type.begins_with("tokens"):
					if not value.empty():
						_log_error("'sfx' value in entry should be empty!")
						return false
				else:
					if not value in SFX_AUDIO_STREAMS:
						_log_error("'sfx' value in entry does not match any preset!")
						return false
			"shakable":
				if typeof(value) != TYPE_BOOL:
					_log_error("'shakable' in entry is not a boolean!")
					return false
			"strength":
				if not (typeof(value) == TYPE_INT or typeof(value) == TYPE_REAL):
					_log_error("'strength' in entry is not a number!")
					return false
				
				if value < 0.0:
					_log_error("'strength' in entry cannot be negative!")
					return false
			"suit":
				var t = typeof(value)
				if not (t == TYPE_INT or t == TYPE_REAL or t == TYPE_STRING or t == TYPE_NIL):
					_log_error("'suit' in entry is not a number or a string!")
					return false
			"table_path":
				if typeof(value) != TYPE_STRING:
					_log_error("'table_path' in entry is not a string!")
					return false
				
				if not _is_valid_path(value, VALID_TABLE_EXTENSIONS):
					_log_error("'table_path' in entry is not a valid path!")
					return false
			"template_path":
				if typeof(value) != TYPE_STRING:
					_log_error("'template_path' in entry is not a string!")
					return false
				
				if not _is_valid_path(value, VALID_TEXTURE_EXTENSIONS + ["txt"]):
					_log_error("'template_path' in entry is not a valid path!")
					return false
			"textboxes":
				if typeof(value) != TYPE_DICTIONARY:
					_log_error("'textboxes' in entry is not a dictionary!")
					return false
				
				if not value.empty():
					var template_path = entry["template_path"]
					if typeof(template_path) != TYPE_STRING:
						_log_error("'template_path' in entry is not a string!")
						return false
					
					if template_path.get_extension() == "txt":
						_log_error("Text templates cannot have textboxes!")
						return false
				
				for id in value:
					if typeof(id) != TYPE_STRING:
						_log_error("Textbox ID is not a string!")
						return false
					
					if not id.is_valid_identifier():
						_log_error("Textbox ID '%s' is not a valid ID!" % id)
						return false
					
					var subvalue = value[id]
					if typeof(subvalue) != TYPE_DICTIONARY:
						_log_error("Textbox entry in 'textboxes' is not a dictionary!")
						return false
					
					if subvalue.size() != 7:
						_log_error("Invalid number of elements %d for textbox entry!" % subvalue.size())
						return false
					
					if not subvalue.has("x"):
						_log_error("Textbox entry does not contain element 'x'!")
						return false
					var x = subvalue["x"]
					if typeof(x) != TYPE_INT:
						_log_error("Textbox element 'x' is not an integer!")
						return false
					if x < 0:
						_log_error("Invalid value %d for textbox element 'x'!" % x)
						return false
					
					if not subvalue.has("y"):
						_log_error("Textbox entry does not contain element 'y'!")
						return false
					var y = subvalue["y"]
					if typeof(y) != TYPE_INT:
						_log_error("Textbox element 'y' is not an integer!")
						return false
					if y < 0:
						_log_error("Invalid value %d for textbox element 'y'!" % y)
						return false
					
					if not subvalue.has("w"):
						_log_error("Textbox entry does not contain element 'w'!")
						return false
					var w = subvalue["w"]
					if typeof(w) != TYPE_INT:
						_log_error("Textbox element 'w' is not an integer!")
						return false
					if w < 10:
						_log_error("Invalid value %d for textbox element 'w'!" % w)
						return false
					
					if not subvalue.has("h"):
						_log_error("Textbox entry does not contain element 'h'!")
						return false
					var h = subvalue["h"]
					if typeof(h) != TYPE_INT:
						_log_error("Textbox element 'h' is not an integer!")
						return false
					if h < 10:
						_log_error("Invalid value %d for textbox element 'h'!" % h)
						return false
					
					if not subvalue.has("rot"):
						_log_error("Textbox entry does not contain element 'rot'!")
						return false
					var rot = subvalue["rot"]
					if not (typeof(rot) == TYPE_INT or typeof(rot) == TYPE_REAL):
						_log_error("Textbox element 'rot' is not a number!")
						return false
					if is_nan(rot) or is_inf(rot):
						_log_error("Invalid value for textbox element 'rot'!")
						return false
					
					if not subvalue.has("text"):
						_log_error("Textbox entry does not contain element 'text'!")
						return false
					var text = subvalue["text"]
					if typeof(text) != TYPE_STRING:
						_log_error("Textbox element 'text' is not a string!")
						return false
					
					if not subvalue.has("lines"):
						_log_error("Textbox entry does not contain element 'lines'!")
						return false
					var lines = subvalue["lines"]
					if typeof(lines) != TYPE_INT:
						_log_error("Textbox element 'lines' is not an integer!")
						return false
					if lines < 1:
						_log_error("Invalid value %d for textbox element 'lines'!" % lines)
						return false
					var max_lines = floor((float(h) - 9.0) / 10.0)
					max_lines = int(max(max_lines, 1.0))
					if lines > max_lines:
						_log_error("Invalid number of lines for textbox! (lines = %d, max = %d)" % [
								lines, max_lines])
						return false
			"texture_path":
				if asset_type == ASSET_SCENE:
					if typeof(value) != TYPE_NIL:
						_log_error("'texture_path' in scene entry is not null!")
						return false
				else:
					if typeof(value) != TYPE_STRING:
						_log_error("'texture_path' in entry is not a string!")
						return false
					
					if not _is_valid_path(value, VALID_TEXTURE_EXTENSIONS):
						_log_error("'texture_path' in entry is not a valid path!")
						return false
			"texture_path_1":
				if typeof(value) != TYPE_STRING:
					_log_error("'texture_path_1' in entry is not a string!")
					return false
				
				if not (value.empty() or _is_valid_path(value, VALID_TEXTURE_EXTENSIONS)):
					_log_error("'texture_path_1' in entry is not a valid path!")
					return false
			"url":
				if typeof(value) != TYPE_STRING:
					_log_error("'url' in entry is not a string!")
					return false
			"value":
				var t = typeof(value)
				if not (t == TYPE_INT or t == TYPE_REAL or t == TYPE_STRING or t == TYPE_NIL):
					_log_error("'value' in entry is not a number or a string!")
					return false
			_:
				_log_error("Unknown key '%s' in entry!" % key)
				return false
	
	var entry_name = entry["name"]
	var entry_path = entry["entry_path"]
	var expected_entry_path = "%s/%s/%s" % [pack, type, entry_name]
	if entry_path != expected_entry_path:
		_log_error("Entry 'entry_path' (%s) does not match expected value (%s)!" % [
			entry_path, expected_entry_path])
		return false
	
	return true

# Check if a string is a valid path (for a piece entry).
# Returns: If the path is valid.
# path: The string to check.
# valid_ext: The list of valid extensions of the path.
func _is_valid_path(path: String, valid_ext: Array) -> bool:
	if not path.is_abs_path():
		return false
	
	if not path.begins_with("user://assets/"):
		return false
	
	if not valid_ext.has(path.get_extension()):
		return false
	
	return true

# Parse translations from a config file and insert them into the AssetDB.
# pack: The asset pack containing the translations.
# type: The type of asset containing the translations.
# config: The config file containing the translations.
# locale: The locale of the translations.
func _parse_tr_file(pack: String, type: String, config: ConfigFile, locale: String) -> void:
	if not _db.has(pack):
		push_error("AssetDB does not contain pack %s!" % pack)
		return
	
	if not _db[pack].has(type):
		push_error("AssetDB does not contain type %s in pack %s!" % [type, pack])
		return
	
	var sections = config.get_sections()
	for asset_name in sections:
		var result = search_type(pack, type, asset_name)
		if not result.empty():
			for key in ["name", "desc"]:
				if config.has_section_key(asset_name, key):
					var tr_name = config.get_value(asset_name, key)
					if tr_name is String:
						if not tr_name.empty():
							result["%s_%s" % [key, locale]] = tr_name
						else:
							push_error("%s cannot be empty!" % key)
					else:
						push_error("%s under %s is not text!" % [key, asset_name])
		else:
			push_error("Asset %s was not found in %s/%s, ignoring." % [asset_name, pack, type])

# Function used to convert rotation transforms in the form of a Vector2 into
# a Vector3 representing the normal vector of the corresponding face.
# Returns: The normal vector.
# rot: The rotation transformation, where the first element is the x rotation,
# and the second element is the z rotation, both in degrees.
func _precalculate_face_value_normal(rot: Vector2) -> Vector3:
	var quat = Quat(Vector3(deg2rad(rot.x), 0.0, deg2rad(rot.y)))
	return quat.inverse().xform(Vector3.UP)

# Remove unused asset files under the user:// directory, including caches and
# metadata files.
# catalog: The latest catalog of imported files, used to know which files not
# to delete.
func _remove_old_assets(catalog: Dictionary) -> void:
	var asset_dir_path = ""
	
	var asset_dir = Directory.new()
	if asset_dir.dir_exists("user://assets"):
		var err = asset_dir.open("user://assets")
		if err == OK:
			asset_dir_path = asset_dir.get_current_dir()
			
			asset_dir.list_dir_begin(true, true)
			var pack = asset_dir.get_next()
			while not pack.empty():
				if asset_dir.current_is_dir():
					if not catalog["packs"].has(pack):
						var stale_cache = "user://assets/%s/%s" % [pack, ASSETDB_CACHE_FILENAME]
						if asset_dir.file_exists(stale_cache):
							asset_dir.remove(stale_cache)
					for type in ASSET_PACK_SUBFOLDERS:
						_remove_old_assets_type(catalog, pack, type)
				
				pack = asset_dir.get_next()
		else:
			_log_error("Failed to open user://assets! (error %d)" % err)
	
	var import_dir = Directory.new()
	if import_dir.dir_exists("user://.import"):
		var err = import_dir.open("user://.import")
		if err == OK:
			# We need to simulate what the import module does to the file names so
			# we can compare them to the actual files.
			var safe_files = {}
			for pack in catalog["packs"]:
				var catalog_pack: Dictionary = catalog["packs"][pack]
				var pack_path: String = catalog_pack["path"]
				for type in catalog_pack["types"]:
					var catalog_type: Dictionary = catalog_pack["types"][type]
					for file in catalog_type["files"]:
						var original_path = "%s/%s/%s" % [pack_path, type, file]
						var md5_name = file + "-" + original_path.md5_text()
						safe_files[md5_name] = 0 # Dummy value.
						
						var copy_path = "%s/%s/%s/%s" % [asset_dir_path, pack,
							type, file]
						var import_name = file + "-" + copy_path.md5_text()
						safe_files[import_name] = 0
			
			import_dir.list_dir_begin(true, true)
			var file = import_dir.get_next()
			while not file.empty():
				var base_name = file.get_basename()
				if not safe_files.has(base_name):
					err = import_dir.remove(file)
					if err == OK:
						print("Removed: %s" % file)
					else:
						_log_error("Failed to remove %s! (error: %d)" % [file, err])
				
				file = import_dir.get_next()
		else:
			_log_error("Failed to open user://.import! (error %d)" % err)

# Helper function for _remove_old_assets.
# catalog: The latest catalog of imported files.
# pack: The pack to clean files from.
# type: The type within the pack to clean files from.
func _remove_old_assets_type(catalog: Dictionary, pack: String, type: String) -> void:
	if "/" in pack or "\\" in pack:
		_log_error("Invalid pack name!")
		return
	
	if not type in ASSET_PACK_SUBFOLDERS:
		_log_error("Invalid type!")
		return
	
	var safe_files: Array = []
	var config_cfg_exists: bool = false
	var scene_exists: bool = false
	
	var catalog_packs: Dictionary = catalog["packs"]
	if catalog_packs.has(pack):
		var catalog_types: Dictionary = catalog_packs[pack]["types"]
		if catalog_types.has(type):
			safe_files = catalog_types[type]["files"]
			config_cfg_exists = catalog_types[type]["config_file"]
			
			for file in safe_files:
				if file.get_extension() in VALID_SCENE_EXTENSIONS:
					scene_exists = true
					break
	
	var type_path = "user://assets/%s/%s" % [pack, type]
	var type_dir = Directory.new()
	if not type_dir.dir_exists(type_path):
		return
	
	var err = type_dir.open(type_path)
	if err != OK:
		_log_error("Failed to open '%s'! (error: %d)" % [type_path, err])
		return
	
	var safe_set = {}
	for sf in safe_files:
		safe_set[sf] = true
	
	var files_to_remove = []
	
	type_dir.list_dir_begin(true, true)
	var file = type_dir.get_next()
	while not file.empty():
		if file.get_extension() in VALID_EXTENSIONS and not safe_set.has(file):
			# Check for additional files, as well as the original.
			for suffix in ["", ".box", ".geo", ".import", ".src"]:
				var full_file = file + suffix
				if not type_dir.file_exists(full_file):
					continue
				
				files_to_remove.append(full_file)
		
		# Cache files, including thumbnail caches.
		elif file.get_extension() in ["scn", "tscn", "version"]:
			if file.get_basename().ends_with("cache"):
				var match_found = false
				for file_check in safe_files:
					var name_check = file_check.get_basename()
					if file.begins_with(name_check):
						match_found = true
						break
				
				if not match_found:
					files_to_remove.append(file)
		
		elif file == "config.cfg.md5" and not config_cfg_exists:
			files_to_remove.append("config.cfg.md5")
		
		# We cannot easily check which materials belong to which models, so
		# only remove materials if there are no models.
		elif file.get_extension() == "material" and not scene_exists:
			files_to_remove.append(file)
		
		file = type_dir.get_next()
	
	for goodbye in files_to_remove:
		err = type_dir.remove(goodbye)
		if err == OK:
			print("Removed: %s/%s/%s" % [pack, type, goodbye])
		else:
			_log_error("Failed to remove %s! (error: %d)" % [goodbye, err])

# Function used to binary search an array of asset entries by name.
func _search_assets(element: Dictionary, search: String) -> bool:
	return element["name"] < search

# Send the completed signal.
# dir_found: Was there an asset directory?
func _send_completed_signal(dir_found: bool) -> void:
	_import_mutex.lock()
	_import_dir_found = dir_found
	_import_file_path = ""
	_import_send_signal = true
	_import_mutex.unlock()

# Send the importing file signal.
# file: The path of the file being imported.
# files_imported: The number of files imported so far.
# files_total: The total number of files.
func _send_importing_file_signal(file: String, files_imported: int, files_total: int, force: bool = false) -> void:
	var now = OS.get_ticks_msec()
	_import_mutex.lock()
	if force or files_imported >= files_total or (now - _last_signal_msec) >= PROGRESS_SIGNAL_INTERVAL_MSEC:
		_last_signal_msec = now
		_import_file_path = file
		_import_files_imported = files_imported
		_import_files_total = files_total
		_import_send_signal = true
	_import_mutex.unlock()

# Function used to sort an array of asset entries.
func _order_assets(a: Dictionary, b: Dictionary) -> bool:
	return a["name"] < b["name"]

func _on_exiting_tree() -> void:
	_import_mutex.lock()
	_import_stop = true
	_import_mutex.unlock()
	
	if _import_thread.is_active():
		_import_thread.wait_to_finish()

func _log_error(error: String, source: String = ""):
	push_error(error)
	_import_err_mutex.lock()
	var src_key = source if not source.empty() else _import_err_source
	if not src_key.empty():
		var err = "E: %s" % error
		if not _import_err_dict.has(src_key):
			_import_err_dict[src_key] = []
		_import_err_dict[src_key].push_back(err)
	_import_err_mutex.unlock()

func _log_warning(error: String, source: String = ""):
	push_warning(error)
	_import_err_mutex.lock()
	var src_key = source if not source.empty() else _import_err_source
	if not src_key.empty():
		var err = "W: %s" % error
		if not _import_err_dict.has(src_key):
			_import_err_dict[src_key] = []
		_import_err_dict[src_key].push_back(err)
	_import_err_mutex.unlock()

func _root_delete_dir_recursive(path: String) -> void:
	var d = Directory.new()
	if d.open(path) != OK:
		return
	d.list_dir_begin(true, false)
	var fn = d.get_next()
	while fn != "":
		var full = path + "/" + fn
		if d.current_is_dir():
			_root_delete_dir_recursive(full)
			d.remove(fn)
		else:
			d.remove(fn)
		fn = d.get_next()
	d.list_dir_end()

func _root_check_pack_version(pack: String, pack_path: String) -> void:
	var src_v = pack_path + "/.root_pack_version"
	var f = File.new()
	if not f.file_exists(src_v):
		return
	if f.open(src_v, File.READ) != OK:
		return
	var want_ver = f.get_as_text().strip_edges()
	f.close()
	var user_pack_dir = "user://assets/" + pack
	var dst_v = user_pack_dir + "/.root_pack_version"
	var cur_ver = ""
	if f.file_exists(dst_v) and f.open(dst_v, File.READ) == OK:
		cur_ver = f.get_as_text().strip_edges()
		f.close()
	if cur_ver != want_ver:
		print("Root pack version changed (%s -> %s), refreshing %s..." % [cur_ver, want_ver, user_pack_dir])
		_root_delete_dir_recursive(user_pack_dir)
		var md = Directory.new()
		md.make_dir_recursive(user_pack_dir)
		if f.open(dst_v, File.WRITE) == OK:
			f.store_string(want_ver)
			f.close()
