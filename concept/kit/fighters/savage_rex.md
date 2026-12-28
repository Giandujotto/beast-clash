# 05 · Savage Rex — Cariche e inversioni

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce savage_rex di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Cinghiale bipede dalle zanne a spirale, con pennacchio di setole arancio e spalle a scudo. La rincorsa è visibile da lontano.

## Frenesia

Da 80% fino al KO aumenta la corsa del 12% e il danno di B avanti di 2. Aggiungi 6 tick di recupero alla carica quando manca.

**Rabbia facoltativa** — La rotazione guadagna 6 px di raggio.

## Movimento

- weight = 117
- move_speed = 104
- run_speed = 195
- acceleration = 640
- deceleration = 510
- jump_force = 226
- gravity = 790
- max_fall_speed = 360
- air_control = 0.4
- max_jumps = 2

Hurtbox iniziale 50 × 34 px, ancorata ai piedi. Colore guida #F6974D.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Zanna | 6 | 5/3/11 | 28 | 0.95 | 0 | TA | 8 |
| A avanti | Spallata | 10 | 8/5/16 | 30 | 1.25 | 0 | TA | 12 |
| A su | Testata | 9 | 8/4/15 | 78 | 1.15 | 0 | TA | 10 |
| A giù | Rasoterra | 7 | 7/5/14 | 20 | 1.0 | 0 | T | 10 |
| A dietro | Scalcio | 8 | 7/4/15 | 145 | 1.1 | 0 | TA | 10 |
| B | Ruggito devastante | 8 | 13/5/22 | 55 | 1.2 | 150 | T | 14 |
| B avanti | Carica furiosa | 14 | 10/14/22 | 32 | 1.5 | 90 | T | 16 |
| B su | Balzo predatorio | 10 | 9/7/24 | 75 | 1.1 | 0 | TA | 14 |
| B giù | Rotazione selvaggia | 11 | 11/8/20 | 48 | 1.3 | 110 | T | 14 |
| B dietro | Inversione di carica | 10 | 7/7/20 | 145 | 1.2 | 85 | T | 12 |

## Comportamento e segnali visivi

**Zanna** — Colpo rapido frontale.

**Spallata** — Avanza di 20 px.

**Testata** — Zanne verso l’alto.

**Rasoterra** — Striscia 20 px.

**Scalcio** — Zoccolo dietro il corpo.

**Ruggito devastante** — Onda circolare di raggio 48 px, senza stordimento extra.

**Carica furiosa** — Corri per 96 px senza sterzare. Puoi cadere dal bordo.

**Balzo predatorio** — Impulso verticale 248 px/s e orizzontale 94 px/s.

**Rotazione selvaggia** — Gira sul posto, raggio 42 px.

**Inversione di carica** — Spostati indietro di 48 px colpendo con la schiena.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 120 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Confronta carica a 79% e 80%, con e senza contatto. A 80% il colpo a vuoto recupera in 28 tick.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
