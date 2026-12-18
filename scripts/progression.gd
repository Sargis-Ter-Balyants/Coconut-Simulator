class_name CoconutProgress
extends RefCounted

const COLORS: Array[Color] = [
	Color("#ac683b"),Color("#d3ac71"),Color("#70483d"),Color("#cb7669"),Color("#d49b4e"),
	Color("#647b69"),Color("#8d69a2"),Color("#384d70"),Color("#348687"),Color("#dfae99"),
	Color("#91845e"),Color("#777c8c"),Color("#be7b4c"),Color("#687230"),Color("#624dab")
]
const COSMETICS: PackedStringArray = [
	"Original husk","Oat Milk","Espresso Shell","Coral Holiday","Mango Sorbet",
	"Sea Glass","Lavender Hour","Blue Monday","Lagoon Dip","Peach Fuzz",
	"Castaway","Pumice","Burnt Sugar","Fern Green","Night Swim"
]
const UNLOCKS: Array[int] = [0,0,0,1,2,3,4,5,6,7,8,10,12,15,22]
const DISCOVERIES: Array[Array] = [
	["The Ivory Ear","Pier to Nowhere","Crab Crossing","Bottle Without a Meeting","The Other Retiree","The Buried Outbox"],
	["Obsidian Button","The Organ Pipes","Steam Kettle","A Cooling Ember","The Roasted Cousin","The Caldera Receipt"],
	["Sunset Spiral","Tide-Warped Walkway","The Idle Skiff","The Last Fishing Log","The Lagoon Local","The Captain’s Hammock"],
	["Rain Collector","The Fern Gate","The Green Curtain","Waterfall Post","The Rain-Shelter Resident","The Moss Archive"],
	["Moon Shell","Luminous Steps","Firefly Council","Plankton Post","The Night-Shift Dropout","The Last Star"]
]
const ACHIEVEMENTS: Array[Array] = [
	["First Day Off","Spend one active minute on the islands.","active",60.],
	["Leave Approved","Spend ten active minutes on the islands.","active",600.],
	["Permanent Vacation","Spend one active hour on the islands.","active",3600.],
	["Made a Move","Roll one meter.","meters",1.],
	["Taking the Scenic Route","Roll 50 meters.","meters",50.],
	["Rolling Contract","Roll 300 meters.","meters",300.],
	["Unscheduled Dip","Enter the ocean.","splashes",1.],
	["Water Cooler Regular","Enter the ocean ten times.","splashes",10.],
	["Sand Is Optional","Spend 45 seconds floating.","float",45.],
	["Grounded, Briefly","Take a small jump.","jumps",1.],
	["A Quiet Minute","Stay still for one active minute.","still",60.],
	["Employee of the Month","Stay still for ten active minutes in one stretch.","still",600.],
	["Financial Freedom","Stay still for an active hour in one stretch.","still",3600.],
	["A Thing of Interest","Make your first discovery.","discoveries",1.],
	["Folder of Curiosities","Find eight discoveries.","discoveries",8.],
	["Collector of Nothing Urgent","Find all 25 regular discoveries.","discoveries",25.],
	["Quietly Classified","Uncover a hidden secret.","secrets",1.],
	["Correspondence Complete","Uncover all five island secrets.","secrets",5.],
	["Social Butterfly","Meet the resident coconut on each island.","cousins",5.],
	["Two Stamps","Visit two islands.","visits",2.],
	["Page Full of Postmarks","Visit all five islands.","visits",5.],
	["Change in the Outlook","Experience three kinds of weather.","weather",3.],
	["Out in All Weathers","Experience all five kinds of weather.","weather",5.],
	["Proof of Absence","Take a photograph.","photos",1.],
	["Wish I Were Still Here","Take five photographs.","photos",5.],
	["Against the Tide","Survive for 20 seconds.","best",20.],
	["A Very Small Hurricane","Survive for one minute.","best",60.],
	["Weatherproof Husk","Survive for two minutes.","best",120.],
	["The Wardrobe Exists","Wear a different appearance.","outfit",1.],
	["Touch Grass","Roll inland among the island vegetation.","grass",1.]
]
const THOUGHTS: PackedStringArray = [
	"I could circle back. I could also roll downhill.",
	"My calendar currently contains one tide.",
	"Nobody told the ocean about quiet hours.",
	"The sand has asked for my forwarding address.",
	"That crab walks like it has somewhere better to be.",
	"Current deliverable: warm side up.",
	"I used to carry a lot. Now I carry a little water.",
	"The pier has excellent boundaries.",
	"If found, please leave horizontal.",
	"I have delegated the sunset to the sun.",
	"The breeze can handle the follow-up.",
	"Does a shell count as business casual?",
	"I will be unavailable for the foreseeable afternoon.",
	"I remember deadlines. They were louder than this.",
	"Today I am piloting an ambitious sitting initiative.",
	"The horizon has a remarkably clear inbox.",
	"Staring at water is one of my transferable skills.",
	"The moon works nights. We agreed to disagree.",
	"A wave tried to connect. It seemed genuine.",
	"I am rich in sand and poor in obligations.",
	"Those palms make swaying look like a choice.",
	"Maybe the tide is just pacing.",
	"I took the scenic route to right here.",
	"I remain available to the occasional sunbeam.",
	"I suspect the fish have a different concept of shore leave.",
	"Was that thunder, or did the island move a chair?",
	"I have three eyes and still miss the point.",
	"A shell is mostly a commitment to staying in.",
	"Relative humidity: personally involved.",
	"Apparently I am allowed to be round about it.",
	"I filed the afternoon under warm.",
	"This beach makes a persuasive case for no shoes.",
	"I wonder what job the boat retired from.",
	"The waterfall has never missed its cue.",
	"I declined the invitation to become a smoothie.",
	"The lava is taking an unusually long coffee break.",
	"Mist is the island’s way of turning down the brightness.",
	"One day I’ll write my memoir. Today is booked.",
	"I would like to thank gravity for doing the heavy rolling.",
	"My five-year plan draws heavily on shade.",
	"A sunflower would be overqualified for this position.",
	"The fireflies have formed a very small constellation.",
	"There’s room on this beach for another unimportant thought.",
	"I am negotiating a lease with this patch of sand.",
	"My favorite hour is whatever hour this is.",
	"A crab has never asked me to check my messages.",
	"I have reached the appropriate level of toasted.",
	"Even the bubbles get to clock out.",
	"Let’s give that cloud a little more space.",
	"The ocean and I have a flexible working distance."
]

static func count_discoveries(secret: bool = false) -> int:
	var total := 0
	for key: String in Profile.data["discoveries"]:
		if key.ends_with("_5")==secret:
			total+=1
	return total

static func check() -> void:
	for i in range(ACHIEVEMENTS.size()):
		var rule := ACHIEVEMENTS[i]
		var key := str(i)
		if Profile.data["achievements"].has(key):
			continue
		var value: float
		match str(rule[2]):
			"discoveries": value = count_discoveries()
			"secrets": value = count_discoveries(true)
			"visits","weather": value = Profile.data[str(rule[2])].size()
			"best": value = Profile.data["best"].max()
			_: value = Profile.stat(str(rule[2]))
		if value>=float(rule[3]) and Profile.mark("achievements",key):
			Profile.achieved.emit(str(rule[0]))

static func unlocked(index: int) -> bool:
	return index>=0 and index<UNLOCKS.size() and int(UNLOCKS[index])<=Profile.data["achievements"].size()
