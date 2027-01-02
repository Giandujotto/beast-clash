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

## Rifinitura di Dune Titan

KO, Spallata (`normal_down`) e Colpo di coda (`special_backward`) usano
`art/motion_refined.png`: 93 celle da 192x128, con lo stesso perno (96, 105).
Le altre clip continuano a usare `atlas.png`. I tempi restano 28, 39 e 40 tick.

Per rigenerare il nuovo atlante dall'originale e aggiornare le clip, i
fotogrammi e i punti del fumo, eseguire dalla radice con Node.js e il modulo
`pngjs` installato:

```
node tools/art/rework_dune_motion.cjs
godot --headless --import
godot --headless res://tests/test_runner.tscn -- diablos_refined_motion
```

## Aspetto durante la Rage

La scheda `creature.tres` puo' collegare una risorsa `RageBreath` alla grafica animata.
Ember Wing ha fiammelle e braci dalla bocca, Dune Titan sbuffi di fumo scuro.
L'effetto segue la Rage individuale, la posa effettiva (anche le varianti aeree),
il verso del disegno e il primo piano dopo il ruggito. Sparisce alla fine della
Rage, al KO e durante lo scavo; non modifica danni, proiettili o hitbox.
Chi ha un `RageBreath` tiene i suoi colori: la tinta rossa della Rage resta solo agli altri.

In `art/rage_breath.tres` i punti sono associati ai nomi degli atlanti.
Ogni `PackedVector3Array` contiene una voce per cella, in ordine di lettura:
x/y sono coordinate locali nella cella 192x128 e cadono dentro la bocca, non sul naso; z e' l'angolo del muso in gradi
(0 = destra, 90 = basso). Il valore (-1, -1, 0) indica una bocca coperta o una cella
non utilizzata. Se si cambia un atlante, aggiornare i punti delle celle modificate.
La posa statica di debug (F2) non usa l'accessorio delle animazioni. Non sovrascrivere
`mouth_sockets`, che e' riservato ai proiettili.

Test mirati dopo l'importazione: `godot --headless res://tests/test_runner.tscn -- rage_breath`.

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
