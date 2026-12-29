# BEAST CLASH · Storm Fang
## Incarico per Claude Code

Integra Storm Fang nel progetto Godot 4 in GDScript. Leggi prima il progetto e usa Dune Titan come modello se presente. Implementa e testa le modifiche, preservando gli altri lottatori e la struttura esistente. Mantieni arena piatta, 480×270, due giocatori locali, tre vite, danno percentuale e ring out. Registra il personaggio nella selezione e nel sistema di respawn.

## Profilo e statistiche iniziali

Predatore quadrupede senza ali, scaglie turchesi, criniera bianca, placche dorate e zampe anteriori massicce. Alterna pressione ravvicinata e brevi pause per accumulare elettricità.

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

Usa pixel logici e secondi. Il salto è indicato in valore assoluto. I salti includono quello da terra. Usa solo il peso per la resistenza al lancio, con riferimento 100. Adatta le unità alla fisica esistente e segnala le conversioni.

## Comandi e tempi

Conserva i binding esistenti. Se mancano, usa WASD e frecce per le direzioni, J/K/L e 1/2/3 per normale, speciale e salto. Su deve consentire un attacco alto da fermo. Leggi il verso prima della rotazione automatica e bloccalo per la mossa. In diagonale prevale la verticale. Con input non valido non consumare risorse.

Le righe del PNG seguono l’ordine della tabella. A 60 tick fisici/s, S/A/R indica preparazione, attività e recupero. CD indica i tick di ricarica dal primo tick attivo. T vale a terra, A in aria. Le pose sono obiettivi grafici futuri. Angolo 0° in avanti, 90° in alto, 180° indietro. In Godot usa Vector2(facing * cos(rad), -sin(rad)). Applica KB una sola volta al lancio calcolato dal sistema comune dopo il danno.

| Riga | ID | Mossa | Danno % | S/A/R | Gradi | KB × | CD | Pose | Uso |
|---|---|---|---:|---|---:|---:|---:|---:|---|
| 1 | normal_neutral | Morso lampo | 5 | 4/3/9 | 25 | 0.8 | 0 | 8 | TA |
| 2 | normal_forward | Zampata pesante | 10 | 9/4/16 | 36 | 1.2 | 0 | 12 | TA |
| 3 | normal_up | Artiglio ascendente | 8 | 6/5/13 | 80 | 1.1 | 0 | 10 | TA |
| 4 | normal_down | Falciata bassa | 6 | 5/4/11 | 28 | 0.85 | 0 | 10 | T |
| 5 | normal_backward | Frusta caudale | 9 | 8/5/15 | 148 | 1.15 | 0 | 12 | TA |
| 6 | special_neutral | Accumulo | 0 | 20/1/12 | — | 0 | 45 | 14 | T |
| 7 | special_forward | Assalto voltaico | 11 | 8/8/18 | 32 | 1.25 | 75 | 14 | TA |
| 8 | special_up | Balzo tonante | 9 | 7/7/21 | 78 | 1.15 | 0 | 14 | TA |
| 9 | special_down | Schianto elettrico | 14 | 15/5/24 | 70 | 1.45 | 150 | 18 | T |
| 10 | special_backward | Coda voltaica | 8 | 7/6/16 | 145 | 1.1 | 60 | 12 | TA |

## Esecuzione delle mosse

1. **Morso lampo** — Scatta con il muso in avanti. Hitbox breve sulle fauci.
2. **Zampata pesante** — Alza la zampa anteriore e schiaccia davanti al corpo.
3. **Artiglio ascendente** — Solleva il busto e porta gli artigli sopra il muso.
4. **Falciata bassa** — Allunga una zampa rasoterra davanti al corpo.
5. **Frusta caudale** — Solleva la coda ad arco e copri il settore posteriore.
6. **Accumulo** — Abbassati e illumina la criniera. Assegna una carica solo al tick attivo. Nessuna hitbox, nessuno stordimento. Interrompibile.
7. **Assalto voltaico** — Balza in avanti di 56 px nei tick attivi. Colpisci con spalla e zampe come un solo impatto.
8. **Balzo tonante** — Impulso verso l’alto di 265 px/s e in avanti di 65 px/s. Artigli attivi durante la salita. Una volta per fase aerea, poi caduta. Ripristina a terra o al respawn.
9. **Schianto elettrico** — Solleva entrambe le zampe e colpisci il suolo. Scarica simmetrica larga 80 px e alta 24 px, centrata ai piedi.
10. **Coda voltaica** — Salta indietro di 24 px e colpisci dietro con la coda elettrificata. Mantieni il verso iniziale.

## Meccanica individuale

Mostra due tacche nel HUD. A due cariche blocca Accumulo. Ogni speciale offensiva consuma una tacca al primo tick attivo anche se manca e ottiene +2 punti di danno e scintille più intense. Prima dei tick attivi una mossa interrotta non consuma nulla. Nessun bonus cumulativo. Azzera le tacche al respawn e al rematch.

## Animazioni e preparazione del PNG

Usa storm_fang.png come tavola di riferimento. Dieci righe da sei pose indicative, da sinistra a destra. Verifica trasparenza, contorni e allineamento. Alcuni effetti possono oltrepassare le celle. Isola ogni posa con ritagli controllati, conserva il sorgente e separa gli effetti dove possibile. Se una posa è contaminata, segnalala e usa la posa pulita più vicina. Non contare le ripetizioni come disegni nuovi.

Prepara strisce PNG trasparenti con nome uguale all’ID. Usa canvas uniforme iniziando da 192×128, ampliandolo se necessario. Mantieni le proporzioni, ancora il bacino rispetto alla linea dei piedi e usa filtro nearest. Specchia anche offset e hitbox. Il movimento fisico è gestito da CharacterBody2D. Evita di sommare lo spostamento del disegno a quello fisico.

Per ogni attacco distribuisci le pose disponibili sulle tre fasi di AnimatedSprite2D e SpriteFrames. Verifica visivamente il momento dell’impatto. Congela anche l’animazione durante hitstop. Gli eventi di gioco seguono i tick fisici. Obiettivo di produzione per gli attacchi di Storm Fang pari a 124 pose.

Pianifica anche idle 8, walk 8, run 8, jump 6, fall 4, landing 6, hurt 4, stun 4, block 6, knockback 6, recovery 6, victory 10 e defeat 10. Sono 86 pose ulteriori da produrre. Usa fallback espliciti per quelle assenti. Non aggiungere una meccanica di parata se manca nel progetto.

## File e integrazione

- assets/creatures/storm_fang/ per le strisce PNG.
- assets/creatures/storm_fang/effects/ per charge_spark, lightning_trail, claw_arc, ground_bolt, tail_arc.
- resources/creatures/storm_fang.tres per statistiche e riferimenti.
- resources/attacks/storm_fang/ per dieci Resource indipendenti, una per ID.

Riusa le classi e la macchina a stati esistenti. Mantieni lo stato runtime per singola istanza. Con Area2D separa hurtbox corporee e hitbox offensive. Registra i bersagli per attivazione, con un solo impatto anche se più aree si sovrappongono. Disattiva le aree su interruzione, fine mossa o KO. Azzera gli effetti transitori e i cooldown al respawn. Mostra nel debug stato, verso, tick, hitbox, hurtbox, velocità, percentuale, cooldown e risorse individuali.

## Verifica e consegna

1. Avvia il progetto e controlla risorse, scene e parser. Prova tutte le mosse nei due versi, a terra e in aria, inclusi i casi vietati.
2. Verifica primo e ultimo tick attivo, colpo singolo, interruzione, cooldown, recupero verticale e lancio a 0% e 100%.
3. Prova due istanze dello stesso personaggio con input e risorse indipendenti, poi una partita contro Dune Titan se disponibile. Controlla ring out, terza vita, vittoria e rematch.
4. Riporta file modificati, comandi di avvio, test superati, verifiche non eseguibili e pose mancanti per riga. Distingui sempre i risultati osservati da quelli attesi.
