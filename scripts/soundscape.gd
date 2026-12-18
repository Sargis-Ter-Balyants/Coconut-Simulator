class_name CoconutSoundscape
extends Node3D

const BUSES: PackedStringArray = ["Ambience","Music","Effects","UI"]
const LAYERS: PackedStringArray = ["surf","wash","wind","palms","rain","falls","crickets","music","rolling"]
var layers: Dictionary[String,AudioStreamPlayer] = {}
var clips: Dictionary[String,AudioStream] = {}
var event_voices: Array[AudioStreamPlayer3D] = []
var ui_voice: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var last_bird: float = 0.0
var last_thunder: float = -20.0
var voice_index: int = 0
var silent_driver: bool = false

func _ready() -> void:
	silent_driver = AudioServer.get_driver_name()=="Dummy"
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus_name)
	apply_settings()
	for name_key in LAYERS:
		var player := AudioStreamPlayer.new()
		var audio := load("res://assets/audio/"+name_key+".wav") as AudioStreamWAV
		audio = audio.duplicate() as AudioStreamWAV
		audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
		audio.loop_end = int(audio.get_length()*audio.mix_rate)
		player.stream = audio
		player.bus = "Music" if name_key=="music" else ("Effects" if name_key=="rolling" else "Ambience")
		player.volume_db = -70.
		player.pitch_scale = rng.randf_range(.98,1.02)
		add_child(player)
		if not silent_driver:
			player.play(rng.randf_range(0.,audio.get_length()*.77))
		layers[name_key] = player
	for clip: String in ["bird","thunder","splash","sand","stone","click","chime","warn"]:
		clips[clip] = load("res://assets/audio/"+clip+".wav")
	for i in range(9):
		var voice := AudioStreamPlayer3D.new()
		voice.max_distance = 47.0
		voice.unit_size = 8.0
		add_child(voice)
		event_voices.append(voice)
	ui_voice = AudioStreamPlayer.new()
	ui_voice.bus = "UI"
	add_child(ui_voice)

func apply_settings() -> void:
	for pair: Array in [["Master","master"],["Ambience","ambience"],["Music","music"],["Effects","effects"],["UI","ui_sound"]]:
		var idx := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(idx,linear_to_db(maxf(.0001,float(Profile.settings[pair[1]]))))
		AudioServer.set_bus_mute(idx,float(Profile.settings[pair[1]])<.001)

func click() -> void:
	play_ui("click",-12.)

func play_ui(id: String, db: float) -> void:
	if silent_driver: return
	ui_voice.stream = clips[id]
	ui_voice.volume_db = db
	ui_voice.play()

func event(id: String, at: Vector3, db: float, bus: String = "Effects") -> void:
	if silent_driver: return
	var voice := event_voices[voice_index]
	voice_index = (voice_index+1)%event_voices.size()
	voice.position = at
	voice.bus = bus
	voice.stream = clips[id]
	voice.pitch_scale = rng.randf_range(.88,1.12)
	voice.volume_db = db
	voice.play()

func update(delta: float, climate: IslandClimate, island: int, p: Vector3, speed: float, wet: bool, quiet: bool, mix_mode: int) -> void:
	var roll := minf(1.,speed*.20) if not wet else 0.
	var shore := lerpf(.44,1.,smoothstep(0.,.97,Vector2(p.x,p.z).length()/22.))
	var active := .27 if quiet else 1.0
	if mix_mode==3:
		active = 0.0
	var water := 1.0 if mix_mode==0 or mix_mode==1 else .15
	var nature := 1.0 if mix_mode==0 or mix_mode==2 else .12
	var weights: Array[float] = [
		shore*.86*water,shore*.52*water,(.25+climate.rain*.56)*nature,.19*nature,climate.rain*.81*nature,
		(.88 if island==3 else 0.0)*water,(climate.night*.62+.22*float(island==3))*nature,.88,roll*.64
	]
	for i in range(LAYERS.size()):
		var sound := layers[LAYERS[i]]
		var db := linear_to_db(maxf(.00019,weights[i]*active))
		sound.volume_db = lerpf(sound.volume_db,db,1.0-exp(-delta*2.9))
	layers["rolling"].pitch_scale = .80+minf(.77,speed*.081)
	if quiet or mix_mode in [1,3]:
		return
	if climate.active_clock>last_bird and climate.night<.6 and climate.rain<.55:
		last_bird = climate.active_clock+rng.randf_range(5.7,15.9)
		event("bird",p+Vector3(rng.randf_range(-16,16),6.5,-8),-9.,"Ambience")
	if climate.rain>.79 and climate.active_clock>last_thunder+16.0:
		last_thunder = climate.active_clock+rng.randf_range(0,6)
		event("thunder",p+Vector3(-14,8,-17),-7.,"Ambience")

func stop_all() -> void:
	for player: AudioStreamPlayer in layers.values():
		player.stop()
	for voice in event_voices:
		voice.stop()
	ui_voice.stop()
