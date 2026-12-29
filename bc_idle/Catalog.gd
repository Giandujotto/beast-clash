extends RefCounted

const IDs := ["ember_wing","dune_titan","storm_fang","abyss_leviathan","savage_rex","blast_fist","shadow_razor","inferno_blade","thunder_ape","bubble_spirit","spike_tyrant","plague_eclipse","gale_crown","solar_ram"]
const NAMES := ["Ember Wing","Dune Titan","Storm Fang","Abyss Leviathan","Savage Rex","Blast Fist","Shadow Razor","Inferno Blade","Thunder Ape","Bubble Spirit","Spike Tyrant","Plague Eclipse","Gale Crown","Solar Ram"]
## Hanno gia' l'attesa nel loro set animato: qui resta solo la taglia grande.
const ANIMATED := ["ember_wing","dune_titan","storm_fang","savage_rex","shadow_razor"]
const SIZES := ["standard","grande"]

static func get_idle(id: String, large: bool = false) -> SpriteFrames:
    var key := "ember_wing" if id.to_lower() == "pyrax" else id.to_lower()
    if not IDs.has(key) or (not large and ANIMATED.has(key)):
        return null
    return load("res://bc_idle/%s/%s.tres" % [SIZES[int(large)], key]) as SpriteFrames
