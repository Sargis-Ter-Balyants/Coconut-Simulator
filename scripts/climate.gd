class_name IslandClimate
extends Node

const TIMES: PackedStringArray = ["Sunrise","Morning","Midday","Afternoon","Sunset","Night"]
const WEATHER: PackedStringArray = ["Clear","Cloudy","Rain","Tropical storm","Mist"]
const HOURS: Array[float] = [.262,.34,.5,.643,.719,.93]
const CLOUDS: Array[float] = [.25,.64,.79,.95,.58]
const PRECIPITATION: Array[float] = [0.0,0.0,.64,1.0,.07]
const HAZE: Array[float] = [0.0,.12,.25,.46,.83]
var hour: float = .34
var target_hour: float = .34
var weather: int = 0
var rain: float = 0.0
var mist: float = 0.0
var cloud: float = .25
var night: float = 0.0
var clock: float = 0.0
var wind: Vector2 = Vector2(.91,.41)
var upper_sky: Color = Color("#3689b6")
var active_clock: float = 0.0
var sun: DirectionalLight3D
var atmosphere: Environment
var sky: ShaderMaterial
var sky_tick: float = .2
var is_advancing: bool = true

func _ready() -> void:
	var world := WorldEnvironment.new()
	atmosphere = Environment.new()
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.sky = Sky.new()
	atmosphere.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	atmosphere.sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky = ShaderMaterial.new()
	sky.shader = preload("res://shaders/sky.gdshader")
	atmosphere.sky.sky_material = sky
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_sky_contribution = 0.0
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	atmosphere.tonemap_exposure = .96
	atmosphere.fog_height_density = .035
	atmosphere.fog_height = .1
	atmosphere.adjustment_enabled = true
	atmosphere.adjustment_saturation = .94
	atmosphere.fog_enabled = true
	atmosphere.fog_sky_affect = 0.0
	world.environment = atmosphere
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 36.0
	sun.shadow_bias = .085
	sun.shadow_normal_bias = .42
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance = 1.6
	add_child(sun)
	update(1.0, false)

func set_time(index: int, immediate: bool = false) -> void:
	target_hour = HOURS[clampi(index,0,HOURS.size()-1)]
	if immediate:
		hour = target_hour
		update(0.0,false)

func update(delta: float, reduced: bool) -> void:
	active_clock += delta
	clock += delta*(.55 if reduced else 1.0)
	if is_advancing:
		target_hour = fposmod(target_hour + delta / 670.0,1.0)
	hour = fposmod(hour + wrapf(target_hour-hour,-.5,.5)*(1.-exp(-delta*1.65)),1.0)
	var blend := 1.0-exp(-delta*.85)
	rain = lerpf(rain,PRECIPITATION[weather],blend)
	cloud = lerpf(cloud,CLOUDS[weather],blend)
	mist = lerpf(mist,HAZE[weather],blend)
	var solar := sin((hour-.24)*TAU)
	night = 1.0-smoothstep(-.18,.085,solar)
	var warm := (1.0-smoothstep(.04,.61,absf(solar)))*(1.0-night)
	var direction := Vector3(cos(hour*TAU)*.79, maxf(.045,absf(solar)*.91), -.69).normalized()
	if night>.7:
		direction = Vector3(-.22,.36,-.91).normalized()
	sun.basis = Basis.looking_at(-direction)
	var sunset := Color("#ffc078")
	var light_tint := Color("#fff0d2").lerp(sunset,warm).lerp(Color("#83a7ff"),night)
	var horizon := Color("#b1dbd9").lerp(Color("#f3a674"),warm).lerp(Color("#25436b"),night)
	var high := Color("#3689b6").lerp(Color("#495e8c"),warm*.64).lerp(Color("#101d44"),night)
	upper_sky = high.lerp(Color("#455d70"),rain*.62)
	var haze_color := horizon.lerp(Color("#91a6ae"),mist*.6)
	sun.light_color = light_tint
	sun.light_energy = lerpf(1.06,.38,night) * (1.0-mist*.37-rain*.29)
	atmosphere.ambient_light_color = Color("#d6eafe").lerp(Color("#789bd7"),night)
	atmosphere.ambient_light_energy = lerpf(.60,.46,night)
	atmosphere.fog_light_color = haze_color
	atmosphere.fog_density = .0035 + mist*.016 + rain*.003
	sky_tick += delta
	if sky_tick >= .30 or delta == 0.0:
		sky_tick = 0.0
		sky.set_shader_parameter("zenith",upper_sky)
		sky.set_shader_parameter("glow",haze_color)
		sky.set_shader_parameter("sun_tint",light_tint)
		sky.set_shader_parameter("sun",direction)
		sky.set_shader_parameter("night",night)
		sky.set_shader_parameter("cloud_cover",cloud)
		sky.set_shader_parameter("mist",mist)
		sky.set_shader_parameter("drift",clock*.013)

func wave_at(point: Vector3) -> float:
	return (sin(point.x*.72+point.z*.39+clock*1.7)*.074 + cos(point.z*1.28-point.x*.3-clock*2.15)*.041) * (1.0+rain) * (1.0-smoothstep(34.,70.,Vector2(point.x,point.z).length()))
