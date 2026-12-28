# 10 · Bubble Spirit — Attrito e mobilità

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce bubble_spirit di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Piccola rana rosa con collare di bolle iridescenti, piedi a ventosa e due lunghe antenne. La schiuma ha un bordo tratteggiato.

## Pista di schiuma

Una sola striscia di 88 px per 180 tick. Sul tratto l’avversario a terra frena al 45% e accelera al 75%. Mantieni invariati lancio e hitstun. Il proprietario ottiene +12% di corsa. Più piste non moltiplicano lo stesso bonus.

**Rabbia facoltativa** — Le piste nuove durano 240 tick.

## Movimento

- weight = 87
- move_speed = 104
- run_speed = 174
- acceleration = 660
- deceleration = 760
- jump_force = 250
- gravity = 650
- max_fall_speed = 310
- air_control = 0.8
- max_jumps = 2

Hurtbox iniziale 38 × 30 px, ancorata ai piedi. Colore guida #F699C5.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Lingua | 5 | 4/3/10 | 28 | 0.8 | 0 | TA | 8 |
| A avanti | Schiaffo | 7 | 7/4/13 | 32 | 1.0 | 0 | TA | 10 |
| A su | Bolla alta | 7 | 6/5/13 | 84 | 1.05 | 0 | TA | 10 |
| A giù | Slittata | 6 | 6/6/14 | 18 | 0.9 | 0 | T | 10 |
| A dietro | Calcio palmato | 8 | 7/4/14 | 148 | 1.05 | 0 | TA | 10 |
| B | Bolla lenta | 7 | 12/1/17 | 55 | 1.05 | 90 | TA | 14 |
| B avanti | Surf | 10 | 9/9/18 | 37 | 1.23 | 85 | T | 14 |
| B su | Rimbalzo | 8 | 7/6/21 | 78 | 1.0 | 0 | TA | 14 |
| B giù | Pista di schiuma | 0 | 13/1/16 | — | 0.0 | 120 | T | 14 |
| B dietro | Spruzzo inverso | 8 | 7/5/15 | 155 | 1.08 | 80 | TA | 12 |

## Comportamento e segnali visivi

**Lingua** — Lingua retrattile.

**Schiaffo** — Avanza di 16 px.

**Bolla alta** — Bolla a contatto sopra il capo.

**Slittata** — Avanza di 30 px.

**Calcio palmato** — Zampe dietro.

**Bolla lenta** — Proiettile di diametro 24 px, 95 px/s per 85 tick.

**Surf** — Avanza 52 px, oppure 74 se parti sulla tua pista.

**Rimbalzo** — Impulso verticale 276 px/s.

**Pista di schiuma** — Posa la striscia centrata ai piedi, ritagliata al bordo.

**Spruzzo inverso** — Ventaglio posteriore di 40 px.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 116 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Frena da 120 px/s su terreno normale e con schiuma. Sulla pista l’avversario impiega più tempo. Verifica il ripristino in uscita.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
