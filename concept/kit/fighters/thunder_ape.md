# 09 · Thunder Ape — Prese e lanci

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce thunder_ape di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Primate dalle lunghe braccia a molla e maschera di corteccia. Gli anelli di rame ai polsi si chiudono quando la presa è pronta.

## Presa magnetica

B avanti e B giù afferrano solo bersagli a terra, mai in invulnerabilità. Aggancia per 8 tick, poi lancia una volta. Nessun movimento fuori dal piano durante la presa. Se interrotto rilascia senza danni. Dopo il rilascio rendi immune a prese per 60 tick.

**Rabbia facoltativa** — Gli anelli si accendono e la presa guadagna 6 px di portata.

## Movimento

- weight = 116
- move_speed = 100
- run_speed = 167
- acceleration = 695
- deceleration = 775
- jump_force = 244
- gravity = 740
- max_fall_speed = 340
- air_control = 0.61
- max_jumps = 2

Hurtbox iniziale 42 × 38 px, ancorata ai piedi. Colore guida #F4D152.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Nocche | 6 | 5/3/10 | 30 | 0.9 | 0 | TA | 8 |
| A avanti | Ariete | 10 | 9/4/17 | 38 | 1.2 | 0 | TA | 12 |
| A su | Palmo alto | 8 | 7/5/14 | 82 | 1.1 | 0 | TA | 10 |
| A giù | Tamburo | 8 | 9/4/15 | 55 | 1.05 | 0 | T | 12 |
| A dietro | Gomito di rame | 9 | 7/4/15 | 145 | 1.15 | 0 | TA | 10 |
| B | Arco elettrico | 9 | 13/6/20 | 40 | 1.1 | 100 | TA | 14 |
| B avanti | Presa a molla | 14 | 11/4/24 | 40 | 1.48 | 100 | T | 16 |
| B su | Pugno a razzo | 10 | 8/7/23 | 80 | 1.2 | 0 | TA | 14 |
| B giù | Ribaltamento | 12 | 8/3/25 | 135 | 1.38 | 110 | T | 14 |
| B dietro | Salto inverso | 9 | 8/6/19 | 150 | 1.15 | 85 | TA | 12 |

## Comportamento e segnali visivi

**Nocche** — Pugno corto.

**Ariete** — Spalla avanti di 18 px.

**Palmo alto** — Manata antiaerea.

**Tamburo** — Impatto al suolo davanti.

**Gomito di rame** — Colpo alle spalle.

**Arco elettrico** — Arco frontale di 54 px.

**Presa a molla** — Avanza di 24 px e afferra entro 34 px. Lancia avanti.

**Pugno a razzo** — Impulso verticale 262 px/s.

**Ribaltamento** — Afferra entro 28 px e lancia alle spalle.

**Salto inverso** — Arretra di 34 px con i pugni tesi.

## Produzione

Tavola da produrre. Usa una sagoma temporanea con il colore indicato e segna il lavoro grafico mancante. Prevedi 122 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Fai coincidere due prese. Entrambe falliscono con 12 tick di recupero. Verifica che il bersaglio sia libero dopo il KO.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
