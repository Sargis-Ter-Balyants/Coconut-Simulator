class_name CoconutIsland
extends Node3D

const NAMES: PackedStringArray = ["Tropical Paradise","Volcanic Island","Sunset Lagoon","Rainforest Beach","Bioluminescent Bay"]
const SUBTITLES: PackedStringArray = ["Ivory sand and a pier to nowhere","Black sand beneath a sleeping volcano","An old skiff in a sheltered lagoon","A waterfall behind the palms","Moonlit coves and living light"]
const ARRIVAL_YAWS: Array[float] = [.23,.51,-.26,2.0,-.39]
const SCALES: Array[Vector2] = [Vector2(23,18),Vector2(25,20),Vector2(25,22),Vector2(22,25),Vector2(26,19)]
const STARTS: Array[Vector2] = [Vector2(0,-11.9),Vector2(1,-13.7),Vector2(-4,-12),Vector2(0,-16.2),Vector2(1,-13.6)]
const SAND: Array[Color] = [Color("#f0d3a0"),Color("#45434c"),Color("#f1bc86"),Color("#c8bc89"),Color("#a6aec9")]
const SHALLOWS: Array[Color] = [Color("#35e8c5"),Color("#469a9d"),Color("#5ccdb3"),Color("#43b3a4"),Color("#279abd")]
const DEEP: Array[Color] = [Color("#086884"),Color("#1a536d"),Color("#14747e"),Color("#166671"),Color("#143160")]
const ROCK: Array[Color] = [Color("#8a9c85"),Color("#36323a"),Color("#af917e"),Color("#52644f"),Color("#4e6381")]
const MARKS: Array[Vector2] = [Vector2(3,-13),Vector2(-6,-12),Vector2(9,-9),Vector2(-11,-5),Vector2(4,5),Vector2(-8,8)]
var id: int = 0
var terrain_mat: ShaderMaterial
var sea_mat: ShaderMaterial
var leaf_mat: ShaderMaterial
var rock_mat: ShaderMaterial
var wood: StandardMaterial3D
var rng := RandomNumberGenerator.new()
var marker_nodes: Array[Node3D] = []
var wildlife: IslandWildlife
var vapor: GPUParticles3D
var rain_fx: GPUParticles3D
var fall_mat: ShaderMaterial
var density: float = 1.0
var splash: GPUParticles3D
var splash_origin: Vector3 = Vector3(0,-5,0)

func build(index: int, vegetation: float) -> void:
	id = index
	density = vegetation
	rng.seed = 7152 + id*324
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = preload("res://shaders/sand.gdshader")
	terrain_mat.set_shader_parameter("base",SAND[id])
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = preload("res://shaders/leaves.gdshader")
	rock_mat = ShaderMaterial.new()
	rock_mat.shader = preload("res://shaders/stone.gdshader")
	rock_mat.set_shader_parameter("tint",ROCK[id])
	rock_mat.set_shader_parameter("moss",.82 if id==3 else .05)
	wood = IslandModels.material(Color("#886142"))
	_terrain()
	_water()
	_coast_detail()
	match id:
		0: _paradise()
		1: _volcanic()
		2: _lagoon()
		3: _rainforest()
		4: _bioluminescent()
	_shore_objects()
	_discoveries()
	wildlife = IslandWildlife.new()
	add_child(wildlife)
	wildlife.build(self)
	rain_fx = _particles(Vector3(0,9,0),Color("#b7def1"),Vector3(.016,.73,.016),460,1.15,Vector3(24,.4,24),Vector3(1,-17,1))
	rain_fx.emitting = false
	splash = _particles(Vector3.ZERO,Color(.73,.92,.87,.70),Vector3(.028,.069,.028),26,.66,Vector3(.23,.045,.23),Vector3(0,2.5,0))
	splash.one_shot = true
	splash.emitting = false
	var splash_motion := splash.process_material as ParticleProcessMaterial
	splash_motion.spread = 68.
	splash_motion.gravity = Vector3.DOWN*7.5

func coast(q: Vector2) -> float:
	var uv := q / SCALES[id]
	var angle := atan2(uv.y,uv.x+.00001)
	var radius := 1.0+sin(angle*3.0+id)*.12+cos(angle*5.0)*.07
	if id == 2:
		radius -= .39*pow(maxf(0.0,cos(angle+1.23)),5.0)
	if id == 4:
		radius -= .30*pow(maxf(0.0,cos(angle-1.6)),7.0)
	return uv.length()/radius

func height(x: float, z: float) -> float:
	var r := coast(Vector2(x,z))
	var h := (1.0-r)*2.8-.07
	var interior := 1.0-smoothstep(.71,1.01,r)
	h += (sin(x*.29+z*.11)*.19 + cos(z*.38-x*.15)*.19)*interior
	match id:
		1: h += 2.7*exp(-Vector2(x+10,z-5).length_squared()/58.0)
		2: h += 1.2*exp(-Vector2(x-13,z-1).length_squared()/35.0)
		3: h += 4.8*exp(-Vector2(x+9,z-4).length_squared()/61.0)
		4: h += 1.8*exp(-Vector2(x-11,z+2).length_squared()/42.0)
	if id == 0:
		var shelf := Vector2(x,z).distance_to(STARTS[0])
		h = lerpf(.54,h,smoothstep(1.65,4.46,shelf))
	return maxf(-2.05,h)

func ground(p: Vector2) -> Vector3:
	return Vector3(p.x,height(p.x,p.y),p.y)

func spawn_point() -> Vector3:
	return ground(STARTS[id])+Vector3.UP*.605

func _terrain() -> void:
	const SIDE: int = 92
	const WIDTH: float = 70.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(SIDE+1):
		for i in range(SIDE+1):
			var q := Vector2(i,j)*(WIDTH/SIDE)-Vector2.ONE*(WIDTH*.5)
			surface.add_vertex(ground(q))
	for j in range(SIDE):
		for i in range(SIDE):
			var a := j*(SIDE+1)+i
			var b := a+SIDE+1
			for index: int in [a,a+1,b,a+1,b+1,b]:
				surface.add_index(index)
	surface.generate_normals()
	var mesh := surface.commit()
	var sand := IslandModels.mesh_node(mesh,terrain_mat)
	add_child(sand)
	sand.create_trimesh_collision()
	var body := sand.get_child(0) as StaticBody3D
	body.collision_mask = 0

func _water() -> void:
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = preload("res://shaders/ocean.gdshader")
	sea_mat.set_shader_parameter("shallow",SHALLOWS[id])
	sea_mat.set_shader_parameter("deep",DEEP[id])
	sea_mat.set_shader_parameter("coast_scale",SCALES[id])
	sea_mat.set_shader_parameter("island",id)
	sea_mat.set_shader_parameter("glow",1.0 if id==4 else 0.0)
	var near_mesh := PlaneMesh.new()
	near_mesh.size = Vector2(76,76)
	near_mesh.subdivide_width = 87
	near_mesh.subdivide_depth = 87
	var ocean := IslandModels.mesh_node(near_mesh,sea_mat)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	var far_ocean := PlaneMesh.new()
	far_ocean.size = Vector2(455,455)
	var distant := IslandModels.mesh_node(far_ocean,sea_mat,Vector3(0,-.28,0))
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(distant)

func _coast_detail() -> void:
	var palm_positions: Array[Vector2] = [Vector2(-4.6,-9.8),Vector2(5.4,-8.8),Vector2(7.0,-12.0),Vector2(-8,-9),Vector2(9,-5)]
	if id == 1:
		palm_positions = [Vector2(10,-8),Vector2(12,-5)]
	elif id == 2:
		palm_positions = [Vector2(-9,-8),Vector2(-10,-5),Vector2(6,-11),Vector2(10,-8)]
	elif id == 3:
		palm_positions = [Vector2(-5,-15),Vector2(4,-14),Vector2(-7,-11),Vector2(8,-9)]
	elif id == 4:
		palm_positions = [Vector2(-5,-11),Vector2(6,-10),Vector2(9,-9)]
	for q in palm_positions:
		_palm(ground(q),rng.randf_range(3.0,4.9),rng.randf_range(-1.2,1.2))
	if id != 1:
		var extra := int((30 if id==3 else 13)*density)
		for i in range(extra):
			var q := Vector2(rng.randf_range(-15,15),rng.randf_range(-6,14))
			if coast(q)<.8:
				_palm(ground(q),rng.randf_range(2.7,4.6),rng.randf_range(-.8,.8))
	for i in range(24):
		var side := -1.0 if i%2==0 else 1.0
		var q := Vector2(side*rng.randf_range(5.7,17.0),rng.randf_range(-16.0,11.0))
		if coast(q)<1.0:
			var size := rng.randf_range(.28,1.32)
			_boulder(ground(q),Vector3(size,size*.68,size*.79), i<10)
	_tufts()
	var offshore := IslandModels.material(ROCK[id].lerp(Color("#365b69"),.54))
	for i in range(5):
		var shapes: Array[Vector3] = [Vector3(14,3.9,7),Vector3(9,6.2,7),Vector3(7,3.9,5),Vector3(9,2.1,6),Vector3(6,1.5,5)]
		var locations: Array[Vector3] = [Vector3(-52,-1,-91),Vector3(-46,-1,-95),Vector3(-38,-1,-91),Vector3(-31,-1,-95),Vector3(-25,-1,-89)]
		add_child(IslandModels.mesh_node(IslandModels.ellipsoid(shapes[i],11,18,.15),offshore,locations[i]))

func _palm(at: Vector3, tall: float, lean: float) -> void:
	var palm := Node3D.new()
	palm.position = at
	palm.rotation.y = rng.randf_range(0,TAU)
	add_child(palm)
	var stem := ShaderMaterial.new()
	stem.shader = preload("res://shaders/trunk.gdshader")
	stem.set_shader_parameter("tint",Color("#9c774e").lerp(Color("#725744"),rng.randf()))
	palm.add_child(IslandModels.mesh_node(IslandModels.palm_trunk(tall,lean),stem))

	var crown := Vector3(lean,tall,.38)
	var green := Color("#325326").lerp(Color("#537c38"),rng.randf_range(.18,.68))
	var leaf_mesh := IslandModels.palm_frond(tall*.57,.64,17,green,tall*.30)
	var upright := IslandModels.palm_frond(tall*.42,.48,14,Color("#6a7f3e"),.046)
	var shorter := IslandModels.frond(tall*.52,.51,10,green,tall*.26)
	for j in range(10):
		var close_detail := at.distance_to(spawn_point())<13.8 and density>=.55
		var leaf := IslandModels.mesh_node((leaf_mesh if j<7 else upright) if close_detail else shorter,leaf_mat,crown)
		leaf.rotation = Vector3(rng.randf_range(-.25,.25),j*TAU/7.,rng.randf_range(-.15,.14)+(0.19 if j>=7 else 0.0))
		palm.add_child(leaf)
		leaf.visibility_range_end = 55.0
		leaf.visibility_range_end_margin = 6.0
		if close_detail:
			leaf.visibility_range_end = 25.
			var lod := IslandModels.mesh_node(shorter,leaf_mat,crown)
			lod.rotation = leaf.rotation
			lod.visibility_range_begin = 25.
			lod.visibility_range_end = 55.
			palm.add_child(lod)
	var nuts := IslandModels.material(Color("#94834d"))
	for j in range(3):
		var u := j*TAU/3.
		palm.add_child(IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.14,.20,.14),6,9,.04),nuts,crown+Vector3(cos(u)*.15,-.19,sin(u)*.15)))
	IslandModels.collider(palm,Vector3(.26,tall*.8,.26),Vector3(0,tall*.4,0))

func _tufts() -> void:
	var tuft := IslandModels.frond(.53,.19,6,Color("#688749") if id!=1 else Color("#77623d"),-.38)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = tuft
	var transforms: Array[Transform3D] = []
	for i in range(int((420 if id==3 else 280)*density)):
		var q := Vector2(rng.randf_range(-20,20),rng.randf_range(-18,18))
		var c := coast(q)
		if c < .87 and q.distance_to(STARTS[id])>2.2 and (id!=1 or i%3==0):
			var scale_factor := rng.randf_range(.52,1.5)
			var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale_factor)
			transforms.append(Transform3D(basis,ground(q)))
	batch.instance_count = transforms.size()
	for i in range(transforms.size()):
		batch.set_instance_transform(i,transforms[i])
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = batch
	grass.material_override = leaf_mat
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)

func _boulder(at: Vector3, size: Vector3, solid: bool) -> void:
	var node := IslandModels.mesh_node(IslandModels.ellipsoid(size,9,13,.18),rock_mat,at+Vector3.UP*size.y*.39)
	node.rotation.y = rng.randf_range(0,TAU)
	add_child(node)
	if solid:
		IslandModels.collider(self,size*1.48,node.position,node.rotation.y)

func _pier(x: float, z: float, length: float) -> void:
	var boards: Array[ShaderMaterial] = []
	for color: Color in [Color("#967552"),Color("#b78c61"),Color("#7c604b"),Color("#ad8560")]:
		var timber := ShaderMaterial.new()
		timber.shader = preload("res://shaders/deck.gdshader")
		timber.set_shader_parameter("tint",color)
		boards.append(timber)
	var count := roundi(length/.38)
	for i in range(count):
		var deck := IslandModels.box(Vector3(2.05+rng.randf_range(-.08,.08),.13,.357),Vector3(x,.57,z-i*.38),boards[i%4])
		deck.rotation.y = rng.randf_range(-.018,.018)
		add_child(deck)
	for i in range(0,count,5):
		for side: float in [-.87,.87]:
			var pos := Vector3(x+side,.55,z-i*.38)
			add_child(IslandModels.cylinder(pos-Vector3.UP*1.35,pos+Vector3.UP*.67,.085,.09,wood))
	IslandModels.collider(self,Vector3(2.02,.13,length),Vector3(x,.57,z-length*.5+.18))
	var ramp := IslandModels.box(Vector3(2.05,.11,1.45),Vector3(x,.53,z+.87),boards[1])
	ramp.rotation.x = -.13
	add_child(ramp)
	IslandModels.collider(self,Vector3(2.05,.12,1.42),ramp.position)

func _paradise() -> void:
	_pier(6.5,-15.1,9.4)
	_boulder(ground(Vector2(-4.8,-10.65)),Vector3(.94,.66,.67),true)
	_boulder(ground(Vector2(-5.8,-11.49)),Vector3(1.23,.87,.89),true)
	_boulder(ground(Vector2(-3.8,-11.65)),Vector3(.58,.33,.60),false)
	_fern(ground(Vector2(-4.4,-10.30)),1.17)
	_fern(ground(Vector2(-6.0,-11.12)),.84)
	for i in range(13):
		var x := rng.randf_range(-6.6,-3.6)
		var z := rng.randf_range(-13.0,-10.45)
		_flower(ground(Vector2(x,z)),Color("#b96b54").lerp(Color("#ffc178"),rng.randf()))
	var log_start := ground(Vector2(3.62,-14.72))+Vector3.UP*.14
	var log_end := ground(Vector2(5.67,-14.45))+Vector3.UP*.19
	var driftwood := ShaderMaterial.new()
	driftwood.shader = preload("res://shaders/deck.gdshader")
	driftwood.set_shader_parameter("tint",Color("#8e7056"))
	add_child(IslandModels.cylinder(log_start,log_end,.18,.126,driftwood,11))
	add_child(IslandModels.cylinder(log_start.lerp(log_end,.61),log_start.lerp(log_end,.69)+Vector3(.29,.39,-.24),.072,.035,driftwood,9))
	IslandModels.collider(self,Vector3(1.94,.36,.30),log_start.lerp(log_end,.5))

func _volcanic() -> void:
	var lava := IslandModels.material(Color("#ff7d36"),.5,1.4)
	for i in range(23):
		var q := Vector2(-5.7+rng.randf_range(-6,2),-11+rng.randf_range(-3,9))
		var base := ground(q)-Vector3.UP*.2
		var h := rng.randf_range(.5,3.4)
		add_child(IslandModels.cylinder(base,base+Vector3(rng.randf_range(-.20,.16),h,0),.66,.50,rock_mat,6))
		IslandModels.collider(self,Vector3(.80,h,.80),base+Vector3.UP*h*.5)
	for i in range(12):
		var a := ground(Vector2(-8.2+i*.43,-12.0+sin(i*.72)*.63))+Vector3.UP*.012
		var b := ground(Vector2(-7.75+i*.43,-12.0+sin((i+1)*.72)*.63))+Vector3.UP*.017
		add_child(IslandModels.cylinder(a,b,.031,.021,lava,5))
	var volcano := IslandModels.mesh_node(IslandModels.volcano(),rock_mat,Vector3(-27,-2.4,-72))
	add_child(volcano)
	var crater := IslandModels.cylinder(Vector3(-27,10.25,-72),Vector3(-27,10.35,-72),2.8,2.8,lava,21)
	add_child(crater)
	vapor = _particles(Vector3(-7.5,1.9,-11.9),Color(.79,.75,.70,.30),Vector3(.17,.18,.17),62,3.6,Vector3(1,.2,1),Vector3(.7,1.2,.1))

func _lagoon() -> void:
	_pier(4.1,-12.3,7.4)
	var boat := Node3D.new()
	add_child(boat)
	boat.position = Vector3(-1.4,.05,-15.2)
	boat.rotation = Vector3(0,.74,.09)
	var hull := IslandModels.material(Color("#534633"))
	var rim := IslandModels.material(Color("#c58357"))
	hull.cull_mode = BaseMaterial3D.CULL_DISABLED
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	boat.add_child(IslandModels.mesh_node(IslandModels.skiff(false),hull))
	boat.add_child(IslandModels.mesh_node(IslandModels.skiff(true),rim))

	for z: float in [-.49,.13,.53]:
		boat.add_child(IslandModels.box(Vector3(.77,.065,.18),Vector3(0,.28,z),wood))
	boat.add_child(IslandModels.cylinder(Vector3(-.38,.29,-.5),Vector3(.74,.34,.64),.025,.025,wood))
	for i in range(30):
		var q := Vector2(rng.randf_range(-10,3),rng.randf_range(-13,-8))
		if height(q.x,q.y)>.08:
			_flower(ground(q),Color("#e87979").lerp(Color("#ffc46a"),rng.randf()))

func _flower(at: Vector3, color: Color) -> void:
	var stem := IslandModels.material(Color("#618d44"))
	add_child(IslandModels.cylinder(at,at+Vector3.UP*.4,.019,.012,stem,5))
	var petal := IslandModels.material(color)
	for i in range(5):
		var angle := i*TAU/5.
		var node := IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.13,.035,.068),5,9,.04),petal,at+Vector3(cos(angle)*.10,.4,sin(angle)*.10))
		node.rotation.y = -angle
		add_child(node)

func _rainforest() -> void:
	var face := Vector3(-6.4,2.25,-9.7)
	for i in range(17):
		var side := float(i%6)-2.6
		var point := face+Vector3(side*1.12,float(i/6)*1.13+rng.randf_range(-.27,.48),1.5+rng.randf_range(-.28,.55))
		_boulder(point,Vector3(rng.randf_range(.96,1.29),rng.randf_range(1.05,1.42),1.56),true)
	fall_mat = ShaderMaterial.new()
	fall_mat.shader = preload("res://shaders/waterfall.gdshader")
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(11):
		var v := float(row)/10.
		for col in range(15):
			var u := float(col)/14.
			sheet.set_uv(Vector2(u,v))
			sheet.add_vertex(Vector3(face.x+(u-.5)*(1.47+v*v*.70),6.40-v*5.18,face.z+1.15-v*v*1.58+sin(u*17.0)*.095))
	for row in range(10):
		for col in range(14):
			var a := row*15+col
			for index: int in [a,a+15,a+1,a+1,a+15,a+16]:
				sheet.add_index(index)
	sheet.generate_normals()
	var water := IslandModels.mesh_node(sheet.commit(),fall_mat)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var wet_stone := IslandModels.material(Color("#637e6e"),.47)
	var pool := IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(2.75,.06,2.05),8,25,.055),wet_stone,Vector3(-6.1,1.31,-10.33))
	add_child(pool)
	vapor = _particles(Vector3(face.x,1.42,-10.28),Color(.68,.94,.92,.35),Vector3(.10,.17,.10),95,1.1,Vector3(1.1,.1,.45),Vector3(.45,1.5,-.21))
	for i in range(15):
		var at := ground(Vector2(rng.randf_range(-10.,4.),rng.randf_range(-13.,-9.)))
		_fern(at,rng.randf_range(.53,1.07))

func _bioluminescent() -> void:
	var crystal := IslandModels.material(Color("#48cce5"),.40,1.65)
	for i in range(32):
		var q := Vector2(rng.randf_range(-16,15),rng.randf_range(-16,4))
		if coast(q)>.63 and coast(q)<1.04:
			var at := ground(q)
			for j in range(3):
				var a := at+Vector3(j*.15,0,j*.09)
				var b := a+Vector3(rng.randf_range(-.18,.18),rng.randf_range(.20,.76),.07)
				add_child(IslandModels.cylinder(a,b,.075,.025,crystal,5))
	vapor = _particles(Vector3(0,1.7,-11.8),Color("#7df0d7"),Vector3(.026,.026,.026),135,5.0,Vector3(11,1.3,6.4),Vector3(.21,.075,-.17),1.5)

func _fern(at: Vector3, size: float) -> void:
	var mesh := IslandModels.frond(size,.26,11,Color("#527d3d"),size*.41)
	for i in range(5):
		var frond := IslandModels.mesh_node(mesh,leaf_mat,at+Vector3.UP*.055)
		frond.rotation.y = i*TAU/5.+rng.randf_range(-.19,.19)
		add_child(frond)

func _shore_objects() -> void:
	var shell_colors: Array[Color] = [Color("#dcb590"),Color("#b18375"),Color("#e5cfaa"),Color("#97786c")]
	var gravel := MultiMesh.new()
	gravel.mesh = IslandModels.ellipsoid(Vector3(.18,.081,.12),6,10,.26)
	gravel.transform_format = MultiMesh.TRANSFORM_3D
	gravel.use_colors = true
	gravel.instance_count = 138
	var stone := IslandModels.material(Color.WHITE)
	stone.vertex_color_use_as_albedo = true
	var shore := MultiMeshInstance3D.new()
	shore.multimesh = gravel
	shore.material_override = stone
	shore.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shore)
	var origin := STARTS[id]
	for i in range(gravel.instance_count):
		var q := origin+Vector2(rng.randf_range(-12.0,12.0),rng.randf_range(-5.1,6.4))
		var at := ground(q)
		if at.y<.025:
			at.y = -3.1
		var s := rng.randf_range(.25,1.25)
		gravel.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*s),at))
		var tint := ROCK[id].lerp(shell_colors[i%shell_colors.size()],rng.randf_range(.22,.74))
		gravel.set_instance_color(i,tint)
	if id==0:
		_fern(ground(Vector2(-2.9,-8.5)),1.02)
		_fern(ground(Vector2(4.4,-10.6)),.84)
	elif id==4:
		var gem := IslandModels.material(Color("#3991c9"),.47,.67)
		for i in range(11):
			var q := ground(Vector2(-12.7+i*1.13,-14.+sin(i*.64)*.65))
			var rock_size := rng.randf_range(.22,.88)
			if q.y<-.25: continue
			_boulder(q,Vector3(rock_size,rock_size*.53,rock_size*.78),false)
			add_child(IslandModels.cylinder(q+Vector3.UP*.06,q+Vector3(-.11,rock_size*.79,.10),.058,.034,gem,5))

func _discoveries() -> void:
	var highlight := IslandModels.material(Color("#ffc589"),.48,.25)
	for i in range(MARKS.size()):
		var q := MARKS[i]
		if i==1 and id==3:
			q = Vector2(-9,-12)
		if i==0 and id==2:
			q = Vector2(-3,-14)
		var place := ground(q)
		var root := Node3D.new()
		add_child(root)
		root.position = place + Vector3.UP*(.41 if i==4 else .14)
		marker_nodes.append(root)
		var item: MeshInstance3D
		if i==4:
			root.add_child(IslandModels.coconut())
			root.scale = Vector3.ONE*.65
		elif i==0 or i==5:
			item = IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.26,.13,.19),7,14,.11),highlight)
			for rib in range(7):
				var a := PI*float(rib)/6.
				item.add_child(IslandModels.cylinder(Vector3.ZERO,Vector3(cos(a)*.26,.065,sin(a)*.15),.014,.008,highlight,5))
			root.add_child(item)
		else:
			var at := Vector3(0,.02,0)
			root.add_child(IslandModels.box(Vector3(.52,.24,.35),at,wood))
			root.add_child(IslandModels.box(Vector3(.56,.055,.39),at+Vector3.UP*.13,highlight))
		if i<5:
			var mote := _particles(place+Vector3.UP*.42,Color("#ffcf8c"),Vector3(.026,.026,.026),8,2.5,Vector3(.26,.10,.26),Vector3(.03,.21,.01),.45)
			mote.visibility_aabb = AABB(Vector3(-3,-3,-3),Vector3(6,6,6))

func _particles(at: Vector3, color: Color, size: Vector3, amount: int, life: float, area: Vector3, velocity: Vector3, emission: float = 0.0) -> GPUParticles3D:
	var fx := GPUParticles3D.new()
	fx.amount = amount
	fx.lifetime = life
	fx.position = at
	fx.visibility_aabb = AABB(-area-Vector3.ONE*16.0, area*2.0+Vector3.ONE*32.0)
	var params := ParticleProcessMaterial.new()
	params.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	params.emission_box_extents = area
	params.direction = velocity.normalized()
	params.spread = 15.0
	params.initial_velocity_min = velocity.length()*.78
	params.initial_velocity_max = velocity.length()*1.22
	params.gravity = Vector3.ZERO
	params.scale_min = .55
	params.scale_max = 1.20
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0)])
	fade.offsets = PackedFloat32Array([0,.23,1])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	params.color_ramp = ramp
	fx.process_material = params
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := IslandModels.material(color,.6,emission)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	fx.draw_pass_1 = mesh
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fx)
	return fx

func water_entry(at: Vector3, wave_clock: float, quantity: float) -> void:
	splash_origin = Vector3(at.x,wave_clock,at.z)
	if quantity > .05:
		splash.position = Vector3(at.x,.10,at.z)
		splash.amount_ratio = clampf(quantity,.25,1.0)
		splash.restart()
		splash.emitting = true

func animate(climate: IslandClimate, player: Vector3, wet: float, water_quality: float, particles: float, reduced: bool) -> void:
	terrain_mat.set_shader_parameter("rain",climate.rain)
	terrain_mat.set_shader_parameter("clock",climate.clock)
	terrain_mat.set_shader_parameter("detail",water_quality)
	leaf_mat.set_shader_parameter("wind",climate.wind)
	leaf_mat.set_shader_parameter("clock",climate.clock)
	leaf_mat.set_shader_parameter("sway",(.10+climate.rain*.22)*(.35 if reduced else 1.0))
	sea_mat.set_shader_parameter("clock",climate.clock)
	sea_mat.set_shader_parameter("storm",climate.rain)
	sea_mat.set_shader_parameter("wind",climate.wind)
	sea_mat.set_shader_parameter("zenith",climate.upper_sky)
	sea_mat.set_shader_parameter("reflection_tint",climate.sun.light_color)
	sea_mat.set_shader_parameter("splash_origin",splash_origin)
	sea_mat.set_shader_parameter("quality",water_quality)
	sea_mat.set_shader_parameter("horizon",climate.atmosphere.fog_light_color)
	var sun_dir := climate.sun.basis.z
	sea_mat.set_shader_parameter("sun_vector",Vector2(sun_dir.x,sun_dir.z).normalized())
	sea_mat.set_shader_parameter("ripple_origin",Vector3(player.x,wet,player.z))
	rain_fx.emitting = climate.rain>.18 and particles>.05
	rain_fx.amount_ratio = climate.rain*particles*(.52 if reduced else 1.0)
	rain_fx.position = Vector3(player.x,8.0,player.z)
	if is_instance_valid(vapor):
		vapor.amount_ratio = particles
	if is_instance_valid(fall_mat):
		fall_mat.set_shader_parameter("clock",climate.clock)
	wildlife.animate(climate.clock,player, reduced)
