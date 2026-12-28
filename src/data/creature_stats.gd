class_name CreatureStats
extends Resource
## Parametri fisici di una creatura. Velocita' in px/s, accelerazioni in px/s^2.

@export_group("Terra")
@export var walk_speed := 80.0
@export var run_speed := 150.0
@export var acceleration := 900.0
@export var deceleration := 1000.0

@export_group("Aria")
@export var jump_force := 330.0
@export var air_jump_force := 300.0
## Salti totali, compreso quello da terra.
@export_range(1, 4) var max_jumps := 2
@export var gravity := 900.0
@export var max_fall_speed := 340.0
## Frazione dell'accelerazione disponibile in aria.
@export_range(0.0, 1.0) var air_control := 0.6
@export var air_speed := 130.0

@export_group("Volo temporaneo")
## Durata del volo in frame; 0 = la creatura non vola.
@export var flight_frames := 0
@export var flight_speed := 80.0

@export_group("Planata")
## Frame di planata per volo; 0 = la creatura non plana. Si attiva tenendo SU in discesa dopo un salto.
@export var glide_frames := 0
@export var glide_fall_speed := 65.0

@export_group("Risorse")
## Tacche di carica accumulabili; 0 = nessuna.
@export_range(0, 4) var max_charges := 0
## Se falso, planata, volo e mosse a uso aereo limitato tornano solo a terra o al respawn.
@export var restore_air_on_hit := true

@export_group("Resistenza")
@export var max_hp := 150.0 ## Punti vita di un round.
@export var weight := 100.0 ## 100 = medio
@export var knockback_taken := 1.0
## Corpo solido: tiene separati i lottatori e li ferma ai muri.
@export var hurtbox_size := Vector2(30, 34)
