class_name CoconutBody
extends RigidBody3D

signal recovered
signal splashed
signal impacted(strength: float)
var model: Node3D
var finish: ShaderMaterial
var home: Vector3
var move: Vector3
var island: CoconutIsland
var climate: IslandClimate
var wet: float = 0.0
var sand: float = .14
var in_water: bool = false
var active: bool = false
var jump_requested: bool = false
var jump_cooldown: float = 0.0
var grace: float = 0.0
var last_impact: int = -600

func _ready() -> void:
	mass = 1.75
	collision_layer = 2
	collision_mask = 1
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	var friction := PhysicsMaterial.new()
	friction.friction = .91
	friction.bounce = .19
	physics_material_override = friction
	linear_damp = .39
	angular_damp = .54
	freeze = true
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = .57
	collision.shape = shape
	add_child(collision)
	model = IslandModels.coconut()
	add_child(model)
	finish = (model.get_node("Shell") as MeshInstance3D).material_override as ShaderMaterial
	body_entered.connect(_impact)

func at_spawn(spawn: Vector3) -> void:
	home = spawn
	recover(false)

func recover(emit_event: bool = true) -> void:
	global_transform = Transform3D(Basis(Vector3.UP,.16),home)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	wet = 0.0
	sand = .14
	in_water = false
	grace = .6
	reset_physics_interpolation()
	if emit_event:
		recovered.emit()

func set_active(value: bool) -> void:
	active = value
	freeze = not value

func set_cosmetic(color: Color, index: int) -> void:
	finish.set_shader_parameter("tint",color)
	finish.set_shader_parameter("finish",index)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(climate) or not is_instance_valid(island):
		return
	finish.set_shader_parameter("wetness",maxf(wet,climate.rain*.46))
	finish.set_shader_parameter("sand",sand)
	if not active:
		return
	jump_cooldown = maxf(0.0,jump_cooldown-delta)
	grace = maxf(0.0,grace-delta)
	var p := global_position
	var water := climate.wave_at(p)
	var submerged := clampf((water+.46-p.y)/.81,0.0,1.0)
	var feet := island.height(p.x,p.z)
	if p.y< -3.5 or Vector2(p.x,p.z).length()>37.5:
		recover()
		return
	if submerged>.14:
		if not in_water and grace<=0.0:
			splashed.emit()
		in_water = true
		sand = maxf(0.,sand-delta*.68)
		wet = clampf(wet+delta*1.9,0.0,1.0)
		apply_central_force(Vector3.UP*(submerged*mass*22.)-linear_velocity*submerged*3.3)
		apply_central_force(Vector3(sin(climate.clock*1.2),0,cos(climate.clock))*(.85+climate.rain*2.)*submerged)
	else:
		in_water = false
		wet = maxf(0.0,wet-delta*.074)
		if p.y-feet<.67 and island.id in [0,2,3]:
			sand = minf(.72,sand+delta*minf(5.,linear_velocity.length())*.028)
	if move.length_squared()>.002:
		apply_torque(Vector3.UP.cross(move)*9.8)
		apply_central_force(move*(1.85 if submerged<.1 else 5.9))
	if jump_requested and p.y-feet<.74 and not in_water and jump_cooldown<=0.0:
		apply_central_impulse(Vector3.UP*4.7)
		jump_cooldown = .65
	jump_requested = false

func _impact(_other: Node) -> void:
	var now := Time.get_ticks_msec()
	var strength := linear_velocity.length()
	if active and strength>2.3 and now-last_impact>260:
		last_impact = now
		impacted.emit(strength)
