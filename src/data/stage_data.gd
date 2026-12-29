class_name StageData
extends Resource
## Tutto cio' che definisce l'aspetto di un'arena. Piano, muri e punti di partenza sono uguali per tutte
## (StagePlatform): qui non c'e' nulla che cambi il combattimento.

## Uguale al nome della cartella.
@export var id := ""
@export var display_name := ""
@export var sort_order := 0
## Falso = resta nel gioco ma non compare nella scelta.
@export var selectable := true
## 608x160, scorre da un muro all'altro.
@export var backdrop: Texture2D
## 1024x56, ripetuto.
@export var floor_texture: Texture2D
## Angolo del fondale mostrato in miniatura nella scelta.
@export var thumbnail := Vector2(204, 30)
## Traccia degli effetti animati; vuota = fondale fermo.
@export_file("*.json") var effects := ""
## Quanto si scurisce il fondale verso il piano.
@export_range(0.0, 1.0) var shade := 0.2

var _track := {}


## Effetti animati pronti da disegnare: "colors", "frames" (6 byte per rettangolo) e "step" (tick per fotogramma).
## Si leggono la prima volta che servono; vuoto se l'arena non ne ha.
func track() -> Dictionary:
	if _track.is_empty() and effects != "":
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(effects))
		var colors: Array[Color] = []
		for color: String in data.palette:
			colors.append(Color(color))
		var frames: Array[PackedByteArray] = []
		for encoded: String in data.frames:
			frames.append(Marshalls.base64_to_raw(encoded))
		_track = {"colors": colors, "frames": frames, "step": int(data.step)}
	return _track


## Le due strisce larghe 480 (fondale alto 160 e piano alto 56) che compongono l'anteprima.
func preview_backdrop() -> Rect2:
	return Rect2((backdrop.get_width() - 480) * 0.5, 0, 480, 160)


func preview_floor() -> Rect2:
	return Rect2((floor_texture.get_width() - 480) * 0.5, 0, 480, 56)
