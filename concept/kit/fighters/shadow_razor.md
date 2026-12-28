# 07 · Shadow Razor — Schivata e contrattacco

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce shadow_razor di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Lepre notturna, grandi orecchie falciformi e zampe posteriori color ametista. Una scia viola mostra la direzione dello scatto.

## Passo ombra

Durante i 5 tick attivi di B giù intercetta il primo colpo diretto, annullalo e passa subito al contrattacco di 4 tick. Nessuna risposta a prese, proiettili o trappole. Se manca subisci il recupero completo.

**Rabbia facoltativa** — Il contrattacco infligge 2 danni in più.

## Movimento

- weight = 82
- move_speed = 122
- run_speed = 202
- acceleration = 860
- deceleration = 920
- jump_force = 254
- gravity = 690
- max_fall_speed = 340
- air_control = 0.82
- max_jumps = 2

Hurtbox iniziale 38 × 27 px, ancorata ai piedi. Colore guida #BD90FF.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Graffio | 4 | 3/3/8 | 26 | 0.75 | 0 | TA | 8 |
| A avanti | Falce | 7 | 6/4/12 | 33 | 1.0 | 0 | TA | 10 |
| A su | Taglio a V | 7 | 5/4/13 | 80 | 1.0 | 0 | TA | 10 |
| A giù | Scivolata | 6 | 6/4/12 | 17 | 0.9 | 0 | T | 10 |
| A dietro | Calcio doppio | 8 | 6/4/14 | 156 | 1.1 | 0 | TA | 10 |
| B | Spine | 5 | 9/1/15 | 30 | 0.8 | 60 | TA | 12 |
| B avanti | Scatto tagliente | 10 | 7/6/19 | 35 | 1.18 | 80 | TA | 14 |
| B su | Salto acrobatico | 8 | 6/6/20 | 80 | 1.0 | 0 | TA | 14 |
| B giù | Passo ombra | 11 | 3/5/24 | 45 | 1.25 | 140 | TA | 14 |
| B dietro | Frustata evasiva | 7 | 5/5/14 | 150 | 1.0 | 80 | TA | 12 |

## Comportamento e segnali visivi

**Graffio** — Taglio corto.

**Falce** — Avanza 18 px con un orecchio teso.

**Taglio a V** — Incrocia le lame in alto.

**Scivolata** — Scivola per 24 px.

**Calcio doppio** — Due zampe, un impatto.

**Spine** — Ventaglio grafico con un solo proiettile a 260 px/s per 32 tick.

**Scatto tagliente** — Avanza di 62 px senza invulnerabilità.

**Salto acrobatico** — Impulso verticale 274 px/s.

**Passo ombra** — Danno solo sulla risposta. Orientati verso la fonte, affonda per 24 px e recupera per 12 tick se scatta.

**Frustata evasiva** — Avanza di 20 px colpendo dietro.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 114 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Colpisci al primo e ultimo tick della finestra, poi un tick dopo. Ripeti con proiettile e presa, che devono passare.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
