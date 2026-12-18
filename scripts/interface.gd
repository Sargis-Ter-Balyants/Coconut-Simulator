class_name CoconutInterface
extends CanvasLayer

signal action(id: String, value: Variant)
const INK: Color = Color("#f9efdc")
const SOFT: Color = Color("#a5c4be")
const ORANGE: Color = Color("#ffb47c")
const TEAL: Color = Color("#14383e")
const FONT: FontFile = preload("res://assets/fonts/NotoSansArmenian.ttf")
const CATEGORIES: PackedStringArray = ["General","Audio","Graphics","Controls","Accessibility","Language","About"]
const MODE_BLURBS: PackedStringArray = ["Take in the view","Roll wherever you like","Outlast the weather","Make the afternoon yours"]

var root: Control
var screen: String = "Main menu"
var back_screen: String = "Main menu"
var state: Dictionary = {}
var safe: Rect2
var hot_zones: Array[Control] = []
var surface: Control
var notice_board: VBoxContainer
var toast_label: Label
var thoughts_label: Label
var hud_status: Label
var toast_until: float = 0.0
var touch_hints: Control
var photo_filter: ColorRect
var postcard: Control
var ui_size: float = 1.0
var category: int = 0
var zen_controls: bool = false
var hud_inactivity: float = 0.0
var is_mobile: bool

func _ready() -> void:
	layer = 4
	is_mobile = OS.get_name()=="Android" or OS.has_feature("mobile")
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_resized)

func t(key: String) -> String:
	return CoconutText.get_text(key)

func _resized() -> void:
	if is_instance_valid(root):
		show_screen(screen,state)

func show_screen(page: String, context: Dictionary) -> void:
	screen = page
	state = context
	hud_inactivity = 0.0
	for node: Node in root.get_children():
		root.remove_child(node)
		node.queue_free()
	hot_zones.clear()
	hud_status = null
	toast_label = null
	thoughts_label = null
	touch_hints = null
	postcard = null
	ui_size = float(Profile.settings["ui"])
	safe = get_viewport().get_visible_rect()
	if is_mobile:
		var window := get_window()
		var display := DisplayServer.get_display_safe_area()
		var full := DisplayServer.screen_get_size()
		if display.has_area() and full.x>0 and full.y>0:
			var ratio := safe.size/Vector2(full)
			safe = Rect2(Vector2(display.position)*ratio,Vector2(display.size)*ratio).intersection(safe)
		elif window.size.x>0:
			safe = safe.grow(-11.)
	root.theme = _theme()
	surface = Control.new()
	root.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match page:
		"Main menu": _main()
		"Intro": _intro()
		"Gameplay": _hud()
		"Photo mode": _photo()
		"Photo hidden": _filter_only()
		_: _panel_page()
	if not page in ["Photo hidden","Intro"]:
		notice_board = VBoxContainer.new()
		notice_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notice_board.position = Vector2(safe.position.x+safe.size.x*.5-minf(340.,safe.size.x*.38),safe.end.y-140.0)
		notice_board.size.x = minf(680.,safe.size.x*.76)
		surface.add_child(notice_board)
		toast_label = _label("",19,ORANGE)
		toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		toast_label.hide()
		notice_board.add_child(toast_label)
		thoughts_label = _label("",19,INK)
		thoughts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		thoughts_label.hide()
		notice_board.add_child(thoughts_label)

func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = roundi(19.0*ui_size)
	var default := _style(Color("#244750"),15,Color("#497078"))
	var highlight := _style(Color("#315d61"),15,Color("#82aaa3"))
	var pressed := _style(Color("#674f42"),15,ORANGE)
	theme.set_stylebox("normal","Button",default)
	theme.set_stylebox("hover","Button",highlight)
	theme.set_stylebox("pressed","Button",pressed)
	theme.set_stylebox("focus","Button",_style(Color(.6,.8,.8,.08),15,ORANGE))
	theme.set_stylebox("disabled","Button",_style(Color("#183239"),15,Color("#315054")))
	theme.set_stylebox("normal","OptionButton",default)
	theme.set_stylebox("hover","OptionButton",highlight)
	theme.set_stylebox("pressed","OptionButton",pressed)
	theme.set_stylebox("focus","OptionButton",_style(Color(.6,.8,.8,.08),15,ORANGE))
	for type: String in ["Button","OptionButton","CheckButton","PopupMenu","Label"]:
		theme.set_color("font_color",type,INK)
		theme.set_color("font_hover_color",type,INK)
		theme.set_color("font_focus_color",type,INK)
		theme.set_color("font_pressed_color",type,INK)
	theme.set_color("font_disabled_color","Button",SOFT)
	theme.set_stylebox("panel","PopupMenu",_style(Color("#153941"),12,Color("#527780")))
	theme.set_stylebox("hover","PopupMenu",highlight)
	theme.set_constant("v_separation","PopupMenu",11)
	return theme

func _style(color: Color, radius: int, edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_border_width_all(1 if edge.a>0. else 0)
	box.border_color = edge
	box.content_margin_left = 18.
	box.content_margin_right = 18.
	box.content_margin_top = 6.
	box.content_margin_bottom = 6.
	return box

func _label(value: String, size: int, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",roundi(size*ui_size))
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color(.005,.035,.039,.54))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(value: String, callback: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size.y = maxf(51.0,49.*ui_size)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.pressed.connect(callback)
	if primary:
		b.add_theme_stylebox_override("normal",_style(ORANGE,15))
		b.add_theme_stylebox_override("hover",_style(Color("#ffc39a"),15))
		b.add_theme_color_override("font_color",Color("#302622"))
		b.add_theme_color_override("font_focus_color",Color("#302622"))
		b.add_theme_color_override("font_hover_color",Color("#302622"))
	hot_zones.append(b)
	return b

func _emit(id: String, value: Variant = null) -> void:
	action.emit(id,value)

func _button_action(value: String, id: String, arg: Variant = null, primary: bool = false) -> Button:
	return _button(t(value),_emit.bind(id,arg),primary)

func _blank(height: float) -> Control:
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.custom_minimum_size.y = height
	return space

func _scrim(strength: float) -> void:
	var field := ColorRect.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.material = ShaderMaterial.new()
	(field.material as ShaderMaterial).shader = preload("res://shaders/scrim.gdshader")
	(field.material as ShaderMaterial).set_shader_parameter("strength",strength)
	surface.add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _main() -> void:
	_scrim(1.0)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",5)
	var main_width := minf(435.*maxf(1.,ui_size),safe.size.x*.49)
	column.position = safe.position+Vector2(55.,12.)
	column.size = Vector2(main_width,safe.size.y-26.)
	surface.add_child(column)
	column.add_child(_label("A L L M I G H T I E S",15,ORANGE))
	column.add_child(_blank(10))
	var title := _label(t("Coconut"),79)
	title.add_theme_constant_override("outline_size",1)
	title.add_theme_color_override("font_outline_color",Color("#234045"))
	column.add_child(title)
	var subtitle := _label(t("Out of Office"),34,ORANGE)
	column.add_child(subtitle)
	column.add_child(_blank(11))
	column.add_child(_label(t("Your calendar is clear."),20,SOFT))
	column.add_child(_blank(22))
	if not Profile.data["continue"].is_empty():
		column.add_child(_button_action("Continue","continue",null,true))
		column.add_child(_button_action("New outing","page","Choose a mode"))
	else:
		column.add_child(_button_action("New outing","page","Choose a mode",true))
	column.add_child(_button_action("Coconut Passport","page","Coconut Passport"))
	var shortcuts := HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation",8)
	column.add_child(shortcuts)
	shortcuts.add_child(_button_action("Wardrobe","page","Wardrobe"))
	shortcuts.add_child(_button_action("Settings","page","Settings"))
	var location := _label(t("Tropical Paradise")+"     /     "+t("Morning"),16)
	location.autowrap_mode = TextServer.AUTOWRAP_OFF
	location.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	location.position = Vector2(safe.end.x-420.,safe.end.y-52.)
	location.size.x = 373.
	surface.add_child(location)

func _intro() -> void:
	_scrim(.83)
	var column := _panel(510.,true)
	column.add_child(_label("A L L M I G H T I E S",16,ORANGE))
	column.add_child(_label(t("Coconut"),62))
	column.add_child(_label(t("Out of Office"),32,ORANGE))
	column.add_child(_blank(12))
	column.add_child(_label(t("Your calendar is clear."),23,SOFT))
	column.add_child(_blank(17))
	column.add_child(_button_action("Take the afternoon off","intro_done",null,true))

func _panel(width: float = 590., center: bool = false) -> VBoxContainer:
	var panel := PanelContainer.new()
	var pad := 25.0
	var available := minf(width,safe.size.x-2.*pad)
	var x := safe.position.x+(safe.size.x-available)*.5 if center else safe.position.x+pad
	panel.position = Vector2(x,safe.position.y+pad)
	panel.size = Vector2(available,safe.size.y-2.*pad)
	var style := _style(Color(.041,.141,.17,.96),24,Color("#47656b"))
	style.content_margin_left = 26.
	style.content_margin_right = 26.
	style.content_margin_top = 22.
	style.content_margin_bottom = 22.
	style.shadow_size = 15
	style.shadow_color = Color(.005,.04,.055,.4)
	panel.add_theme_stylebox_override("panel",style)
	surface.add_child(panel)
	hot_zones.append(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	panel.add_child(column)
	return column

func _panel_page() -> void:
	_scrim(.55)
	var column := _panel(620. if screen=="Settings" else 582.,screen in ["Survived","Reset progress"])
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	column.add_child(header)
	var title := _label(t(screen),30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := _button_action("Back","back")
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.custom_minimum_size.x = maxf(86.,FONT.get_string_size(back.text,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(19.*ui_size)).x+42.)
	header.add_child(back)
	if screen=="Coconut Passport" or screen in ["Achievements","Statistics"]:
		var tabs := HBoxContainer.new()
		column.add_child(tabs)
		for page: String in ["Discoveries","Achievements","Statistics"]:
			tabs.add_child(_button_action(page,"page","Coconut Passport" if page=="Discoveries" else page,screen==page))
	if screen=="Settings":
		_option(column,"",CATEGORIES,category,"category")
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",8)
	scroll.add_child(content)
	match screen:
		"Choose a mode":
			var modes: PackedStringArray = ["Vacation","Wander","Survival","Zen"]
			for i in range(modes.size()):
				_card(content,t(modes[i]),t(MODE_BLURBS[i]),"mode",modes[i])
		"Choose an island":
			for i in range(CoconutIsland.NAMES.size()):
				_card(content,t(CoconutIsland.NAMES[i]),t(CoconutIsland.SUBTITLES[i]),"island",i)
		"Pause":
			content.add_child(_button_action("Resume","resume",null,true))
			content.add_child(_button_action("Photo mode","photo"))
			if state["mode"]=="Survival":
				content.add_child(_button_action("Restart","restart"))
			if state["mode"]=="Zen":
				content.add_child(_button_action("Zen settings","page","Zen settings"))
			content.add_child(_button_action("Settings","page","Settings"))
			content.add_child(_button_action("Coconut Passport","page","Coconut Passport"))
			content.add_child(_button_action("Main menu","menu"))
		"Survived":
			content.add_child(_label(_time(state["seconds"]),58,ORANGE))
			content.add_child(_label(t("Best")+"   "+_time(state["best"]),22,SOFT))
			content.add_child(_button_action("Restart","restart",null,true))
			content.add_child(_button_action("Main menu","menu"))
		"Settings": _settings(content)
		"Zen settings": _zen(content)
		"Wardrobe": _wardrobe(content)
		"Coconut Passport": _passport(content)
		"Achievements": _achievements(content)
		"Statistics": _statistics(content)
		"Reset progress":
			content.add_child(_label(t("Reset the passport and records?"),25))
			content.add_child(_button_action("Cancel","back",null,true))
			content.add_child(_button_action("Reset","reset_profile"))
		"Privacy":
			content.add_child(_label(t("Your passport, settings and photos stay on this device."),23))
			content.add_child(_label(t("This game runs offline."),18,SOFT))
		"Credits":
			content.add_child(_label(t("Made by AllMighties"),24,ORANGE))
			content.add_child(_label(t("Art, code and sound by AllMighties."),20))
			content.add_child(_label("Noto Sans Armenian · SIL OFL 1.1\nGodot Engine · MIT",18,SOFT))
		"Photo album": _photo_album(content)

func _card(parent: VBoxContainer, heading: String, desc: String, id: String, value: Variant) -> void:
	var button := _button("",_emit.bind(id,value))
	button.custom_minimum_size.y = 77.*ui_size
	var stack := VBoxContainer.new()
	button.add_child(stack)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 17.
	stack.offset_right = -16.
	stack.offset_top = 7.
	stack.offset_bottom = -6.
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(_label(heading,23))
	stack.add_child(_label(desc,16,SOFT))
	parent.add_child(button)

func _row(parent: VBoxContainer, label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = maxf(52.,45.*ui_size)
	row.add_theme_constant_override("separation",12)
	parent.add_child(row)
	if not label.is_empty():
		var node := _label(t(label),18)
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(node)
	return row

func _option(parent: VBoxContainer, label: String, choices: PackedStringArray, current: int, id: String) -> void:
	var row := _row(parent,label)
	var choose := OptionButton.new()
	for choice in choices:
		choose.add_item(t(choice))
	choose.select(current)
	choose.fit_to_longest_item = false
	choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL if label=="" else Control.SIZE_SHRINK_END
	choose.custom_minimum_size.x = 193.*minf(ui_size,1.07) if label!="" else 0.
	choose.item_selected.connect(func(index: int) -> void: _emit(id,index))
	row.add_child(choose)
	hot_zones.append(choose)

func _toggle(parent: VBoxContainer, label: String, enabled: bool, id: String) -> void:
	_option(parent,label,["Off","On"],int(enabled),id)

func _slider(parent: VBoxContainer, label: String, key: String, low: float = 0., high: float = 1.) -> void:
	var row := _row(parent,label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(163,49)
	slider.min_value = low
	slider.max_value = high
	slider.step = .05
	slider.value = Profile.settings[key]
	slider.value_changed.connect(func(value: float) -> void: _emit("set_value",[key,value]))
	row.add_child(slider)
	hot_zones.append(slider)

func _settings(content: VBoxContainer) -> void:
	match category:
		0:
			_toggle(content,"Coconut thoughts",Profile.settings["thoughts"],"setting:thoughts")
			content.add_child(_button_action("Reset progress","page","Reset progress"))
		1:
			for pair: Array in [["Master volume","master"],["Ambience","ambience"],["Music","music"],["Effects","effects"],["UI sounds","ui_sound"]]:
				_slider(content,pair[0],pair[1])
		2:
			_option(content,"Quality preset",["Low","Medium","High","Ultra"],int(Profile.settings["graphics"]),"preset")
			_option(content,"Frame rate",["30 FPS","60 FPS"],int(Profile.settings["fps"]==60),"fps")
			_slider(content,"Render resolution","resolution",.55,1.)
			_toggle(content,"Shadows",Profile.settings["shadows"],"setting:shadows")
			_slider(content,"Water detail","water")
			_slider(content,"Vegetation density","vegetation")
			_slider(content,"Particle density","particles")
		3:
			_slider(content,"Camera sensitivity","sensitivity",.4,2.2)
			_toggle(content,"Invert horizontal",Profile.settings["invert_x"],"setting:invert_x")
			_toggle(content,"Invert vertical",Profile.settings["invert_y"],"setting:invert_y")
			_toggle(content,"Gentle jump",Profile.settings["jump"],"setting:jump")
			_toggle(content,"Haptic feedback",Profile.settings["vibration"],"setting:vibration")
		4:
			_toggle(content,"Reduced motion",Profile.settings["reduced"],"setting:reduced")
			_slider(content,"UI scale","ui",.85,1.20)
		5:
			_option(content,"Language",["English","Русский","Հայերեն"],["en","ru","hy"].find(Profile.settings["language"]),"language")
		6:
			content.add_child(_label("Coconut: Out of Office   ·   1.0.0",20,ORANGE))
			content.add_child(_button_action("Credits","page","Credits"))
			content.add_child(_button_action("Privacy","page","Privacy"))
			content.add_child(_button_action("Photo album","page","Photo album"))

func _zen(content: VBoxContainer) -> void:
	_option(content,"Environment",CoconutIsland.NAMES,state["island"],"zen_island")
	_option(content,"Time of day",IslandClimate.TIMES,state["time"],"time")
	_option(content,"Weather",IslandClimate.WEATHER,state["weather"],"weather")
	_option(content,"Ambient mix",["Full soundscape","Mostly ocean","Mostly wildlife","Silent"],state["mix"],"mix")
	_toggle(content,"Camera movement",state["auto"],"auto")
	_toggle(content,"Time progression",state["progression"],"progression")
	_option(content,"Sleep timer",["Off","15 "+t("min"),"30 "+t("min"),"60 "+t("min")],state["sleep"],"sleep")
	content.add_child(_button_action("Resume","resume",null,true))

func _hud() -> void:
	var mode: String = state["mode"]
	if mode=="Zen" and not zen_controls:
		return
	var corner := HBoxContainer.new()
	corner.position = Vector2(safe.end.x-(215. if mode=="Zen" else 176.),safe.position.y+24.)
	corner.size.x = 151. if mode!="Zen" else 193.
	surface.add_child(corner)
	corner.add_child(_button_action("Pause","pause"))
	if mode=="Zen":
		corner.add_child(_button_action("Zen settings","page","Zen settings"))
		return
	var labels := VBoxContainer.new()
	labels.position = safe.position+Vector2(28.,24.)
	labels.size.x = safe.size.x*.42
	surface.add_child(labels)
	labels.add_child(_label(t(CoconutIsland.NAMES[state["island"]]),23))
	hud_status = _label(t(mode),17,SOFT)
	labels.add_child(hud_status)
	var tools := VBoxContainer.new()
	tools.position = Vector2(safe.end.x-200.,safe.end.y-202.)
	tools.size.x = 174.
	surface.add_child(tools)
	tools.add_child(_button_action("Reset camera","camera"))
	if mode in ["Wander","Survival"]:
		tools.add_child(_button_action("Recover","recover"))
		if Profile.settings["jump"]:
			tools.add_child(_button_action("Jump","jump",null,true))
	else:
		tools.add_child(_button_action("Photo mode","photo"))
	touch_hints = tools

func _filter_only() -> void:
	if state["filter"]>0:
		photo_filter = ColorRect.new()
		photo_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/filter.gdshader")
		mat.set_shader_parameter("filter_id",state["filter"])
		photo_filter.material = mat
		surface.add_child(photo_filter)
		photo_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if state["postcard"]:
		postcard = Panel.new()
		postcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var border := _style(Color.TRANSPARENT,0,Color("#f8e2bd"))
		border.set_border_width_all(14)
		postcard.add_theme_stylebox_override("panel",border)
		postcard.position = safe.position+Vector2(12,12)
		postcard.size = safe.size-Vector2(24,24)
		surface.add_child(postcard)
		var signature := _label(t(CoconutIsland.NAMES[state["island"]])+"   /   "+t("Out of Office"),20)
		signature.autowrap_mode = TextServer.AUTOWRAP_OFF
		signature.position = Vector2(31.,postcard.size.y-69.)
		postcard.add_child(signature)

func _photo() -> void:
	_filter_only()
	var column := _panel(465.)
	column.add_child(_label(t("Photo mode"),31))
	column.add_child(_label(t("Drag to orbit · pinch to zoom"),16,SOFT))
	_option(column,"Time of day",IslandClimate.TIMES,state["time"],"time")
	_option(column,"Weather",IslandClimate.WEATHER,state["weather"],"weather")
	_option(column,"Filter",["Natural","Warm","Cool"],state["filter"],"filter")
	_toggle(column,"Postcard frame",state["postcard"],"postcard")
	column.add_child(_button_action("Take photo","capture",null,true))
	column.add_child(_button_action("Hide controls","photo_hide"))
	column.add_child(_button_action("Back","back"))

func _photo_album(content: VBoxContainer) -> void:
	var dir := DirAccess.open("user://photos")
	if dir==null or dir.get_files().is_empty():
		content.add_child(_label(t("No saved photographs"),19,SOFT))
		return
	var files := dir.get_files()
	files.sort()
	files.reverse()
	for i in range(mini(files.size(),12)):
		if not files[i].ends_with(".png"):
			continue
		var image := Image.load_from_file("user://photos/"+files[i])
		if image==null or image.is_empty():
			continue
		image.resize(460,roundi(460.*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
		var thumbnail := TextureRect.new()
		thumbnail.texture = ImageTexture.create_from_image(image)
		thumbnail.custom_minimum_size.y = 160.
		thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		content.add_child(thumbnail)
		var name_label := _label(files[i].get_basename(),15,SOFT)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(name_label)

func _wardrobe(content: VBoxContainer) -> void:
	for i in range(CoconutProgress.COSMETICS.size()):
		var row := _row(content,"")
		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(45,48)
		swatch.add_theme_stylebox_override("panel",_style(CoconutProgress.COLORS[i],13))
		row.add_child(swatch)
		var name_label := _label(t(CoconutProgress.COSMETICS[i]),19)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_label)
		var equipped: bool = Profile.data["cosmetic"]==i
		var allowed := CoconutProgress.unlocked(i)
		var status := t("Equipped") if equipped else (t("Equip") if allowed else "%d  ◇" % CoconutProgress.UNLOCKS[i])
		var button := _button(status,_emit.bind("equip",i),equipped)
		button.disabled = not allowed or equipped
		button.custom_minimum_size.x = 107.
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(button)

func _passport(content: VBoxContainer) -> void:
	content.add_child(_label("%s   %d / 5" % [t("Places visited"),Profile.data["visits"].size()],21,ORANGE))
	content.add_child(_label("%s   %d / 5" % [t("Weather experienced"),Profile.data["weather"].size()],18,SOFT))
	var seen := PackedStringArray()
	for i in range(IslandClimate.WEATHER.size()):
		if Profile.data["weather"].has(str(i)):
			seen.append(t(IslandClimate.WEATHER[i]))
	if not seen.is_empty():
		content.add_child(_label("  ·  ".join(seen),16,SOFT))
	for i in range(CoconutIsland.NAMES.size()):
		content.add_child(_blank(10.))
		content.add_child(_label(t(CoconutIsland.NAMES[i]),22))
		var discoveries := CoconutProgress.DISCOVERIES[i]
		for j in range(discoveries.size()):
			var found: bool = Profile.data["discoveries"].has("%d_%d" % [i,j])
			var display := t(discoveries[j]) if found else t("Secret" if j==5 else "Undiscovered")
			content.add_child(_label(("✓   " if found else "·    ")+display,17,INK if found else SOFT))

func _achievements(content: VBoxContainer) -> void:
	content.add_child(_label("%d / %d" % [Profile.data["achievements"].size(),CoconutProgress.ACHIEVEMENTS.size()],24,ORANGE))
	for i in range(CoconutProgress.ACHIEVEMENTS.size()):
		var rule := CoconutProgress.ACHIEVEMENTS[i]
		var earned: bool = Profile.data["achievements"].has(str(i))
		content.add_child(_label(("✓   " if earned else "◇   ")+t(rule[0]),21,ORANGE if earned else INK))
		content.add_child(_label(t(rule[1]),16,SOFT))
		content.add_child(_blank(5.))

func _statistics(content: VBoxContainer) -> void:
	content.add_child(_label("%s    %s" % [t("Active time"),_time(Profile.stat("active"))],20))
	content.add_child(_label("%s    %d %s" % [t("Distance rolled"),roundi(Profile.stat("meters")),t("m")],20))
	content.add_child(_label("%s    %d" % [t("Ocean dips"),roundi(Profile.stat("splashes"))],20))
	content.add_child(_label("%s    %d" % [t("Photos taken"),roundi(Profile.stat("photos"))],20))
	content.add_child(_blank(13.))
	content.add_child(_label(t("Personal bests"),22,ORANGE))
	for i in range(CoconutIsland.NAMES.size()):
		content.add_child(_label("%s   %s" % [t(CoconutIsland.NAMES[i]),_time(Profile.data["best"][i])],17,SOFT))

func _time(seconds: float) -> String:
	var whole := int(seconds)
	return "%02d:%02d" % [int(whole / 60.0), whole%60]

func pointer_over_ui(point: Vector2) -> bool:
	for widget in hot_zones:
		if is_instance_valid(widget) and widget.is_visible_in_tree() and widget.get_global_rect().has_point(point):
			return true
	return false

func notify(message: String, duration: float = 3.) -> void:
	if is_instance_valid(toast_label) and screen=="Gameplay" and state["mode"]=="Zen" and not zen_controls:
		return
	if is_instance_valid(toast_label):
		toast_label.text = message
		toast_label.show()
		toast_until = Time.get_ticks_msec()*.001 + duration

func thought(message: String) -> void:
	if is_instance_valid(thoughts_label):
		thoughts_label.text = "“"+t(message)+"”"
		thoughts_label.show()
		toast_until = Time.get_ticks_msec()*.001+4.6

func tick(delta: float, seconds: float, lives: int, personal: float, analog: Vector2, stick_at: Vector2, has_stick: bool) -> void:
	if Time.get_ticks_msec()*.001>toast_until:
		if is_instance_valid(toast_label): toast_label.hide()
		if is_instance_valid(thoughts_label): thoughts_label.hide()
	if is_instance_valid(hud_status) and state["mode"]=="Survival":
		hud_status.text = "%s   %s   %s %s" % [_time(seconds),"◆".repeat(lives),t("Best"),_time(personal)]
	if screen=="Gameplay" and is_instance_valid(touch_hints):
		hud_inactivity += delta if not has_stick else 0.
		touch_hints.modulate.a = lerpf(touch_hints.modulate.a,1. if hud_inactivity<6. else .62,1.-exp(-delta*3.))
	if not is_instance_valid(surface):
		return
	var stick := surface.get_node_or_null("Stick") as Control
	if stick==null and has_stick and screen=="Gameplay":
		stick = CoconutStick.new()
		stick.name = "Stick"
		surface.add_child(stick)
	if stick!=null:
		stick.visible = has_stick
		stick.position = stick_at
		(stick as CoconutStick).direction = analog
		stick.queue_redraw()

class CoconutStick extends Control:
	var direction: Vector2 = Vector2.ZERO
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_circle(Vector2.ZERO,56,Color(.02,.14,.17,.51))
		draw_arc(Vector2.ZERO,56,0,TAU,42,Color(.8,.95,.85,.42),2.,true)
		draw_circle(Vector2(direction.x,-direction.y)*45.,21,Color(.99,.70,.48,.82))
