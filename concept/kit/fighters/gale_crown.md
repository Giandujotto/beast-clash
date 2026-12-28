# 13 · Gale Crown — Deviazione e correnti

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce gale_crown di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Manta volante con quattro vele romboidali, coda a nastro e una corona di canne cave. Un vortice a spirale segnala il campo.

## Vela di ritorno

B giù crea un anello personale di raggio 32 px per 100 tick, centrato 22 px sopra i piedi e solidale al corpo. Al primo proiettile nemico in ingresso inverti vx e trasferisci la proprietà, poi spegni il campo. Un proiettile già riflesso si dissolve al secondo riflesso. Prese, esplosioni e corpo a corpo passano.

**Rabbia facoltativa** — Il prossimo anello creato durante la Rabbia dura 145 tick.

## Movimento

- weight = 100
- move_speed = 91
- run_speed = 148
- acceleration = 560
- deceleration = 630
- jump_force = 250
- gravity = 610
- max_fall_speed = 310
- air_control = 0.88
- max_jumps = 2

Hurtbox iniziale 49 × 29 px, ancorata ai piedi. Colore guida #95DBDC.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Becco di prua | 5 | 5/3/10 | 30 | 0.85 | 0 | TA | 8 |
| A avanti | Vela tesa | 9 | 8/5/15 | 35 | 1.1 | 0 | TA | 12 |
| A su | Spirale alta | 8 | 7/5/14 | 86 | 1.12 | 0 | TA | 10 |
| A giù | Nastro basso | 7 | 8/5/15 | 20 | 1.0 | 0 | T | 12 |
| A dietro | Bandiera | 8 | 7/5/15 | 150 | 1.05 | 0 | TA | 12 |
| B | Lama di pressione | 6 | 12/1/17 | 25 | 1.25 | 75 | TA | 14 |
| B avanti | Fronte di vento | 10 | 12/8/21 | 28 | 1.45 | 100 | TA | 16 |
| B su | Ascensore d’aria | 8 | 8/7/23 | 88 | 1.18 | 0 | TA | 14 |
| B giù | Vela di ritorno | 0 | 10/1/16 | — | 0.0 | 210 | TA | 14 |
| B dietro | Risucchio | 7 | 9/6/17 | 20 | 0.85 | 95 | TA | 12 |

## Comportamento e segnali visivi

**Becco di prua** — Chiudi il becco davanti al volto.

**Vela tesa** — Piega la vela anteriore e avanza di 14 px.

**Spirale alta** — Investi l’area sopra il dorso.

**Nastro basso** — Traccia un arco basso di 50 px.

**Bandiera** — Distendi la coda dietro la corona.

**Lama di pressione** — Proiettile a 180 px/s per 58 tick, diametro 18 px.

**Fronte di vento** — Spingi frontalmente entro 68 px. Resta sul posto e annuncia la direzione con foglie.

**Ascensore d’aria** — Impulso verticale di 278 px/s, riduci a metà la gravità nei sette tick attivi.

**Vela di ritorno** — Apri l’anello al primo tick attivo. Mostra una crepa negli ultimi 20 tick.

**Risucchio** — Colpisci dietro entro 54 px. Lancia verso il davanti, trascinando il bersaglio verso il corpo.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 124 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Rifletti la sfera di Ember Wing. Può colpire il lanciatore una volta. Con due anelli il secondo contatto distrugge la sfera senza danni.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
