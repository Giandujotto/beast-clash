# 04 · Abyss Leviathan — Controllo del terreno

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce abyss_leviathan di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Anguilla anfibia a tre pinne a ventaglio. Due sacche traslucide sotto il mento segnalano quanta acqua è in campo. Corpo lungo e basso.

## Campo conduttivo

Conserva al massimo due pozze personali larghe 44 px per 240 tick. La terza sostituisce la più vecchia. B giù consuma le proprie pozze e colpisce anche lì, fino a 26 px dal suolo. Impatto unico tra tutte le zone.

**Rabbia facoltativa** — Le nuove pozze durano 300 tick.

## Movimento

- weight = 114
- move_speed = 88
- run_speed = 144
- acceleration = 540
- deceleration = 640
- jump_force = 222
- gravity = 730
- max_fall_speed = 335
- air_control = 0.47
- max_jumps = 2

Hurtbox iniziale 55 × 26 px, ancorata ai piedi. Colore guida #339BCB.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Beccata | 5 | 5/3/11 | 25 | 0.85 | 0 | TA | 8 |
| A avanti | Collo elastico | 9 | 9/5/15 | 32 | 1.15 | 0 | TA | 12 |
| A su | Pinna alta | 8 | 7/5/13 | 80 | 1.1 | 0 | TA | 10 |
| A giù | Risacca | 6 | 8/4/13 | 18 | 0.95 | 0 | T | 10 |
| A dietro | Timone | 8 | 8/4/16 | 155 | 1.1 | 0 | TA | 12 |
| B | Sfera acquatica | 6 | 12/1/17 | 32 | 0.8 | 65 | T | 12 |
| B avanti | Carica serpentina | 12 | 12/9/20 | 40 | 1.25 | 105 | TA | 16 |
| B su | Geyser | 9 | 9/6/23 | 84 | 1.2 | 0 | TA | 14 |
| B giù | Scarica di marea | 12 | 15/5/24 | 70 | 1.4 | 125 | T | 16 |
| B dietro | Frustata acquatica | 8 | 8/6/16 | 150 | 1.1 | 80 | TA | 12 |

## Comportamento e segnali visivi

**Beccata** — Chiudi il becco a corta distanza.

**Collo elastico** — Allunga il collo di 24 px oltre il muso.

**Pinna alta** — Apri la pinna sopra la testa.

**Risacca** — Scivola 14 px in avanti.

**Timone** — Frusta dietro il corpo.

**Sfera acquatica** — Lancia a 180 px/s. All’impatto o dopo 30 tick deposita una pozza sul suolo sottostante se presente.

**Carica serpentina** — Avanza di 62 px, colpisci di testa.

**Geyser** — Getto verticale da 250 px/s.

**Scarica di marea** — Annuncia con cerchi chiari, poi scarica entro 38 px e nelle pozze.

**Frustata acquatica** — Arco posteriore lungo 48 px.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 122 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Piazza tre pozze, controlla che restino le ultime due. Sovrapponi onda e pozza e verifica un solo danno.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
