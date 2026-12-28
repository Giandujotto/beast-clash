# Incarico per Claude Code · Pyrax
 
Leggi prima CORREZIONE.md. Per un aggiornamento applica solo le modifiche indicate lì.

Integra esclusivamente la nuova grafica di Pyrax nel progetto Godot 4 già presente. Ember Wing e l’ID di riferimento ember_wing indicano lo stesso slot. Controlla prima i riferimenti in uso. Mantieni ID, nome visibile, statistiche, salvataggi e API esistenti. Non aggiungere un altro lottatore. Non toccare altri personaggi.

## Importazione reversibile

1. Controlla lo stato del progetto, i percorsi e l’eventuale differenza tra le mosse correnti e moves.md. Preserva le modifiche locali. Crea una scena di prova derivata dalla scena esistente. Conserva i vecchi riferimenti per consentire il ripristino.
2. Copia nella cartella res://Pyrax/ le directory sprites e effects, il ritratto, i due file Preview, Pyrax.tres e i JSON necessari. Se la cartella è già occupata scegli un percorso libero e aggiorna in modo coerente i prefissi res://Pyrax/ nel .tres e nella scena. Non copiare sorgenti, HTML e documentazione nel runtime. Per JSON caricati con FileAccess includili nel preset di export o converti i dati in Resource.
3. Importa PNG Lossless, Size Limit 0, mipmap disabilitate. Su AnimatedSprite2D imposta texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST. Usa nearest anche sul ritratto. Mantieni scala 1 e verifica a 480×270 con zoom intero. I bordi trasparenti sono voluti.
4. Apri Preview.tscn con F6. Frecce per le sequenze, spazio per ripetere e F per specchiare. Questa scena mostra il corpo senza shader, effetti o movimento fisico. Se il caricamento fallisce controlla cartella, maiuscole e reimportazione. In alternativa ricostruisci SpriteFrames dalle strisce secondo il contratto sotto.
5. Confronta la posa idle affiancata alla versione precedente. Collega il nuovo SpriteFrames solo alla scena di prova. Dopo i controlli cambia il riferimento grafico del personaggio esistente se non ci sono regressioni. Mantieni un modo semplice per tornare alla versione precedente.

## Contratto di animazione

Ogni PNG in sprites è una sola riga, senza interspazi. La cella i è Rect2(i*192,0,192,128). Con centered attivo, offset = Vector2(0,-41) colloca il perno (96,105) sull’origine del nodo posta ai piedi. Il bordo del terreno è tra le righe 104 e 105. Se l’origine dell’attore è altrove aggiungi un nodo solo visivo. Non scalare il CharacterBody2D. La coda e le ali possono sporgere dalla hurtbox.

In clips.json ogni chiave è un’animazione. durations[i] è il numero di tick per ogni posa a 60 Hz. La risorsa usa velocità 60 con durate relative uguali ai tick. Per t a partire da zero seleziona il primo frame la cui somma cumulativa supera t. Per gli attacchi comanda il frame dal timer di combattimento e sospendi l’avanzamento autonomo dello sprite. Non attivare due orologi. L’hitstop congela entrambi. Se la partita usa tempi diversi, rimappa ciascuna fase separatamente. phases indica il numero di pose di preparazione, attività e recupero, non il numero di tick.

I nomi delle sequenze sono quelli di clips.json. Mappa le azioni locali a questi ID. Se non esiste la parata lascia block accessibile solo nel test. Riusa fall per la planata se il progetto non dispone di una posa dedicata. Per orientare a sinistra usa flip_h sullo sprite e moltiplica solo la x delle coordinate locali dei punti di emissione per il verso. Evita un secondo specchiamento se il genitore lo applica già.

## Effetti separati

I frame in effects/ misurano 128×128, perno al centro (64,64). Nella posa i, sockets[i].mouth è già relativo ai piedi. Alla creazione del proiettile passa dal punto locale alla posizione globale una sola volta. Se il motore già gestisce VFX e proiettili sostituisci solo le texture. Evita doppi danni e doppie emissioni.

- special_neutral crea fireball.png al tick 14, indice grafico 6. Sei pose cicliche, due tick per posa. Traiettoria indipendente dal corpo a 200 px/s, 54 tick massimi. Elimina al primo contatto. La scintilla sulla bocca è già nel disegno.
- special_down mostra breath.png per gli otto tick da 11 a 18. Aggancia alla bocca, un frame per tick. La diagonale è già disegnata a 55° in basso, non ruotare di nuovo. Interrompi al contatto con il terreno.
- special_backward usa burst.png dalla bocca verso il davanti, a partire dal tick 8. I primi cinque frame coprono l’attività, l’ultimo è solo visivo. Lo scatto arretrato compete al motore.
- impact.png si riproduce solo su conferma del colpo, sei frame, un tick ciascuno, senza hitbox.

## Accettazione

Verifica 23 clip, 208 frame del corpo, quattro strisce VFX e il ritratto. Controlla che il primo e ultimo fotogramma siano interi. Prova i dieci input nei due versi a terra e in aria, inclusi i vincoli. Confronta perno, appoggio, silhouette, primo e ultimo tick attivo e hitbox in debug. Per normal_down osserva la rotazione della coda. Per normal_up verifica il bordo dell’ala. Per B su controlla che il salto fisico parta una volta sola. Durante B neutro il proiettile deve continuare dopo il recupero. Testa due giocatori con istanze separate, colpo interrotto, KO e rivincita.

Consegna un riepilogo di modifiche e prove osservate. Se mancano Godot o il progetto dichiara cosa resta da verificare. Non riscrivere il motore né procedere con gli altri set.
