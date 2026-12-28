# Regole di combattimento · proposta iniziale

## Partita locale

480×270 px, fisica a 60 Hz. In rules.json ground indica bordo sinistro, quota del piano e bordo destro. Valori suggeriti 53, 203, 427 per una scena come quella mostrata. Superficie attraversabile dal basso per il rientro. Nessun muro laterale. Usa il centro del corpo per rilevare l’uscita oltre uno dei quattro limiti del rettangolo esterno. Mostra una freccia quando il centro lascia lo schermo ma resta in gioco.

Tre vite, 0% iniziale. Cronometro crescente, nessuna scadenza di default. Una perdita per uscita, poi blocca i contatti e cancella le entità del giocatore eliminato e gli effetti sul bersaglio eliminato. Dopo 90 tick ritorna allo spawn a 0%, con 90 tick di protezione terminata al primo attacco. Ripristina salti, risorse iniziali, cooldown e stati. Risolvi tutte le eliminazioni dello stesso tick prima della vittoria. Ultima vita simultanea persa da entrambi significa pareggio. Pausa congela tutto. Rivincita ricrea lo stato, mantenendo le scelte.

## Comandi

P1 WASD, J normale, K speciale, L salto. P2 frecce, 1 normale, 2 speciale, 3 salto. Le lettere A e B nelle schede sono azioni logiche. Su non salta. Preserva le mappature personalizzate. Controller con device distinti, zona morta 0,25 e rimappatura. In selezione consenti entrambi sullo stesso personaggio con indicatore P1/P2 e contorni diversi.

Un tocco orizzontale avvia il passo, doppio tocco entro 12 tick o stick oltre 0,8 avvia la corsa. Usa accelerazione e decelerazione in px/s², velocità e impulsi in px/s. Controllo aereo come fattore di accelerazione. Il salto da terra è incluso nel numero massimo. Camminare oltre il bordo consuma il salto a terra. Ripristina al contatto effettivo col piano dopo una fase aerea.

In stato libero guarda l’avversario. Mantieni il verso durante l’attacco. Leggi il verso prima dell’aggiornamento automatico e salva la direzione con la pressione. Se verticale e orizzontale coesistono prevale la verticale. Opposti sullo stesso asse si annullano. A parità di tick prova speciale, normale, salto ed esegui il primo valido. Buffer massimo 4 tick per un comando durante recupero. Non accodare mosse senza risorse. B su sempre disponibile una volta per fase aerea, anche se iniziato da terra. Nessun ripristino sul tick di partenza. Dopo l’impulso applica gravità e passa a caduta a fine recupero se ancora in aria.

## Architettura

MatchManager coordina due Fighter basati su CharacterBody2D. Un InputRouter per postazione, un controller per gli stati, Area2D per hurtbox e hitbox, AnimatedSprite2D per la presentazione. Separare collisione col piano e sensori offensivi. Risorse condivise in sola lettura, stato di esecuzione per istanza. Genera identificatori di attivazione univoci per giocatore, vita e progressivo.

Tieni in data/roster.json i valori di partenza. In GDScript carica con FileAccess e JSON.parse_string, verifica tipi e converti i contatori a int. Importa una volta in Resource tipizzate, oppure includi espressamente i JSON nell’export se letti a runtime. Il campo behavior specifica logica da programmare. Collega ogni coppia fighter_id/move_id a una funzione o componente testabile. Evita un unico script con 140 rami. Riusa spostamento, proiettile, campo, presa, carica, reazione e trasformazione. Il file godot/CombatMath.gd è un esempio puro senza dipendenze di scena.

Tick di mossa da zero. Con avvio S, attività A e recupero R, il contatto è valido da S incluso a S+A escluso. Termina a S+A+R. Risorse e cooldown scattano al primo tick attivo salvo spesa esplicitamente a contatto. Blocca se CD positivo. Congela i timer di gioco durante pausa e hitstop. Un’interruzione disattiva subito le aree, annulla gli spostamenti rimanenti e non rimborsa spese già effettuate. Attacchi aerei che atterrano conservano il recupero. Evita una seconda penalità di atterraggio.

## Contatto e lancio

Usa il perno ai piedi e le dimensioni w,h di hurtbox_wh. Per i prototipi orientati a destra, usa rettangoli con centro e dimensione in px. Specchia la x verso sinistra. Le forme e le distanze della singola mossa prevalgono.

| Direzione | Centro | Dimensione |
|---|---|---|
| Neutra | (w/2 + 5, −h/2) | 22 × 16 |
| Avanti | (w/2 + 10, −h/2) | 32 × 20 |
| Su | (6, −h − 4) | 30 × 24 |
| Giù | (w/2, −6) | 36 × 12 |
| Dietro | (−w/2 − 8, −h/2) | 30 × 18 |

Crea proiettili alla bocca, diametro predefinito 14 px e velocità costante. Cancellali a impatto, timeout o uscita. Verifica anche il contatto sui tick singoli con query fisica puntuale o sweep. Non affidarti solo a eventi ritardati di Area2D. Campi simmetrici lanciano verso l’esterno col verso relativo alla posizione del bersaglio. Un colpo dietro con angolo maggiore di 90° è già orientato indietro.

Raccogli i contatti prima di mutare gli stati. Ordine di risoluzione proposto
1. Ignora bersagli protetti e contatti già registrati per quella attivazione.
2. Applica riflessioni e contromosse valide. Due prese simultanee si annullano. Un colpo diretto simultaneo interrompe una presa prima dell’aggancio.
3. Ammetti scambi simultanei di colpi diretti. Una sola applicazione per bersaglio e attivazione. Mine e marchi ritardati usano un nuovo ID. Se più fonti diverse colpiscono nello stesso tick somma i danni e usa solo il lancio più forte.
4. Applica bonus, difesa, poi aggiorna la percentuale P senza arrotondare internamente. Per danno effettivo D positivo la velocità proposta è min(720, (92 + 6D + 1,85P) × KB × √(100/peso)). In Godot usa (verso × cos θ, −sin θ) con θ in radianti. Il normale scorrimento e il limite di caduta non devono troncare l’impulso. Durante hitstun applica gravità e smorza vx di 0,99 per tick. Per colpo a terra diretto verso il basso ferma la componente verticale sul piano.
5. Hitstop globale di 3 tick per contatto dannoso, poi hitstun di round(velocità/13) limitato a 7–48 tick. A danno zero niente lancio e niente hitstop. Il ruggito ha lo stordimento esplicito della scheda. Riduci il controllo durante lo stordimento a zero, poi torna allo stato compatibile con il suolo.

## Modalità Rabbia facoltativa

Disattivata di default. Se attiva, al primo attraversamento del 100% in una vita applica per 360 tick il solo effetto della scheda e mostra un indicatore con tempo residuo. Un bonus istantaneo avviene una sola volta. Non sommare modificatori generici. Salva il profilo base separatamente, verifica il reset al KO. La Frenesia di Savage Rex è indipendente.
