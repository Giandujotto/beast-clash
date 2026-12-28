# 08 · Inferno Blade — Portata e temperatura

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce inferno_blade di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Mantide su treppiede con una lunga lama caudale di vetro vulcanico. Tre tacche sul filo restano leggibili anche in scala di grigi.

## Tempra

Temperatura iniziale 0. B neutro aumenta di un livello fino a 2. Ogni speciale offensiva ottiene +1 o +3 danni a livello 1 o 2, fissati al primo tick attivo. A livello 2 la mossa consuma un livello anche a vuoto. Perdi un livello dopo 300 tick senza variazioni e riavvia il timer.

**Rabbia facoltativa** — Il raffreddamento si sospende finché dura la Rabbia.

## Movimento

- weight = 128
- move_speed = 80
- run_speed = 138
- acceleration = 495
- deceleration = 640
- jump_force = 222
- gravity = 745
- max_fall_speed = 340
- air_control = 0.43
- max_jumps = 2

Hurtbox iniziale 47 × 38 px, ancorata ai piedi. Colore guida #FF844F.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Punta | 6 | 6/3/12 | 26 | 0.95 | 0 | TA | 8 |
| A avanti | Fendente | 11 | 11/5/19 | 35 | 1.32 | 0 | TA | 12 |
| A su | Gancio alto | 9 | 9/5/16 | 85 | 1.15 | 0 | TA | 12 |
| A giù | Falce bassa | 8 | 10/5/16 | 22 | 1.15 | 0 | T | 12 |
| A dietro | Dorso della lama | 10 | 9/5/17 | 150 | 1.23 | 0 | TA | 12 |
| B | Affilatura | 0 | 22/1/15 | — | 0.0 | 50 | T | 14 |
| B avanti | Fendente incendiario | 13 | 14/6/24 | 38 | 1.45 | 85 | TA | 16 |
| B su | Taglio ascendente | 10 | 10/7/25 | 82 | 1.25 | 0 | TA | 14 |
| B giù | Ghigliottina | 15 | 19/4/27 | 60 | 1.6 | 135 | T | 18 |
| B dietro | Cerchio di brace | 11 | 11/8/22 | 148 | 1.3 | 90 | TA | 16 |

## Comportamento e segnali visivi

**Punta** — Pungiglione corto.

**Fendente** — Estendi il filo di 32 px.

**Gancio alto** — Arco sopra il capo.

**Falce bassa** — Taglio basso lungo 62 px.

**Dorso della lama** — Copri la coda.

**Affilatura** — Scalda la lama, blocca a livello 2.

**Fendente incendiario** — Avanza di 20 px e taglia fino a 70 px dal centro.

**Taglio ascendente** — Impulso verticale 250 px/s.

**Ghigliottina** — Mostra la linea di caduta 38 px davanti, poi abbattila.

**Cerchio di brace** — Ruota colpendo solo il semicerchio posteriore.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 134 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Affila due volte. Un fendente incandescente fa 16 e lascia un livello, il successivo fa 14.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
