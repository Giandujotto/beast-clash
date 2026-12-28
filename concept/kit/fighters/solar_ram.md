# 14 · Solar Ram — Gestione del calore

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce solar_ram di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Ariete di terracotta con corna a meridiana e tre finestre ardenti sui fianchi. Il cerchio al suolo diventa pieno prima dell’esplosione.

## Fornace solare

Parti a zero. B neutro e ciascun normale a segno accendono una finestra, massimo tre. Dopo 240 tick senza guadagni spegni una finestra e riavvia il timer. A tre, B giù consuma tutto al primo tick attivo. Se interrotto durante l’avvio conserva il calore residuo. Congela il decadimento solo durante la preparazione di B giù.

**Rabbia facoltativa** — Accendi una finestra all’attivazione, fino a tre.

## Movimento

- weight = 124
- move_speed = 84
- run_speed = 150
- acceleration = 575
- deceleration = 705
- jump_force = 235
- gravity = 730
- max_fall_speed = 345
- air_control = 0.56
- max_jumps = 2

Hurtbox iniziale 50 × 37 px, ancorata ai piedi. Colore guida #FFAB51.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Incisivo | 6 | 5/3/11 | 27 | 0.9 | 0 | TA | 8 |
| A avanti | Corno solare | 10 | 9/5/17 | 37 | 1.2 | 0 | TA | 12 |
| A su | Meridiana | 9 | 8/5/16 | 83 | 1.2 | 0 | TA | 12 |
| A giù | Zoccolo di cenere | 8 | 9/4/16 | 24 | 1.05 | 0 | T | 12 |
| A dietro | Calcio rovente | 9 | 8/4/15 | 150 | 1.12 | 0 | TA | 12 |
| B | Mantice | 0 | 18/1/14 | — | 0.0 | 60 | T | 14 |
| B avanti | Cometa | 12 | 12/9/22 | 40 | 1.3 | 105 | TA | 16 |
| B su | Colonna solare | 10 | 10/6/25 | 84 | 1.25 | 0 | TA | 14 |
| B giù | Mezzogiorno | 19 | 30/5/35 | 64 | 1.68 | 240 | T | 18 |
| B dietro | Scia di cenere | 8 | 9/6/18 | 152 | 1.13 | 85 | TA | 12 |

## Comportamento e segnali visivi

**Incisivo** — Morso breve.

**Corno solare** — Avanza 18 px spingendo le corna.

**Meridiana** — Solleva il capo di scatto.

**Zoccolo di cenere** — Colpisci il suolo con le zampe anteriori.

**Calcio rovente** — Scalcia alle spalle.

**Mantice** — Carica una finestra. Blocca al massimo.

**Cometa** — Avanza di 60 px. Le scintille sono decorative.

**Colonna solare** — Impulso verticale 256 px/s.

**Mezzogiorno** — Richiede tre finestre. Mostra da subito un cerchio di raggio 74 px. Rimani fermo e vulnerabile, poi esplodi. Nessun danno oltre il cerchio.

**Scia di cenere** — Balza avanti di 24 px lasciando un colpo posteriore lungo 42 px.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 130 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Prova B giù a due cariche. A tre, interrompi al tick 29 e verifica che le tre finestre restino accese. Al tick 30 la detonazione consuma tutto.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
