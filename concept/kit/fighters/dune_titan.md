# 02 · Dune Titan — Pesante da imboscata

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce dune_titan di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Corazza color sabbia, due corna ricurve, ali membranose e coda a mazza. Leggi la scia per anticipare le riemersioni.

## Scavo

Durante le due immersioni riduci la hurtbox al terzo inferiore. Mantieni vulnerabilità ai colpi bassi e alla zona a terra. La scia mostra la posizione reale. Resta entro i bordi con tutto il corpo. Un colpo interrompe lo scavo e ripristina lo sprite.

**Rabbia facoltativa** — Le riemersioni aggiungono 2 punti di danno.

## Movimento

- weight = 150
- move_speed = 75
- run_speed = 125
- acceleration = 450
- deceleration = 600
- jump_force = 230
- gravity = 700
- max_fall_speed = 320
- air_control = 0.45
- max_jumps = 2

Hurtbox iniziale 56 × 40 px, ancorata ai piedi. Colore guida #CDA569.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Morso | 6 | 6/4/12 | 30 | 1.0 | 0 | TA | 10 |
| A avanti | Cornata | 10 | 8/4/16 | 35 | 1.3 | 0 | TA | 12 |
| A su | Cornata ascendente | 8 | 7/4/14 | 85 | 1.2 | 0 | TA | 10 |
| A giù | Schianto a terra | 9 | 10/3/18 | 52 | 1.1 | 0 | T | 12 |
| A dietro | Colpo di coda | 8 | 7/5/14 | 150 | 1.0 | 0 | TA | 12 |
| B | Ruggito stordente | 0 | 15/8/30 | — | 0.0 | 300 | T | 14 |
| B avanti | Carica sotterranea | 16 | 12/12/24 | 40 | 1.6 | 180 | T | 16 |
| B su | Eruzione verticale | 12 | 10/6/28 | 85 | 1.4 | 0 | TA | 14 |
| B giù | Imboscata | 13 | 18/6/20 | 75 | 1.5 | 240 | T | 18 |
| B dietro | Raffica di sabbia | 7 | 8/6/18 | 155 | 1.1 | 0 | TA | 12 |

## Comportamento e segnali visivi

**Morso** — Chiudi le mandibole al muso.

**Cornata** — Spingi le corna avanti di 18 px.

**Cornata ascendente** — Solleva il capo sopra il dorso.

**Schianto a terra** — Batti il suolo, polvere solo visiva.

**Colpo di coda** — Mazza dietro al bacino.

**Ruggito stordente** — Raggio 58 px. Stordisci per 24 tick senza lancio e concedi immunità al solo ruggito per 120 tick dal contatto.

**Carica sotterranea** — Scava negli ultimi 8 tick di avvio, spostati di 64 px avanti. Riemergi con le corna al primo tick attivo.

**Eruzione verticale** — Impulso 260 px/s verso l’alto. Polvere solo se parte dal suolo.

**Imboscata** — Nasconditi sul posto negli ultimi 12 tick di avvio. Riemergi in un raggio di 46 px.

**Raffica di sabbia** — Coda e nube posteriore condividono un solo impatto.

## Produzione

Usa come riferimento il PNG in art/dune_titan.png. Controlla ogni posa prima del ritaglio. La tavola è impaginata con etichette. Non trattarla come griglia. Per il volto usa il grande riferimento in alto a sinistra. Prevedi 130 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Scava dal bordo verso il vuoto. Il centro resta a 28 px dal bordo. Interrompi con uno schianto e verifica il ritorno immediato della hurtbox.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
