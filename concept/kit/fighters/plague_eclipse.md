# 12 · Plague Eclipse — Marchi e pressione

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce plague_eclipse di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Falena lunare dai quattro occhi dipinti sulle ali. Le antenne piegate a mezzaluna indicano la fase attiva.

## Eclisse

Ogni normale a segno aggiunge un sigillo sul bersaglio, massimo tre. Scadono insieme dopo 240 tick senza nuovi sigilli. A tre sigilli B giù li consuma, trasforma le ali per 210 tick e aggiunge 2 danni alle normali. Vietato accumulare sigilli durante la trasformazione.

**Rabbia facoltativa** — Un colpo normale aggiunge due sigilli anziché uno.

## Movimento

- weight = 105
- move_speed = 93
- run_speed = 155
- acceleration = 580
- deceleration = 690
- jump_force = 240
- gravity = 655
- max_fall_speed = 320
- air_control = 0.79
- max_jumps = 2

Hurtbox iniziale 44 × 37 px, ancorata ai piedi. Colore guida #AF83F4.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Antenna | 5 | 5/3/10 | 30 | 0.88 | 0 | TA | 8 |
| A avanti | Ala lunare | 8 | 8/4/15 | 36 | 1.12 | 0 | TA | 12 |
| A su | Falce alta | 8 | 7/5/14 | 84 | 1.1 | 0 | TA | 10 |
| A giù | Velo | 7 | 8/4/14 | 25 | 0.98 | 0 | T | 10 |
| A dietro | Polvere | 8 | 7/5/15 | 150 | 1.1 | 0 | TA | 10 |
| B | Orbita | 8 | 13/1/18 | 40 | 1.0 | 90 | TA | 14 |
| B avanti | Oscuramento | 11 | 10/8/20 | 38 | 1.27 | 95 | TA | 14 |
| B su | Ascesa lunare | 9 | 8/6/22 | 82 | 1.1 | 0 | TA | 14 |
| B giù | Metamorfosi | 0 | 18/1/16 | — | 0.0 | 210 | T | 18 |
| B dietro | Ombra inversa | 9 | 9/6/18 | 149 | 1.15 | 80 | TA | 12 |

## Comportamento e segnali visivi

**Antenna** — Puntura breve.

**Ala lunare** — Taglio a mezzaluna.

**Falce alta** — Antiaereo.

**Velo** — Lembo basso in avanti.

**Polvere** — Soffio dietro il dorso.

**Orbita** — Proiettile a 155 px/s per 62 tick.

**Oscuramento** — Scatta avanti di 52 px.

**Ascesa lunare** — Impulso verticale 272 px/s.

**Metamorfosi** — Richiede tre sigilli. Apri le ali solo al primo tick attivo.

**Ombra inversa** — Arretra di 32 px.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 122 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Tre contatti distinti accendono la terza icona. Interrompi B giù prima del tick attivo e verifica che non vengano consumati.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
