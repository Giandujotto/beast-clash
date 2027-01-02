# Arene

Un'arena è una cartella in `stages/`. Il gioco le legge tutte.

```
stages/moga/
  stage.tres      scheda, si modifica dall'Inspector
  backdrop.png    fondale, 608x160: scorre da un muro all'altro
  floor.png       piano, 1024x56: si ripete
  effects.json    effetti animati (facoltativo)
```

## Aggiungerne una

```
godot --headless --script res://tools/new_content.gd -- arena vulcano "Vulcano"
```

Copia Piane ventose e la mette in fondo alla scelta. Sostituisci i due PNG con altri delle **stesse dimensioni** e apri l'editor. Per partire da un'altra arena aggiungi il suo id in fondo.

La copia ha anche gli effetti dell'originale (sabbia, erba e lampi): svuota il campo `effects` in `stage.tres` per un fondale fermo.

## La scheda

| Campo | Significato |
|---|---|
| `id` | Uguale al nome della cartella |
| `display_name`, `sort_order` | Nome e posto nella scelta |
| `selectable` | Falso = resta nel gioco ma non si può scegliere |
| `thumbnail` | Angolo del fondale mostrato nella miniatura |
| `shade` | Quanto si scurisce il fondale verso il piano |

L'arena cambia solo l'aspetto. Piano, muri e punti di partenza sono uguali per tutte, in `src/match/stage_platform.gd`; la lunghezza (374, 640 o 800 pixel) la sceglie il giocatore.

## Quelle presenti

| Arena | ID | In movimento |
|---|---|---|
| Villaggio di Moga | `moga` | Onde, increspature ai moli, riflessi e gabbiani |
| Foresta Inondata | `forest` | Cascata, spruzzi, cerchi sull’acqua, foglie e lucciole |
| Landa dei Cristalli | `crystal` | Faville, bagliori e scariche tra i cristalli |
| Piane ventose (predefinita) | `plains` | Raffiche di sabbia, erba e fulmini ramificati |
| Arena | `arena` | Torce, braci, cascata e sabbia |

Le arene senza effetti (Cascate di Giada, Dune dei Giganti, Caldera Cremisi, Fiordo delle Aurore, Santuario dei Ciliegi, Grotta di Ametista e Collina al tramonto) sono state tolte: si recuperano dal commit `1598b15`, in `bc_arenas/`.

`effects.json` contiene una tavolozza, i fotogrammi (rettangoli di 6 byte in base64) e `step`, i tick per fotogramma. Gli effetti seguono i tick della partita, quindi si fermano in pausa e nel primo piano della Rage. Richiesta originale: `concept/arene/`.
