# BEAST CLASH · Ember Wing
## Incarico per Claude Code

Integra Ember Wing nel progetto Godot 4 in GDScript. Leggi prima il progetto e usa Dune Titan come modello se presente. Implementa e testa le modifiche, preservando gli altri lottatori e la struttura esistente. Mantieni arena piatta, 480×270, due giocatori locali, tre vite, danno percentuale e ring out. Registra il personaggio nella selezione e nel sistema di respawn.

## Profilo e statistiche iniziali

Viverna bipede rossa con ali membranose color crema e coda spinata. Controlla la distanza col fuoco e cambia quota per attaccare. A terra è vulnerabile dopo una carica mancata.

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

Usa pixel logici e secondi. Il salto è indicato in valore assoluto. I salti includono quello da terra. Usa solo il peso per la resistenza al lancio, con riferimento 100. Adatta le unità alla fisica esistente e segnala le conversioni.

## Comandi e tempi

Conserva i binding esistenti. Se mancano, usa WASD e frecce per le direzioni, J/K/L e 1/2/3 per normale, speciale e salto. Su deve consentire un attacco alto da fermo. Leggi il verso prima della rotazione automatica e bloccalo per la mossa. In diagonale prevale la verticale. Con input non valido non consumare risorse.

Le righe del PNG seguono l’ordine della tabella. A 60 tick fisici/s, S/A/R indica preparazione, attività e recupero. CD indica i tick di ricarica dal primo tick attivo. T vale a terra, A in aria. Le pose sono obiettivi grafici futuri. Angolo 0° in avanti, 90° in alto, 180° indietro. In Godot usa Vector2(facing * cos(rad), -sin(rad)). Applica KB una sola volta al lancio calcolato dal sistema comune dopo il danno.

| Riga | ID | Mossa | Danno % | S/A/R | Gradi | KB × | CD | Pose | Uso |
|---|---|---|---:|---|---:|---:|---:|---:|---|
| 1 | normal_neutral | Morso | 6 | 5/3/10 | 30 | 0.9 | 0 | 8 | TA |
| 2 | normal_forward | Artigli in affondo | 9 | 8/4/15 | 35 | 1.2 | 0 | 10 | TA |
| 3 | normal_up | Ala ascendente | 8 | 7/5/14 | 82 | 1.1 | 0 | 10 | TA |
| 4 | normal_down | Spazzata bassa | 7 | 9/5/15 | 22 | 1.0 | 0 | 12 | T |
| 5 | normal_backward | Spina caudale | 9 | 8/4/16 | 150 | 1.2 | 0 | 10 | TA |
| 6 | special_neutral | Palla di fuoco | 10 | 14/1/20 | 35 | 1.15 | 90 | 14 | TA |
| 7 | special_forward | Carica volante | 13 | 12/10/22 | 38 | 1.4 | 120 | 16 | TA |
| 8 | special_up | Battito ascendente | 10 | 9/7/22 | 84 | 1.25 | 0 | 14 | TA |
| 9 | special_down | Fiammata in picchiata | 12 | 11/8/21 | -55 | 1.3 | 105 | 16 | A |
| 10 | special_backward | Rinculo ardente | 8 | 8/5/17 | 40 | 1.0 | 75 | 12 | TA |

## Esecuzione delle mosse

1. **Morso** — Chiudi le fauci davanti al muso. Portata corta.
2. **Artigli in affondo** — Avanza di 16 px durante il colpo. Hitbox sugli artigli.
3. **Ala ascendente** — Descrivi un arco sopra la testa col bordo dell’ala.
4. **Spazzata bassa** — Porta la punta della coda da dietro fino a terra davanti alle zampe.
5. **Spina caudale** — Estendi la coda dietro il bacino senza voltarti.
6. **Palla di fuoco** — Al primo tick attivo genera un proiettile dalla bocca. Velocità 200 px/s, durata 54 tick. Distruggilo al primo impatto o fuori arena. Nessuna seconda hitbox alla bocca.
7. **Carica volante** — Ripiega le ali e avanza di 70 px nei 10 tick attivi. Attiva gli artigli e arresta lo scatto contro ostacoli solidi.
8. **Battito ascendente** — Applica un impulso verticale di 285 px/s verso l’alto e colpisci con le ali. Una volta per fase aerea, poi caduta.
9. **Fiammata in picchiata** — Rallenta la caduta per 8 tick. Cono di 52 px in diagonale avanti e in basso. Interrompi il cono all’atterraggio mantenendo il recupero.
10. **Rinculo ardente** — Arretra di 28 px mentre esplode una fiammata davanti al petto. Mantieni il verso iniziale.

## Meccanica individuale

Dopo il primo salto, tenendo premuto salto durante la discesa, limita la caduta a 65 px/s per un massimo cumulativo di 30 tick. Consuma il budget solo in planata. Interrompila durante mosse e hitstun. Ripristina planata e battito ascendente a terra o al respawn.

## Animazioni e preparazione del PNG

Usa ember_wing.png come tavola di riferimento. Dieci righe da sei pose indicative, da sinistra a destra. Verifica trasparenza, contorni e allineamento. Alcuni effetti possono oltrepassare le celle. Isola ogni posa con ritagli controllati, conserva il sorgente e separa gli effetti dove possibile. Se una posa è contaminata, segnalala e usa la posa pulita più vicina. Non contare le ripetizioni come disegni nuovi.

Prepara strisce PNG trasparenti con nome uguale all’ID. Usa canvas uniforme iniziando da 192×128, ampliandolo se necessario. Mantieni le proporzioni, ancora il bacino rispetto alla linea dei piedi e usa filtro nearest. Specchia anche offset e hitbox. Il movimento fisico è gestito da CharacterBody2D. Evita di sommare lo spostamento del disegno a quello fisico.

Per ogni attacco distribuisci le pose disponibili sulle tre fasi di AnimatedSprite2D e SpriteFrames. Verifica visivamente il momento dell’impatto. Congela anche l’animazione durante hitstop. Gli eventi di gioco seguono i tick fisici. Obiettivo di produzione per gli attacchi di Ember Wing pari a 122 pose.

Pianifica anche idle 8, walk 8, run 8, jump 6, fall 4, landing 6, hurt 4, stun 4, block 6, knockback 6, recovery 6, victory 10 e defeat 10. Sono 86 pose ulteriori da produrre. Usa fallback espliciti per quelle assenti. Non aggiungere una meccanica di parata se manca nel progetto.

## File e integrazione

- assets/creatures/ember_wing/ per le strisce PNG.
- assets/creatures/ember_wing/effects/ per fireball, flame_cone, wing_arc, embers, recoil_burst.
- resources/creatures/ember_wing.tres per statistiche e riferimenti.
- resources/attacks/ember_wing/ per dieci Resource indipendenti, una per ID.

Riusa le classi e la macchina a stati esistenti. Mantieni lo stato runtime per singola istanza. Con Area2D separa hurtbox corporee e hitbox offensive. Registra i bersagli per attivazione, con un solo impatto anche se più aree si sovrappongono. Disattiva le aree su interruzione, fine mossa o KO. Azzera gli effetti transitori e i cooldown al respawn. Mostra nel debug stato, verso, tick, hitbox, hurtbox, velocità, percentuale, cooldown e risorse individuali.

## Verifica e consegna

1. Avvia il progetto e controlla risorse, scene e parser. Prova tutte le mosse nei due versi, a terra e in aria, inclusi i casi vietati.
2. Verifica primo e ultimo tick attivo, colpo singolo, interruzione, cooldown, recupero verticale e lancio a 0% e 100%.
3. Prova due istanze dello stesso personaggio con input e risorse indipendenti, poi una partita contro Dune Titan se disponibile. Controlla ring out, terza vita, vittoria e rematch.
4. Riporta file modificati, comandi di avvio, test superati, verifiche non eseguibili e pose mancanti per riga. Distingui sempre i risultati osservati da quelli attesi.
