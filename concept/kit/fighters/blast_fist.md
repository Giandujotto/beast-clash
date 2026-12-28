# 06 · Blast Fist — Trappole a tempo

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce blast_fist di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Granchio pugile eretto, guscio viola, due chele trasparenti con capsule verdi. La miccia cambia forma man mano che si consuma.

## Capsule

Inizia con una capsula, massimo due. B avanti spende una capsula solo a contatto per fissare un marchio. B giù ne richiede una alla posa. Una sola miccia per proprietario, la nuova sostituisce la vecchia. Dopo 90 tick esplode per 6 danni, 68°, KB 1.05 e raggio 30 px. Avviso a 20 tick dalla fine.

**Rabbia facoltativa** — Ottieni una capsula all’attivazione, rispettando il limite.

## Movimento

- weight = 119
- move_speed = 87
- run_speed = 145
- acceleration = 570
- deceleration = 720
- jump_force = 235
- gravity = 765
- max_fall_speed = 350
- air_control = 0.55
- max_jumps = 2

Hurtbox iniziale 43 × 39 px, ancorata ai piedi. Colore guida #9ED94C.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Diretto | 5 | 4/3/9 | 22 | 0.8 | 0 | TA | 8 |
| A avanti | Gancio | 10 | 8/4/17 | 42 | 1.2 | 0 | TA | 12 |
| A su | Montante | 8 | 7/5/14 | 85 | 1.15 | 0 | TA | 10 |
| A giù | Martello | 9 | 10/4/16 | 55 | 1.1 | 0 | T | 12 |
| A dietro | Gomito | 7 | 6/4/13 | 150 | 1.0 | 0 | TA | 10 |
| B | Ricarica | 0 | 17/1/13 | — | 0.0 | 45 | T | 14 |
| B avanti | Diretto a tempo | 10 | 10/6/19 | 35 | 1.2 | 80 | TA | 14 |
| B su | Montante detonante | 11 | 9/6/25 | 82 | 1.25 | 0 | TA | 14 |
| B giù | Mina esplosiva | 0 | 12/1/17 | — | 0.0 | 90 | T | 12 |
| B dietro | Esplosione evasiva | 8 | 8/4/18 | 155 | 1.0 | 90 | TA | 12 |

## Comportamento e segnali visivi

**Diretto** — Chela corta.

**Gancio** — Avanza di 12 px.

**Montante** — Chela sopra il capo.

**Martello** — Batti entrambe le chele a terra.

**Gomito** — Colpisci di guscio.

**Ricarica** — Aggiungi una capsula, blocca se pieno.

**Diretto a tempo** — Avanza di 32 px e applica il marchio se disponibile.

**Montante detonante** — Impulso verticale 258 px/s.

**Mina esplosiva** — Posa una capsula 18 px avanti sul piano, entro i bordi.

**Esplosione evasiva** — Scatta avanti di 20 px, esplodi alle spalle.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 118 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Sostituisci una mina con un marchio. Al tick 90 della prima non esplode nulla. Il marchio esplode una volta.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
