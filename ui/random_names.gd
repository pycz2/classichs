class_name RandomNames
extends RefCounted
## A tournament's random name (the dice beside the form's Name, 0.78.1): two adjectives and a noun from common,
## family-friendly English words, title-cased ("Crimson Whispering Anvil"); English in every language.

const ADJECTIVES := ["Amber", "Ancient", "Arcane", "Ashen", "Autumn", "Azure", "Blazing", "Bold", "Brave", "Bright",
	"Brisk", "Bronze", "Calm", "Celestial", "Cheerful", "Clever", "Cloudy", "Copper", "Cosmic", "Crimson", "Crystal",
	"Curious", "Dancing", "Daring", "Dawning", "Distant", "Dreaming", "Dusky", "Eager", "Eastern", "Electric", "Emerald",
	"Enchanted", "Endless", "Fabled", "Fearless", "Fiery", "Flying", "Forgotten", "Frosty", "Gentle", "Giant", "Gilded",
	"Glowing", "Golden", "Grand", "Hidden", "Hollow", "Humble", "Icy", "Iron", "Ivory", "Jade", "Jolly", "Lively",
	"Lone", "Lucky", "Lunar", "Majestic", "Marble", "Merry", "Midnight", "Mighty", "Misty", "Molten", "Mossy", "Mystic",
	"Nimble", "Noble", "Northern", "Oaken", "Old", "Patient", "Pearl", "Proud", "Quick", "Quiet", "Radiant", "Rapid",
	"Restless", "Roaring", "Royal", "Ruby", "Rustic", "Sapphire", "Scarlet", "Secret", "Shining", "Silent", "Silver",
	"Sleepy", "Slow", "Smiling", "Snowy", "Solar", "Southern", "Sparkling", "Spinning", "Starry", "Steady", "Stormy",
	"Sunny", "Swift", "Tidal", "Tiny", "Twilight", "Velvet", "Verdant", "Vivid", "Wandering", "Western", "Whispering",
	"Wild", "Windy", "Winter", "Wise", "Witty", "Wooden", "Young"]
const NOUNS := ["Acorn", "Anchor", "Anvil", "Arrow", "Badger", "Banner", "Barrel", "Beacon", "Bear", "Bell", "Blade",
	"Boulder", "Bridge", "Brook", "Candle", "Canyon", "Castle", "Cauldron", "Cavern", "Cloak", "Clover", "Comet",
	"Compass", "Crown", "Dragon", "Drum", "Eagle", "Ember", "Falcon", "Feather", "Fern", "Flame", "Forge", "Fortress",
	"Fountain", "Fox", "Gale", "Garden", "Gate", "Gem", "Giant", "Glade", "Goblet", "Griffin", "Grove", "Hammer",
	"Harbor", "Harp", "Hawk", "Helm", "Hill", "Horizon", "Horn", "Island", "Kettle", "Key", "Knight", "Lantern",
	"Lark", "Legend", "Lighthouse", "Lion", "Lotus", "Maple", "Meadow", "Mill", "Mirror", "Moon", "Mountain", "Oak",
	"Oasis", "Orchard", "Otter", "Owl", "Paladin", "Pebble", "Phoenix", "Pine", "Quill", "Raven", "Ridge", "River",
	"Rose", "Saga", "Scroll", "Shield", "Ship", "Spark", "Spire", "Star", "Stone", "Storm", "Summit", "Sun", "Tavern",
	"Thunder", "Tiger", "Torch", "Tower", "Trail", "Unicorn", "Valley", "Voyage", "Wave", "Whale", "Willow", "Wizard",
	"Wolf", "Wren"]


## Three words: two different adjectives and a noun, at most 40 letters.
static func make() -> String:
	var a: String = ADJECTIVES.pick_random()
	var b: String = ADJECTIVES.pick_random()
	while b == a:
		b = ADJECTIVES.pick_random()
	var n := "%s %s %s" % [a, b, NOUNS.pick_random()]
	return n if n.length() <= 40 else make()
