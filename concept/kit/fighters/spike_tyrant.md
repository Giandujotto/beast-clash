# 11 · Spike Tyrant — Difesa e consumo di spine

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce spike_tyrant di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Tartaruga basaltica con tre colonne di cristalli esagonali sul guscio. Ogni colonna visibile indica una riserva.

## Ricrescita

Parti con una spina su tre. Ne cresce una ogni 180 tick, sospendi il conto al massimo. Ogni spina riduce il danno ricevuto del 3%, prima del lancio. Le speciali che le spendono fissano il bonus prima di svuotare la riserva.

**Rabbia facoltativa** — Il contatore di ricrescita avanza due volte per tick.

## Movimento

- weight = 143
- move_speed = 84
- run_speed = 143
- acceleration = 510
- deceleration = 640
- jump_force = 220
- gravity = 775
- max_fall_speed = 345
- air_control = 0.45
- max_jumps = 2

Hurtbox iniziale 54 × 42 px, ancorata ai piedi. Colore guida #9FAEC3.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Becco | 6 | 6/3/12 | 28 | 1.0 | 0 | TA | 8 |
| A avanti | Scudo | 11 | 10/5/19 | 35 | 1.3 | 0 | TA | 12 |
| A su | Cresta | 9 | 8/5/16 | 85 | 1.18 | 0 | TA | 12 |
| A giù | Pestone | 9 | 11/4/18 | 48 | 1.15 | 0 | T | 12 |
| A dietro | Coda ferrata | 10 | 9/5/17 | 145 | 1.25 | 0 | TA | 12 |
| B | Scheggia | 8 | 12/1/19 | 38 | 1.15 | 70 | TA | 12 |
| B avanti | Frana | 13 | 13/9/24 | 34 | 1.46 | 110 | T | 16 |
| B su | Colonna | 10 | 10/6/25 | 84 | 1.2 | 0 | TA | 14 |
| B giù | Rottura | 10 | 16/5/26 | 70 | 1.35 | 155 | T | 16 |
| B dietro | Guscio rotante | 10 | 9/7/20 | 142 | 1.25 | 85 | TA | 14 |

## Comportamento e segnali visivi

**Becco** — Morso breve.

**Scudo** — Guscio avanti di 18 px.

**Cresta** — Solleva il dorso.

**Pestone** — Urto al terreno.

**Coda ferrata** — Coda pesante dietro.

**Scheggia** — Richiede e spende una spina. Proiettile a 210 px/s per 46 tick.

**Frana** — Avanza di 58 px. Se presente spendi una spina per +2 danni.

**Colonna** — Impulso verticale 246 px/s.

**Rottura** — Raggio 46 px. Spendi tutte le spine per +2 danni ciascuna.

**Guscio rotante** — Arretra di 22 px.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 128 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Con tre spine ricevi 9,1 da un colpo da 10. Consuma tutte le spine e verifica che il danno torni 10.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
