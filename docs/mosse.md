# Mosse e meccaniche

Com'è adesso ogni creatura. I numeri veri sono nei `creatures/<id>/data.json`; se li cambi, aggiorna anche le tabelle qui.

## Catene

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

## Meccaniche configurabili

- **Di spalle** (`turned`): tick in cui il disegno e le zone del corpo si girano per colpire con la coda chi sta davanti (Frusta caudale di Storm Fang). Verso logico e hitbox non cambiano.
- **Stordimento** (`stun_frames`): il bersaglio è immune per 2 secondi dal contatto.
- **Zone del corpo** (`body_boxes`): tre aree vulnerabili (zampe, corpo, testa; la coda resta fuori) per tutte le creature; senza `body_boxes` vale un rettangolo solo. Con `pose_boxes` (Inferno Blade e Shadow Razor) le tre aree cambiano a ogni posa e seguono il disegno mostrato. Il corpo solido (`hurtbox_size`) serve a muri e distanza.
- **Scavo** (`burrow_*`): sottoterra è invulnerabile. Con `burrow_range` passa sotto il rivale e sbuca dall'altra parte, girato verso di lui; se manca lo spazio esce prima.
- **Veleno** (`Fighter.poison`): 1 PV al secondo; un nuovo colpo conserva la durata maggiore, senza sommare.
- **Scarto** (`recoil`): pixel percorsi all'indietro durante l'avvio, prima dello slancio (Balzo a zigzag).
- **Presa** (`grab`), **contrattacco** (`counter`), **esplosione ad area** (`area_blast`), **lancio verso l'esterno** (`outward`).
- **Abilità individuale** (`ability` nella scheda): `creatures/<id>/ability.gd`, uno script piccolo per lottatore, con risorse mai condivise.
- **Planata** (`glide_frames`): tieni premuto salto o su mentre scendi, da libero.
- **Cariche** (`max_charges`, `grants_charge`): tacche mostrate nel pannello del giocatore.
- **Ricarica** (`cooldown_from_active`): parte dal primo frame attivo invece che dalla fine della mossa.
- **Lancio del kit** (`launch_multiplier` = KB): `min(250, (90 + 5·danno)·KB·√(100/peso))` px/s, qualunque sia la vita rimasta. Se è 0 vale 1.
- **Rage** (`GameSession.rage_enabled`, attiva): una volta per round, con meno di metà dei PV. La partita si ferma per 54 tick con un primo piano, poi 6 secondi con il bonus proprio della creatura; tempo rimasto nel pannello. Soglia e durate sono in `rules/classic.json`; pose, punto del ruggito e intonazione in `rage_scene` del `data.json` (senza, si usa l'attesa). Richiesta originale e prova nel browser in `concept/rage/`.

## Creature e mosse

### DUNE TITAN · Diablos A2

164 PV · Pesante da imboscata

Le frecce orizzontali indicano avanti e indietro rispetto al rivale. I tempi sono espressi in tick a 60 Hz. Il danno delle mosse doppie è complessivo.

| Comando | Mossa | PV | Uso | Avvio / attivi / recupero | Ricarica |
|---|---|---:|---|---|---:|
| A | Incornata | 6 | Terra e aria | 8 / 5 / 15 | — |
| → A | Carica selvaggia | 10–15 | Terra e aria | 10 / 5 / 20 | — |
| ↑ A | Cornata ascendente | 8 | Terra e aria | 9 / 5 / 17 | — |
| ↓ A | Spallata | 9 | Terra | 13 / 3 / 23 | — |
| ← A | Attacco con ala | 8 | Terra e aria | 9 / 6 / 18 | — |
| B | Caduta cornuta | 12 | Terra | 19 / 10 / 37 | 300 |
| → B | Doppia incornata | 8 + 8 | Terra | 40 / 15 / 30 | 180 |
| ↑ B | Eruzione verticale | 12 | Terra e aria | 13 / 7 / 35 | — |
| ↓ B | Scavo | 13 | Terra | 6 + permanenza / 7 / 25 | 240 |
| ← B | Colpo di coda | 3 + 4 | Terra e aria | 10 / 8 / 22 | — |
| A A | Colpo di spalla | 5 | Terra | 5 / 4 / 12 | — |
| A A A | Incornata doppia | 4 + 4 | Terra | 8 / 5 / 21 | — |
| ↓ A | Caduta cornuta | 10 | Aria | 8 / 6 / 17 | — |

**Combo a terra** · A A A e A A ↑A infliggono 19 PV. A A ↓A infligge 20 PV. Premi il comando successivo al contatto. A terra tieni →A per caricare fino a 15 PV e avanzare fino a 90 px. B schianta le corna a terra senza stordire.

**Scavo** · Premi ↓B, poi muoviti liberamente a destra e sinistra per un massimo di 1,5 s. Sottoterra è invulnerabile: non lo toccano colpi, prese, proiettili o esplosioni. Premi di nuovo B per riemergere lanciando in alto il rivale. B con destra o sinistra fa uscire in carica nella direzione scelta, avanzando di 84 px. Allo scadere Diablos riemerge in verticale. La ricarica parte alla riemersione.

**Rage** · Scavo dura fino a 2,5 s. Scavo, cariche, Spallata e attacchi con le corna infliggono 2 PV extra per mossa. Le due incornate di →B e del finale A A A guadagnano 1 PV ciascuna. Le codate e i colpi d’ala semplici restano invariati.

### EMBER WING · Rathalos B2

**142 PV · Controllo aereo**

**Volo.** Premi Salto o Su due volte, rilasciando il comando fra i due salti. Al culmine del secondo salto Rathalos resta in quota per 3 secondi. Puoi muoverti in entrambe le direzioni e attaccare. Il tempo continua a scorrere durante gli attacchi orizzontali. Subire un colpo o iniziare una mossa verticale interrompe il volo.

**Rage.** Una volta per attivazione, il volo in corso guadagna 3 secondi. Se non stai volando, il bonus si applica al primo volo che raggiunge il culmine durante la Rage. Il tempo già assegnato resta disponibile anche se la Rage termina. I quattro attacchi di fuoco infliggono 2 PV extra se la Rage è attiva all'inizio della fase attiva. Per i proiettili conta il momento del lancio.

**Veleno in Classic.** Spazzata bassa e Artigli in affondo applicano 1 PV al secondo per 3 secondi. Un altro colpo rinnova la durata senza sommarla. Carica volante non avvelena.

Le frecce orizzontali indicano i comandi quando Rathalos guarda a destra. Invertile quando guarda a sinistra. Avvio, fase attiva, recupero e ricarica sono espressi in tick a 60 Hz. I danni base escludono veleno e carica.

| Comando | Mossa | Uso | PV | PV in Rage | Avvio | Attivi | Recupero | Ricarica |
|---|---|---|---:|---:|---:|---:|---:|---:|
| A | Morso | Terra e aria | 6 | 6 | 6 | 4 | 13 | — |
| → A | Carica in avanti | Terra e aria | 9–13,5 | 9–13,5 | 10 | 5 | 19 | — |
| ↑ A | Atterraggio duro | Terra e aria | 8 | 8 | 9 | 6 | 18 | — |
| ↓ A | Spazzata bassa | Terra | 7 | 7 | 11 | 7 | 18 | — |
| ← A | Artigli in affondo | Terra e aria | 9 | 9 | 10 | 5 | 20 | — |
| B | Palla di fuoco | Terra e aria | 10 | 12 | 18 | 1 | 25 | 90 |
| → B | Carica volante | Terra e aria | 13 | 13 | 15 | 13 | 27 | 120 |
| ↑ B | Battito ascendente | Terra | 10 | 12 | 11 | 9 | 28 | — |
| ↓ B | Fiammata in picchiata | Terra e aria | 12 | 14 | 14 | 10 | 26 | 105 |
| ← B | Rinculo ardente | Terra e aria | 8 | 10 | 10 | 6 | 22 | 75 |
| A A | Unghiata | Terra | 4 | 4 | 5 | 4 | 12 | — |
| A A A | Colpo d’ala | Terra | 7 | 7 | 8 | 5 | 21 | — |
| ↓ A | Artigli in picchiata | Aria | 8 | 8 | 8 | 6 | 17 | — |

**Combo a terra in Classic**

- A A A infligge 17 PV con il Colpo d’ala.
- A A ↑ A infligge 18 PV con Atterraggio duro.
- A A ↓ A infligge 17 PV con Spazzata bassa, più il veleno.

La Carica in avanti si può caricare a terra. La Carica volante percorre fino a 105 px. Rinculo ardente arretra di 28 px e lancia un solo proiettile. In aria, ↓ A scatta con gli artigli in diagonale fino a 64 px in avanti e 60 px in discesa. Il contatto col suolo porta al recupero. Da una quota maggiore il recupero può cominciare in aria.

### STORM FANG

Accumulo: una tacca dopo 25 tick (20 in Rage); tenendo premuto lo speciale si ripete. Alla terza tacca è **elettrificato** per 12 secondi: corsa +10% e speciali potenziate da sfere, onde, lama e impulsi. In Rage il tempo si ferma. Finita l'energia le tacche tornano a zero, come al KO e a ogni round.

- **Accumulo da elettrificato:** tre sfere, un colpo solo.
- **Assalto voltaico:** fino a tre zampate, una per ogni pressione di speciale.
- **Coda voltaica:** lascia una scia; ripetendo il comando si torna a quel punto, anche in ricarica.

Disegni e tempi sono in `creatures/storm_fang/art/`, gli effetti elettrici in `creatures/storm_fang/ability.gd`. Le scariche sono in `src/combat/bolt.gd`. Richiesta originale e prova nel browser: `concept/tuono/` (la versione precedente è in `concept/folgore/`).

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Morso lampo (5) | Accumulo (0, solo a terra) |
| Su | Artiglio ascendente (8) | Balzo tonante (9) |
| Giù | Falciata bassa (6, solo a terra) | Schianto elettrico (14, solo a terra, sui due lati) |
| Avanti | Zampata pesante (10) | Assalto voltaico (11) |
| Indietro | Frusta caudale (9, sui due lati) | Coda voltaica (8, sui due lati) |

### GALE CROWN

Vela: l'anello copre tutto il corpo e rimanda il primo proiettile nemico. Il Risucchio tira il rivale verso di sé.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Becco di prua (5%) | Lama di pressione (6%) |
| Su | Spirale alta (8%) | Ascensore d’aria (8%) |
| Giù | Nastro basso (7%, solo a terra) | Vela di ritorno (0%) |
| Avanti | Vela tesa (9%) | Fronte di vento (10%) |
| Indietro | Bandiera (8%, sui due lati) | Risucchio (7%, sui due lati) |

### SOLAR RAM

Fornace: 3 finestre accese (B o normali a segno) sbloccano la detonazione; se ne spegne una ogni 4 secondi.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Incisivo (6%) | Mantice (0%, solo a terra) |
| Su | Meridiana (9%) | Colonna solare (10%) |
| Giù | Zoccolo di cenere (8%, solo a terra) | Mezzogiorno (19%, solo a terra) |
| Avanti | Corno solare (10%) | Cometa (12%) |
| Indietro | Calcio rovente (9%, sui due lati) | Scia di cenere (8%, sui due lati) |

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
- **Grafica:** `creatures/savage_rex/art/` (24 clip con durate in tick). Riferimento e prova giocabile in `concept/savage_rex/`.

### SHADOW RAZOR

Ombra: schivando un colpo all'ultimo istante, o mettendo a segno il contrattacco, per 90 tick il primo colpo che arriva fa +3 danni. In Rage l'Ombra non scade finché non la usa.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Graffio (4) | Aculei (6, tre a ventaglio, ne conta uno) |
| Su | Taglio a V (7) | Salto acrobatico (8, una volta per volo) |
| Giù | Scivolata (6, solo a terra) | Schianto di coda (14, solo a terra) |
| Avanti | Lama d'ala (8, fino a 12 caricata) | Balzo a zigzag (10, indietro di 14 px e poi avanti di 100) |
| Indietro | Codata di spalle (8, sui due lati) | Passo ombra (11, contrattacco) |

- **Schianto di coda:** a vuoto la coda resta incastrata e il recupero passa da 34 a 50 tick, tranne che in Rage.
- **Passo ombra:** per 14 tick annulla il primo colpo diretto e risponde; non ferma prese, proiettili ed esplosioni.
- **Grafica:** `creatures/shadow_razor/art/` (26 clip, una è la risposta del contrattacco). Meccanica in `creatures/shadow_razor/ability.gd`, proposta originale in `concept/nargacuga/Moveset.md`.

### THUNDER APE

Prese: solo su bersagli a terra, poi 1 secondo di immunità.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Nocche (6%) | Arco elettrico (9%) |
| Su | Palmo alto (8%) | Pugno a razzo (10%) |
| Giù | Tamburo (8%, solo a terra) | Ribaltamento (12%, solo a terra) |
| Avanti | Ariete (10%) | Presa a molla (14%, solo a terra) |
| Indietro | Gomito di rame (9%, sui due lati) | Salto inverso (9%, sui due lati) |

### ABYSS LEVIATHAN

Pozze: la sfera ne lascia fino a 2; la scarica le consuma e colpisce anche lì.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Beccata (5%) | Sfera acquatica (6%, solo a terra) |
| Su | Pinna alta (8%) | Geyser (9%) |
| Giù | Risacca (6%, solo a terra) | Scarica di marea (12%, solo a terra) |
| Avanti | Collo elastico (9%) | Carica serpentina (12%) |
| Indietro | Timone (8%, sui due lati) | Frustata acquatica (8%, sui due lati) |

### BUBBLE SPIRIT

Schiuma: rallenta le frenate avversarie e allunga il surf di chi la posa.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Lingua (5%) | Bolla lenta (7%) |
| Su | Bolla alta (7%) | Rimbalzo (8%) |
| Giù | Slittata (6%, solo a terra) | Pista di schiuma (0%, solo a terra) |
| Avanti | Schiaffo (7%) | Surf (10%, solo a terra) |
| Indietro | Calcio palmato (8%, sui due lati) | Spruzzo inverso (8%, sui due lati) |

### BLAST FIST

Capsule: massimo 2; mina a terra o marchio sul bersaglio, esplode dopo 1,5 secondi.

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Diretto (5%) | Ricarica (0%, solo a terra) |
| Su | Montante (8%) | Montante detonante (11%) |
| Giù | Martello (9%, solo a terra) | Mina esplosiva (0%, solo a terra) |
| Avanti | Gancio (10%) | Diretto a tempo (10%) |
| Indietro | Gomito (7%, sui due lati) | Esplosione evasiva (8%, sui due lati) |

### INFERNO BLADE

Tempra: B affila la lama fino a 2. Le speciali offensive fanno +1 danno a livello 1 e +3 a livello 2, che ne spende uno anche a vuoto. Dopo 300 tick senza variazioni si perde un livello; in Rage il raffreddamento si ferma.

Set completo (Glavenus V3) in `creatures/inferno_blade/art/`: 25 clip, 417 celle, tre colori della lama (acciaio, rosso, incandescente) con le rispettive scie. Dorso della lama e Cerchio di brace sono girate complete: colpiscono prima il rivale davanti, poi alle spalle (il pacchetto originale colpiva solo dietro). Atlanti, zone del corpo e pose base li disegna `tools/art/unify_models.gd` dai sorgenti in `concept/glavenus/sorgenti/`; `anchors.json` è generato, quindi non va modificato a mano. La meccanica è in `creatures/inferno_blade/ability.gd`.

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
| Indietro | Coda ferrata (10%, sui due lati) | Guscio rotante (10%, sui due lati) |

### PLAGUE ECLIPSE

Sigilli: 3 normali a segno permettono la metamorfosi (normali +2 danni per 3,5 secondi).

| Direzione | Attacco normale | Attacco speciale |
|---|---|---|
| Neutrale | Antenna (5%) | Orbita (8%) |
| Su | Falce alta (8%) | Ascesa lunare (9%) |
| Giù | Velo (7%, solo a terra) | Metamorfosi (0%, solo a terra) |
| Avanti | Ala lunare (8%) | Oscuramento (11%) |
| Indietro | Polvere (8%, sui due lati) | Ombra inversa (9%, sui due lati) |
