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


## Chiamata una volta prima della gravità. Solo chi vola può mantenere la quota.
func hold_altitude() -> bool:
	return false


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


## Dopo che entrambi si sono mossi, prima dei contatti.
func settle(_rival: Fighter) -> void:
	pass


## Un colpo ha appena raggiunto questa creatura.
func on_hurt() -> void:
	pass


## Lo speciale tenuto premuto riparte da solo, senza una nuova pressione.
func repeats_special() -> bool:
	return false


## La mossa parte anche in ricarica o dove non sarebbe permessa.
func forces(_attack: AttackData) -> bool:
	return false


## Se il seguito puo' partire adesso.
func follow_up_ready(next: AttackData) -> bool:
	return fighter.is_on_floor() and fighter._can_use(next)


## Tasti da premere adesso per proseguire la mossa in corso, vuoto se non ha un seguito.
func follow_up_keys() -> Array:
	return []


## Pixel di avanzamento tra uno speciale e il suo seguito.
func follow_up_step() -> float:
	return 16.0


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


## Quota della prossima icona in preparazione, da 0 a 1.
func icon_progress() -> float:
	return 0.0


## Stato breve accanto alla vita, vuoto se non c'e' nulla da dire.
func status() -> String:
	return ""


## Riga di stato in basso; vuota = nome della mossa in corso.
func summary() -> String:
	return ""


## Durata residua da mostrare come barra, da 0 a 1.
func timer_ratio() -> float:
	return 0.0


## Tick della mossa da mostrare: serve quando un'abilita' ne accorcia l'avvio.
func shown_tick(tick_now: int) -> int:
	return tick_now


## Colore applicato al disegno della creatura.
func tint() -> Color:
	return Color.WHITE


## Versione del disegno da mostrare, per le creature con level_frames.
func art_level() -> int:
	return 0


## Segnali visivi nello spazio dell'arena.
func draw(_canvas: CanvasItem) -> void:
	pass


static func is_normal(attack: AttackData) -> bool:
	return attack.slot in NORMAL_SLOTS


static func draw_ring(canvas: CanvasItem, center: Vector2, radius: float, color: Color, dots: int, size := 2.0) -> void:
	for i in dots:
		var at := center + Vector2.from_angle(i * TAU / dots) * radius
		canvas.draw_rect(Rect2((at - Vector2.ONE * size * 0.5).round(), Vector2.ONE * size), color)
