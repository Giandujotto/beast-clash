extends Node
## Scelte della partita condivise tra le scene.

const MAIN_MENU := "res://scenes/main_menu.tscn"
const CHARACTER_SELECT := "res://scenes/character_select.tscn"
const BATTLE := "res://scenes/battle.tscn"
const STAGE_SELECT := "res://scenes/stage_select.tscn"
const CONTROLS := "res://scenes/controls_menu.tscn"
const PLAYER_COLORS: Array[Color] = [Color("5ac8ff"), Color("ff7a6b")]

const CLASSIC_RULES := preload("res://resources/classic_rules.tres")

## Classic e' la modalita' del gioco: vita, round e muri. Falso riporta alle regole di espulsione
## precedenti, conservate per i test e senza voci nei menu.
var classic := true
## Opzione della partita, si cambia nella scelta dell'arena.
var dodge_enabled := CLASSIC_RULES.dodge_enabled

## Arena presente prima di bc_arenas. Con le sei di bc_arenas resta nel gioco come risorsa, fuori dalla scelta.
const ORIGINAL_STAGE := "tramonto"
const DEFAULT_STAGE := "plains"
const DEFAULT_WIDTH := 640
const STAGE_WIDTHS: Array[int] = [374, 640, 800]

## Id stabile dell'arena e larghezza: restano per la rivincita.
var stage_id := DEFAULT_STAGE
var stage_width := DEFAULT_WIDTH
## Falso ferma acqua, scintille, sabbia e lampi dei fondali.
var stage_effects := true
var creatures: Array[CreatureData] = [null, null]
var starting_lives := 3
## Rage automatica sotto meta' vita, una volta per round.
var rage_enabled := true
## Allenamento: il secondo lottatore e' un BotInput. Comportamento e livello si cambiano anche in pausa.
var training := false
var bot_mode := BotInput.Mode.FIGHT
var bot_level := BotInput.Level.MEDIUM
## Solo in allenamento: nessuno va KO e la vita torna piena dopo una pausa nei colpi.
var endless_life := false
## Prova delle pose base (F2 in battaglia, solo debug): non viene salvata.
var test_models := false


## Nome breve del giocatore nei pannelli.
func player_tag(player: int) -> String:
	return "BOT" if training and player == 1 else "P%d" % (player + 1)


## Regole Classic, oppure null nella modalita' precedente.
func rules() -> ClassicRules:
	return CLASSIC_RULES if classic else null


## Creatura scelta, con un ripiego per avviare la battaglia direttamente dall'editor.
func creature_for(player: int) -> CreatureData:
	if creatures[player] == null:
		var all := CreatureRegistry.all()
		creatures[player] = all[player % all.size()]
	return creatures[player]


## Valori sconosciuti tornano a quelli predefiniti.
func set_stage(id: String, width: int) -> void:
	var known := id == ORIGINAL_STAGE or Backdrop.index_of(id) >= 0 or Arena.stage_index(id) >= 0
	stage_id = id if known else DEFAULT_STAGE
	stage_width = width if width in STAGE_WIDTHS else DEFAULT_WIDTH


func go_to(scene: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
