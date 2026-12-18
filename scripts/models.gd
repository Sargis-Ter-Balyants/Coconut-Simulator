class_name IslandModels
extends RefCounted

static func material(color: Color, roughness: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

static func mesh_node(mesh: Mesh, mat: Material, center: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = center
	return item

static func ellipsoid(size: Vector3, rings: int = 10, segments: int = 16, irregularity: float = 0.0) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings + 1):
		var v := float(row) / rings
		for col in range(segments + 1):
			var u := float(col) / segments
			var phi := TAU * u
			var direction := Vector3(sin(PI*v)*cos(phi), cos(PI*v), sin(PI*v)*sin(phi))
			var bump := 1.0 + irregularity * (sin(phi*3.0+v*8.0)*sin(PI*v) + cos(v*19.0)*.23)
			surface.set_uv(Vector2(u, v))
			surface.set_normal((direction / size).normalized())
			surface.add_vertex(direction * size * bump)
	for row in range(rings):
		for col in range(segments):
			var i := row*(segments+1)+col
			var j := i+segments+1
			for index: int in [i,j,i+1,i+1,j,j+1]:
				surface.add_index(index)
	return surface.commit()

static func coconut() -> Node3D:
	var root := Node3D.new()
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/shell.gdshader")
	var skin := mesh_node(ellipsoid(Vector3(.57,.648,.55), 28, 56, .038), shell)
	skin.name = "Shell"
	root.add_child(skin)
	var rim := material(Color("#884729"))
	var pore := material(Color("#2b1715"), .9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 869
	for i in range(3):
		var direction := Vector3(-.25 + i*.25, .21 if i != 1 else -.036, .94).normalized()
		var p := direction * Vector3(.57,.648,.55)
		var mark := mesh_node(ellipsoid(Vector3(.084,.070,.024), 6, 12, .09), rim, p)
		root.add_child(mark)
		mark.look_at_from_position(p, p+direction, Vector3.UP, true)
		var eye := mesh_node(ellipsoid(Vector3(.054,.045,.013), 6, 12, .06), pore, Vector3(0,0,.019))
		mark.add_child(eye)
	var fibers := SurfaceTool.new()
	fibers.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(200):
		var u := rng.randf_range(0,TAU)
		var v := rng.randf_range(.08,PI-.13)
		var length := rng.randf_range(.03,.11)
		for point: Vector2 in [Vector2(u,v),Vector2(u+.012,v+length*.52),Vector2(u+.021,v+length)]:
			var direction := Vector3(sin(point.y)*cos(point.x),cos(point.y),sin(point.y)*sin(point.x))
			var bump := 1.0 + .038*(sin(point.x*3.+point.y/PI*8.)*sin(point.y)+cos(point.y/PI*19.)*.23)
			fibers.set_normal(direction)
			fibers.set_color(Color("#d7985b").lerp(Color("#502d20"),rng.randf()))
			fibers.add_vertex(direction*Vector3(.57,.648,.55)*(bump+.006))
	var fiber_mat := material(Color.WHITE)
	fiber_mat.vertex_color_use_as_albedo = true
	fiber_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.add_child(mesh_node(fibers.commit(),fiber_mat))
	return root

static func frond(length: float, width: float, count: int, palette: Color, bend: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(count):
		var t := (float(i)+.5)/count
		var center := Vector3(t*length, sin(t*PI*.89)*length*.29 - t*t*bend, t*t*.15)
		var blade := sin(PI*t)*width*(1.03-t*.23)
		for side: float in [-1.0,1.0]:
			var tip := center + Vector3(.17*length,-blade*.24,blade*side)
			var shoulder := center + Vector3(.11*length,blade*.12,blade*side*.5)
			var leaf_color := palette.lerp(Color("#b5c866"),t*.36)
			var base := center + Vector3(.09*length,0,0)
			for point: Vector3 in [center,shoulder,tip,tip,shoulder,base]:
				surface.set_normal(Vector3.UP)
				surface.set_uv(Vector2(t,t))
				surface.set_color(leaf_color.darkened(.14 if point == center else 0.0))
				surface.add_vertex(point)
	return surface.commit()

static func cylinder(a: Vector3, b: Vector3, bottom: float, top: float, mat: Material, sides: int = 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = a.distance_to(b)
	mesh.radial_segments = sides
	mesh.rings = 0
	var node := mesh_node(mesh,mat,(a+b)*.5)
	var direction := (b-a).normalized()
	var x := Vector3.FORWARD.cross(direction).normalized()
	if x.length_squared() < .01:
		x = Vector3.RIGHT
	node.basis = Basis(x,direction,x.cross(direction))
	return node

static func box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh_node(mesh, mat, at)

static func collider(parent: Node3D, size: Vector3, at: Vector3, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	body.position = at
	body.rotation.y = yaw
	var collider_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider_node.shape = shape
	body.add_child(collider_node)

static func volcano() -> ArrayMesh:
	const LEVELS: int = 17
	const STEPS: int = 64
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(LEVELS+1):
		var v := float(row)/LEVELS
		for col in range(STEPS+1):
			var a := TAU*float(col)/STEPS
			var corrugation := .61*sin(a*8.+v*5.7)+.31*sin(a*15.-v*8.4)+.68*cos(a*3.1)
			var r := lerpf(21.,3.1,pow(v,.55)) + corrugation*(.76+2.5*sin(v*PI))
			var y := v*14.3 + v*v*(.69*sin(a*3.)+.65*cos(a*5.)+.17*sin(a*13.))
			surface.add_vertex(Vector3(cos(a)*r+.64*sin(v*PI),y,sin(a)*r))
	for row in range(LEVELS):
		for col in range(STEPS):
			var i := row*(STEPS+1)+col
			var j := i+STEPS+1
			for index: int in [i,j,i+1,i+1,j,j+1]:
				surface.add_index(index)
	surface.generate_normals()
	return surface.commit()

static func skiff(rim: bool) -> ArrayMesh:
	const STEPS: int = 22
	const LEVELS: int = 6
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		for row in range(LEVELS+1):
			var v := float(row)/LEVELS
			if rim:
				v = lerpf(.89,1.045,v)
			for col in range(STEPS+1):
				var u := float(col)/STEPS
				var width := (sin(u*PI)*.50+.085*u)*(.56+v*.44)
				var raised := pow(absf(2.*u-1.),3.)*.13
				surface.set_uv(Vector2(u,v))
				surface.add_vertex(Vector3(side*width,-.07+v*.36+raised,(u-.5)*2.52))
		var base := (0 if side<0. else 1)*(LEVELS+1)*(STEPS+1)
		for row in range(LEVELS):
			for col in range(STEPS):
				var i := base+row*(STEPS+1)+col
				var j := i+STEPS+1
				for index: int in ([i,i+1,j,i+1,j+1,j] if side>0. else [i,j,i+1,i+1,j,j+1]):
					surface.add_index(index)
	surface.generate_normals()
	return surface.commit()

static func palm_trunk(tall: float, lean: float) -> ArrayMesh:
	const SIDES: int = 12
	const RINGS: int = 44
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(RINGS+1):
		var t := float(j)/RINGS
		var center := Vector3(lean*t*t,t*tall-.09,t*t*.38)
		var spread := .16-0.072*t+.065*exp(-t*22.)
		spread += sin(t*TAU*24.)*.007
		for col in range(SIDES+1):
			var u := float(col)/SIDES
			var a := u*TAU
			surface.set_uv(Vector2(u,t))
			surface.add_vertex(center+Vector3(cos(a)*spread,0,sin(a)*spread))
	for j in range(RINGS):
		for i in range(SIDES):
			var a := j*(SIDES+1)+i
			var b := a+SIDES+1
			for index: int in [a,a+1,b,a+1,b+1,b]:
				surface.add_index(index)
	surface.generate_normals()
	return surface.commit()

static func palm_frond(length: float, width: float, count: int, palette: Color, bend: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(count+1):
		var t := float(i)/count
		var position := _frond_center(t,length,bend)
		for side: float in [-1.,1.]:
			surface.set_uv(Vector2(0.,t))
			surface.set_color(palette.lightened(.21))
			surface.add_vertex(position+Vector3(0,0,side*lerpf(.031,.004,t)))
	for i in range(count):
		var k := 2*i
		for index: int in [k,k+2,k+1,k+1,k+2,k+3]:
			surface.add_index(index)
	var start := (count+1)*2
	for i in range(count):
		var t := (float(i)+.43)/count
		var center := _frond_center(t,length,bend)
		var blade := pow(sin(PI*t),.73)*width*(1.-t*.36)
		for side: float in [-1.,1.]:
			var b := start
			for j in range(5):
				var u := float(j)/4.
				var vein := center+Vector3(length*(.11*u+.055*u*u),-.44*blade*u*u+.055*sin(u*PI),side*blade*u)
				var span := sin(u*PI)*length*.067
				for edge: float in [-1.,0.,1.]:
					var cyan := palette.lerp(Color("#a0aa54"),.20+.32*t)
					surface.set_color(cyan.lightened(.08+sin(i*1.41)*.09).darkened(absf(edge)*.13))
					surface.set_uv(Vector2((edge+1.)*.5,t + u*.12))
					surface.add_vertex(vein+Vector3(span*edge,-absf(edge)*span*.31,0))
			for row in range(4):
				for col in range(2):
					var a := b+row*3+col
					var c := a+3
					for k: int in ([a,c,a+1,a+1,c,c+1] if side<0. else [a,a+1,c,a+1,c+1,c]):
						surface.add_index(k)
			start += 15
	surface.generate_normals()
	return surface.commit()

static func _frond_center(t: float, length: float, bend: float) -> Vector3:
	return Vector3(t*length,sin(t*PI*.89)*length*.29 - t*t*bend,t*t*.20)
