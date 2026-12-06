## The words the assistant's Style reads a brief by, kept apart from it so
## what only reads words never compiles the assistant: ModelKinds files a
## model under a kind from them (Share's guess, the gallery), and Style's
## first load, with what it names, held the frame Share first opened in for
## 5.0 s at a desk (panels, 12-06). Style's own GROUP_WORDS and TRAITS are
## these.
class_name StyleWords
extends RefCounted


## The words that put a brief with a group of real sets, first group first.
const GROUP_WORDS: Array = [
	[["orthanc", "mordor", "rivendell", "hobbit", "lord of the rings",
		"wizard", "dragon", "elf", "elven", "dwarf", "fantasy", "castle",
		"knight", "medieval", "fortress", "keep", "dungeon", "ruin",
		"tolkien", "isengard", "sauron", "magic"], "fantasy"],
	[["spaceship", "starship", "space", "rocket", "star wars", "x-wing",
		"tie fighter", "shuttle", "satellite", "planet"], "space"],
	[["car", "truck", "train", "locomotive", "bus", "plane", "aircraft",
		"helicopter", "boat", "ship", "tractor", "motorbike", "vehicle"],
		"vehicles"],
	[["skyline", "landmark", "architecture", "cathedral", "skyscraper"],
		"architecture"],
	[["house", "shop", "station", "street", "town", "city", "building",
		"cafe", "bakery", "school", "hotel", "modular"], "buildings_since_2010"],
]


## What a subject is, as the techniques for it go: round in section,
## a vehicle, a living thing, a machine, a building. Read off the brief and
## the model's own name, by words; a subject can be more than one (a
## steam locomotive is a vehicle with a round boiler), and a rocket that
## mentions its launch tower is still a rocket.
const TRAITS: Dictionary = {
	"round": ["rocket", "missile", "booster", "silo", "lighthouse", "chimney",
		"column", "pillar", "boiler", "locomotive", "steam engine", "fuselage",
		"submarine", "torpedo", "barrel", "pipe", "funnel", "smokestack",
		"capsule", "airship", "zeppelin", "blimp", "tree trunk", "mushroom",
		"bottle", "vase", "saturn v", "launcher"],
	"vehicle": ["car", "truck", "lorry", "van", "bus", "train", "locomotive",
		"tram", "plane", "aircraft", "airliner", "jet", "helicopter", "boat",
		"ship", "yacht", "galleon", "schooner", "submarine", "tractor",
		"motorbike", "motorcycle", "bicycle", "kart", "racer", "tank",
		"spaceship", "starship", "shuttle", "rocket", "rover", "digger",
		"excavator", "bulldozer", "vehicle", "porsche", "ferrari", "lamborghini",
		"coupe", "roadster", "supercar", "hatchback", "sedan", "saloon",
		"speed champions", "formula 1", "f1", "fire engine"],
	"living": ["animal", "dragon", "owl", "bird", "eagle", "parrot", "cat",
		"dog", "horse", "dinosaur", "creature", "monster", "fish", "whale",
		"shark", "insect", "butterfly", "bear", "lion", "elephant", "bust",
		"tree", "flower", "plant", "bonsai", "puppy", "kitten", "rabbit", "bunny",
		"fox", "wolf", "pig", "cow", "sheep", "goat", "duck", "chicken", "penguin",
		"frog", "turtle", "tortoise", "snake", "lizard", "crocodile", "monkey",
		"gorilla", "giraffe", "zebra", "deer", "kangaroo", "koala", "panda",
		"tiger", "unicorn", "octopus", "crab", "spider", "bee", "squirrel",
		"hedgehog", "dolphin", "otter", "camel", "hippo", "rhino"],
	# A person or a character of one: built of sub-assemblies on joints, as a
	# creature is (Style.character_of).
	# Not "minifigure": a car "at minifigure scale" is a car.
	"figure": ["figure", "figurine", "character",
		"statue", "person", "people", "man", "men", "woman", "women", "boy",
		"girl", "child", "kid", "baby", "human", "humanoid", "knight", "wizard",
		"witch", "king", "queen", "prince", "princess", "pirate", "soldier",
		"astronaut", "cowboy", "ninja", "samurai", "viking", "warrior", "hero",
		"superhero", "clown", "chef", "doctor", "farmer", "mermaid", "fairy",
		"troll", "ogre", "goblin", "zombie", "ghost", "skeleton", "vampire",
		"alien", "snowman", "scarecrow", "puppet", "mascot", "gnome",
		"dancer", "athlete", "sailor", "firefighter", "fireman", "policeman",
		"monk", "angel", "yeti", "teddy",
		# A subject that is a he or a she is a person or a character of one. Three
		# letters at least: SubjectWords does not read "he".
		"his", "him", "himself", "she", "her", "herself"],
	"machine": ["mech", "robot", "machine", "crane", "excavator", "digger",
		"engine", "factory", "windmill", "clock", "mill", "pump", "drill",
		"walker", "turbine"],
	# A model that moves on purpose, worked from one crank. The owner asked
	# for an orrery; nothing here knew what one was but an aeroplane.
	"mechanism": ["orrery", "planetarium", "tellurion", "armillary", "mechanism",
		"kinetic", "automaton", "automata", "clockwork", "gearbox", "gear train",
		"crank", "marble run"],
}
