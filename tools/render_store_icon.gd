extends SceneTree

func _initialize() -> void:
	var logo := Image.new()
	var loaded := logo.load_svg_from_string(FileAccess.get_file_as_string("res://assets/art/icon.svg"))
	if loaded!=OK:
		quit(1)
		return
	quit(0 if logo.save_png("res://store-assets/app-icon.png")==OK else 1)
