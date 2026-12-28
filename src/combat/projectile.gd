class_name Projectile
extends Node2D
## Proiettile fatto avanzare da Battle. Usa danno e knockback dell'attacco che lo ha generato.

var attack: AttackData
var shooter: Fighter
var facing := 1
var velocity := Vector2.ZERO
var age := 0
var expired := false
var reflected := false
var bonus_damage := 0.0
## Numero del lancio, uguale per i proiettili che contano come un colpo solo; 0 = indipendente.
var volley := 0


func launch(from: Fighter, source: AttackData, index: int) -> void:
	shooter = from
	attack = source
	facing = from.facing
	bonus_damage = from.runner.bonus_damage
	var config := source.projectile
	var fan := (index - (config.count - 1) * 0.5) * config.spread_degrees
	velocity = config.speeds[index] if index < config.speeds.size() else config.speed.rotated(deg_to_rad(fan))
	velocity.x *= facing
	position = from.position + Vector2(config.spawn_offset.x * facing, config.spawn_offset.y)


## Torna indietro e passa a chi lo ha deviato.
func reflect(by: Fighter) -> void:
	reflected = true
	shooter = by
	facing = -facing
	velocity.x = -velocity.x


func tick() -> void:
	age += 1
	velocity.y += attack.projectile.gravity / Engine.physics_ticks_per_second
	position += velocity / Engine.physics_ticks_per_second
	if age >= attack.projectile.lifetime:
		expired = true
	queue_redraw()


## Vero se tocca questa parte del corpo. I lanci a colpo unico (pietre, fuoco) sono cerchi.
func touches(box: Rect2) -> bool:
	if attack.projectile.single_hit:
		return position.distance_to(position.clamp(box.position, box.end)) <= attack.projectile.size.x * 0.5
	return rect().intersects(box)


## Verso della spinta su chi viene colpito.
func side_for(_target: Fighter) -> int:
	return facing


func can_be_reflected() -> bool:
	return true


## Si spegne toccando suolo o muri prima di colpire.
func stops_at_arena() -> bool:
	return volley > 0


## Ha finito il suo tempo, ma puo' ancora colpire in questo tick.
func is_spent() -> bool:
	return false


func rect() -> Rect2:
	return Rect2(position - attack.projectile.size * 0.5, attack.projectile.size)


func _draw() -> void:
	if attack.effect_strip:
		AttackFx.paint_strip(self, attack, Vector2.ZERO, age, 1 if velocity.x >= 0.0 else -1)
		return
	AttackFx.paint(self, Rect2(-attack.projectile.size * 0.5, attack.projectile.size),
		attack.effect, attack.effect_color, age, 1 if velocity.x >= 0.0 else -1)
