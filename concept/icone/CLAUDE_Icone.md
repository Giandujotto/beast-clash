# Beast Clash · Ritratti di selezione

## Richiesta da passare a Claude Code

Integra questi ritratti nel menu di selezione mostro del progetto Godot 4. Cerca la scena o il codice che disegna la griglia centrale di “Scegli la tua bestia”. Conserva i due pannelli laterali, i modelli interi, le animazioni, le statistiche, i comandi e il combattimento. Sostituisci solo il ritaglio dinamico delle teste nella griglia con le texture dedicate. Mantieni i nomi già usati in gioco.

1. Copia la cartella `bc_portraits` accanto a `project.godot`. Se già presente controlla le differenze. I PNG delle altre cartelle sono esportazioni di supporto e possono restare fuori dal progetto.
2. Usa `Portraits.ORDER` come ordine di visualizzazione. Associa ogni ID al personaggio vero del progetto con `Portraits.canonical_id()`. Crea una lista locale di combattenti o indici originali. Se un ID manca segnala il problema. Evita di cambiare l'ordine del database globale, gli ID dei salvataggi o i dati delle mosse. Rajang resta nel database, fuori da questa selezione.
3. Posiziona le tessere con `Portraits.CELLS[i]` rispetto all'origine della griglia. Mantieni cinque colonne nelle prime due righe e centra le tre tessere in basso. In un GridContainer a cinque colonne inserisci due Control vuoti, senza focus e senza gestione del mouse, ai lati della terza riga. Mantieni un elenco di 13 tessere effettive separato dai figli del contenitore.
4. Applica la texture una volta per tessera. Elimina dal solo menu il codice che ricalcola il ritaglio a ogni frame. Per un gioco con viewport interno a bassa risoluzione e 28 pixel utili usa il formato 28. Per una UI disegnata a risoluzione nativa con 84 pixel utili usa il formato 84. Mantieni scala intera, posizioni intere, filtro nearest, compressione lossless e mipmap disabilitate. Evita il ridimensionamento di un pannello genitore a scala frazionaria. L'icona va centrata nel quadrato senza riempimento con ritaglio.
5. Con un passo di 32 pixel logici e icona 28 × 28 usa 2 pixel di margine per lato. Riserva la cornice al cursore e disegnala dopo il ritratto. Mantieni il celeste di P1 e il corallo di P2. Se possono occupare la stessa cella, mostra entrambi i colori. Le etichette sotto le icone nella prova HTML servono per il controllo e non vanno aggiunte alla griglia del gioco.
6. Per entrambi i giocatori usa `Portraits.step(indice, direzione)` oppure integra le stesse regole nel navigatore esistente. Mantieni separati indice nella griglia e indice nel roster. Quando cambia il cursore risolvi il combattente tramite ID anche per anteprima, statistiche e conferma. Se le selezioni iniziali puntano a un ID escluso scegli un ID valido.
7. Prova con tastiera e controller. Verifica gli angoli inferiori vuoti, il passaggio da Tigrex a Mizutsune, la conferma di Nergigante contro Gore, annulla e rientro nel menu. Riporta i file cambiati, le prove eseguite e gli eventuali ID non risolti.

## Esempio GDScript

```gdscript
const Portraits = preload("res://bc_portraits/Portraits.gd")

func mostra_ritratto(icon: TextureRect, i: int) -> void:
    var id: String = Portraits.ORDER[i]
    Portraits.apply_to(icon, id) # terzo parametro true per il formato 84

func sposta_cursore(i: int, direzione: Vector2i) -> int:
    return Portraits.step(i, direzione)
```

Per una griglia disegnata in `_draw()` assegna `texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST` al nodo CanvasItem. Conserva in cache `Portraits.portrait(id)` per ogni voce e passala a `draw_texture_rect` con un rettangolo quadrato e tile disattivato. Per le immagini nei pulsanti usa una TextureRect figlia che ignora il mouse e lascia la gestione del focus al pulsante.

## Mappa del foglio

Le coordinate partono da zero. Ogni regione inizia in (colonna × lato, riga × lato). I due fogli sono trasparenti e hanno celle vuote in (0, 2) e (4, 2). L'ordine lineare dei combattenti è sempre lungo 13. Le coordinate del foglio sono in `manifest.json`.

| N. | Mostro | ID | Colonna | Riga |
|---:|---|---|---:|---:|
| 1 | Rathalos | ember_wing | 0 | 0 |
| 2 | Diablos | dune_titan | 1 | 0 |
| 3 | Tigrex | savage_rex | 2 | 0 |
| 4 | Nargacuga | shadow_razor | 3 | 0 |
| 5 | Zinogre | storm_fang | 4 | 0 |
| 6 | Brachydios | blast_fist | 0 | 1 |
| 7 | Glavenus | inferno_blade | 1 | 1 |
| 8 | Mizutsune | bubble_spirit | 2 | 1 |
| 9 | Lagiacrus | abyss_leviathan | 3 | 1 |
| 10 | Kushala Daora | gale_crown | 4 | 1 |
| 11 | Teostra | solar_ram | 1 | 2 |
| 12 | Nergigante | spike_tyrant | 2 | 2 |
| 13 | Gore Magala | plague_eclipse | 3 | 2 |

## Controllo visivo

Apri Prova_Icone.html in un browser, anche offline. WASD muove P1, le frecce muovono P2. Per il touch seleziona il giocatore e poi il ritratto. I pulsanti 28 px e 84 px cambiano la risoluzione sorgente nella stessa griglia di prova ingrandita. Le sorgenti singole sono in png/28, png/84 e png/256. La cartella extra contiene soltanto Rajang.
