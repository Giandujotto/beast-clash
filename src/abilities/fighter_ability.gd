class_name FighterAbility
extends RefCounted
## Meccanica individuale di una creatura. Un'istanza per lottatore: le risorse non si condividono mai.
## Le sottoclassi ridefiniscono solo cio' che serve; il combattimento non sa quale creatura ha davanti.

const NORMAL_SLOTS := [&"normal_neutral", &"normal_forward", &"normal_up", &"normal_down", &"normal_backward",
	&"chain_2", &"chain_3", &"air_down"]

var fighter: Fighter


## Inizio di ogni vita.
func reset() -> void:
	pass


## Ogni tick di gioco, esclusi hitstop e KO.
func tick() -> void:
	pass


func can_use(_attack: AttackData) -> bool:
	return true


func on_start(_attack: AttackData) -> void:
	pass


## Primo tick attivo: qui si spendono le risorse e si fissa il bonus.
func on_active(_attack: AttackData) -> void:
	pass


## Normale in avanti rilasciato dopo una carica, da 0 a 1.
func on_charge(_attack: AttackData, _ratio: float) -> void:
	pass


func on_active_end(_attack: AttackData) -> void:
	pass


## Un proprio colpo (diretto, presa o proiettile) ha raggiunto il bersaglio.
func on_hit(_attack: AttackData, _target: Fighter) -> void:
	pass


## Mossa che prosegue quella in corso, oppure null. Letta a ogni tick di un attacco, anche nel fermo immagine.
func follow_up() -> AttackData:
	return null


func on_projectile_end(_projectile: Projectile) -> void:
	pass


## Fine di un round Classic, per chi vince e per chi perde.
func on_round_over() -> void:
	pass


func on_opponent_ko() -> void:
	pass


## Modalita' Rabbia appena attivata.
func on_rage() -> void:
	pass


func incoming_factor() -> float:
	return 1.0


func run_factor() -> float:
	return 1.0


## true se il proiettile e' stato intercettato.
func intercept(_projectile: Projectile) -> bool:
	return false


## Icone del pannello: x piene su y.
func icons() -> Vector2i:
	return Vector2i(fighter.charges, fighter.stats.max_charges)


## Durata residua da mostrare come barra, da 0 a 1.
func timer_ratio() -> float:
	return 0.0


## Tick della mossa da mostrare: serve quando un'abilita' ne accorcia l'avvio.
func shown_tick(tick_now: int) -> int:
	return tick_now


## Colore applicato al disegno della creatura.
func tint() -> Color:
	return Color.WHITE


## Segnali visivi nello spazio dell'arena.
func draw(_canvas: CanvasItem) -> void:
	pass


static func is_normal(attack: AttackData) -> bool:
	return attack.slot in NORMAL_SLOTS


static func draw_ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, dots: int, size := 2.0) -> void:
	for i in dots:
		var at := center + Vector2.from_angle(i * TAU / dots) * radius
		canvas.draw_rect(Rect2((at - Vector2.ONE * size * 0.5).round(), Vector2.ONE * size), color)
