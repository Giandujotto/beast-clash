# Beast Clash · Quattro arene

## Per giocare

Apri Beast_Clash_Arene.html in un browser. Il file funziona offline. Scegli una delle quattro immagini in alto anche a round iniziato. Puoi cambiare il fondale senza riavviare il duello. La casella «Ambiente animato» ferma solo gli effetti atmosferici. Cambiare lunghezza o profilo di velocità riavvia la prova.

La beta si apre su Windward Plains, larga 800 px logici. Puoi scegliere anche 640 o 374 px. I combattenti della beta sono Tigrex, Rathalos e Diablos. Restano disponibili la Rage sotto metà vita per 6 secondi, lo zoom di 0,9 secondi e il selettore Tigrex 80% / 100%. Prova «Carica + giro» per valutare la leggibilità dei colpi.

| Arena | ID | Elementi in movimento |
|---|---|---|
| Moga Village | moga | Riflessi sul mare e gabbiani |
| Flooded Forest | forest | Cascata, spruzzi, increspature, foglie e lucciole |
| Valle dei cristalli | crystal | Faville, scintille sulle facce dei prismi e scariche blu |
| Windward Plains | plains | Sabbia, fili d'erba e lampi lontani |

## Richiesta pronta per Claude Code

Integra nel progetto principale di Beast Clash le quattro arene nella tabella, in quest'ordine. Mantieni i 13 combattenti selezionabili e i loro ritratti, la fisica, la Rage, l'input locale, le combo e i salvataggi già presenti. Questa cartella contiene una beta autonoma a tre personaggi che mostra l'integrazione. Mantieni il progetto esistente e importa solo il modulo scenari. Conserva gli altri fondali già disponibili come risorse.

1. Leggi la struttura esistente e individua il rendering dello sfondo e il menu. Copia Godot/bc_beta/stages in res://bc_beta/stages. Se scegli un altro percorso, aggiorna DIR e i preload in Arena.gd. Includi *.json nei filtri di esportazione. Per le texture imposta filtro nearest, compressione lossless e mipmap disabilitate.
2. Usa stages.json come elenco per la selezione. Mostra le anteprime dei quattro fondali con una cornice per il selezionato. Conferma con il comando di attacco esistente e consenti di tornare indietro con speciale. Conserva l'ID scelto fra round e rivincite. Il cambio al volo serve al laboratorio.
3. Vedi Play.gd per il collegamento. Crea una sola istanza di Arena.gd per la partita. Aggiorna il suo index con l'indice dell'ID scelto. Disegna prima l'arena, poi ombre, combattenti, effetti, HUD e regia della Rage. Evita di disegnare due piani sovrapposti. Il modulo riceve il centro della camera in coordinate del mondo, larghezza fisica, zoom, quota dei piedi in pixel schermo e tick di simulazione.

```gdscript
var arena = preload("res://bc_beta/stages/Arena.gd").new()

func _draw():
    arena.paint(self, mid, duel.width, zoom_factor, int(duel.cfg.floor_y)+1, duel.tick, 480)
    # Continua con il disegno dei combattenti e dell'interfaccia.
```

4. L'esempio Godot usa 480 × 270. Se il gioco ha un altro viewport, adatta le fasce HUD del metodo paint e la larghezza logica. I fondali misurano 608 × 160. I piani da 1024 × 56 scorrono più rapidamente dello sfondo. Il bordo posteriore del piano è dieci pixel sopra la linea dei piedi. Evita di deformare l'intero panorama per raggiungere la larghezza fisica. Il terreno è continuo con limiti laterali, senza cadute. Acqua, lava e temporale sono esclusivamente scenografici.
5. Le tracce *_fx.json contengono una palette RGBA e 180 fotogrammi a 15 Hz. Ogni blocco di sei byte codifica x basso, x alto, y, larghezza, altezza e indice del colore. Arena.gd e Web/game.js leggono le stesse tracce. Il tick della partita ferma gli effetti in pausa e durante il primo piano Rage. Collega l'opzione di movimento ridotto a arena.enabled. Le immagini statiche mantengono le luci di fondo.
6. Verifica gli estremi sinistro e destro, salti, scavo e zoom durante i duelli. Controlla che al cambio del fondale restino identici PV, ricariche, posizioni, selezioni e punteggio. Riporta le modifiche apportate e le verifiche effettuate.

## Prova separata e sorgenti

Importa Godot/project.godot in Godot 4. F3 cambia arena, F4 alterna gli effetti, T cambia la larghezza, F1 e F2 cambiano i mostri. F e B attivano la prova Rage, Y alterna il profilo di Tigrex. P mette in pausa, R riavvia. Nella beta Godot la selezione delle arene avviene da tastiera. La galleria cliccabile si trova nella versione HTML.

Panorami contiene le quattro illustrazioni 2172 × 724. Il codice di gioco usa invece i livelli già separati nella cartella stages. Il video mostra le arene in sequenza partendo dalla Piana.

Dalla radice del pacchetto, usa `node Web/fx.cjs` per ricostruire gli effetti e `node Web/build.cjs` per aggiornare l'HTML. Il sorgente web del disegno arene si trova in Web/game.js. I test QA/assets.cjs, QA/test.cjs e QA/rage.cjs usano Node. QA/lab.cjs e QA/maps.cjs usano anche @napi-rs/canvas e un DOM simulato. Il motore Godot non era disponibile durante la preparazione. Dopo l'importazione puoi eseguire dalla cartella Godot anche `godot --headless --path . --script res://bc_beta/Test.gd`.
