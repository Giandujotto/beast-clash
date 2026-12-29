# Disegni e animazioni

Tutto è in `creatures/<id>/`. Le creature guardano a **destra**. Dopo aver cambiato un PNG apri l'editor, oppure:

```
godot --headless --import
```

`tools/gallery/gallery.tscn` (F6) mostra tutti i disegni insieme.

## Posa unica

Otto mostri hanno un solo disegno, `art/base.png`, che il gioco sposta di pochi pixel in passi e attacchi, più un'attesa di 16 disegni (`art/idle.png`). Per cambiarli basta sostituire i PNG con altri della stessa dimensione.

```
godot --headless --script res://tools/art/use_base_models.gd -- pose drago_blu
godot --headless --script res://tools/art/use_idle.gd -- no drago_blu
```

Il primo ricollega la posa. Il secondo scollega l'attesa, che altrimenti continua a mostrare i disegni vecchi; `si` la ricollega.

## Animazioni vere

Per passare dalla posa unica a un'animazione per ogni stato:

1. Metti un PNG per fotogramma in `art/frames/`, chiamato `<animazione>_<NN>.png` (per esempio `walk_00.png`): stessa tela per tutti, piedi nello stesso punto.
2. Lancia `--import`, poi `build_sprite_frames.gd`:
   ```
   godot --headless --script res://tools/art/build_sprite_frames.gd -- drago_blu
   ```
   In alternativa una striscia per animazione in `art/strips/`, aggiungendo in fondo la larghezza della cella.
3. In `creature.tres` togli `static_pose` e correggi `sprite_origin` (posizione dei piedi).

Animazioni: `idle`, `walk`, `run`, `jump`, `fall`, `land`, `hurt`, `tumble`, `ko`, `victory` e le dieci mosse, `normal_` / `special_` + `neutral`, `up`, `down`, `forward`, `back`. Il numero di fotogrammi è libero. Se ci sono anche `chain_2`, `chain_3`, `air_down`, `charge` e `dodge` sostituiscono da sole la posa provvisoria.

Negli attacchi il primo terzo copre l'avvio, il secondo il colpo, l'ultimo il recupero; `phase_sprites` cambia la divisione.

## Set animato completo

Ember Wing, Dune Titan, Savage Rex, Storm Fang, Inferno Blade e Shadow Razor hanno in `art/` un atlante di celle 192x128 (`atlas.png`), le clip con durate in tick (`clips.json`) e i fotogrammi (`frames.tres`). La voce `set` del `data.json` li collega:

| Voce | Significato |
|---|---|
| `frames` | File SpriteFrames |
| `levels`, `effects` | Versioni del disegno e delle scie per livello (Inferno Blade) |
| `anchors` | Zone vulnerabili posa per posa |
| `shot` | Aspetto dei proiettili |
| `sounds` | Mossa e file in `assets/sounds/` |
| `portrait`, `face` | Immagine e riquadro del ritratto |

I tempi delle mosse nel `data.json` devono coincidere con le clip: altrimenti `import_creatures.gd` lo segnala. Questi set usano già il ritmo rallentato 0,8×. Per un nuovo set degli altri otto mostri, dividi le durate per 0,8.

Due set si ricavano dai sorgenti, quindi non modificarne a mano atlanti e `anchors.json`:

- **Inferno Blade**: `tools/art/unify_models.gd`, da `concept/glavenus/sorgenti/`. Lo stesso comando uniforma l'attesa di Storm Fang e Savage Rex.
- **Shadow Razor**: `tools/art/build_shadow_razor.gd`, da `concept/nargacuga/sorgenti/`; taglia, perno e durate sono in `POSES` e `CLIPS` in testa al file.

Dopo uno dei due: `build_icons.gd`, `--import`, `import_creatures.gd`.

## Icone e ritratti

Puoi disegnare `icon.png` (28x28) a mano, oppure ricavarla da un disegno grande:

```
godot --headless --script res://tools/art/build_icons.gd -- drago_blu
godot --headless --import
```

In `data.json`, `icon.drawing` è il disegno e `icon.head` il ritaglio della testa: x, y e lato in frazioni della larghezza del disegno, poi centro e raggi dell'ellisse che separa la testa dal corpo. Attenzione: un mostro appena copiato punta ancora al disegno dell'originale.

## Altri strumenti

- `tools/art/extract_frames.gd` ricava fotogrammi da un'immagine seguendo un manifest (esempi in `concept/estrazioni/`).
- `tools/art/generate_silhouettes.gd` crea sagome provvisorie.

Le istruzioni complete sono in testa a ogni file.
