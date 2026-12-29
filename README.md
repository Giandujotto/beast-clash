# Beast Clash

Picchiaduro 2D in pixel art per due giocatori sullo stesso computer. Godot 4.8, GDScript, 480x270, 60 FPS.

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
| Salto | L | 3 (anche tastierino) | A |
| Schivata | H | 0 (anche tastierino) | RB o RT |

- W e ↑ saltano come L e 3. Su + attacco nello stesso istante dà la mossa alta, senza salto. Tenere premuto non spende il secondo salto.
- Corsa: doppio tocco nella direzione. Pausa: Esc o Start.
- Il primo controller è del giocatore 1, il secondo del giocatore 2.
- Tutto si rimappa dal menu **Comandi**; le scelte vengono salvate.
- Direzione + attacco cambia mossa. In diagonale prevalgono su e giù; due direzioni opposte si annullano.
- I lottatori guardano sempre l'avversario: "indietro" è la direzione che se ne allontana.
- F2 in battaglia sostituisce il disegno animato con le pose statiche di `modelli_base/` (solo debug, spento all'avvio). Le collisioni non cambiano. `modelli_base/Prova.tscn` (F6) le mostra tutte, anche in taglia grande.
- F1 mostra i colpi (rosso), le parti vulnerabili (azzurro), il corpo solido (giallo) e i dati interni (stato, velocità, ricariche, risorse), solo nelle build di debug.

## Modalità Classic

È la modalità del gioco. Regole in `resources/classic_rules.tres`, generate da `concept/classic/data/rules.json`.

- **Round:** ogni creatura ha i propri PV (tabella sotto), vince chi ne prende due. Nessun tempo limite. Con un doppio KO il round si ripete senza punti.
- **Muri:** i bordi del terreno sono muri. Non ci sono espulsioni e i corpi non si attraversano, tranne saltando sopra o passando sottoterra.
- **Catena:** attacco, attacco, attacco. Ogni seguito parte solo se il colpo precedente è andato a segno e il tasto è stato premuto entro 8 tick dall'impatto. Il terzo si può mirare con su o giù.
- **Carica:** a terra, tieni avanti + attacco. Dopo 8 tick il danno cresce fino a +50% al tick 36, quando parte da solo. Un colpo subito la interrompe.
- **Aereo basso:** in salto, giù + attacco.
- **Schivata:** solo a terra, 42 px in 22 tick, con ricarica di 60. È invulnerabile dal tick 3 all'8, ma non alle prese. Si spegne nella scelta dell'arena.
- **Spinta:** non dipende dai danni già subiti e ha un tetto di 250 px/s.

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
| Bot | Combatte, Fermo, Attacca (non si difende), Schiva (non attacca mai) |
| Livello | Facile, Medio, Difficile |
| Vita infinita | Nessun KO; la vita torna piena dopo 2 secondi senza danni |

Le scelte valgono fino alla chiusura del gioco. Il bot è `src/fighter/bot_input.gd`: preme gli stessi tasti di un giocatore, vede il rivale in ritardo (26, 17 o 11 tick secondo il livello; 3 quando schiva soltanto) e sceglie le mosse dalle misure in `AttackData`, quindi funziona anche con creature nuove. Riflessi, attese e precisione sono in `SKILL`.

### Catene

| ID | Secondo colpo | Terzo colpo | Aereo basso |
|---|---|---|---|
| `ember_wing` | Unghiata (4) | Colpo d’ala (7) | Artigli in picchiata (8) |
| `dune_titan` | Colpo di spalla (5) | Incornata doppia (8) | Caduta cornuta (10) |
| `storm_fang` | Artiglio rapido (4) | Zampa tonante (7) | Zanna discendente (8) |
| `abyss_leviathan` | Sferzata (4) | Coda di risacca (7) | Tuffo del leviatano (8) |
| `savage_rex` | Secondo morso (4) | Zampata in corsa (7) | Picchiata delle fauci (8) |
| `blast_fist` | Sinistro (4) | Gancio roccioso (7) | Pugno in caduta (8) |
| `shadow_razor` | Taglio incrociato (4) | Frusta notturna (7) | Lama in discesa (8) |
| `inferno_blade` | Taglio di ritorno (5) | Fendente di punta (8) | Lama a piombo (10) |
| `thunder_ape` | Manrovescio (4) | Pugno del tuono (7) | Pugno a martello (8) |
| `bubble_spirit` | Giro di pinna (4) | Coda a ventaglio (7) | Avvitamento (8) |
| `spike_tyrant` | Spallata spinosa (5) | Ariete nero (8) | Pioggia di spine (10) |
| `plague_eclipse` | Graffio d’ombra (4) | Ala del crepuscolo (7) | Mantello calante (8) |
| `gale_crown` | Artiglio di vento (4) | Raffica d’ala (7) | Tuffo d’acciaio (8) |
| `solar_ram` | Zampata reale (5) | Urto della criniera (8) | Artigli solari (10) |

### Animazioni ancora da produrre

Una clip aggiunta alla creatura con questi nomi sostituisce da sola la posa provvisoria: `chain_2`, `chain_3`, `air_down`, `charge`, `dodge`.

| ID | Mancano |
|---|---|
| `ember_wing`, `dune_titan`, `savage_rex`, `storm_fang`, `inferno_blade`, `shadow_razor` | nessuna |
| gli altri otto | le cinque clip Classic e tutte le altre tranne `idle` |

Dopo aver cambiato i dati: `godot --headless --script res://tools/import_roster.gd`.

### Ritmo dei combattenti

Ember Wing, Dune Titan, Savage Rex, Storm Fang, Inferno Blade e Shadow Razor usano il profilo rallentato 0,8×, già compreso nei loro dati: non va applicato un secondo moltiplicatore. Gli altri otto hanno ancora i tempi originali; quando arrivano i loro set, dividi i tempi di attacco, attesa, camminata, corsa, vittoria e KO per 0,8 e arrotonda i confini cumulativi. Spostamenti totali, comandi, schivata, gravità e fisica non cambiano.

## Struttura

| Percorso | Contenuto |
|---|---|
| `creatures/<id>/` | Tutto ciò che definisce una creatura |
| `resources/creatures/`, `resources/attacks/<id>/` | Lottatori del kit: scheda e dieci mosse in file separati |
| `assets/creatures/<id>/` | Lottatori del kit: una striscia per animazione, ritratto ed effetti |
| `src/abilities/` | Meccanica individuale di ogni lottatore |
| `src/data/` | Risorse configurabili: statistiche, attacchi, proiettili |
| `src/fighter/` | Stati, input, esecuzione degli attacchi, scelta dei fotogrammi |
| `src/combat/` | Formule di knockback, collisioni, proiettili |
| `src/match/` | Arena, vite, regole della partita |
| `src/ui/`, `src/fx/`, `src/autoload/` | Schermate, effetti, servizi globali |
| `concept/` | Immagini di riferimento e manifest di estrazione, ignorati da Godot |

Il codice di combattimento non cita nessuna creatura: statistiche e mosse si modificano dall'Inspector aprendo `creatures/<id>/creature.tres` oppure `resources/creatures/<id>.tres`.

## Inserire un modello finito

1. Esporta un PNG per fotogramma in `creatures/<id>/frames/`, chiamandolo `<animazione>_<NN>.png` (per esempio `walk_00.png`).
2. Usa per tutti la **stessa tela**, con i piedi nello **stesso punto** e la creatura rivolta a **destra**.
3. Esegui:
   ```
   godot --headless --import
   godot --headless --script res://tools/build_sprite_frames.gd -- <id>
   ```
   Il comando si ferma se le tele non sono uniformi.
4. In `creature.tres` imposta `sprite_origin` (posizione dei piedi) e `portrait_region`, poi controlla le hitbox con F1.

Animazioni: `idle`, `walk`, `run`, `jump`, `fall`, `land`, `hurt`, `tumble`, `ko`, `victory` (facoltativa) e le dieci mosse `normal_` / `special_` + `neutral`, `up`, `down`, `forward`, `back`.
Il numero di fotogrammi è libero. Negli attacchi il primo terzo copre lo startup, il secondo i frame attivi, l'ultimo il recovery; `phase_sprites` cambia questa divisione.

### Partire da un concept

`tools/extract_frames.gd` ricava i fotogrammi da un'immagine seguendo un manifest JSON (area, punto dei piedi, scala e rotazione di ogni posa). Quello del drago è `concept/dragon_frames.json`:

```
godot --headless --script res://tools/extract_frames.gd -- res://concept/dragon_frames.json
```

Con `"strips": true` il manifest produce una striscia per animazione, da montare indicando la larghezza della cella (dopo `--import`):

```
godot --headless --script res://tools/extract_frames.gd -- res://concept/ember_wing_frames.json
godot --headless --script res://tools/build_sprite_frames.gd -- ember_wing 192
```

Le altre opzioni sono descritte in testa a `tools/extract_frames.gd`.

### Set con durate e agganci propri

Ember Wing e Dune Titan usano i set della Beta 03 in `res://bc_beta/`, Savage Rex il suo in `res://savage_rex/`: atlanti da 56 celle 192×128, 24 o 25 clip con durate in tick e suoni. Riferimento giocabile e regole in `concept/beta/`. Nella scheda della creatura:

- `timed_frames`: le durate in SpriteFrames sono tick di gioco. Negli attacchi comanda sempre il timer della mossa.
- `detailed_motion`: salto e caduta seguono la velocità, chi arretra cammina al contrario, chi scava affonda nel terreno.
- `stride`: pixel per ciclo di camminata e corsa, così i piedi seguono il terreno.
- `level_frames`, `level_effects`: versioni del disegno e delle scie per livello (`art_level()` dell'abilità). Sono percorsi, caricati solo quando la creatura entra in campo.
- `animation_names`: nomi diversi da quelli del gioco (per esempio `hurt` → `hit`).

Archi, onde, sabbia e fuoco sono disegnati da `src/abilities/detailed_ability.gd` e dalle sue tre sottoclassi. Dopo aver cambiato dati o grafica:

```
godot --headless --script res://tools/import_roster.gd
godot --headless --script res://tools/detailed_art.gd
```

I set precedenti di Ember Wing, Dune Titan e Storm Fang sono stati tolti: si recuperano dal primo commit (`98dcd05`). In `res://Pyrax/` restano solo il ritratto di Ember Wing e la scintilla d'impatto, ancora in uso.

### Taglia e stile dei set completi

I sei set completi hanno taglia, luce, contorno scuro e linea dei piedi coerenti. `tools/unify_models.gd` corregge quelli fuori misura partendo sempre dagli originali, quindi si può rilanciare:

- **Inferno Blade:** ridisegnato dalle pose grandi all'84%, con contorno scuro.
- **Storm Fang:** attesa al 90%, come le sue mosse. **Savage Rex:** attesa schiarita del 10%. Le celle originali sono in `concept/uniformi/`.
- **Shadow Razor:** montato da `tools/build_shadow_razor.gd`, che ritaglia le 36 pose delle tavole in `concept/nargacuga/sorgenti/`. Taglia, perno, zone del corpo e durate sono nelle tabelle `POSES` e `CLIPS` in testa al file.

```
godot --headless --script res://tools/unify_models.gd
godot --headless --script res://tools/build_shadow_razor.gd
godot --headless --script res://tools/build_icons.gd
godot --headless --import
godot --headless --script res://tools/import_roster.gd
godot --headless --script res://tools/detailed_art.gd
```

### Meccaniche configurabili

- **Di spalle** (`turned`): tick in cui il disegno e le zone del corpo si girano per colpire con la coda chi sta davanti (Frusta caudale di Storm Fang). Verso logico e hitbox non cambiano.
- **Stordimento** (`stun_frames`): il bersaglio è immune per 2 secondi dal contatto.
- **Zone del corpo** (`body_boxes`): tre aree vulnerabili (zampe, corpo, testa; la coda resta fuori) per i sei set completi; le altre creature hanno un rettangolo solo. Con `pose_boxes` (Inferno Blade e Shadow Razor) le tre aree cambiano a ogni posa e seguono il disegno mostrato. Il corpo solido (`hurtbox_size`) serve a muri e distanza.
- **Scavo** (`burrow_*`): sottoterra è colpibile solo la scia a terra. Con `burrow_range` passa sotto il rivale e sbuca dall'altra parte, girato verso di lui; se manca lo spazio esce prima.
- **Veleno** (`Fighter.poison`): 1 PV al secondo; un nuovo colpo conserva la durata maggiore, senza sommare.
- **Scarto** (`recoil`): pixel percorsi all'indietro durante l'avvio, prima dello slancio (Balzo a zigzag).
- **Presa** (`grab`), **contrattacco** (`counter`), **esplosione ad area** (`area_blast`), **lancio verso l'esterno** (`outward`).
- **Abilità individuale** (`ability` nella scheda): uno script piccolo in `src/abilities/`, uno per lottatore, con risorse mai condivise.
- **Planata** (`glide_frames`): tieni premuto salto o su mentre scendi, da libero.
- **Cariche** (`max_charges`, `grants_charge`): tacche mostrate nel pannello del giocatore.
- **Ricarica** (`cooldown_from_active`): parte dal primo frame attivo invece che dalla fine della mossa.
- **Lancio del kit** (`launch_multiplier` = KB): `min(720, (92 + 6·danno + 1,85·percentuale)·KB·√(100/peso))`. Se è 0 valgono `base_knockback` e `knockback_scaling`.
- **Rage** (`GameSession.rage_enabled`, attiva): una volta per round, con meno di metà dei PV. La partita si ferma per 54 tick con un primo piano, poi 6 secondi con il bonus proprio della creatura; tempo rimasto nel pannello. Soglia e durate sono in `concept/classic/data/rules.json`, pose, punto del ruggito e intonazione in `src/ui/rage_cut.gd` (senza una voce si usa l'attesa). Richiesta originale e prova nel browser in `concept/rage/`.

### Roster dal kit

I numeri di 14 lottatori vengono da `concept/kit/data/roster.json`. Dopo averlo modificato:

```
godot --headless --script res://tools/import_roster.gd
```

Otto lottatori usano ancora una **posa statica** (`static_pose`, da `modelli_base/standard/`): un solo disegno per tutti gli stati, spostato di pochi pixel in passi e attacchi. Pose e ritratti si rigenerano con `tools/use_base_models.gd`. Per le animazioni vere metti una striscia per animazione in `assets/creatures/<id>/`, aggiungi un file vuoto `definitivo.txt` nella stessa cartella perché gli strumenti non la tocchino più, esegui `build_sprite_frames.gd -- <id> <larghezza cella>`, togli `static_pose` e correggi `sprite_origin`.

### Nuova creatura

Duplica una cartella in `creatures/`, cambia `id` e `sort_order` in `creature.tres`: entra nel registro da sola. Per vederla nella selezione serve anche un'icona in `bc_portraits/` (vedi sotto).

### Bestiario e selezione

La selezione è anche il bestiario: sinistra e destra sfogliano le 13 creature, su e giù cambiano pagina (scheda, statistiche, mosse), anche dopo la conferma. I valori sono quelli con cui si combatte. Testi e PV vengono da `concept/classic/data/roster.json`; richiesta originale, catalogo e prova nel browser sono in `concept/tuono/`. I nomi mostrati (`real_name`) sono quelli di Monster Hunter: vanno cambiati prima di pubblicare.

### Icone di selezione

`bc_portraits/` contiene le icone delle 13 creature selezionabili e quella di Thunder Ape, in formato 28 e 84 pixel (il gioco usa 28, nella selezione e nei pannelli di battaglia), con il loro ordine in `Portraits.gd`. Thunder Ape resta nel gioco e nei dati, ma non è nella selezione: la sua icona sta in `EXTRA`.

Le icone sono ricavate dai disegni grandi in `concept/modelli/`. Il ritaglio di ogni testa è in `HEADS`; `DRAWINGS` indica i disegni più recenti, come quelli di Inferno Blade e Shadow Razor. Per rifarle:

```
godot --headless --script res://tools/build_icons.gd
godot --headless --import
```

Senza il secondo comando il gioco continua a mostrare le icone importate prima.

Le icone del pacchetto originale si recuperano dal commit `702fd7b`; la richiesta e la prova nel browser sono in `concept/icone/`.

### Animazioni di attesa

`bc_idle/` contiene le attese consegnate (16 disegni ciascuna): tutte e 14 in taglia grande, dieci in taglia standard. Ember Wing, Dune Titan, Storm Fang, Savage Rex, Inferno Blade e Shadow Razor hanno l'attesa nel loro set animato. La proprietà `idle_set` della creatura sostituisce solo l'animazione da ferma; statistiche, mosse e altre animazioni restano le sue. Per scollegarla da una creatura, o ricollegarla con `si`:

```
godot --headless --script res://tools/use_idle.gd -- no solar_ram
```

## Arene

Dopo le creature si sceglie l'arena: sinistra e destra cambiano paesaggio, su e giù la lunghezza (374, 640 o 800 pixel). Attacco conferma, speciale torna indietro; rispondono entrambi i giocatori. La scelta resta nei round e nella rivincita; all'avvio è Windward Plains, 640 pixel.

| Arena | ID | In movimento |
|---|---|---|
| Moga Village | `moga` | Riflessi sul mare e gabbiani |
| Flooded Forest | `forest` | Cascata, foglie e lucciole |
| Valle dei cristalli | `crystal` | Faville, scintille e scariche |
| Windward Plains | `plains` | Sabbia, erba e lampi |

- `bc_beta/stages/` è il modulo consegnato: fondali, piani, tracce degli effetti ed elenco `stages.json`. In `Arena.gd` sono adattate solo le fasce dei pannelli e il tremolio.
- `src/match/backdrop.gd` lo disegna dietro alla partita. I piedi stanno sempre alla riga 190 dello schermo; nei salti alti l'inquadratura allarga invece di salire (`src/match/arena.gd`).
- Gli effetti seguono i tick della partita: si fermano in pausa e nel primo piano della Rage. `SFONDI ANIMATI` nel menu principale li spegne fino alla chiusura del gioco.
- Piano, muri e punti di partenza sono gli stessi di prima, letti da `bc_arenas/`. Quei sei paesaggi e "Collina al tramonto" restano come risorse, fuori dalla scelta: `GameSession.set_stage("giada", 640)` li usa ancora.
- Nell'esportazione aggiungi `*.json` ai filtri delle risorse.
- Richiesta originale e prova nel browser: `concept/arene/`.

## Test

```
godot --headless res://tests/test_runner.tscn
godot --headless res://tests/test_runner.tscn -- recovery lives
```

La seconda forma esegue solo i test con quei testi nel nome.

## Creature e mosse

### DUNE TITAN

Carica sotterranea: 36 tick sotto terra, da 84 a 162 px. Passa sotto il rivale e riemerge alle sue spalle, girata verso di lui; contro un muro esce dal lato libero. Imboscata: 48 tick sul posto. Sottoterra è colpibile solo la scia a terra. I colpi medi e la palla di fuoco passano sopra, un colpo basso lo interrompe.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Morso (6) | Ruggito stordente (0, stordisce 24 tick, solo a terra) |
| Su | Cornata ascendente (8) | Eruzione verticale (12, una volta per salto) |
| Giù | Schianto a terra (9, solo a terra) | Imboscata (13, solo a terra, sui due lati) |
| Avanti | Cornata (10, fino a 15 caricata; avanza da 18 a 60 px) | Carica sotterranea (16, solo a terra) |
| Indietro | Colpo di coda (8, sui due lati) | Raffica di sabbia (7, sui due lati) |

### EMBER WING

Planata: tieni premuto salto mentre scendi, 84 tick per volo a 22 px/s, più 15 in tutto durante la Rage. Gli artigli avvelenano: 1 PV al secondo.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Morso (6) | Palla di fuoco (10) |
| Su | Ala ascendente (8) | Battito ascendente (10, una volta per salto) |
| Giù | Spazzata bassa (7, solo a terra) | Fiammata in picchiata (12, solo in aria) |
| Avanti | Artigli in affondo (9, fino a 13,5 caricato, veleno 3 s) | Carica volante (13, veleno 5 s) |
| Indietro | Spina caudale (9, sui due lati) | Rinculo ardente (8) |

### STORM FANG

Accumulo: una tacca dopo 25 tick (20 in Rage); tenendo premuto lo speciale si ripete. Alla terza tacca è **elettrificato** per 12 secondi: corsa +10% e speciali potenziate da sfere, onde, lama e impulsi. In Rage il tempo si ferma. Finita l'energia le tacche tornano a zero, come al KO e a ogni round.

- **Accumulo da elettrificato:** tre sfere, un colpo solo.
- **Assalto voltaico:** fino a tre zampate, una per ogni pressione di speciale.
- **Coda voltaica:** lascia una scia; ripetendo il comando si torna a quel punto, anche in ricarica.

Disegni e tempi sono in `bc_beta/storm_fang/`, gli effetti elettrici in `src/abilities/charge_ability.gd`. Le scariche sono in `src/combat/bolt.gd`. Richiesta originale e prova nel browser: `concept/tuono/` (la versione precedente è in `concept/folgore/`).

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Morso lampo (5) | Accumulo (0, solo a terra) |
| Su | Artiglio ascendente (8) | Balzo tonante (9) |
| Giù | Falciata bassa (6, solo a terra) | Schianto elettrico (14, solo a terra, sui due lati) |
| Avanti | Zampata pesante (10) | Assalto voltaico (11) |
| Indietro | Frusta caudale (9, sui due lati) | Coda voltaica (8, sui due lati) |

### GALE CROWN

Vela: l'anello rimanda il primo proiettile nemico.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Becco di prua (5%) | Lama di pressione (6%) |
| Su | Spirale alta (8%) | Ascensore d’aria (8%) |
| Giù | Nastro basso (7%, solo a terra) | Vela di ritorno (0%) |
| Avanti | Vela tesa (9%) | Fronte di vento (10%) |
| Indietro | Bandiera (8%) | Risucchio (7%) |

### SOLAR RAM

Fornace: 3 finestre accese (B o normali a segno) sbloccano la detonazione; se ne spegne una ogni 4 secondi.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Incisivo (6%) | Mantice (0%, solo a terra) |
| Su | Meridiana (9%) | Colonna solare (10%) |
| Giù | Zoccolo di cenere (8%, solo a terra) | Mezzogiorno (19%, solo a terra) |
| Avanti | Corno solare (10%) | Cometa (12%) |
| Indietro | Calcio rovente (9%) | Scia di cenere (8%) |

### SAVAGE REX

Frenesia: da 70 PV in giù corre il 12% più veloce e la Carica furiosa fa 16 danni, ma a vuoto recupera in 34 tick invece di 28. La tinta rossa la segnala. In Rage la rotazione passa da 42 a 48 px di raggio.

Usa i tempi di prova all'80% (mosse più lunghe di circa il 25%, stesse distanze). Il profilo precedente è in `concept/rage/fighter_100.json` e `clips_100.json`.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Morso lampo (6) | Urlo devastante (8, solo a terra, sui due lati) |
| Su | Morso ascendente (9) | Balzo predatorio (10, una volta per salto) |
| Giù | Artiglio radente (7, solo a terra) | Rotazione selvaggia (11, solo a terra, sui due lati) |
| Avanti | Spallata (10, fino a 15 caricata) | Carica furiosa (14, solo a terra) |
| Indietro | Codata di ritorno (8, sui due lati, in basso) | Lancio di pietre (9 in tutto, solo a terra) |

- **Carica e rotazione:** se la carica va a segno, giù + speciale entro 8 tick avvia la rotazione. In tutto 25 danni, 27 in Frenesia.
- **Grafica e dati:** `res://savage_rex/` (24 clip con durate in tick, urlo registrato). Riferimento e prova giocabile in `concept/savage_rex/`.
- **Dopo aver cambiato i dati:** esegui `tools/import_roster.gd` e poi `tools/detailed_art.gd`.

### SHADOW RAZOR

Ombra: schivando un colpo all'ultimo istante, o mettendo a segno il contrattacco, per 90 tick il primo colpo che arriva fa +3 danni. In Rage l'Ombra non scade finché non la usa.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Graffio (4) | Aculei (6, tre a ventaglio, ne conta uno) |
| Su | Taglio a V (7) | Salto acrobatico (8, una volta per volo) |
| Giù | Scivolata (6, solo a terra) | Schianto di coda (14, solo a terra) |
| Avanti | Lama d'ala (8, fino a 12 caricata) | Balzo a zigzag (10, indietro di 14 px e poi avanti di 70) |
| Indietro | Codata di spalle (8, sui due lati) | Passo ombra (11, contrattacco) |

- **Schianto di coda:** a vuoto la coda resta incastrata e il recupero passa da 34 a 50 tick, tranne che in Rage.
- **Passo ombra:** per 14 tick annulla il primo colpo diretto e risponde; non ferma prese, proiettili ed esplosioni.
- **Grafica e dati:** `res://bc_beta/shadow_razor/` (26 clip, una è la risposta del contrattacco). Meccanica in `src/abilities/counter_ability.gd`, proposta originale in `concept/nargacuga/Moveset.md`.

### THUNDER APE

Prese: solo su bersagli a terra, poi 1 secondo di immunità.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Nocche (6%) | Arco elettrico (9%) |
| Su | Palmo alto (8%) | Pugno a razzo (10%) |
| Giù | Tamburo (8%, solo a terra) | Ribaltamento (12%, solo a terra) |
| Avanti | Ariete (10%) | Presa a molla (14%, solo a terra) |
| Indietro | Gomito di rame (9%) | Salto inverso (9%) |

### ABYSS LEVIATHAN

Pozze: la sfera ne lascia fino a 2; la scarica le consuma e colpisce anche lì.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Beccata (5%) | Sfera acquatica (6%, solo a terra) |
| Su | Pinna alta (8%) | Geyser (9%) |
| Giù | Risacca (6%, solo a terra) | Scarica di marea (12%, solo a terra) |
| Avanti | Collo elastico (9%) | Carica serpentina (12%) |
| Indietro | Timone (8%) | Frustata acquatica (8%) |

### BUBBLE SPIRIT

Schiuma: rallenta le frenate avversarie e allunga il surf di chi la posa.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Lingua (5%) | Bolla lenta (7%) |
| Su | Bolla alta (7%) | Rimbalzo (8%) |
| Giù | Slittata (6%, solo a terra) | Pista di schiuma (0%, solo a terra) |
| Avanti | Schiaffo (7%) | Surf (10%, solo a terra) |
| Indietro | Calcio palmato (8%) | Spruzzo inverso (8%) |

### BLAST FIST

Capsule: massimo 2; mina a terra o marchio sul bersaglio, esplode dopo 1,5 secondi.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Diretto (5%) | Ricarica (0%, solo a terra) |
| Su | Montante (8%) | Montante detonante (11%) |
| Giù | Martello (9%, solo a terra) | Mina esplosiva (0%, solo a terra) |
| Avanti | Gancio (10%) | Diretto a tempo (10%) |
| Indietro | Gomito (7%) | Esplosione evasiva (8%) |

### INFERNO BLADE

Tempra: B affila la lama fino a 2. Le speciali offensive fanno +1 danno a livello 1 e +3 a livello 2, che ne spende uno anche a vuoto. Dopo 300 tick senza variazioni si perde un livello; in Rage il raffreddamento si ferma.

Set completo (Glavenus V3) in `bc_beta/inferno_blade/`: 25 clip, 417 celle, tre colori della lama (acciaio, rosso, incandescente) con le rispettive scie. Dorso della lama e Cerchio di brace sono girate complete: colpiscono prima il rivale davanti, poi alle spalle (il pacchetto originale colpiva solo dietro). Atlanti, zone del corpo e pose base li disegna `tools/unify_models.gd` dai sorgenti in `concept/glavenus/sorgenti/`; `anchors.json` è generato, quindi non va modificato a mano. La meccanica è in `src/abilities/temper_ability.gd`.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Punta (6%) | Affilatura (0%, solo a terra) |
| Su | Gancio alto (9%) | Taglio ascendente (10%) |
| Giù | Falce bassa (8%, solo a terra) | Ghigliottina (15%, solo a terra) |
| Avanti | Fendente (11%) | Fendente incendiario (13%) |
| Indietro | Dorso della lama (10, sui due lati) | Cerchio di brace (11, sui due lati) |

### SPIKE TYRANT

Spine: massimo 3, -3% di danni subiti ciascuna; si spendono con le speciali.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Becco (6%) | Scheggia (8%) |
| Su | Cresta (9%) | Colonna (10%) |
| Giù | Pestone (9%, solo a terra) | Rottura (10%, solo a terra) |
| Avanti | Scudo (11%) | Frana (13%, solo a terra) |
| Indietro | Coda ferrata (10%) | Guscio rotante (10%) |

### PLAGUE ECLIPSE

Sigilli: 3 normali a segno permettono la metamorfosi (normali +2 danni per 3,5 secondi).

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Antenna (5%) | Orbita (8%) |
| Su | Falce alta (8%) | Ascesa lunare (9%) |
| Giù | Velo (7%, solo a terra) | Metamorfosi (0%, solo a terra) |
| Avanti | Ala lunare (8%) | Oscuramento (11%) |
| Indietro | Polvere (8%) | Ombra inversa (9%) |
