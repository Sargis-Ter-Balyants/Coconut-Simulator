class_name IslandSurvival
extends Node3D

signal warning(name: String)
signal hit(lives_left: int)
signal ended(seconds: float)
const HAZARDS: PackedStringArray = ["Rogue wave","Crab patrol","Falling frond","Crosswind"]
var elapsed: float = 0.0
var lives: int = 3
var next_at: float = 5.0
var since_warning: float = 0.0
var safe_until: float = 0.0
var kind: int = -1
var sequence: int = 0
var running: bool = false
var point: Vector3
var hazard: MeshInstance3D
var ring: MeshInstance3D
var danger: StandardMaterial3D
var lane: MeshInstance3D
var hazard_materials: Array[StandardMaterial3D] = []
var hazard_meshes: Array[Mesh] = []
var world: CoconutIsland
var coconut: CoconutBody

func _ready() -> void:
	danger = IslandModels.material(Color("#ffaf68"),.55,.84)
	danger.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	danger.albedo_color.a = .88
	var band := TorusMesh.new()
	band.inner_radius = 1.45
	band.outer_radius = 1.54
	band.rings = 24
	band.ring_segments = 7
	ring = IslandModels.mesh_node(band,danger)
	add_child(ring)
	var lane_material := IslandModels.material(Color(.98,.57,.25,.22),.77,.12)
	lane_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	lane = IslandModels.box(Vector3.ONE,Vector3.ZERO,lane_material)
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lane)
	hazard_materials = [
		IslandModels.material(Color("#73d6dc"),.33,.34),
		IslandModels.material(Color("#e7784a"),.7),
		IslandModels.material(Color("#8ca056"),.79),
		IslandModels.material(Color(.73,.94,.89,.47),.49,.35)
	]
	hazard_materials[3].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wave := IslandModels.ellipsoid(Vector3(.5,.56,.5),8,19,.13)
	var frond := IslandModels.frond(.8,.38,9,Color("#657e42"),.16)
	hazard_materials[2].vertex_color_use_as_albedo = true
	hazard_materials[2].cull_mode = BaseMaterial3D.CULL_DISABLED
	hazard_meshes = [wave,IslandModels.ellipsoid(Vector3(.5,.55,.5),8,15,.16),frond,wave]
	hazard = IslandModels.box(Vector3.ONE,Vector3.ZERO,danger)
	add_child(hazard)
	reset(false)

func reset(enabled: bool = true) -> void:
	running = enabled
	elapsed = 0.0
	lives = 3
	next_at = 5.0
	kind = -1
	sequence = 0
	safe_until = .8
	ring.hide()
	lane.hide()
	hazard.hide()

func advance(delta: float, reduced: bool) -> void:
	if not running:
		return
	elapsed += delta
	var player := coconut.position
	if kind == -1 and elapsed>=next_at:
		kind = sequence%4
		sequence+=1
		since_warning = elapsed
		point = world.ground(Vector2(player.x,player.z))
		point.y = maxf(.11,point.y)+.18
		ring.position = point
		ring.scale = Vector3.ONE
		ring.show()
		if kind!=2:
			var footprint: Vector2 = [Vector2(8.4,13.8),Vector2(12.4,2.0),Vector2.ZERO,Vector2(9.5,4.6)][kind]
			_mark_lane(footprint)
		hazard.mesh = hazard_meshes[kind]
		hazard.material_override = hazard_materials[kind]
		hazard.hide()
		warning.emit(HAZARDS[kind])
	if kind == -1:
		return
	var time := elapsed-since_warning
	var cue := 2.25 if kind==2 else 1.9
	var span := 1.9 if kind in [0,1] else 1.25
	var phase := clampf((time-cue)/span,0.,1.)
	var at := point
	if time<cue:
		if not reduced:
			ring.scale = Vector3.ONE*(1.0+.10*sin(time*8.0))
		return
	ring.hide()
	hazard.show()
	match kind:
		0:
			at.z += lerpf(-6.,6.,phase)
			hazard.scale = Vector3(7.5,.58,.80)
		1:
			at.x += lerpf(-5.3,5.3,phase)
			hazard.scale = Vector3(.87,.62,1.05)
		2:
			at.y += maxf(.0,1.-phase*3.8)*6.8
			hazard.scale = Vector3(1.6,.17,.73)
		3:
			at.x += lerpf(3.6,-3.6,phase)
			hazard.scale = Vector3(1.30,.22,3.6)
	if kind!=2:
		at.y = maxf(.18,world.height(at.x,at.z))+.16
	hazard.position = at
	var gap := (player-at).abs()
	var half := hazard.scale*.5+Vector3(.49,1.03,.49)
	if gap.x<half.x and gap.z<half.z and gap.y<half.y and elapsed>safe_until:
		var shove := Vector3(player.x-at.x,.55,player.z-at.z).normalized()
		coconut.apply_central_impulse(shove*(3.4+minf(elapsed*.034,3.0)))
		lose_life()
	if phase>=1.0:
		kind = -1
		lane.hide()
		hazard.hide()
		next_at = elapsed + maxf(.64,2.8-elapsed*.019)

func _mark_lane(footprint: Vector2) -> void:
	const STEPS: int = 12
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(STEPS+1):
		for x in range(STEPS+1):
			var q := Vector2(point.x,point.z) + (Vector2(x,z)/STEPS-Vector2.ONE*.5)*footprint
			var h := maxf(.19,world.height(q.x,q.y))+.036
			shape.set_normal(Vector3.UP)
			shape.add_vertex(Vector3(q.x,h,q.y))
	for z in range(STEPS):
		for x in range(STEPS):
			var a := z*(STEPS+1)+x
			var b := a+STEPS+1
			for index: int in [a,a+1,b,a+1,b+1,b]:
				shape.add_index(index)
	lane.mesh = shape.commit()
	lane.show()

func lose_life() -> void:
	if not running or elapsed<safe_until:
		return
	lives -= 1
	safe_until = elapsed+2.3
	hit.emit(lives)
	if lives==0:
		running = false
		ring.hide()
		lane.hide()
		hazard.hide()
		ended.emit(elapsed)
