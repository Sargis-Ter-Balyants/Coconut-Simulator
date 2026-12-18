extends Node

const VERSION: int = 1
const DEFAULTS: Dictionary = {
	"language":"en", "fps":60, "graphics":2, "resolution":1.0, "shadows":true,
	"water":1.0,"vegetation":1.0,"particles":1.0, "sensitivity":1.0, "invert_x":false,
	"invert_y":false,"vibration":true, "reduced":false,"thoughts":true,"ui":1.0,
	"master":.86,"ambience":.80,"music":.28,"effects":.75,"ui_sound":.65,"jump":true
}
signal achieved(title: String)
var data: Dictionary
var settings: Dictionary
var location: String = "user://passport.json"
var dirty: bool = false
var writable: bool = true

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			location = arg.trim_prefix("--profile=")
	reload()

func fresh() -> Dictionary:
	return {
		"version":VERSION,"settings":DEFAULTS.duplicate(true),"discoveries":{},"achievements":{},"weather":{},
		"visits":{},"zen":{},"cosmetic":0,"best":[0,0,0,0,0],"stats":{},"continue":{},"intro":false
	}

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var decoder := JSON.new()
	if decoder.parse(FileAccess.get_file_as_string(path))!=OK:
		return {}
	var parsed: Variant = decoder.data
	if parsed is Dictionary and (parsed.get("version") is float or parsed.get("version") is int):
		return parsed
	return {}

func reload() -> void:
	var current := _read(location)
	var backup := _read(location+".bak")
	writable = int(current.get("version",VERSION)) <= VERSION and int(backup.get("version",VERSION))<=VERSION
	var stored := current
	if current.is_empty() or not writable:
		stored = backup if writable else {}
	data = fresh()
	for key: String in data:
		if stored.has(key):
			var value: Variant = stored[key]
			if typeof(value)==typeof(data[key]):
				data[key] = value
			elif key=="cosmetic" and (value is int or value is float):
				data[key] = clampi(int(value),0,14)
	settings = data["settings"]
	for key: String in DEFAULTS:
		var old: Variant = settings.get(key,DEFAULTS[key])
		var expected: Variant = DEFAULTS[key]
		if expected is int or expected is float:
			settings[key] = old if old is int or old is float else expected
		elif typeof(old)!=typeof(expected):
			settings[key] = expected
		else:
			settings[key] = old
	for key: String in ["master","ambience","music","effects","ui_sound","water","vegetation","particles"]:
		settings[key] = clampf(float(settings[key]),0.0,1.0)
	settings["ui"] = clampf(float(settings["ui"]),.84,1.2)
	settings["resolution"] = clampf(float(settings["resolution"]),.55,1.)
	settings["sensitivity"] = clampf(float(settings["sensitivity"]),.4,2.2)
	settings["graphics"] = clampi(int(settings["graphics"]),0,3)
	settings["fps"] = 30 if int(settings["fps"])==30 else 60
	if not ["en","ru","hy"].has(settings["language"]):
		settings["language"] = "en"
	var scores: Array = data["best"]
	if scores.size()!=5:
		data["best"] = [0,0,0,0,0]
	else:
		for i in range(5):
			if not (scores[i] is int or scores[i] is float):
				scores[i] = 0
	dirty = current.is_empty() and not stored.is_empty()

func flush() -> bool:
	if not dirty or not writable:
		return writable
	var draft := location+".tmp"
	var file := FileAccess.open(draft,FileAccess.WRITE)
	if file==null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	file.close()
	var path := ProjectSettings.globalize_path(location)
	var temp := ProjectSettings.globalize_path(draft)
	var safe := path+".bak"
	if not _read(location).is_empty():
		var backup_temp := safe+".tmp"
		if DirAccess.copy_absolute(path,backup_temp)!=OK or DirAccess.rename_absolute(backup_temp,safe)!=OK:
			return false
	if DirAccess.rename_absolute(temp,path)!=OK:
		return false
	dirty = false
	return true

func put(key: String, value: Variant) -> void:
	settings[key] = value
	dirty = true

func mark(section: String, key: Variant) -> bool:
	var bucket: Dictionary = data[section]
	var serialized := str(key)
	if bucket.has(serialized):
		return false
	bucket[serialized] = true
	dirty = true
	return true

func stat(key: String) -> float:
	var v: Variant = data["stats"].get(key,0)
	return float(v) if v is float or v is int else 0.0

func add(key: String, amount: float = 1.0) -> void:
	if amount <= 0.0:
		return
	data["stats"][key] = stat(key)+amount
	dirty = true

func reset_progress() -> void:
	data = fresh()
	data["settings"] = settings
	data["intro"] = true
	dirty = true
	if flush():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(location),ProjectSettings.globalize_path(location+".bak"))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()
