extends RefCounted
## Godot 4. Le posizioni della griglia sono separate dagli indici di gioco.

const SMALL := preload("res://bc_portraits/atlas_28.png")
const LARGE := preload("res://bc_portraits/atlas_84.png")
const ORDER := [
    "ember_wing",
    "dune_titan",
    "savage_rex",
    "shadow_razor",
    "storm_fang",
    "blast_fist",
    "inferno_blade",
    "bubble_spirit",
    "abyss_leviathan",
    "gale_crown",
    "solar_ram",
    "spike_tyrant",
    "plague_eclipse",
]
const CELLS := [
    Vector2i(0, 0),
    Vector2i(1, 0),
    Vector2i(2, 0),
    Vector2i(3, 0),
    Vector2i(4, 0),
    Vector2i(0, 1),
    Vector2i(1, 1),
    Vector2i(2, 1),
    Vector2i(3, 1),
    Vector2i(4, 1),
    Vector2i(1, 2),
    Vector2i(2, 2),
    Vector2i(3, 2),
]
## Icone usate solo in battaglia: fuori da ORDER, quindi dalla selezione.
const EXTRA := {"thunder_ape": Vector2i(4, 2)}
const ALIASES := {
    "pyrax": "ember_wing",
    "ratha": "ember_wing",
    "narga": "shadow_razor",
    "brachy": "blast_fist",
    "glav": "inferno_blade",
    "mitsu": "bubble_spirit",
    "mizu": "bubble_spirit",
    "lagia": "abyss_leviathan",
    "kushala": "gale_crown",
    "nergi": "spike_tyrant",
    "gore": "plague_eclipse",
    "rathalos": "ember_wing",
    "diablos": "dune_titan",
    "tigrex": "savage_rex",
    "nargacuga": "shadow_razor",
    "zinogre": "storm_fang",
    "brachydios": "blast_fist",
    "glavenus": "inferno_blade",
    "mizutsune": "bubble_spirit",
    "lagiacrus": "abyss_leviathan",
    "kushala_daora": "gale_crown",
    "teostra": "solar_ram",
    "nergigante": "spike_tyrant",
    "gore_magala": "plague_eclipse"
}

static func canonical_id(fighter_id: String) -> String:
    var key := fighter_id.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
    return str(ALIASES.get(key, key))

## Cella dell'icona nei fogli, oppure (-1, -1).
static func cell(fighter_id: String) -> Vector2i:
    var id := canonical_id(fighter_id)
    var i := ORDER.find(id)
    return CELLS[i] if i >= 0 else EXTRA.get(id, Vector2i(-1, -1))

static func portrait(fighter_id: String, use_large: bool = false) -> AtlasTexture:
    var at := cell(fighter_id)
    if at.x < 0:
        push_warning("Ritratto assente per " + fighter_id)
        return null
    var side := 84 if use_large else 28
    var tile := AtlasTexture.new()
    tile.atlas = LARGE if use_large else SMALL
    tile.region = Rect2(at.x * side, at.y * side, side, side)
    tile.filter_clip = true
    return tile

static func apply_to(target: TextureRect, fighter_id: String, use_large: bool = false) -> bool:
    var tile := portrait(fighter_id, use_large)
    if tile == null:
        return false
    target.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    target.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    target.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    target.texture = tile
    return true

## Evita le celle vuote. delta deve essere un vettore cardinale unitario.
static func step(index: int, delta: Vector2i) -> int:
    if index < 0 or index >= ORDER.size():
        return 0
    var pos: Vector2i = CELLS[index]
    if delta.y != 0:
        var row := posmod(pos.y + delta.y, 3)
        var col := clampi(pos.x, 1, 3) if row == 2 else pos.x
        return CELLS.find(Vector2i(col, row))
    if delta.x != 0:
        var low := 1 if pos.y == 2 else 0
        var width := 3 if pos.y == 2 else 5
        var col := low + posmod(pos.x - low + delta.x, width)
        return CELLS.find(Vector2i(col, pos.y))
    return index
