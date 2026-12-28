# 03 · Storm Fang — Pressione elettrica

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce storm_fang di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Predatore quadrupede senza ali, scaglie turchesi, criniera bianca, placche dorate e zampe anteriori massicce. Alterna pressione ravvicinata e brevi pause per accumulare elettricità.

## Accumulo

Mostra due tacche nel HUD. A due cariche blocca Accumulo. Ogni speciale offensiva consuma una tacca al primo tick attivo anche se manca e ottiene +2 punti di danno e scintille più intense. Prima dei tick attivi una mossa interrotta non consuma nulla. Nessun bonus cumulativo. Azzera le tacche al respawn e al rematch.

**Rabbia facoltativa** — Riduci di 5 tick la preparazione di Accumulo.

## Movimento

- weight = 108
- move_speed = 108
- run_speed = 178
- acceleration = 720
- deceleration = 780
- jump_force = 232
- gravity = 760
- max_fall_speed = 350
- air_control = 0.58
- max_jumps = 2

Hurtbox iniziale 46 × 31 px, ancorata ai piedi. Colore guida #48CDEB.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Morso lampo | 5 | 4/3/9 | 25 | 0.8 | 0 | TA | 8 |
| A avanti | Zampata pesante | 10 | 9/4/16 | 36 | 1.2 | 0 | TA | 12 |
| A su | Artiglio ascendente | 8 | 6/5/13 | 80 | 1.1 | 0 | TA | 10 |
| A giù | Falciata bassa | 6 | 5/4/11 | 28 | 0.85 | 0 | T | 10 |
| A dietro | Frusta caudale | 9 | 8/5/15 | 148 | 1.15 | 0 | TA | 12 |
| B | Accumulo | 0 | 20/1/12 | — | 0.0 | 45 | T | 14 |
| B avanti | Assalto voltaico | 11 | 8/8/18 | 32 | 1.25 | 75 | TA | 14 |
| B su | Balzo tonante | 9 | 7/7/21 | 78 | 1.15 | 0 | TA | 14 |
| B giù | Schianto elettrico | 14 | 15/5/24 | 70 | 1.45 | 150 | T | 18 |
| B dietro | Coda voltaica | 8 | 7/6/16 | 145 | 1.1 | 60 | TA | 12 |

## Comportamento e segnali visivi

**Morso lampo** — Scatta con il muso in avanti. Hitbox breve sulle fauci.

**Zampata pesante** — Alza la zampa anteriore e schiaccia davanti al corpo.

**Artiglio ascendente** — Solleva il busto e porta gli artigli sopra il muso.

**Falciata bassa** — Allunga una zampa rasoterra davanti al corpo.

**Frusta caudale** — Solleva la coda ad arco e copri il settore posteriore.

**Accumulo** — Abbassati e illumina la criniera. Assegna una carica solo al tick attivo. Nessuna hitbox, nessuno stordimento. Interrompibile.

**Assalto voltaico** — Balza in avanti di 56 px nei tick attivi. Colpisci con spalla e zampe come un solo impatto.

**Balzo tonante** — Impulso verso l’alto di 265 px/s e in avanti di 65 px/s. Artigli attivi durante la salita. Una volta per fase aerea, poi caduta. Ripristina a terra o al respawn.

**Schianto elettrico** — Solleva entrambe le zampe e colpisci il suolo. Scarica simmetrica larga 80 px e alta 24 px, centrata ai piedi.

**Coda voltaica** — Salta indietro di 24 px e colpisci dietro con la coda elettrificata. Mantieni il verso iniziale.

## Produzione

Usa come riferimento il PNG in art/storm_fang.png. Controlla ogni posa prima del ritaglio. Prevedi 124 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

A due tacche la ricarica è bloccata. Interrompi prima del primo tick attivo e controlla che nessuna tacca venga persa.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
