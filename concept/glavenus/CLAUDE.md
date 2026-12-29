# Beast Clash · Glavenus V3

Integra questa revisione grafica nel combattente esistente `inferno_blade` (alias `glav`). Mantieni lo stesso ID, lo slot nel roster, le statistiche, gli input e le regole del progetto. Prima di copiare file confronta i percorsi e il formato delle risorse con il ramo attuale.

## Modello e icona

Ogni volta che sostituisci lo sprite completo, aggiorna insieme il modello di base, le animazioni e l’icona in tutte le schermate. Controlla in particolare selezione, HUD, scheda del mostro e schermata di vittoria.

1. Usa `Modello/inferno_blade.png` per il modello standard e `Modello/inferno_blade_grande.png` per quello grande. Se il progetto usa `modelli_base/{standard,grande}/`, in entrambe le cartelle il file di destinazione si chiama `inferno_blade.png`. Entrambi i PNG misurano 192 × 128.
2. Aggiorna `bc_beta/icons/inferno_blade.png` con `Modello/icona_84.png`. Se la scena usa `bc_portraits/Portraits.gd`, leggi ORDER e CELLS e sostituisci la sola cella di inferno_blade in atlas_28.png e atlas_84.png con le icone corrispondenti. Nella griglia di riferimento la cella è (1, 1), con indici da zero. Svuota anche i pixel trasparenti nella cella. Lascia intatti gli altri ritratti. Sono incluse anche le taglie 36 e 256.
3. Copia la cartella `Godot/bc_beta/inferno_blade/` sotto `res://bc_beta/inferno_blade/`. Se il ramo contiene già risorse con lo stesso nome, confrontale e preserva eventuali modifiche di gameplay. Associa il nuovo idle anche alle anteprime. Escludi per questo combattente i vecchi riferimenti static_pose e idle_set dove prendono la precedenza sul nuovo modello.
4. Usa `Sorgenti/master.png` come riferimento per la silhouette e per il ritratto. Il cranio è allungato con becco adunco, le placche blu coprono collo e dorso. La parte che cambia colore è la lama.

## Animazione

- I file frames.tres, frames_1.tres, frames_2.tres sono risorse SpriteFrames per Acciaio, Brace e Fiamma. Abbina fx.tres, fx_1.tres, fx_2.tres sopra il corpo. Applica la stessa posizione, scala e direzione ai due strati. Filtro nearest, niente mipmap. Con sprite centrato e origine ai piedi usa offset (0, -41). Il perno della cella è (96, 105).
- Ogni atlas contiene 16 colonne per 27 righe, con 417 celle usate, indici da 0 a 416. I 25 disegni di base vengono riutilizzati nelle 25 clip, comprese 13 mosse. Per un lettore manuale ogni coppia in clips.json indica [indice globale, durata in tick]. Usa un unico orologio a 60 Hz per corpo, effetti e fasi della mossa. I tempi della V2 includono già il fattore 0,8. Quando cambia Tempra conserva clip e tick corrente.
- Se il codice usa normal_back o special_back, collegali a normal_backward e special_backward. Per hurt e victory usa hit e win. Lo spostamento del combattente resta nella fisica del gioco.
- In anchors.json, edge e root indicano punta e base della lama rispetto al perno con Y verso il basso. body_boxes e hit_shape sono rettangoli [sinistra, destra, basso, alto] con quota positiva verso l’alto. Le aree del corpo sono indicative. Verifica gli ingombri nel gioco prima di applicare variazioni alle collisioni. Non dedurre il danno dalla scia luminosa.

## Tempra e verifica

Confronta fighter.json con la logica esistente. Mantieni i 158 PV. B neutro aumenta la Tempra di 1 al primo tick attivo fino a 2. Una speciale offensiva fissa il bonus all’attivazione (+0, +1, +3). A livello 2 consuma una tacca anche a vuoto, mantenendo colore ed effetti del livello 2 fino alla fine della fase attiva. Dopo 300 tick senza variazioni si perde un livello e il timer riparte. La Rage sospende il raffreddamento naturale ma lascia attivo il consumo.

Prova due Affilature e due Fendenti incendiari consecutivi. I due colpi devono infliggere 16 e 14 PV. Verifica da entrambi i lati il contatto fra denti e lama, la Ghigliottina a terra, la traiettoria in aria e l’allineamento dei ritratti. Controlla che il vecchio modello non ricompaia al termine degli attacchi.

## Rigenerazione facoltativa

I file per Godot sono già esportati. Per ricostruirli in una copia del pacchetto entra in Sorgenti e usa Node.js 24 con pngjs 7 e sharp 0.35.6. Esegui `npm install --no-save pngjs@7 sharp@0.35.6` e poi `node build.cjs`. Lo script rigenera atlas, risorse, metadati, modelli e icone e scrive una tavola review.png due livelli sopra Sorgenti. Conserva i sorgenti fuori dalla cartella res:// per evitare importazioni superflue.
