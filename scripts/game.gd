class_name CoconutGame
extends Node3D

const MODES: PackedStringArray = ["Vacation","Wander","Survival","Zen"]
const TIMES: Array[int] = [1,3,4,1,5]
const WEATHER: Array[int] = [0,1,0,2,0]
const SAVE_INTERVAL: float = 12.0

@export var visual_benchmark: bool = false

var climate: IslandClimate
var island: CoconutIsland
var coconut: CoconutBody
var camera: CoconutCamera
var interface: CoconutInterface
var sound: CoconutSoundscape
var survival: IslandSurvival
var contact: MeshInstance3D
var flow: Array[String] = []
var mode: String = "Menu"
var chosen_mode: String = "Vacation"
var island_id: int = 0
var time_id: int = 1
var photo_active: bool = false
var photo_busy: bool = false
var photo_filter: int = 0
var postcard: bool = false
var photo_before: Vector4
var photo_offset: Vector3
var last_position: Vector3
var in_background: bool = false
var has_focus: bool = true
var save_elapsed: float = 0.0
var progress_elapsed: float = 0.0
var thought_elapsed: float = 13.0
var thought_index: int = 0
var stationary: float = 0.
var weather_elapsed: float = 0.0
var weather_session: float = 0.0
var vegetation_dirty: bool = false
var zen_mix: int = 0
var zen_auto: bool = true
var zen_progression: bool = false
var zen_time: int = 5
var zen_weather: int = 0
var zen_sleep: int = 0
var sleep_left: float = 0.0
var needs_ui_refresh: bool = false
var qa_options: Dictionary
var qa_timing: PackedFloat64Array = []
var qa_gpu: PackedFloat64Array = []
var qa_cpu: PackedFloat64Array = []
var trailer_roll: bool = false

func _ready() -> void:
	get_window().auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	climate = IslandClimate.new()
	add_child(climate)
	coconut = CoconutBody.new()
	add_child(coconut)
	coconut.climate = climate
	coconut.splashed.connect(_splash)
	coconut.recovered.connect(_recovery)
	coconut.impacted.connect(_impact)
	camera = CoconutCamera.new()
	add_child(camera)
	camera.make_current()
	camera.tap.connect(_tap)
	camera.adjusted.connect(func() -> void:
		if is_instance_valid(interface): interface.hud_inactivity = 0.)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.85,1.85)
	var shadow := ShaderMaterial.new()
	shadow.shader = preload("res://shaders/contact.gdshader")
	contact = IslandModels.mesh_node(plane,shadow)
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)
	survival = IslandSurvival.new()
	add_child(survival)
	survival.coconut = coconut
	survival.warning.connect(_warning)
	survival.hit.connect(_hit)
	survival.ended.connect(_finish)
	sound = CoconutSoundscape.new()
	add_child(sound)
	interface = CoconutInterface.new()
	add_child(interface)
	interface.action.connect(_action)
	Profile.achieved.connect(_achievement)
	_load_zen()
	_build_island(0)
	_apply_graphics()
	_equip(int(Profile.data["cosmetic"]))
	_show("Main menu" if Profile.data["intro"] else "Intro")
	if visual_benchmark:
		_start("Wander",0)
		time_id = 4
		climate.set_time(time_id,true)
		climate.weather = 0
		_show("Gameplay")
	_qa_setup()

func _load_zen() -> void:
	var saved: Dictionary = Profile.data.get("zen",{})
	zen_mix = clampi(int(saved.get("mix",0)),0,3)
	zen_auto = bool(saved.get("auto",true))
	zen_progression = bool(saved.get("progression",false))
	zen_time = clampi(int(saved.get("time",5)),0,5)
	zen_weather = clampi(int(saved.get("weather",0)),0,4)

func _save_zen() -> void:
	Profile.data["zen"] = {"mix":zen_mix,"auto":zen_auto,"progression":zen_progression,"time":zen_time,"weather":zen_weather}
	Profile.dirty = true

func _build_island(index: int) -> void:
	island_id = clampi(index,0,CoconutIsland.NAMES.size()-1)
	if is_instance_valid(island):
		remove_child(island)
		island.queue_free()
	island = CoconutIsland.new()
	add_child(island)
	island.build(island_id,Profile.settings["vegetation"])
	coconut.island = island
	survival.world = island
	vegetation_dirty = false
	coconut.at_spawn(island.spawn_point())
	coconut.rotation.y = CoconutIsland.ARRIVAL_YAWS[island_id]*.87
	_reset_camera()
	last_position = coconut.position
	time_id = TIMES[island_id]
	climate.set_time(time_id,true)
	climate.weather = WEATHER[island_id]
	climate.is_advancing = false

func _reset_camera() -> void:
	camera.reset(coconut.position,mode)
	camera.yaw = CoconutIsland.ARRIVAL_YAWS[island_id]
	if island_id==3:
		camera.pitch = .31
	camera.update_orbit(0.,coconut.position,mode,true,true)

func _state() -> Dictionary:
	return {
		"mode":mode, "island":island_id, "time":time_id, "weather":climate.weather, "mix":zen_mix,
		"auto":zen_auto, "progression":zen_progression, "sleep":zen_sleep, "filter":photo_filter,
		"postcard":postcard, "seconds":survival.elapsed, "best":Profile.data["best"][island_id]
	}

func _show(page: String, record: bool = false) -> void:
	if record:
		flow.append(interface.screen)
	interface.show_screen(page,_state())
	camera.clear_controls()
	_sync_active()

func _sync_active() -> void:
	var playing := interface.screen=="Gameplay" and not in_background and has_focus
	coconut.set_active(playing and mode in ["Wander","Survival"] and (mode!="Survival" or survival.running))
	climate.is_advancing = playing and ((mode=="Zen" and zen_progression) or mode=="Vacation")
	camera.automatic = mode!="Zen" or zen_auto

func _start(new_mode: String, index: int, from_record: bool = false) -> void:
	if not MODES.has(new_mode):
		return
	_record_score()
	flow.clear()
	mode = new_mode
	_build_island(index)
	if mode=="Zen":
		if not from_record:
			zen_time = TIMES[island_id]
			zen_weather = WEATHER[island_id]
		time_id = zen_time
		climate.set_time(time_id,true)
		climate.weather = zen_weather
	_save_session()
	Profile.mark("visits",island_id)
	Profile.mark("weather",climate.weather)
	weather_elapsed = 0.
	weather_session = 0.
	thought_elapsed = 11.
	stationary = 0.
	survival.reset(mode=="Survival")
	interface.zen_controls = false
	_show("Gameplay")
	Profile.flush()

func _apply_graphics() -> void:
	Engine.max_fps = int(Profile.settings["fps"])
	get_viewport().scaling_3d_scale = float(Profile.settings["resolution"])
	climate.sun.shadow_enabled = bool(Profile.settings["shadows"])
	var performance_level := int(Profile.settings["graphics"])
	var desktop := RenderingServer.get_current_rendering_method()=="forward_plus"
	var ultra := desktop and performance_level==3
	climate.atmosphere.ssao_enabled = ultra
	climate.atmosphere.ssao_radius = 1.7
	climate.atmosphere.ssao_intensity = .65
	climate.atmosphere.ssao_power = 1.13
	climate.atmosphere.volumetric_fog_enabled = ultra
	climate.atmosphere.volumetric_fog_density = .010
	climate.atmosphere.volumetric_fog_albedo = Color("#e2c9ae")
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if performance_level>=2 else Viewport.SCREEN_SPACE_AA_DISABLED
	if ultra:
		get_viewport().msaa_3d = Viewport.MSAA_2X
	else:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED

func _save_session() -> void:
	if mode=="Menu":
		return
	Profile.data["continue"] = {"mode":mode,"island":island_id}
	Profile.dirty = true

func _record_score() -> void:
	if mode=="Survival":
		var old: float = Profile.data["best"][island_id]
		if survival.elapsed>old:
			Profile.data["best"][island_id] = survival.elapsed
			Profile.dirty = true

func _menu() -> void:
	_record_score()
	_save_session()
	Profile.flush()
	mode = "Menu"
	flow.clear()
	survival.reset(false)
	photo_active = false
	_build_island(0)
	_show("Main menu")

func _back() -> void:
	if interface.screen=="Intro":
		_action("intro_done",null)
	elif interface.screen=="Gameplay":
		_show("Pause")
	elif interface.screen=="Pause":
		_resume()
	elif interface.screen=="Photo hidden":
		_show("Photo mode")
	elif interface.screen=="Photo mode":
		_exit_photo()
	elif interface.screen=="Survived":
		_menu()
	elif not flow.is_empty():
		_show(flow.pop_back())
	elif mode!="Menu":
		_show("Pause")
	else:
		_show("Main menu")

func _resume() -> void:
	flow.clear()
	if vegetation_dirty:
		var where := coconut.position
		var requested_time := time_id
		var requested_weather := climate.weather
		_build_island(island_id)
		time_id = requested_time
		climate.set_time(time_id,true)
		climate.weather = requested_weather
		coconut.position = where
		last_position = where
	interface.zen_controls = false
	_show("Gameplay")

func _equip(id: int) -> void:
	var chosen := id if CoconutProgress.unlocked(id) else 0
	Profile.data["cosmetic"] = chosen
	coconut.set_cosmetic(CoconutProgress.COLORS[chosen],chosen)
	if chosen>0:
		Profile.add("outfit")
	Profile.dirty = true

func _action(id: String, value: Variant) -> void:
	if id!="set_value" and id!="capture":
		sound.click()
	if id.begins_with("setting:"):
		Profile.put(id.trim_prefix("setting:"),bool(value))
		_apply_graphics()
		return
	match id:
		"intro_done":
			Profile.data["intro"] = true
			Profile.dirty = true
			Profile.flush()
			_show("Main menu")
		"page":
			_show(str(value),true)
		"mode":
			chosen_mode = str(value)
			_show("Choose an island",true)
		"island":
			_start(chosen_mode,int(value))
		"continue":
			var saved: Dictionary = Profile.data["continue"]
			_start(str(saved.get("mode","Vacation")),int(saved.get("island",0)),true)
		"menu": _menu()
		"pause": _show("Pause")
		"resume": _resume()
		"back": _back()
		"restart": _start(mode,island_id,true)
		"camera": _reset_camera()
		"recover":
			if mode in ["Wander","Survival"]:
				coconut.recover()
		"jump": _jump()
		"photo": _enter_photo()
		"photo_hide": _show("Photo hidden")
		"capture": _take_photo()
		"time":
			time_id = clampi(int(value),0,5)
			climate.set_time(time_id)
			if mode=="Zen" and not photo_active:
				zen_time = time_id
				_save_zen()
		"weather":
			climate.weather = clampi(int(value),0,4)
			if mode=="Zen" and not photo_active:
				zen_weather = climate.weather
				_save_zen()
		"filter":
			photo_filter = int(value)
			_show("Photo mode")
		"postcard":
			postcard = bool(value)
			_show("Photo mode")
		"auto":
			zen_auto = bool(value)
			_save_zen()
			_sync_active()
		"mix":
			zen_mix = int(value)
			_save_zen()
		"progression":
			zen_progression = bool(value)
			_save_zen()
			_sync_active()
		"sleep":
			zen_sleep = int(value)
			sleep_left = [0.,900.,1800.,3600.][zen_sleep]
		"zen_island":
			_start("Zen",int(value))
			_show("Zen settings")
		"equip":
			_equip(int(value))
			Profile.flush()
			_show("Wardrobe")
		"preset": _preset(int(value))
		"fps":
			Profile.put("fps",30 if int(value)==0 else 60)
			_apply_graphics()
		"set_value":
			Profile.put(value[0],value[1])
			if value[0]=="vegetation": vegetation_dirty = true
			if value[0]=="ui": needs_ui_refresh = true
			sound.apply_settings()
			_apply_graphics()
		"category":
			interface.category = int(value)
			_show("Settings")
		"language":
			Profile.put("language",["en","ru","hy"][int(value)])
			Profile.flush()
			_show("Settings")
		"reset_profile":
			Profile.reset_progress()
			_equip(0)
			_menu()
			Profile.data["continue"] = {}
			Profile.dirty = true
			Profile.flush()
			_show("Settings")

func _preset(index: int) -> void:
	Profile.put("graphics",index)
	Profile.put("resolution",[.65,.83,1.,1.][index])
	Profile.put("fps",30 if index==0 else 60)
	Profile.put("water",[.36,.74,.95,1.][index])
	Profile.put("vegetation",[.39,.72,.92,1.][index])
	Profile.put("particles",[.35,.72,.93,1.][index])
	Profile.put("shadows",index!=0)
	vegetation_dirty = true
	_apply_graphics()
	_show("Settings")

func _enter_photo() -> void:
	if mode=="Menu":
		return
	photo_active = true
	photo_before = Vector4(climate.hour,climate.target_hour,float(climate.weather),float(time_id))
	photo_offset = camera.offset
	_show("Photo mode")
	camera.automatic = false

func _exit_photo() -> void:
	photo_active = false
	climate.hour = photo_before.x
	climate.target_hour = photo_before.y
	climate.weather = int(photo_before.z)
	time_id = int(photo_before.w)
	camera.offset = photo_offset
	_show("Gameplay")

func _take_photo() -> void:
	if not photo_active or photo_busy:
		return
	photo_busy = true
	_show("Photo hidden")
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var stamp := Time.get_datetime_string_from_system().replace(":","-")
	var path := "user://photos/%s-%03d.png" % [stamp,Time.get_ticks_msec()%1000]
	var saved := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://photos"))==OK and image.save_png(path)==OK
	_show("Photo mode")
	photo_busy = false
	if saved:
		Profile.add("photos")
		CoconutProgress.check()
		Profile.flush()
	interface.notify(interface.t("Photo saved" if saved else "Photo could not be saved"))

func _jump() -> void:
	if coconut.active and Profile.settings["jump"] and coconut.jump_cooldown<=0.0:
		if not coconut.in_water and coconut.position.y-island.height(coconut.position.x,coconut.position.z)<.74:
			coconut.jump_requested = true
			Profile.add("jumps")
			sound.event("sand",coconut.position,-6.)

func _tap(screen_point: Vector2) -> void:
	if interface.screen=="Photo hidden" and not photo_busy:
		_show("Photo mode")
		return
	if interface.screen!="Gameplay":
		return
	if mode=="Zen":
		interface.zen_controls = not interface.zen_controls
		_show("Gameplay")
		return
	var best := -1
	var gap := 54.*get_viewport().get_visible_rect().size.y/720.
	for i in range(island.marker_nodes.size()):
		var target := island.marker_nodes[i]
		var at := target.global_position
		if not camera.is_position_behind(at) and at.distance_to(coconut.position) < (12. if mode=="Vacation" else 4.5):
			var distance := camera.unproject_position(at).distance_to(screen_point)
			if distance<gap:
				gap = distance
				best = i
	if best>=0:
		_discover(best)
	elif mode=="Vacation":
		for crab: Node3D in island.wildlife.crabs:
			if not camera.is_position_behind(crab.position) and camera.unproject_position(crab.position+Vector3.UP*.15).distance_to(screen_point)<31.:
				if Profile.settings["thoughts"]:
					interface.thought(CoconutProgress.THOUGHTS[4])
				sound.event("sand",crab.position,-8.)
				break

func _discover(index: int) -> void:
	if index==5:
		var clues := 0
		for j in range(5):
			if Profile.data["discoveries"].has("%d_%d" % [island_id,j]):
				clues += 1
		if clues<2:
			return
	var new := Profile.mark("discoveries","%d_%d" % [island_id,index])
	if new:
		if index==4:
			Profile.add("cousins")
		sound.play_ui("chime",-9.)
		Profile.flush()
	interface.notify(interface.t(CoconutProgress.DISCOVERIES[island_id][index]),3.4)

func _splash() -> void:
	Profile.add("splashes")
	sound.event("splash",coconut.position,-3.)
	island.water_entry(coconut.position,climate.clock,float(Profile.settings["particles"]))

func _recovery() -> void:
	if mode=="Survival":
		survival.lose_life()
	_reset_camera()
	last_position = coconut.position

func _impact(strength: float) -> void:
	sound.event("stone" if island_id==1 else "sand",coconut.position,lerpf(-14.,-3.,minf(1.,strength*.12)))
	if not Profile.settings["reduced"]:
		camera.impact(strength)

func _warning(hazard_name: String) -> void:
	interface.notify(interface.t(hazard_name),2.2)
	sound.play_ui("warn",-7.)

func _hit(_lives: int) -> void:
	sound.event("stone",coconut.position,-2.)
	if OS.get_name()=="Android" and Profile.settings["vibration"]:
		Input.vibrate_handheld(65,.47)

func _finish(_seconds: float) -> void:
	_record_score()
	CoconutProgress.check()
	Profile.flush()
	_show("Survived")

func _achievement(title: String) -> void:
	if mode not in ["Menu","Zen"] and interface.screen=="Gameplay":
		interface.notify("◇  "+interface.t(title))
		sound.play_ui("chime",-12.)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(interface):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				_back()
				get_viewport().set_input_as_handled()
			KEY_SPACE:
				if interface.screen=="Gameplay": _jump()
			KEY_R:
				if interface.screen=="Gameplay" and mode in ["Wander","Survival"]: coconut.recover()
			KEY_P:
				if interface.screen=="Gameplay": _enter_photo()
				elif photo_active: _take_photo()
			KEY_TAB:
				if mode=="Zen" and interface.screen=="Gameplay":
					interface.zen_controls = not interface.zen_controls
					_show("Gameplay")
	if needs_ui_refresh and ((event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)):
		needs_ui_refresh = false
		_show(interface.screen)
	if interface.screen in ["Gameplay","Photo mode","Photo hidden"]:
		var ui_hit := false
		if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
			ui_hit = interface.pointer_over_ui(event.position)
		camera.handle(event,Profile.settings,coconut.active,photo_active,ui_hit)

func _physics_process(_delta: float) -> void:
	if is_instance_valid(camera) and is_instance_valid(coconut):
		coconut.move = (Vector3(.72,0,-.31) if trailer_roll else camera.direction()) if coconut.active else Vector3.ZERO

func _process(raw_delta: float) -> void:
	if not is_instance_valid(interface) or not is_instance_valid(island):
		return
	if in_background or (not has_focus and qa_options.is_empty()):
		return
	var playing := interface.screen=="Gameplay" and mode!="Menu"
	var delta := minf(raw_delta,.125)
	var reduced: bool = Profile.settings["reduced"]
	climate.update(delta,reduced)
	var p := coconut.position
	island.animate(climate,p,coconut.wet,Profile.settings["water"],Profile.settings["particles"],reduced)
	contact.position = Vector3(p.x,island.height(p.x,p.z)+.026,p.z)
	contact.visible = p.y-contact.position.y<.79 and contact.position.y>.038
	camera.update_orbit(delta,p,mode,reduced)
	sound.update(delta,climate,island_id,p,coconut.linear_velocity.length() if coconut.active else 0.,coconut.in_water,not playing and mode!="Menu",zen_mix if mode=="Zen" else 0)
	interface.tick(delta,survival.elapsed,survival.lives,Profile.data["best"][island_id],camera.analog,camera.stick_origin,camera.stick_id>=0)
	if playing:
		_active_tick(delta,p,reduced)
	save_elapsed += delta
	if save_elapsed>=SAVE_INTERVAL:
		save_elapsed = 0.
		_record_score()
		Profile.flush()
	if qa_options.has("measure"):
		qa_timing.append(raw_delta*1000.)
		var render_target := get_viewport().get_viewport_rid()
		var cpu := RenderingServer.viewport_get_measured_render_time_cpu(render_target)
		if cpu>0.:
			qa_cpu.append(cpu)
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(render_target)
		if gpu>0.:
			qa_gpu.append(gpu)

func _active_tick(delta: float, p: Vector3, reduced: bool) -> void:
	var moved := Vector2(p.x-last_position.x,p.z-last_position.z).length()
	last_position = p
	Profile.add("active",delta)
	if coconut.active and moved<1.0:
		Profile.add("meters",moved)
		if coconut.in_water: Profile.add("float",delta)
		if island.coast(Vector2(p.x,p.z))<.51:
			Profile.add("grass")
	if moved<delta*.13:
		stationary += delta
		if stationary>Profile.stat("still"):
			Profile.add("still",stationary-Profile.stat("still"))
	else:
		stationary = 0.
	if mode=="Survival":
		survival.advance(delta,reduced)
	elif mode=="Vacation":
		thought_elapsed -= delta
		if thought_elapsed<=0.0 and Profile.settings["thoughts"]:
			interface.thought(CoconutProgress.THOUGHTS[thought_index%CoconutProgress.THOUGHTS.size()])
			thought_elapsed = 28.+float(thought_index%4)*3.1
			thought_index += 1
		weather_elapsed += delta
		if weather_elapsed>75.:
			weather_elapsed = 0.
			climate.weather = (climate.weather+1)%5
	elif mode=="Zen" and sleep_left>0.:
		sleep_left = maxf(0.,sleep_left-delta)
		if sleep_left==0.:
			zen_sleep = 0
			_show("Pause")
	if mode in ["Wander","Survival"]:
		for i in range(island.marker_nodes.size()):
			if island.marker_nodes[i].position.distance_squared_to(p)<1.42 and not Profile.data["discoveries"].has("%d_%d" % [island_id,i]):
				_discover(i)
	weather_session += delta
	progress_elapsed += delta
	if progress_elapsed>1.0:
		progress_elapsed = 0.
		if weather_session>2.0:
			Profile.mark("weather",climate.weather)
		CoconutProgress.check()

func _notification(what: int) -> void:
	if not is_instance_valid(interface):
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if what==NOTIFICATION_APPLICATION_PAUSED:
				in_background = true
			else:
				has_focus = false
			camera.clear_controls()
			_record_score()
			Profile.flush()
			AudioServer.set_bus_mute(0,true)
			_sync_active()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			if what==NOTIFICATION_APPLICATION_RESUMED:
				in_background = false
			else:
				has_focus = true
			if not in_background and has_focus:
				sound.apply_settings()
			_sync_active()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_record_score()
			Profile.flush()

func _qa_setup() -> void:
	if not OS.has_feature("editor"):
		return
	for item in OS.get_cmdline_user_args():
		if item.begins_with("--qa-"):
			var pair := item.trim_prefix("--qa-").split("=",false,1)
			if pair.size()==2:
				qa_options[pair[0]] = pair[1]
	if qa_options.has("trailer"):
		_qa_trailer()
		return
	if not qa_options.has("capture") and not qa_options.has("measure"):
		return
	Profile.settings["language"] = qa_options.get("language","en")
	Profile.settings["ui"] = float(qa_options.get("ui","1.0"))
	if qa_options.has("fps"):
		Engine.max_fps = int(qa_options["fps"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),qa_options.has("measure"))
	if qa_options.has("preset"):
		_preset(clampi(int(qa_options["preset"]),0,3))
		vegetation_dirty = false
	if qa_options.has("fps"):
		Engine.max_fps = int(qa_options["fps"])
	Profile.data["intro"] = true
	if qa_options.has("mode"):
		_start(qa_options["mode"],int(qa_options.get("island","0")))
	if qa_options.has("time"):
		time_id = int(qa_options["time"])
		climate.set_time(time_id,true)
		climate.is_advancing = false
	if qa_options.has("weather"):
		climate.weather = int(qa_options["weather"])
	if qa_options.has("orbit"):
		camera.yaw += float(qa_options["orbit"])
	if qa_options.has("pitch"):
		camera.pitch = float(qa_options["pitch"])
	if qa_options.has("distance"):
		camera.distance = float(qa_options["distance"])
	if qa_options.has("player"):
		var coords: PackedStringArray = qa_options["player"].split(",")
		if coords.size()==2:
			var destination := island.ground(Vector2(float(coords[0]),float(coords[1])))+Vector3.UP*.60
			coconut.position = destination
			last_position = destination
			camera.focus_point = destination
			if coconut.active and destination.y<.5:
				coconut.linear_velocity = Vector3(.2,0,-.53)
	if qa_options.has("pan"):
		var parts: PackedStringArray = qa_options["pan"].split(",")
		if parts.size()==3:
			camera.offset = Vector3(float(parts[0]),float(parts[1]),float(parts[2]))
	if qa_options.has("page"):
		interface.category = int(qa_options.get("category","0"))
		if qa_options["page"] in ["Photo mode","Photo hidden"]:
			_enter_photo()
			postcard = qa_options.has("postcard")
			photo_filter = int(qa_options.get("filter","0"))
		_show(qa_options["page"])
	elif mode=="Menu":
		_show("Main menu")
	_qa_record()

func _qa_record() -> void:
	await get_tree().create_timer(float(qa_options.get("delay","2.0"))).timeout
	qa_timing.clear()
	qa_gpu.clear()
	qa_cpu.clear()
	if qa_options.has("measure"):
		await get_tree().create_timer(float(qa_options["measure"])).timeout
		qa_timing.sort()
		if qa_timing.size()>0:
			print("FRAME_MS count=%d median=%.2f p95=%.2f p99=%.2f" % [
				qa_timing.size(),qa_timing[int(qa_timing.size()*.5)],qa_timing[int(qa_timing.size()*.95)],qa_timing[int(qa_timing.size()*.99)]])
		qa_cpu.sort()
		if qa_cpu.size()>0:
			print("VIEWPORT_CPU_MS count=%d median=%.2f p95=%.2f" % [qa_cpu.size(),qa_cpu[int(qa_cpu.size()*.5)],qa_cpu[int(qa_cpu.size()*.95)]])
		qa_gpu.sort()
		if qa_gpu.size()>0:
			print("GPU_MS count=%d median=%.2f p95=%.2f p99=%.2f" % [
				qa_gpu.size(),qa_gpu[int(qa_gpu.size()*.5)],qa_gpu[int(qa_gpu.size()*.95)],qa_gpu[int(qa_gpu.size()*.99)]])
	if qa_options.has("capture"):
		await RenderingServer.frame_post_draw
		var result := get_viewport().get_texture().get_image().save_png(qa_options["capture"])
		print("CAPTURE ",result)
	get_tree().quit()

func _qa_trailer() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var order: Array[int] = [0,2,1,3,4]
	for index in order:
		_start("Wander" if index==1 else "Zen",index)
		trailer_roll = index==1
		if index==1:
			_show("Photo hidden")
			coconut.set_active(true)
			camera.distance = 6.8
		else:
			camera.distance = 6.4 if index==2 else 7.4
		camera.interaction_time = 8.0
		weather_session = 0.0
		if index==3:
			climate.weather = 2
		if index==0:
			climate.set_time(0,true)
		var original := camera.yaw
		for frame in range(105):
			await get_tree().process_frame
			camera.yaw = original + smoothstep(0.,105.,float(frame))*.34
	trailer_roll = false
	_menu()
	await get_tree().create_timer(2.45).timeout
	get_tree().quit()
