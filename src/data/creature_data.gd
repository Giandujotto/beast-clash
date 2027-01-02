class_name CreatureData
extends Resource
## Tutto cio' che definisce una creatura. Il sistema di combattimento conosce solo questa risorsa.

@export var id: StringName
@export var display_name := ""
@export var tagline := ""
@export_group("Bestiario")
## Nome mostrato ai giocatori con title(); se manca si usa display_name.
@export var real_name := ""
@export var role := ""
@export var passive_name := ""
@export_multiline var passive_text := ""
@export_multiline var rage_text := ""
@export_group("")
@export var sort_order := 0
## Falso = resta nel gioco e nei test ma non compare nella selezione.
@export var selectable := true
## Arena mostrata dietro alla creatura nella selezione.
@export var home_stage := ""
@export var theme_color := Color.WHITE
@export var stats: CreatureStats
## Parti vulnerabili rispetto ai piedi, rivolte a destra. Vuoto = tutto il corpo solido.
@export var body_boxes: Array[Rect2] = []
## Pixel del disegno davanti ai piedi nella posa di attesa, misurati dall'importazione.
@export var front := 0.0
## Le stesse parti posa per posa (tre per fotogramma) quando il set le fornisce: x, y, larghezza, altezza.
@export var pose_boxes: Dictionary[StringName, PackedVector4Array] = {}
@export var sprite_frames: SpriteFrames
## Versioni del disegno e delle scie per ogni livello di ability.art_level(), vuoto = una sola. Sono percorsi:
## gli atlanti si caricano solo quando la creatura entra in campo.
@export var level_frames: PackedStringArray = []
@export var level_effects: PackedStringArray = []
## Posizione dei piedi dentro il fotogramma.
@export var sprite_origin := Vector2(64, 80)
## Area del primo frame "idle" usata come ritratto.
@export var portrait_region := Rect2(48, 26, 40, 40)
## Nomi delle animazioni del gioco (land, tumble, ko, glide...) che nel set grafico si chiamano diversamente.
@export var animation_names: Dictionary[StringName, StringName] = {}
## Le durate in SpriteFrames sono tick di gioco (velocita' 60): si rispettano invece dei valori fissi.
@export var timed_frames := false
## Salto e caduta seguono la velocita', l'atterraggio finisce anche da fermi e chi arretra usa "walk" al contrario.
@export var detailed_motion := false
## Pixel percorsi in un ciclo di walk e run: i piedi seguono lo spostamento reale.
@export var stride: Dictionary[StringName, float] = {}
## Posizione della bocca rispetto ai piedi, per animazione e fotogramma.
@export var mouth_sockets: Dictionary[StringName, PackedVector2Array] = {}
## Effetto visivo persistente durante la Rage, opzionale; separato dalle bocche dei proiettili.
@export var rage_breath: RageBreath
## Icona 28x28 della selezione e dei pannelli; se assente si usa il ritratto.
@export var icon: Texture2D
## Ritratto dedicato 36x36; se assente si usa portrait_region.
@export var portrait: Texture2D
## Sottoclasse di FighterAbility con la meccanica individuale.
@export var ability: Script
## La grafica e' una sagoma temporanea.
@export var placeholder_art := false
## Un solo disegno per tutti gli stati: il gioco lo sposta di pochi pixel per far leggere passi e attacchi.
@export var static_pose := false
## Animazione di attesa consegnata a parte (art/idle.tres): sostituisce solo "idle".
@export var idle_set: SpriteFrames

## Appoggio dei piedi nelle celle di idle_set.
const IDLE_ORIGIN := Vector2(96, 105)

var _merged: SpriteFrames
var _merged_from: SpriteFrames

@export_group("Primo piano della Rage")
## Nove celle dell'atlante, oppure un'animazione intera in rage_clip. Senza nessuna delle due si usa l'attesa.
@export var rage_cells: PackedInt32Array = []
@export var rage_clip: StringName
## Punto del ruggito rispetto ai piedi; zero = centro del corpo.
@export var rage_mouth := Vector2.ZERO
## Riduce l'ingrandimento di chi si impenna oltre la fascia visibile.
@export var rage_zoom := 1.0
@export var roar_pitch := 1.0

@export_group("Attacco normale", "normal_")
@export var normal_neutral: AttackData
@export var normal_up: AttackData
@export var normal_down: AttackData
@export var normal_forward: AttackData
@export var normal_back: AttackData

@export_group("Classic")
## Secondo e terzo colpo della catena neutra e normale verso il basso in aria.
@export var chain_2: AttackData
@export var chain_3: AttackData
@export var air_down: AttackData

@export_group("Attacco speciale", "special_")
@export var special_neutral: AttackData
@export var special_up: AttackData
@export var special_down: AttackData
@export var special_forward: AttackData
@export var special_back: AttackData


## Nome da mostrare ai giocatori. Gli id restano quelli interni.
func title() -> String:
	return real_name.to_upper() if real_name else display_name


func get_attack(button: AttackData.AttackButton, direction: AttackData.Direction) -> AttackData:
	return get(slot_name(button, direction))


## Animazioni da mostrare: quelle della creatura, con l'attesa di idle_set se presente.
func shown_frames() -> SpriteFrames:
	if idle_set == null:
		return sprite_frames
	if _merged == null or _merged_from != idle_set:
		_merged_from = idle_set
		_merged = sprite_frames.duplicate(false) as SpriteFrames
		var idle := &"idle"
		_merged.remove_animation(idle)
		_merged.add_animation(idle)
		_merged.set_animation_loop(idle, true)
		_merged.set_animation_speed(idle, idle_set.get_animation_speed(idle))
		for i in idle_set.get_frame_count(idle):
			_merged.add_frame(idle, idle_set.get_frame_texture(idle, i), idle_set.get_frame_duration(idle, i))
		if static_pose:
			# L'unica posa e' il primo disegno dell'attesa: il modello non cambia quando ci si muove.
			for anim in _merged.get_animation_names():
				if anim != idle:
					_merged.set_frame(anim, 0, idle_set.get_frame_texture(idle, 0))
	return _merged


## Tick di gioco per ciascun disegno dell'attesa di idle_set.
func idle_ticks() -> int:
	return roundi(60.0 / idle_set.get_animation_speed(&"idle"))


func origin_for(anim: StringName) -> Vector2:
	return IDLE_ORIGIN if idle_set and anim == &"idle" else sprite_origin


func clip(anim: StringName) -> StringName:
	return animation_names.get(anim, anim)


func get_icon() -> Texture2D:
	return icon if icon else get_portrait()


func get_portrait() -> Texture2D:
	if portrait:
		return portrait
	var source := sprite_frames.get_frame_texture(&"idle", 0)
	var sheet := source as AtlasTexture
	var cropped := AtlasTexture.new()
	cropped.atlas = sheet.atlas if sheet else source
	cropped.region = portrait_region
	if sheet:
		cropped.region.position += sheet.region.position
	return cropped


static func slot_name(button: AttackData.AttackButton, direction: AttackData.Direction) -> StringName:
	var prefix := "normal_" if button == AttackData.AttackButton.NORMAL else "special_"
	var suffix: String = AttackData.Direction.keys()[direction]
	return StringName(prefix + suffix.to_lower())


## Quanto sporge il disegno davanti ai piedi nella prima posa di attesa.
func measure_front() -> float:
	var frames := shown_frames()
	var shown := clip(&"idle")
	if frames == null or not frames.has_animation(shown):
		return 0.0
	var image := frames.get_frame_texture(shown, 0).get_image()
	if image.is_compressed():
		image.decompress()
	return maxf(image.get_used_rect().end.x - origin_for(shown).x, 0.0)
