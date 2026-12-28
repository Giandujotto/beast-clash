class_name ClassicRules
extends Resource
## Parametri condivisi della modalita' Classic. Generati da concept/classic/data/rules.json
## con tools/import_roster.gd.

@export var round_hp := 150.0
@export var wins := 2
@export var starting_gap := 108.0
## Fermo immagine di tutta la simulazione dopo un colpo dannoso.
@export var hitstop := 3

@export_group("Catena", "chain_")
@export var chain_window := 8
@export var chain_hitstun := 18
@export var chain_min_reach := 48.0
@export var chain_advance := 5.0
## Tick in cui il rivale e' gia' libero prima di chi non ha concatenato.
@export var chain_break_gap := 4

@export_group("Carica", "charge_")
@export var charge_threshold := 8
@export var charge_max := 36
@export var charge_multiplier := 1.5
@export var charge_extra_recovery := 6

@export_group("Schivata", "dodge_")
@export var dodge_enabled := true
@export var dodge_length := 42.0
@export var dodge_duration := 22
## Primo e ultimo tick di invulnerabilita', inclusi, contando da zero.
@export var dodge_safe := Vector2i(3, 8)
@export var dodge_cooldown := 60


@export_group("Rage")
## Si attiva una volta per round con PV strettamente sotto questa quota dei PV massimi.
@export var rage_hp_ratio := 0.5
@export var rage_ticks := 360
## Durata del primo piano a simulazione ferma e tick del ruggito.
@export var cut_ticks := 54
@export var roar_tick := 13


## Quota di carica da 0 a 1 dopo "ticks" di pressione.
func charge_ratio(ticks: int) -> float:
	return clampf(float(ticks - charge_threshold) / (charge_max - charge_threshold), 0.0, 1.0)
