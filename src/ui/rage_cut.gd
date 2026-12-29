class_name RageCut
extends Control
## Primo piano dell'ingresso in Rage: la partita dietro e' ferma. Solo grafica, legge Battle.
## Si estende con una voce in LOOKS; senza pose proprie si usa l'attesa della creatura.

## "cells" sono celle dell'atlante di quella creatura, "clip" un'animazione intera.
## "mouth" e' il punto del ruggito rispetto ai piedi, "pitch" l'intonazione dell'urlo.
## "size" riduce l'ingrandimento di chi si impenna oltre la fascia visibile.
const LOOKS := {
	&"savage_rex": {"cells": [0, 1, 12, 2, 2, 3, 12, 1, 0], "mouth": Vector2(16, -55), "pitch": 1.0},
	&"dune_titan": {"cells": [0, 1, 12, 2, 2, 3, 12, 1, 0], "mouth": Vector2(24, -49), "pitch": 0.82},
	&"ember_wing": {"cells": [0, 3, 1, 16, 16, 2, 3, 1, 0], "mouth": Vector2(39, -37), "pitch": 1.16},
	&"storm_fang": {"cells": [0, 8, 1, 2, 11, 2, 1, 0, 40], "mouth": Vector2(42, -52), "pitch": 1.08},
	&"gale_crown": {"mouth": Vector2(42, -33), "pitch": 1.1},
	&"solar_ram": {"mouth": Vector2(39, -31), "pitch": 0.92},
	&"shadow_razor": {"clip": &"rage", "mouth": Vector2(43, -50), "pitch": 1.26},
	&"thunder_ape": {"mouth": Vector2(33, -28), "pitch": 0.96},
	&"abyss_leviathan": {"mouth": Vector2(49, -28), "pitch": 0.98},
	&"bubble_spirit": {"mouth": Vector2(47, -14), "pitch": 1.32},
	&"blast_fist": {"mouth": Vector2(46, -28), "pitch": 0.94},
	&"inferno_blade": {"clip": &"rage", "mouth": Vector2(38, -44), "pitch": 0.88, "size": 0.92},
	&"spike_tyrant": {"mouth": Vector2(36, -18), "pitch": 0.78},
	&"plague_eclipse": {"mouth": Vector2(43, -18), "pitch": 1.04},
}
const POSES := 9
const ATLAS_CELL := Vector2(192, 128)
const SCREEN := Vector2(480, 270)
const FEET_Y := 212.0
const BAR := 41.0
const GOLD := Color("ffb96a")
const PALE := Color(1.0, 0.96, 0.72)

var battle: Battle

var _sprites: Array[Sprite2D] = []
var _poses: Array[Array] = [[], []]
## Versione del disegno da cui vengono le pose: la lama di Glavenus cambia colore col calore.
var _drawn: Array[SpriteFrames] = [null, null]
var _front := Control.new()


static func pitch_for(creature: CreatureData) -> float:
	return LOOKS.get(creature.id, {}).get("pitch", 1.0)


## Le pose della scena, nove o tutte quelle di "clip": ogni voce contiene disegno e appoggio dei piedi.
## "frames" e' la versione del disegno in uso, per chi ne ha piu' di una.
static func poses_for(creature: CreatureData, frames: SpriteFrames = null) -> Array:
	var look: Dictionary = LOOKS.get(creature.id, {})
	if frames == null:
		frames = creature.shown_frames()
	var result := []
	if look.has("clip") and frames.has_animation(look.clip):
		for i in frames.get_frame_count(look.clip):
			result.append([frames.get_frame_texture(look.clip, i), creature.origin_for(look.clip)])
		return result
	for i in POSES:
		var texture: Texture2D
		var anim := &"idle"
		if look.has("cells"):
			var cell := int(look.cells[i])
			var pose := AtlasTexture.new()
			pose.atlas = (frames.get_frame_texture(&"idle", 0) as AtlasTexture).atlas
			@warning_ignore("integer_division")
			pose.region = Rect2(Vector2(cell % 8, cell / 8) * ATLAS_CELL, ATLAS_CELL)
			texture = pose
		if texture == null:
			anim = &"idle"
			@warning_ignore("integer_division")
			texture = frames.get_frame_texture(anim, i * frames.get_frame_count(anim) / POSES)
		result.append([texture, creature.origin_for(anim)])
	return result


func _ready() -> void:
	size = SCREEN
	mouse_filter = MOUSE_FILTER_IGNORE
	_front.size = SCREEN
	_front.mouse_filter = MOUSE_FILTER_IGNORE
	for fighter in battle.fighters:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		_sprites.append(sprite)
	add_child(_front)
	_front.draw.connect(_draw_front)
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	visible = battle.in_cut()
	if not visible:
		return
	for i in 2:
		var sprite := _sprites[i]
		sprite.visible = i in battle.cut_sides
		if not sprite.visible:
			continue
		var fighter := battle.fighters[i]
		if _drawn[i] != fighter.visual.sprite_frames:
			_drawn[i] = fighter.visual.sprite_frames
			_poses[i] = poses_for(fighter.data, _drawn[i])
		@warning_ignore("integer_division")
		var pose: Array = _poses[i][mini(battle.cut_tick * _poses[i].size() / battle.rules.cut_ticks, _poses[i].size() - 1)]
		if sprite.material == null:
			# Stessa tinta della creatura in campo, senza lampi ne' ritaglio dello scavo.
			sprite.material = fighter.visual.material.duplicate()
		(sprite.material as ShaderMaterial).set_shader_parameter(&"flash", 0.0)
		(sprite.material as ShaderMaterial).set_shader_parameter(&"clip_below_feet", false)
		sprite.texture = pose[0]
		sprite.offset = -pose[1]
		sprite.position = _feet(i)
		sprite.scale = Vector2(_zoom(i) * fighter.facing, _zoom(i))
		var phase := _phase()
		sprite.modulate = Color(1.45, 1.25, 1.1) if phase >= 0 and phase <= 4 else Color.WHITE
	queue_redraw()
	_front.queue_redraw()


## Tick dal ruggito, negativi prima.
func _phase() -> int:
	return battle.cut_tick - battle.rules.roar_tick


## Entrata e uscita dal primo piano, da 0 a 1.
func _blend() -> float:
	return smoothstep(0.0, 1.0, minf(battle.cut_tick / 12.0, (battle.rules.cut_ticks - 1 - battle.cut_tick) / 13.0))


func _together() -> bool:
	return battle.cut_sides.size() == 2


func _column(player: int) -> float:
	if not _together():
		return 240.0
	return 126.0 if player == 0 else 354.0


func _zoom(player: int) -> float:
	var size_factor: float = LOOKS.get(battle.fighters[player].data.id, {}).get("size", 1.0)
	return lerpf(get_viewport().canvas_transform.get_scale().x, (1.9 if _together() else 2.45) * size_factor, _blend())


## Dalla posizione vera sullo schermo al centro della scena.
func _feet(player: int) -> Vector2:
	var phase := _phase()
	var shake := roundf(sin(phase * 2.35) * 3.0 * (1.0 - phase / 15.0)) if phase >= 0 and phase < 15 else 0.0
	var from := get_viewport().canvas_transform * battle.fighters[player].position
	return from.lerp(Vector2(_column(player) + shake, FEET_Y + absf(shake)), _blend()).round()


func _draw() -> void:
	var time := battle.cut_tick
	var k := _blend()
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.08, 0.04, 0.13, k * 0.87))
	for j in 66:
		var ray := Vector2.from_angle(j * 2.4) * Vector2(1.6, 1.0)
		var from := SCREEN * 0.5 + ray * (90 + (j * 53 + time * 5) % 126)
		draw_line(from, from + ray * 18.0, Color(1.0, 0.55, 0.24, k * 0.24), 2.0)
		draw_rect(Rect2((j * 173 + time * (1 + j % 3)) % 480, 224 - (j * 51 + time * (1 + j % 4)) % 186, 1 + j % 3, 2),
			Color(1.0, 0.65, 0.24, k))
	for i in battle.cut_sides:
		var fighter := battle.fighters[i]
		var mouth: Vector2 = LOOKS.get(fighter.data.id, {}).get("mouth", fighter.center() - fighter.position)
		draw_set_transform(_feet(i), 0.0, Vector2(_zoom(i) * fighter.facing, _zoom(i)))
		for j in 3:
			var radius := (_phase() - j * 5) * 2.5
			if radius > 0.0 and radius < 83.0:
				var fade := k * (1.0 - radius / 88.0)
				draw_arc(mouth, radius, 0.0, TAU, 56, Color(GOLD, fade), 2.0)
				draw_arc(mouth, radius + 3.0, 0.0, TAU, 56, Color(PALE, fade), 1.0)
	draw_set_transform(Vector2.ZERO)


func _draw_front() -> void:
	var k := _blend()
	for y: float in [0.0, SCREEN.y - BAR]:
		_front.draw_rect(Rect2(0, y, SCREEN.x, BAR), Color(0.07, 0.05, 0.11, k))
	for y: float in [BAR - 1.0, SCREEN.y - BAR]:
		_front.draw_rect(Rect2(0, y, SCREEN.x, 1), Color(1.0, 0.55, 0.33, k))
	var font := get_theme_default_font()
	_front.draw_string(font, Vector2(0, 28), "DOPPIA RAGE" if _together() else "R A G E",
		HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x, 20, Color(GOLD, k))
	for i in battle.cut_sides:
		_front.draw_string(font, Vector2(_column(i) - 114, 254), "%s  %s" % [GameSession.player_tag(i), battle.fighters[i].data.title()],
			HORIZONTAL_ALIGNMENT_CENTER, 228, 10 if _together() else 20, Color(GameSession.PLAYER_COLORS[i], k))
