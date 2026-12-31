class_name AttackData
extends Resource
## Configurazione completa di una singola mossa. I tempi sono in frame (60 FPS).

enum AttackButton { NORMAL, SPECIAL }
enum Direction { NEUTRAL, UP, DOWN, FORWARD, BACK }
enum Effect { NONE, SLASH, BITE, FIRE, LIGHTNING, IMPACT, SPIKES, WIND, SAND, SHOCKWAVE, ORB, ROCK, FLAME, QUILL }

@export var display_name := ""
@export var animation: StringName
## Identificativo della mossa letto dalle abilita' (normal_neutral ... special_backward).
@export var slot: StringName

@export_group("Utilizzo")
@export var usable_on_ground := true
@export var usable_in_air := true
## Usi consentiti prima di toccare terra (-1 = illimitati).
@export var air_uses := -1
@export var cooldown := 0
## La ricarica parte dal primo frame attivo invece che dalla fine della mossa.
@export var cooldown_from_active := false
## Accumula una carica al primo frame attivo; bloccata quando le cariche sono al massimo.
@export var grants_charge := false

@export_group("Tempi")
@export_range(1, 60) var startup := 6
@export_range(1, 60) var active := 4
@export_range(0, 90) var recovery := 12
## Frame di recupero se si atterra durante la mossa.
@export var landing_lag := 6
## Atterrando si interrompe solo il colpo: il recupero prosegue per intero a terra.
@export var landing_keeps_recovery := false
## Atterrare non cambia nulla: la mossa prosegue con i suoi tempi.
@export var landing_continues := false

@export_group("Danno e knockback")
@export var damage := 6.0
@export var base_knockback := 100.0
@export var knockback_scaling := 1.0
## Se > 0 sostituisce i due valori sopra: (92 + 6 danno + 1,85 percentuale) x moltiplicatore x radice(100 / peso).
@export var launch_multiplier := 0.0
## Lancia verso l'esterno rispetto al centro di chi colpisce.
@export var outward := false
## 0 = avanti, 90 = su, 180 = indietro, -90 = giu'.
@export_range(-180, 180) var launch_angle := 45.0
## Se > 0 la mossa colpisce di nuovo ogni N frame attivi.
@export var multi_hit_interval := 0
## Secondo impatto distinto. damage rappresenta il totale delle due finestre.
@export var second_strike := 0

## Se > 0 il bersaglio resta stordito per N frame invece di essere lanciato.
@export var stun_frames := 0

@export_group("Regole speciali")
## Afferra un bersaglio a terra, lo trattiene e poi lo lancia una volta.
@export var grab := false
## Esplosione ad area: non si puo' intercettare con un contrattacco.
@export var area_blast := false
## Durante i frame attivi il primo colpo diretto viene annullato e parte questa mossa.
@export var counter: AttackData

## Tick (dal primo compreso all'ultimo escluso) in cui il disegno si gira di spalle, per colpire con la coda
## il rivale che ha davanti. Verso logico e hitbox non cambiano.
@export var turned := Vector2i.ZERO

@export_group("Hitbox")
## Area ellittica inscritta in hitbox_size (onde d'urto).
@export var circular := false
## Se > 0 il colpo e' un cono con vertice in hitbox_offset, lungo cone_length.
@export var cone_length := 0.0
@export var cone_direction := 0.0 ## 0 = avanti, -90 = giu'
@export var cone_spread := 40.0
@export var hitbox_size := Vector2(24, 20)
## Centro della hitbox rispetto ai piedi, con la creatura rivolta a destra.
@export var hitbox_offset := Vector2(24, -20)

@export_group("Movimento")
## Velocita' impressa a chi attacca, x relativa all'orientamento.
@export var impulse := Vector2.ZERO
@export var impulse_frame := 0
## Mantiene l'impulso per tutti i frame attivi (cariche, picchiate).
@export var hold_impulse := false
## Con hold_impulse: agisce solo in orizzontale, la caduta resta quella normale.
@export var hold_keeps_fall := false
## Con hold_impulse: si ferma a fine colpo, percorrendo impulse.x * active / 60 pixel esatti.
@export var stop_after_hold := false
## Pixel percorsi all'indietro durante l'avvio, prima di partire.
@export var recoil := 0.0
## Se > 0 limita la velocita' di caduta durante i frame attivi.
@export var active_fall_limit := 0.0
@export var gravity_scale := 1.0
@export var active_gravity_scale := 1.0
## Durante startup e active ignora il lancio dei colpi con danno fino a questo valore.
@export var armor := 0.0

@export_group("Scavo")
## Tra burrow_start (incluso) e burrow_end (escluso) la creatura e' sottoterra: nascosta, confinata
## sul terreno e colpibile solo nella scia (ClassicRules.buried_box). Uguali = nessuno scavo.
@export var burrow_start := 0
@export var burrow_end := 0
## Velocita' con cui il giocatore puo' spostarsi sottoterra.
@export var burrow_speed := 0.0
## Se diverso da zero, all'inizio dello scavo si fissa il tragitto per sbucare oltre il rivale:
## minimo e massimo in pixel.
@export var burrow_range := Vector2.ZERO

@export_group("Effetti")
## Quanti fotogrammi dell'animazione coprono startup (x) e active (y); zero = un terzo ciascuno.
@export var phase_sprites := Vector2i.ZERO
## Particelle di polvere sollevate da terra al primo frame attivo.
@export var dust := 0
@export var effect := Effect.SLASH
@export var effect_color := Color.WHITE
@export var projectile: ProjectileData
## Suono al primo tick attivo, al posto di quello d'avvio.
@export var sound: AudioStream
## Suono del colpo a segno, al posto di quello generico.
@export var hit_sound: AudioStream
## Striscia di fotogrammi rivolta a destra; se presente sostituisce l'effetto disegnato.
@export var effect_strip: Texture2D
@export_range(1, 16) var effect_columns := 1
@export_range(1, 12) var effect_ticks := 3 ## Tick per ogni posa della striscia.
## Aggancia la striscia alla bocca (mouth_sockets) invece che al centro della hitbox.
@export var effect_at_mouth := false
## Pose che proseguono dopo i frame attivi, solo visive.
@export var effect_linger := 0
## Striscia mostrata nel punto di contatto quando il colpo va a segno.
@export var impact_strip: Texture2D
@export_range(1, 16) var impact_columns := 1
## Posizione del centro della striscia rispetto al centro della hitbox.
@export var effect_offset := Vector2.ZERO
## Specchia la striscia (attacchi all'indietro disegnati verso destra).
@export var effect_flip := false


func total_frames() -> int:
	return startup + active + recovery


func is_active(frame: int) -> bool:
	return frame >= startup and frame < startup + active


func is_burrowed(frame: int) -> bool:
	return frame >= burrow_start and frame < burrow_end


func has_hitbox() -> bool:
	return projectile == null and (cone_length > 0.0 or hitbox_size != Vector2.ZERO)


func cone_at(origin: Vector2, facing: int) -> PackedVector2Array:
	var apex := origin + Vector2(hitbox_offset.x * facing, hitbox_offset.y)
	var points := PackedVector2Array([apex])
	for side: float in [-0.5, 0.0, 0.5]:
		var angle := deg_to_rad(cone_direction + cone_spread * side)
		points.append(apex + Vector2(cos(angle) * facing, -sin(angle)) * cone_length)
	return points


## "grow" allarga di altrettanti pixel cerchi e rettangoli.
func overlaps(origin: Vector2, facing: int, target: Rect2, grow := 0.0) -> bool:
	if cone_length > 0.0:
		var box := PackedVector2Array([target.position, Vector2(target.end.x, target.position.y),
			target.end, Vector2(target.position.x, target.end.y)])
		return not Geometry2D.intersect_polygons(cone_at(origin, facing), box).is_empty()
	var hitbox := hitbox_at(origin, facing).grow(grow)
	if not circular:
		return hitbox.intersects(target, true)
	var center := hitbox.get_center()
	var nearest := center.clamp(target.position, target.end)
	return ((nearest - center) / (hitbox.size * 0.5)).length() <= 1.0


## Hitbox in coordinate globali (per i coni, il rettangolo che li contiene).
func hitbox_at(origin: Vector2, facing: int) -> Rect2:
	if cone_length > 0.0:
		var points := cone_at(origin, facing)
		var bounds := Rect2(points[0], Vector2.ZERO)
		for point in points:
			bounds = bounds.expand(point)
		return bounds
	var center := origin + Vector2(hitbox_offset.x * facing, hitbox_offset.y)
	return Rect2(center - hitbox_size * 0.5, hitbox_size)
