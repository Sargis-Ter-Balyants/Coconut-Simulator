class_name IslandWildlife
extends Node3D

var island: CoconutIsland
var crabs: Array[Node3D] = []
var flyers: Array[Node3D] = []
var fish: Array[Node3D] = []
var floats: Array[Node3D] = []
var last_tick: int = -1

func build(world: CoconutIsland) -> void:
	island = world
	var shell := IslandModels.material(Color("#c8603d"))
	var claw := IslandModels.material(Color("#f59658"))
	var pupil := IslandModels.material(Color("#1c252d"))
	for i in range([4,2,3,3,2][island.id]):
		var crab := Node3D.new()
		add_child(crab)
		crabs.append(crab)
		crab.add_child(IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.24,.14,.22),8,15,.045),shell,Vector3.UP*.16))
		for side: float in [-1.,1.]:
			for j in range(3):
				var z := (j-1)*.105
				var limb := IslandModels.cylinder(Vector3(side*.13,.14,z),Vector3(side*.34,.036,z-.05),.027,.012,shell,5)
				crab.add_child(limb)
				limb.name = "Leg_%s_%s" % [side,j]
			crab.add_child(IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.096,.07,.11),7,10,.04),claw,Vector3(side*.25,.15,-.20)))
			crab.add_child(IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.034,.052,.033),6,8),pupil,Vector3(side*.10,.26,-.16)))
	var feather := IslandModels.material(Color("#eee4d4"))
	var wing := IslandModels.ellipsoid(Vector3(.45,.024,.115),5,10,.06)
	for i in range(8):
		var bird := Node3D.new()
		add_child(bird)
		flyers.append(bird)
		for direction: float in [-1.,1.]:
			var pivot := Node3D.new()
			bird.add_child(pivot)
			pivot.add_child(IslandModels.mesh_node(wing,feather,Vector3(.38*direction,0,-.06)))
		var body := IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.09,.065,.25),5,9),feather)
		bird.add_child(body)
		if i>=5:
			bird.scale = Vector3.ONE*.22
	var scales := IslandModels.material(Color("#5fafa5"),.48,.12)
	for i in range(8):
		var swimmer := Node3D.new()
		add_child(swimmer)
		fish.append(swimmer)
		swimmer.add_child(IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.095,.10,.24),6,9,.04),scales))
		var tail := IslandModels.mesh_node(IslandModels.ellipsoid(Vector3(.021,.11,.09),5,8),scales,Vector3(0,0,.23))
		swimmer.add_child(tail)
	var wood := IslandModels.material(Color("#806a51"))
	for i in range(4):
		var item := IslandModels.cylinder(Vector3(-.27,0,0),Vector3(.27,0,0),.059,.043,wood,7)
		add_child(item)
		floats.append(item)

func animate(clock: float, traveler: Vector3, reduced: bool) -> void:
	var tick := int(clock*24.0)
	if tick==last_tick:
		return
	last_tick = tick
	for i in range(crabs.size()):
		var crab := crabs[i]
		var x := -9.0 + i*4.4 + sin(clock*.56+i)*1.9
		var z := CoconutIsland.STARTS[island.id].y+(.86 if island.id!=3 else 2.75)+sin(clock*.34+i*4.14)*2.1
		crab.position = island.ground(Vector2(x,z))
		crab.rotation.y = .45*sin(clock*.59+i)+i
		if crab.position.distance_squared_to(traveler)<18.0*18.0:
			for child: Node in crab.get_children():
				if child.name.begins_with("Leg"):
					(child as Node3D).rotation.y = sin(clock*12.0+child.get_index()*1.7)*.24
	for i in range(flyers.size()):
		var a := clock*(.18 if i<5 else .58)+i*1.12
		var p := Vector3(cos(a)*(17.+i*1.4),5.8+i*.29+sin(a*2.)*.7,sin(a)*10.-22.)
		if i>=5:
			var x := (i-6)*5.+cos(a)*1.3
			var z := -7.+sin(a)*2.
			p = island.ground(Vector2(x,z))+Vector3.UP*(.64+sin(a*3.)*.24)
		var bird := flyers[i]
		bird.position = p
		bird.rotation.y = -a
		var flap := sin(clock*(6.3 if i<5 else 14.0)+i)*(.28 if reduced else .63)
		(bird.get_child(0) as Node3D).rotation.z = flap
		(bird.get_child(1) as Node3D).rotation.z = -flap
	for i in range(fish.size()):
		var a := clock*.37+i*.45
		var swimmer := fish[i]
		swimmer.position = Vector3(-16.+i*4.6+cos(a)*.87,-.027+sin(a*3.)*.058,-21.+sin(a)*.92)
		swimmer.visible = island.height(swimmer.position.x,swimmer.position.z)<-.15
		swimmer.rotation.y = -a
		(swimmer.get_child(1) as Node3D).rotation.y = sin(clock*10.+i)*.29
	for i in range(floats.size()):
		floats[i].position = Vector3(-12.+i*7.3+sin(clock*.17+i)*1.7,.02+sin(clock*1.7+i)*.067,-22.0+cos(clock*.26+i)*.37)
