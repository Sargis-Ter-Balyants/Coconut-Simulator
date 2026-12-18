class_name CoconutCamera
extends Camera3D

var yaw: float = .25
var pitch: float = .19
var distance: float = 7.65
var offset: Vector3 = Vector3.ZERO
var touch_points: Dictionary[int,Vector2] = {}
var track_starts: Dictionary[int,Vector2] = {}
var stick_id: int = -1
var stick_origin: Vector2
var analog: Vector2 = Vector2.ZERO
var mouse_held: bool = false
var mouse_origin: Vector2
var interaction_time: float = 0.0
var automatic: bool = true
var focus_point: Vector3
var current_radius: float = 7.65
var bounce: float = 0.0
signal tap(point: Vector2)
signal adjusted

func reset(at: Vector3, mode: String) -> void:
	yaw = .15
	pitch = .19 if mode=="Menu" else .24
	distance = 7.65 if mode in ["Menu","Vacation","Zen"] else 8.6
	offset = Vector3.ZERO
	current_radius = distance
	focus_point = at+Vector3.UP*.74
	interaction_time = 0.0
	clear_controls()
	fov = 49.0
	bounce = 0.0
	near = .12
	far = 239.
	update_orbit(0.0,at,mode,true,true)

func clear_controls() -> void:
	touch_points.clear()
	track_starts.clear()
	stick_id = -1
	analog = Vector2.ZERO
	mouse_held = false

func update_orbit(delta: float, at: Vector3, mode: String, reduced: bool, snap: bool = false) -> void:
	interaction_time += delta
	bounce *= exp(-10.0*delta)
	var menu_bias := Vector3(-1.33,.0,0) if mode=="Menu" else Vector3.ZERO
	var anchor := at+Vector3.UP*((.69 if mode=="Menu" else .72)+bounce)+menu_bias+offset
	focus_point = focus_point.lerp(anchor,1.0 if snap else 1.0-exp(-delta*6.0))
	var drift := sin(interaction_time*.13)*.12*smoothstep(4.,11.,interaction_time) if automatic and not reduced else 0.0
	var direction := Vector3(sin(yaw+drift)*cos(pitch),sin(pitch),cos(yaw+drift)*cos(pitch))
	var point := focus_point+direction*distance
	var query := PhysicsRayQueryParameters3D.create(focus_point,point,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var limit := distance
	if not hit.is_empty():
		limit = maxf(1.05,focus_point.distance_to(hit["position"])-.36)
	if snap or limit<current_radius:
		current_radius = limit
	else:
		current_radius = lerpf(current_radius,limit,1.0-exp(-delta*5.0))
	global_position = focus_point+direction*current_radius
	look_at(focus_point)

func impact(strength: float) -> void:
	bounce = minf(.105,strength*.009)

func change_orbit(delta: Vector2, settings: Dictionary) -> void:
	var sensitivity := float(settings["sensitivity"])*.0044
	yaw -= delta.x*sensitivity*(-1.0 if settings["invert_x"] else 1.0)
	pitch = clampf(pitch+delta.y*sensitivity*(-1.0 if settings["invert_y"] else 1.0),.045,1.17)
	interaction_time = 0.0
	adjusted.emit()

func direction() -> Vector3:
	var x := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var y := float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
	var strength := (Vector2(x,y)+analog).limit_length()
	return Vector3(strength.x,0,-strength.y).rotated(Vector3.UP,yaw)

func pan(delta: Vector2) -> void:
	offset += Vector3(-delta.x,delta.y,0).rotated(Vector3.UP,yaw)*.012
	offset = offset.limit_length(5.5)
	adjusted.emit()

func handle(event: InputEvent, settings: Dictionary, movement: bool, photo: bool, ui_hit: bool) -> void:
	var unit := get_viewport().get_visible_rect().size.y/720.0
	if event is InputEventScreenTouch:
		if event.pressed:
			if ui_hit:
				return
			if movement and stick_id<0 and event.position.x<get_viewport().get_visible_rect().size.x*.33 and event.position.y>get_viewport().get_visible_rect().size.y*.52:
				stick_id = event.index
				stick_origin = event.position
			else:
				touch_points[event.index] = event.position
				track_starts[event.index] = event.position
				if touch_points.size()>1:
					track_starts.clear()
		elif event.index==stick_id:
			stick_id = -1
			analog = Vector2.ZERO
		elif touch_points.has(event.index):
			touch_points.erase(event.index)
			if track_starts.has(event.index) and not event.canceled and event.position.distance_to(track_starts[event.index])<14.*unit:
				tap.emit(event.position)
			track_starts.erase(event.index)
	elif event is InputEventScreenDrag:
		if event.index==stick_id:
			var d: Vector2 = (event.position-stick_origin)/(61.*unit)
			analog = Vector2(d.x,-d.y).limit_length()
		elif touch_points.has(event.index):
			var before := touch_points[event.index]
			touch_points[event.index] = event.position
			if touch_points.size()>1:
				for index: int in touch_points:
					if index != event.index:
						var other := touch_points[index]
						var previous := maxf(15.,before.distance_to(other))
						var scale_factor := maxf(15.,event.position.distance_to(other))/previous
						distance = clampf(distance/scale_factor,2.05,17.0)
						if photo:
							pan(event.relative/unit*.53)
						else:
							change_orbit(event.relative/unit*.38,settings)
						break
			else:
				change_orbit(event.relative/unit,settings)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			if event.pressed and not ui_hit:
				mouse_held = true
				mouse_origin = event.position
			elif not event.pressed and mouse_held:
				mouse_held = false
				if event.button_index==MOUSE_BUTTON_LEFT and event.position.distance_to(mouse_origin)<10.0:
					tap.emit(event.position)
		elif event.pressed and not ui_hit:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:
				distance = maxf(2.05,distance*.89)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
				distance = minf(17.0,distance*1.12)
	elif event is InputEventMouseMotion and mouse_held and event.device != InputEvent.DEVICE_ID_EMULATION:
		if photo and (event.shift_pressed or event.button_mask & MOUSE_BUTTON_MASK_MIDDLE):
			pan(event.relative/unit)
		else:
			change_orbit(event.relative/unit,settings)
