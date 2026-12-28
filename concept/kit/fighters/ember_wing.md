# 01 · Ember Wing — Controllo aereo

## Incarico per Claude Code

Leggi prima CLAUDE.md e docs/combat.md. Integra solo questa scheda se richiesta singolarmente. Usa la voce ember_wing di data/roster.json. Conserva le API del progetto e crea una configurazione distinta dalle variabili di ogni giocatore.

Viverna bipede rossa con ali membranose color crema e coda spinata. Controlla la distanza col fuoco e cambia quota per attaccare. A terra è vulnerabile dopo una carica mancata.

## Planata

Dopo il primo salto, tenendo premuto salto durante la discesa, limita la caduta a 65 px/s per un massimo cumulativo di 30 tick. Consuma il budget solo in planata. Interrompila durante mosse e hitstun. Ripristina planata e battito ascendente a terra o al respawn.

**Rabbia facoltativa** — Budget di planata +15 tick alla prima attivazione.

## Movimento

- weight = 92
- move_speed = 96
- run_speed = 156
- acceleration = 520
- deceleration = 650
- jump_force = 245
- gravity = 625
- max_fall_speed = 300
- air_control = 0.85
- max_jumps = 2

Hurtbox iniziale 46 × 36 px, ancorata ai piedi. Colore guida #F26B50.

## Dieci mosse

A normale e B speciale. S/A/R indica preparazione, attività e recupero a 60 Hz. CD in tick. T terra, A aria, TA entrambe. Pose indica il traguardo grafico.

| Input | Mossa | % | S/A/R | ° | KB × | CD | Uso | Pose |
|---|---|---:|---|---:|---:|---:|---|---:|---:|
| A | Morso | 6 | 5/3/10 | 30 | 0.9 | 0 | TA | 8 |
| A avanti | Artigli in affondo | 9 | 8/4/15 | 35 | 1.2 | 0 | TA | 10 |
| A su | Ala ascendente | 8 | 7/5/14 | 82 | 1.1 | 0 | TA | 10 |
| A giù | Spazzata bassa | 7 | 9/5/15 | 22 | 1.0 | 0 | T | 12 |
| A dietro | Spina caudale | 9 | 8/4/16 | 150 | 1.2 | 0 | TA | 10 |
| B | Palla di fuoco | 10 | 14/1/20 | 35 | 1.15 | 90 | TA | 14 |
| B avanti | Carica volante | 13 | 12/10/22 | 38 | 1.4 | 120 | TA | 16 |
| B su | Battito ascendente | 10 | 9/7/22 | 84 | 1.25 | 0 | TA | 14 |
| B giù | Fiammata in picchiata | 12 | 11/8/21 | -55 | 1.3 | 105 | A | 16 |
| B dietro | Rinculo ardente | 8 | 8/5/17 | 40 | 1.0 | 75 | TA | 12 |

## Comportamento e segnali visivi

**Morso** — Chiudi le fauci davanti al muso. Portata corta.

**Artigli in affondo** — Avanza di 16 px durante il colpo. Hitbox sugli artigli.

**Ala ascendente** — Descrivi un arco sopra la testa col bordo dell’ala.

**Spazzata bassa** — Porta la punta della coda da dietro fino a terra davanti alle zampe.

**Spina caudale** — Estendi la coda dietro il bacino senza voltarti.

**Palla di fuoco** — Al primo tick attivo genera un proiettile dalla bocca. Velocità 200 px/s, durata 54 tick. Distruggilo al primo impatto o fuori arena. Nessuna seconda hitbox alla bocca.

**Carica volante** — Ripiega le ali e avanza di 70 px nei 10 tick attivi. Attiva gli artigli e arresta lo scatto contro ostacoli solidi.

**Battito ascendente** — Applica un impulso verticale di 285 px/s verso l’alto e colpisci con le ali. Una volta per fase aerea, poi caduta.

**Fiammata in picchiata** — Rallenta la caduta per 8 tick. Cono di 52 px in diagonale avanti e in basso. Interrompi il cono all’atterraggio mantenendo il recupero.

**Rinculo ardente** — Arretra di 28 px mentre esplode una fiammata davanti al petto. Mantieni il verso iniziale.

## Produzione

Usa come riferimento il PNG in art/ember_wing.png. Controlla ogni posa prima del ritaglio. Controlla se Pyrax corrisponde a questa scheda. Se sì, conserva nome e ID locali e mappa ember_wing senza duplicare la selezione. Prevedi 122 pose di attacco più 86 di base. Segui docs/grafica.md. Mostra la meccanica nel HUD con icone distinguibili anche senza colore.

## Verifica specifica

Scendi per 20 tick in planata, interrompi e riprendi. Restano 10 tick senza Rabbia. Controlla che la palla sparisca al primo impatto.

Esegui anche qa/piano.md. Riporta scene modificate, prove eseguite, asset mancanti e risultati osservati.
