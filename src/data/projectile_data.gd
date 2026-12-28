class_name ProjectileData
extends Resource
## Proiettile generato da un attacco. Danno e knockback sono quelli dell'attacco.

@export var speed := Vector2(200, 0) ## px/s, x relativa all'orientamento
@export var gravity := 0.0
@export var lifetime := 60 ## frame
@export var size := Vector2(12, 10)
@export var spawn_offset := Vector2(22, -24)
## Se > 1, i proiettili vengono sparati a ventaglio.
@export_range(1, 7) var count := 1
@export var spread_degrees := 0.0
## Velocita' di ciascun proiettile; se presente sostituisce speed, count e spread_degrees.
@export var speeds := PackedVector2Array()
## Il primo che va a segno fa sparire gli altri dello stesso lancio.
@export var single_hit := false


func amount() -> int:
	return speeds.size() if speeds.size() > 0 else count
