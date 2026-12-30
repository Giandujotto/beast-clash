class_name ClassicRules
extends Resource
## Parametri condivisi della modalita' Classic. Generati da rules/classic.json
## con tools/import_creatures.gd.

@export var wins := 2
@export var starting_gap := 108.0
## Fermo immagine di tutta la simulazione dopo un colpo: minimo, poi cresce con i danni oltre "from".
@export var hitstop := 3
@export var hitstop_from := 5.0
@export var hitstop_per_damage := 0.7
@export var hitstop_max := 12
## Punti vita a cui scatta la Frenesia.
@export var frenzy_hp := 70.0
## Unica parte vulnerabile di chi e' sottoterra, rispetto ai piedi.
@export var buried_box := Rect2(-19, -9, 38, 9)

@export_group("Catena", "chain_")
@export var chain_window := 8
@export var chain_hitstun := 18
@export var chain_min_reach := 48.0
@export var chain_advance := 5.0
## Tick in cui il rivale e' gia' libero prima di chi non ha concatenato.
@export var chain_break_gap := 4
## Spinta in piu' del terzo colpo (px/s): separa i due. Al muro arretra chi colpisce.
@export var chain_finish_push := 220.0

@export_group("Ingombro", "front_")
## Quota del disegno oltre il corpo solido che tiene lontano il rivale, a terra.
@export var front_share := 0.5
## Pixel per tick con cui la distanza si ristabilisce dopo un attacco o un atterraggio ravvicinato.
@export var front_ease := 3.0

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

@export_group("Parata", "guard_")
## Tick dalla pressione prima che la guardia protegga.
@export var guard_startup := 2
## Danni che la guardia assorbe prima di rompersi.
@export var guard_stamina := 40.0
## Quota di danno che passa e quota di spinta che resta.
@export var guard_chip := 0.2
@export var guard_push := 0.6
## Tick senza parare prima che la tenuta si ricarichi, e ricarica per tick.
@export var guard_rest := 45
@export var guard_refill := 0.2
## Stordimento quando la guardia si rompe.
@export var guard_break_stun := 45
## Parata perfetta: finestra dall'inizio della protezione, pausa tra due guardie, recupero in piu' per chi colpisce.
@export var guard_perfect_ticks := 6
@export var guard_perfect_rearm := 30
@export var guard_perfect_recoil := 12


@export_group("Rage")
## Si attiva una volta per round con PV strettamente sotto questa quota dei PV massimi.
@export var rage_hp_ratio := 0.5
@export var rage_ticks := 360
## Durata del primo piano a simulazione ferma e tick del ruggito.
@export var cut_ticks := 54
@export var roar_tick := 13


@export_group("Elettricita'", "electric_")
@export var electric_charges := 3
@export var electric_ticks := 720
@export var electric_speed := 1.1
## Ritardo della scarica lasciata dalle zampate.
@export var electric_echo := 21
## Durata della scia a cui si puo' tornare.
@export var electric_mark := 90


## Tick di fermo immagine di un colpo da "damage" danni.
func hitstop_for(damage: float) -> int:
	return clampi(hitstop + roundi((damage - hitstop_from) * hitstop_per_damage), hitstop, maxi(hitstop, hitstop_max))


## Quota di carica da 0 a 1 dopo "ticks" di pressione.
func charge_ratio(ticks: int) -> float:
	return clampf(float(ticks - charge_threshold) / (charge_max - charge_threshold), 0.0, 1.0)
