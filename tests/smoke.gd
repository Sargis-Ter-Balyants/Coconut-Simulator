extends Node

const GAME := preload("res://scenes/main.tscn")
const BENCHMARK := preload("res://scenes/visual_benchmark.tscn")
var failures: int = 0
var checks: int = 0

func check(assertion: bool, detail: String) -> void:
	checks += 1
	if not assertion:
		failures += 1
		printerr("FAIL ",detail)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if not Profile.location.contains("coconut-tests."):
		printerr("Run tests using tools/test.sh to isolate game data.")
		get_tree().quit(2)
		return
	var game := GAME.instantiate() as CoconutGame
	add_child(game)
	await get_tree().process_frame
	check(game.interface.screen=="Intro","fresh profile shows intro")
	game._action("intro_done",null)
	check(game.interface.screen=="Main menu","intro leads to main menu")
	for i in range(5):
		game._start("Wander",i)
		await get_tree().physics_frame
		check(game.island.id==i and game.island.marker_nodes.size()==6,"island %d loads all six markers" % i)
		check(game.island.get_child_count()>36,"island %d has authored scenery" % i)
		check(game.coconut.collision_mask==1 and game.coconut.active,"Wander activates physics")
		var home := game.coconut.home
		check(home.y>.2,"island %d spawn is above water" % i)
		game.coconut.position = Vector3(49,-5,7)
		await get_tree().physics_frame
		await get_tree().physics_frame
		check(game.coconut.position.distance_to(home)<.3,"island %d recovers from outside the world" % i)
	game._start("Vacation",0)
	check(not game.coconut.active,"Vacation keeps coconut stationary")
	game._discover(5)
	check(not Profile.data["discoveries"].has("0_5"),"secret requires two clues")
	game._discover(0)
	game._discover(1)
	game._discover(5)
	check(Profile.data["discoveries"].has("0_5"),"secret unlocks after two clues")
	game._start("Zen",4)
	check(not game.coconut.active and game.interface.hot_zones.is_empty(),"Zen starts without interactive HUD")
	var sky := game.climate
	sky.weather = 3
	for i in range(240):
		sky.update(1./60.,false)
	check(sky.rain>.90 and sky.mist>.4,"weather reaches storm target")
	sky.weather = 0
	for i in range(300):
		sky.update(1./60.,false)
	check(sky.rain<.03,"storm smoothly returns to clear")
	sky.set_time(5,true)
	sky.is_advancing = true
	var start := sky.target_hour
	sky.update(8.,false)
	check(sky.target_hour>start and sky.night>.75,"night advances when enabled")
	game._start("Survival",0)
	check(game.survival.running and game.survival.lives==3,"Survival starts with three lives")
	game.survival.advance(6.,true)
	check(game.survival.kind==0 and game.survival.ring.visible and game.survival.lane.visible,"wave telegraph precedes collision")
	game.survival.elapsed = 25.
	game.survival.lose_life()
	game.survival.lose_life()
	check(game.survival.lives==2,"hit invulnerability prevents duplicate damage")
	game.survival.elapsed = 28.
	game.survival.lose_life()
	game.survival.elapsed = 31.
	game.survival.lose_life()
	check(game.interface.screen=="Survived" and Profile.data["best"][0]>=31.,"Survival end records personal best")
	game._action("restart",null)
	check(game.survival.running and game.survival.elapsed<1.,"instant restart resets score")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var active := Profile.stat("active")
	game._process(4.)
	check(not game.coconut.active and Profile.stat("active")==active,"background time excluded and motion frozen")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(game.coconut.active,"resume restores movement")
	Profile.add("meters",2.)
	Profile.add("photos",1.)
	CoconutProgress.check()
	check(Profile.data["achievements"].has("3") and Profile.data["achievements"].has("23"),"achievement thresholds")
	check(CoconutProgress.unlocked(4) and not CoconutProgress.unlocked(14),"cosmetic thresholds")
	game._action("equip",3)
	check(Profile.data["cosmetic"]==3,"unlocked wardrobe choice equips")
	game._action("equip",14)
	check(Profile.data["cosmetic"]==0,"locked wardrobe choice remains unavailable")
	Profile.put("language","hy")
	Profile.put("fps",30)
	check(Profile.flush(),"save succeeds")
	Profile.put("fps",60)
	check(Profile.flush(),"second write rotates save backup")
	Profile.reload()
	check(Profile.settings["fps"]==60 and Profile.settings["language"]=="hy","settings persist")
	var corrupt := FileAccess.open(Profile.location,FileAccess.WRITE)
	corrupt.store_string("{invalid")
	corrupt.close()
	Profile.reload()
	check(Profile.settings["fps"]==30 and Profile.data["discoveries"].has("0_5"),"corrupt save recovers previous settings and passport")
	check(Profile.flush(),"backup is repairable")
	CoconutText.load_strings()
	for key: String in ["New outing","Settings","Survival","Bioluminescent Bay","Coconut Passport","Reset camera","Photo mode"]:
		check(CoconutText.strings.has(key) and CoconutText.get_text(key)!=key,"localized interface key "+key)
	for titles in CoconutProgress.DISCOVERIES:
		for title: String in titles:
			check(CoconutText.strings.has(title),"localized discovery "+title)
	for rule in CoconutProgress.ACHIEVEMENTS:
		check(CoconutText.strings.has(rule[0]) and CoconutText.strings.has(rule[1]),"localized achievement "+str(rule[0]))
	for thought: String in CoconutProgress.THOUGHTS:
		check(CoconutText.strings.has(thought),"localized thought")
	for appearance: String in CoconutProgress.COSMETICS:
		check(CoconutText.strings.has(appearance),"localized cosmetic "+appearance)
	for character in "Հայերեն Русский":
		if character!=" ":
			check(CoconutInterface.FONT.has_char(character.unicode_at(0)) or ThemeDB.fallback_font.has_char(character.unicode_at(0)),"font supports "+character)
	for index in range(5):
		check(CoconutProgress.DISCOVERIES[index].size()==6,"discovery counts")
	check(CoconutProgress.THOUGHTS.size()==50 and CoconutProgress.ACHIEVEMENTS.size()==30 and CoconutProgress.COSMETICS.size()==15,"content totals")
	var cycles := 96 if OS.get_cmdline_user_args().has("--extended") else 12
	for i in range(cycles):
		game._start(CoconutGame.MODES[i%4],i%5,true)
		await get_tree().process_frame
		for j in range(12):
			game._process(1./60.)
		check(game.get_child_count()<32,"island switches keep root node count bounded at cycle %d" % i)
	game.sound.stop_all()
	await get_tree().create_timer(.36).timeout
	game.queue_free()
	await get_tree().process_frame
	var benchmark := BENCHMARK.instantiate() as CoconutGame
	add_child(benchmark)
	check(benchmark.mode=="Wander" and benchmark.island_id==0 and benchmark.time_id==4,"benchmark opens playable at golden hour")
	var landing := benchmark.coconut.position
	for frame in range(80):
		await get_tree().physics_frame
	check(benchmark.coconut.position.distance_to(landing)<.28,"benchmark shelf prevents idle rolloff")
	benchmark.coconut.position = Vector3(1,.04,-23.5)
	for frame in range(16):
		await get_tree().physics_frame
	check(benchmark.coconut.in_water and benchmark.coconut.wet>.13,"water entry uses buoyancy and wets shell")
	check(benchmark.island.splash_origin.y>0.,"water entry drives ripple origin")
	benchmark.sound.stop_all()
	benchmark.queue_free()
	await get_tree().process_frame
	print("Coconut smoke tests: %d checks, %d failures (%d switch cycles)" % [checks,failures,cycles])
	get_tree().quit(0 if failures==0 else 1)
