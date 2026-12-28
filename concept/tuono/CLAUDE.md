# Beast Clash · Tuono

Integra questa beta nel progetto Godot 4 di Beast Clash. Leggi prima i file del progetto di destinazione e individua chi gestisce selezione, input, combattimento e HUD. Conserva le modifiche locali, le arene e le assegnazioni di controller già presenti. Riutilizza i sistemi esistenti ed evita di far avanzare due simulazioni insieme. Se apri direttamente la cartella Godot della consegna, usa Prova.tscn per collaudare la beta.

## Ordine di integrazione

1. Apri Beast_Clash_Tuono.html in locale per vedere il comportamento atteso. In Godot importa Godot/project.godot. La scena è res://bc_beta/Prova.tscn. In un progetto già avviato importa la cartella bc_beta, confronta i file omonimi e applica le differenze. Conserva la scena principale del progetto ospite.
2. Usa un solo Duel.gd a 60 Hz. Play.gd mostra come passare gli input a step, disegnare le arene, leggere i fotogrammi, gestire la home e disegnare il nuovo HUD. Non applicare un secondo rallentamento ai fotogrammi. Il ritmo è già incorporato nelle clip.
3. Per la home leggi catalog.json in ordine. Per ciascun id presente in Duel.IDS usa il fighter.json corrispondente. Gli altri nove hanno solo una scheda in anteprima. Non convertire l’indice di griglia direttamente in un indice di combattimento. Zinogre occupa la quinta casella e il quarto slot giocabile. Conserva i nomi interni per i salvataggi.
4. Usa stats.hp per inizializzare la vita di ogni combattente e come denominatore dell’HUD. Applica la Rage una volta per round sotto la metà esatta dei PV di quel mostro. Ferma il combattimento per 54 tick durante il ruggito, poi conta 360 tick di Rage. La Frenesia del Tigrex parte a 70 PV o meno. La barra gialla mostra il recupero della schivata. Il ritratto e il nome distinguono P1 e P2.
5. Le modifiche allo sprite di Diablos sono integrate nelle celle 0 e 40–55 di dune_titan/atlas.png. Mantieni celle 192 × 128, origine ai piedi (96,105) e filtro nearest. La bocca è chiusa in riposo. I ruggiti conservano la bocca aperta. Solo per la versione che usa ancora bc_idle/standard, copia lì dune_titan.png e dune_titan.tres da Fix_Idle. La base separata è per eventuali anteprime.
6. Includi i JSON nell’esportazione Godot, ad esempio tramite il filtro *.json. Esporta anche le icone caricate per nome, i file PNG importati, i suoni e le risorse degli scenari. Seleziona tutte le risorse del progetto per la prova.

## Comandi

| Azione | P1 | P2 |
|---|---|---|
| Muovi | A / D | ← / → |
| Salta e mantieni per la planata | W o L | ↑ o 3 |
| Direzione bassa | S | ↓ |
| Normale A | J | 1 |
| Speciale B | K | 2 |
| Schiva | H | 0 |

Su + attacco nello stesso tick dà priorità alla mossa alta. Il salto parte sul fronte di pressione. Le direzioni avanti e indietro sono relative al muso. La home usa ← → per sfogliare, M per vedere le mosse, Q ed E per assegnare P1 e P2, poi Invio. Esc torna al bestiario. Combatti avvia una nuova partita. In gioco P mette in pausa, R ricomincia e X mostra le collisioni. In Godot F3 cambia arena e F4 commuta gli effetti.

## Diablos e collisioni

- Il parametro hurtbox_wh è il corpo solido. Usalo per la separazione fra giocatori e i bordi. Le tre zone vulnerabili body_boxes descrivono zampe, tronco e testa. Corna, ali e coda non estendono automaticamente la vulnerabilità.
- Ogni mossa ha hit_shape. Le coordinate [sinistra, destra, basso, alto] sono in pixel locali, con origine ai piedi, asse verticale verso l’alto e muso verso destra. Tre numeri indicano un cerchio [x, altezza, raggio]. Un valore nullo indica che la mossa non produce un contatto diretto. Risolvi separatamente eventuali proiettili. Una mossa diretta infligge danno una volta nella finestra attiva.
- Con →B, al tick 4 fissa il tragitto rispetto al bersaglio, tra 84 e 162 px. Durante i 36 tick di scavo disattiva la separazione fisica. Rimane una zona vulnerabile di 38 × 9 px in corrispondenza della scia. Il rivale può allontanarsi, saltare o interrompere lo scavo con un attacco basso. Non inseguire la posizione aggiornata.
- In uscita orienta Diablos verso il rivale. Se i corpi si sovrappongono sposta Diablos sul lato di uscita libero. Se il muro lo impedisce usa il lato opposto. Mantieni il rivale fermo fino all’eventuale impatto. ↓B lascia Diablos fermo per l’imboscata, con 48 tick sotterranei. La vista X usa azzurro per le parti vulnerabili, rosso per i colpi e giallo per il corpo solido.

## Zinogre

Passa sia special (prima pressione) sia specialHeld (mantenuto). A terra, premi B senza direzione per una tacca oppure tienilo per tutte e tre. La terza attiva automaticamente Elettrificato. Le prime due sopravvivono ai colpi. Una carica interrotta prima del tick attivo non assegna la tacca. Le mosse non consumano tacche. Lo stato dura 720 tick di simulazione, con corsa ×1,10. Durante la Rage il timer resta fermo e Accumulo si prepara in 20 tick. L’attivazione della Rage da sola non fornisce cariche. Allo scadere, al KO e all’avvio del round azzera lo stato.

| Comando | Comportamento |
|---|---|
| B da elettrificato | Rilascia e ripremi dopo il recupero. Tre sfere puntano alla posizione del rivale al lancio. Il gruppo colpisce una volta per 10 PV. |
| →B, B, B | Tre zampate da 6, 6 e 10 PV. Premi di nuovo nella fase attiva o nel recupero. Da elettrificato ogni colpo lascia una scarica differita di 21 tick. |
| ↑B | Salita con lama diagonale aggiuntiva da elettrificato. |
| ↓B | Schianto con due onde basse da elettrificato. |
| ←B | Arretramento con scia di 90 tick. Ripeti ←B per tornare. La scia potenziata esplode al ritorno o alla scadenza. |
| Terzo normale | Da elettrificato produce una scarica supplementare. |

## Verifiche di consegna

Dalla cartella Godot esegui i comandi seguenti con Godot 4 disponibile nel PATH.

```sh
godot --headless --editor --path . --import
godot --headless --path . --script res://bc_beta/Test.gd
```

Dalla cartella principale della consegna ricostruisci l’HTML e ripeti i test della logica web. Gli ultimi controlli usano Node.js con pngjs e @napi-rs/canvas installati localmente.

```sh
node Web/build.cjs
node QA/test.cjs
node QA/rage.cjs
node QA/charge.cjs
node QA/hitboxes.cjs
node QA/assets.cjs
node QA/lab.cjs
```

Controlla anche a mano l’uscita da entrambi i lati, il tentativo a muro, la scia interrotta da un basso, la schivata e gli attacchi alti. Verifica che la pressione prolungata di W non spenda da sola il doppio salto. Controlla la leggibilità dei ritratti e delle barre con due mostri uguali. Riporta i file integrati, l’esito di ciascuna prova e le eventuali differenze dal prototipo. I test Godot sono inclusi e vanno eseguiti nel progetto di destinazione.
