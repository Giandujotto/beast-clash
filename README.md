# Beast Clash

Picchiaduro 2D in pixel art per due giocatori sullo stesso computer. Godot 4.8, GDScript, 480x270, 60 FPS.

## Dove sta cosa

| Percorso | Contenuto |
|---|---|
| `creatures/<id>/` | **Un mostro**: numeri, mosse, abilità, icona, ritratto e disegni |
| `stages/<id>/` | **Un'arena**: scheda, fondale, piano ed effetti |
| `rules/` | Regole della partita (round, catene, schivata, Rage) |
| `src/` | Codice, che non cita nessun mostro e nessuna arena: `data` (schede e registri), `fighter`, `combat`, `match`, `abilities` (basi comuni), `ui`, `fx`, `autoload` |
| `scenes/` | Schermate e battaglia |
| `assets/` | Font, suoni e icona del gioco |
| `tools/` | Creazione e importazione dei contenuti; `tools/art/` lavora sui disegni |
| `tests/` | Test automatici |
| `docs/` | Guide |
| `concept/` | Materiale di partenza e consegne originali: il gioco non lo usa, serve solo a test e strumenti |

Il gioco legge da solo le cartelle in `creatures/` e `stages/`: per aggiungere un contenuto si aggiunge una cartella, senza toccare il codice.

## Aggiungere e cambiare contenuti

```
godot --headless --script res://tools/new_content.gd -- mostro drago_blu "Drago Blu"
godot --headless --script res://tools/new_content.gd -- arena vulcano "Vulcano"
```

Il comando copia un contenuto già giocabile, che compare subito nella selezione. Poi si cambiano numeri e disegni.

| Voglio cambiare | Modifico | Poi |
|---|---|---|
| Danni, tempi, PV, testi di un mostro | `creatures/<id>/data.json` | `import_creatures.gd` |
| Ordine o presenza nella selezione | `sort_order`, `selectable` (mostro: `data.json`; arena: `stage.tres`) | mostro: `import_creatures.gd` |
| Fondale o piano di un'arena | `stages/<id>/backdrop.png`, `floor.png` | apri l'editor (o `--import`) |
| Regole della partita | `rules/classic.json` | `import_creatures.gd` |
| Suoni di colpi, mosse e KO | file con lo stesso nome in `assets/sounds/` (`hit_*`, `swing_*`, `element_*`, `growl_*`, `guard*`, `ko`) | apri l'editor (o `--import`) |

```
godot --headless --script res://tools/import_creatures.gd -- <id>
```

Guide complete: [mostri](docs/mostri.md), [arene](docs/arene.md), [disegni e animazioni](docs/grafica.md), [mosse e meccaniche](docs/mosse.md).
Per vedere tutti i disegni insieme apri `tools/gallery/gallery.tscn` e premi F6.

## Avvio

Apri `project.godot` con Godot 4.8 e premi F5. Una copia portable dell'editor è in `.tools/godot/` (esclusa da Git).

### Schermo intero

Il gioco parte a schermo intero. **F11**, **Alt+Invio** o la voce **SCHERMO INTERO** del menu principale passano alla finestra e viceversa; la scelta resta salvata in `user://options.cfg`. La grafica 480x270 si ingrandisce di un numero intero di volte (4x a 1920x1080); se così resterebbe troppo bordo, per esempio a 1366x768, riempie comunque lo schermo. Con `-- --finestra` in fondo al comando di avvio il gioco parte nella finestra. Codice in `src/autoload/screen_mode.gd`.

## Comandi predefiniti

| | Giocatore 1 | Giocatore 2 | Controller |
|---|---|---|---|
| Su (salto e mira) | W | ↑ | croce o leva su |
| Giù, sinistra, destra | S, A, D | ↓, ←, → | croce o leva |
| Attacco normale | J | 1 (anche tastierino) | X |
| Attacco speciale | K | 2 (anche tastierino) | B |
| Parata (tenuta) | L | 3 (anche tastierino) | A |
| Schivata | H | 0 (anche tastierino) | RB o RT |

- Si salta con W, ↑, croce o leva su. Su + attacco, normale o speciale, dà la mossa alta senza salto, anche se "su" arriva fino a 8 tick prima dell'attacco: oltre è un salto vero e la mossa esce in aria. Una mossa alta in ricarica non fa saltare. Tenere premuto non spende il secondo salto.
- Corsa: doppio tocco nella direzione. Pausa: Esc o Start.
- Il primo controller è del giocatore 1, il secondo del giocatore 2.
- Tutto si rimappa dal menu **Comandi**; le scelte vengono salvate.
- Direzione + attacco cambia mossa. In diagonale prevalgono su e giù; due direzioni opposte si annullano.
- I lottatori guardano sempre l'avversario: "indietro" è la direzione che se ne allontana.
- F2 in battaglia sostituisce il disegno animato con le pose statiche `art/base.png` (solo debug, spento all'avvio). Le collisioni non cambiano.
- F1 mostra i colpi (rosso), le parti vulnerabili (azzurro), il corpo solido (giallo) e i dati interni (stato, velocità, ricariche, risorse), solo nelle build di debug.

## Modalità Classic

È la modalità del gioco. Regole in `rules/classic.json`.

- **Round:** ogni creatura ha i propri PV (tabella sotto), vince chi ne prende due. Nessun tempo limite. Con un doppio KO il round si ripete senza punti.
- **Muri:** i bordi del terreno sono muri. Non ci sono espulsioni e i corpi non si attraversano, tranne saltando sopra o passando sottoterra.
- **Catena:** attacco, attacco, attacco. Ogni seguito parte solo se il colpo precedente è andato a segno e il tasto è stato premuto entro 8 tick dall'impatto. Il terzo si può mirare con su o giù.
- **Carica:** a terra, tieni avanti + attacco. Dopo 8 tick il danno cresce fino a +50% al tick 36, quando parte da solo. Un colpo subito la interrompe.
- **Aereo basso:** in salto, giù + attacco.
- **Schivata:** solo a terra, 42 px in 22 tick, con ricarica di 60. È invulnerabile dal tick 3 all'8, ma non alle prese. Si spegne nella scelta dell'arena.
- **Parata:** a terra, tieni premuto. Passa solo il 20% dei danni, che non mette mai KO, ma ogni colpo consuma la tenuta (barra azzurra, 40 danni). A zero la guardia si rompe e si resta storditi 45 tick. La tenuta torna 45 tick dopo l'ultimo colpo parato, solo fuori dalla guardia. Prese e ruggiti che stordiscono passano sempre.
- **Parata perfetta:** se il colpo arriva nei primi 6 tick utili della guardia non passa nulla, e chi ha colpito resta scoperto 12 tick in più. Serve mezzo secondo tra una guardia e l'altra. Numeri in `rules/classic.json`, voce `guard`.
- **Distanza:** a terra i due non si fermano ai corpi solidi ma prima, secondo quanto sporge il muso disegnato (voce `front` di `rules/classic.json`). Chi attacca a contatto affonda solo dei pixel che servono al colpo, poi la distanza torna.
- **Fine catena:** il terzo colpo separa i due; se il rivale è al muro arretra chi ha colpito (`chain.finish_push`).
- **Spinta:** non dipende dai danni già subiti e ha un tetto di 250 px/s.
- **Fermo immagine:** ogni colpo ferma il gioco per 3 tick, che crescono con i danni fino a 12 (`hitstop`, `hitstop_from`, `hitstop_per_damage`, `hitstop_max`). I tasti premuti intanto valgono alla ripresa.
- **KO:** 12 tick fermi e 48 al rallentatore, dentro la durata normale del risultato (`KO_HOLD` e `KO_SLOW` in `src/match/battle.gd`).

| ID | Nome mostrato | PV |
|---|---|---|
| `dune_titan` | Diablos | 164 |
| `spike_tyrant` | Nergigante | 162 |
| `inferno_blade` | Glavenus | 158 |
| `blast_fist` | Brachydios | 156 |
| `solar_ram` | Teostra | 156 |
| `savage_rex` | Tigrex | 154 |
| `abyss_leviathan` | Lagiacrus | 152 |
| `thunder_ape` | - | 150 |
| `storm_fang` | Zinogre | 148 |
| `plague_eclipse` | Gore Magala | 146 |
| `gale_crown` | Kushala Daora | 144 |
| `ember_wing` | Rathalos | 142 |
| `bubble_spirit` | Mizutsune | 138 |
| `shadow_razor` | Nargacuga | 134 |

Le regole di espulsione precedenti restano nel codice (`GameSession.classic = false`), solo per i loro test.

### Allenamento contro il bot

**ALLENAMENTO** nel menu principale: il giocatore 1 sceglie la propria creatura e poi, con gli stessi comandi, quella del bot. In pausa si cambiano, anche a partita in corso:

| Opzione | Valori |
|---|---|
| Bot | Combatte, Fermo, Attacca (non si difende), Schiva (non attacca mai), Para (tiene la guardia) |
| Livello | Facile, Medio, Difficile |
| Vita infinita | Nessun KO; la vita torna piena dopo 2 secondi senza danni |

Le scelte valgono fino alla chiusura del gioco. Il bot è `src/fighter/bot_input.gd`: preme gli stessi tasti di un giocatore, vede il rivale in ritardo (26, 17 o 11 tick secondo il livello; 3 quando schiva soltanto) e sceglie le mosse dalle misure in `AttackData`, quindi funziona anche con creature nuove. Riflessi, attese e precisione sono in `SKILL`.

## Test

```
godot --headless res://tests/test_runner.tscn
godot --headless res://tests/test_runner.tscn -- recovery lives
```

La seconda forma esegue solo i test con quei testi nel nome.

Per esportare il gioco aggiungi `*.json` ai filtri delle risorse: gli effetti animati delle arene sono letti da JSON.
