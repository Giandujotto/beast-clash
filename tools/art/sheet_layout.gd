extends RefCounted
## Griglia comune degli sprite sheet: una riga per animazione, celle 128x96, piedi in (64, 80).

const CELL := Vector2i(128, 96)
const FEET := Vector2i(64, 80)
const COLUMNS := 6
## nome, numero di fotogrammi, ciclica
const ROWS := [
	["idle", 4, true], ["walk", 6, true], ["run", 6, true], ["jump", 2, false], ["fall", 2, false],
	["land", 2, false], ["hurt", 2, false], ["tumble", 4, true], ["ko", 6, false],
	["normal_neutral", 6, false], ["normal_up", 6, false], ["normal_down", 6, false],
	["normal_forward", 6, false], ["normal_back", 6, false],
	["special_neutral", 6, false], ["special_up", 6, false], ["special_down", 6, false],
	["special_forward", 6, false], ["special_back", 6, false],
]
