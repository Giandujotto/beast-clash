# Mostri

Un mostro è una cartella in `creatures/`. Il gioco le legge tutte: niente elenchi da aggiornare nel codice.

```
creatures/gale_crown/
  data.json       numeri, testi e mosse: si modifica questo
  ability.gd      la meccanica unica del mostro
  icon.png        28x28, selezione e pannelli di battaglia
  portrait.png    36x36
  art/            disegni usati in battaglia
  large/          disegni in taglia grande, per icone e ritratti
  creature.tres   generati da import_creatures.gd
  attacks/*.tres
```

## Aggiungerne uno

```
godot --headless --script res://tools/new_content.gd -- mostro drago_blu "Drago Blu"
```

Copia Gale Crown, che ha una sola posa ed è quindi il più rapido da ridisegnare. Per partire da un altro, aggiungi il suo id in fondo. Il mostro è subito nella selezione e il bot lo sa già usare. Poi:

1. Cambia numeri e testi in `data.json`.
2. Sostituisci i disegni ([guida](grafica.md)).
3. Riscrivi `ability.gd`, che all'inizio è quella del mostro copiato.
4. Lancia l'importazione e i test.

Per toglierlo dalla selezione metti `"selectable": false`. Per eliminarlo cancella la cartella; i 14 mostri di partenza sono però citati nei test.

## Cambiare i numeri

Modifica `data.json`, poi:

```
godot --headless --script res://tools/import_creatures.gd -- drago_blu
```

Senza id importa tutti i mostri e anche `rules/classic.json`. In caso di errore dice file e riga.

| Voce | Significato |
|---|---|
| `id` | Uguale al nome della cartella |
| `name`, `real` | Nome interno e nome mostrato ai giocatori |
| `sort_order`, `selectable` | Posto nella selezione; `false` lo nasconde |
| `home_stage` | Id dell'arena dietro al mostro nel bestiario |
| `color`, `role`, `tagline`, `passive_name`, `passive`, `rage` | Colore e testi del bestiario. I testi descrivono soltanto: l'effetto è in `ability.gd` |
| `hurtbox_wh` | Larghezza e altezza del corpo solido. La distanza dal rivale tiene conto anche del muso: `import_creatures.gd` la misura dal disegno, quindi va rilanciato se la posa di attesa cambia |
| `body_boxes` | Zone vulnerabili `[sinistra, destra, basso, alto]` dai piedi: zampe, corpo e testa, senza coda e ali. Senza, vale il corpo solido |
| `stats` | PV (`hp`), peso, velocità, salto, gravità. Facoltativi: `max_charges`, `glides`, `air_speed_ratio` |
| `moves` | Le dieci mosse |
| `tech` | `chain_2`, `chain_3` e `air_down` |
| `rage_scene` | Pose, punto del ruggito, ingrandimento e intonazione nel primo piano della Rage |
| `set` | Solo per chi ha un [set animato completo](grafica.md#set-animato-completo) |
| `icon`, `face` | Ritaglio della testa per icona e ritratto |

### Una mossa

| Voce | Significato |
|---|---|
| `damage`, `kb`, `angle_deg` | Danno, forza e angolo della spinta |
| `startup`, `active`, `recovery`, `cooldown` | Durate in tick (60 al secondo) |
| `use` | `T` a terra, `A` in aria, `TA` entrambi |
| `shape` | Movimento ed effetti speciali, sotto |
| `hit_shape` | Area del colpo: `[sinistra, destra, basso, alto]`, oppure `[x, altezza, raggio]` per un cerchio, `null` per nessuna |
| `notes` | Appunti, ignorati dal gioco |

Voci di `shape`, combinabili:

| Voce | Effetto |
|---|---|
| `adv: px` | Avanza di tanti pixel durante il colpo; `adv_air: px` se in aria la distanza è diversa e quella a terra la gestisce `ability.gd` |
| `up: [x, y]` | Salto con quella spinta, una volta per volo; `leap: px` fissa la distanza |
| `recoil: px` | Arretra durante l'avvio |
| `ring: raggio` | Colpo circolare attorno al corpo |
| `box: [sinistra, destra, altezza, centro y]` | Area rettangolare |
| `shot: [velocità, tick, dimensione, x, altezza]` | Proiettile; gli ultimi due numeri, facoltativi, sono il punto di partenza (la bocca) |
| `fire` | Palla di fuoco; `projectile: [avanti, giù, x, altezza]` ne cambia velocità e partenza. Con un `hit_shape` è un getto che colpisce da sé, senza proiettile |
| `burrow: [inizio, fine]` | Sottoterra e invulnerabile in quei tick; `crosses` passa sotto il rivale |
| `counter: [tick attivi, recupero, avanzata]` | Contrattacco |
| `grab`, `area`, `gain`, `outward` | Presa, esplosione ad area, guadagna una carica, lancia verso l'esterno |
| `none` | Nessuna area di colpo |

`import_creatures.gd` riscrive in `creature.tres` e `attacks/*.tres` tutto ciò che è nel `data.json`. Dall'Inspector conviene quindi ritoccare solo ciò che il JSON non indica: per una mossa senza `hit_shape`, `box` o `ring`, l'area del colpo ritoccata nell'Inspector resta. Restano anche gli effetti disegnati assegnati a mano (`effect_strip` e le altre voci `effect_*`, `impact_strip`); si perdono solo con `"rebuild": true`. F1 in battaglia mostra le aree. I lottatori si guardano sempre: un'area solo alle spalle non colpisce mai, quindi gli attacchi "indietro" devono coprire i due lati.

## La meccanica unica

`ability.gd` estende `FighterAbility`, o `DetailedAbility` per chi ha un set animato completo che disegna da sé archi e onde. Le funzioni che si possono ridefinire sono in [fighter_ability.gd](../src/abilities/fighter_ability.gd). Per un mostro senza meccanica propria il file contiene solo `extends FighterAbility`: non cancellarlo, la scheda lo richiede.
