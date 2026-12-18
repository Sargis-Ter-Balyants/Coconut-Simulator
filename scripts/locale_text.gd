class_name CoconutText
extends RefCounted

static var strings: Dictionary[String,PackedStringArray] = {}

static func load_strings() -> void:
	if not strings.is_empty():
		return
	var contents := FileAccess.get_file_as_string("res://localization/interface.tsv")
	for line in contents.split("\n",false):
		var columns := line.split("\t")
		if columns.size()==3:
			strings[columns[0]] = columns

static func get_text(id: String) -> String:
	var language: String = Profile.settings.get("language","en")
	if language=="en":
		return id
	load_strings()
	var values: PackedStringArray = strings.get(id,PackedStringArray())
	if values.size()!=3:
		return id
	return values[1 if language=="ru" else 2]
