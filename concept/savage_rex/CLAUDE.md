# Beast Clash · Integrazione di savage_rex

Integra questo combattente nella modalità Classic del gioco aperto. Mantieni l’ID savage_rex, l’alias Savage Rex, la selezione, i due giocatori locali e i salvataggi. Conserva le modifiche locali e le risorse degli altri tredici. Procedi con l’implementazione e verifica il risultato. Non cambiare la scena iniziale del gioco.

## 1. Individua il gioco e importa le risorse

- Trova il project.godot principale e il caricatore dei combattenti. Godot/project.godot del pacchetto è un progetto autonomo con due esemplari dello stesso personaggio. Evita di annidarlo nel progetto principale.
- Copia atlas.png, SavageRex.tres, clips.json, roar.wav e fighter.json da Godot/savage_rex a res://savage_rex/. Se il progetto adotta un altro percorso, aggiorna il riferimento esterno nel .tres e in ogni preload. Evita doppioni. Per JSON letti a runtime configura i filtri di esportazione e verifica la build.
- In Godot 4 usa filtro nearest, niente mipmap, compressione lossless. Le celle sono 192×128, otto colonne per sette righe, rivolte a destra. Piedi a (96,105). Con AnimatedSprite2D centrato imposta offset (0,-41) e flip_h quando guarda a sinistra. Il corpo fisico misura 50×34 a partire dai piedi. Ali e coda non estendono il corpo. Non ritagliare i margini.
- SavageRex.tres ha 24 clip. clips.json usa coppie [indice della cella, durata in tick]. I tempi sono a 60 Hz. In caso di fermo immagine arresta anche il tempo della clip. Puoi usare la funzione _texture di Play.gd per il campionamento manuale. Un frame di animazione non equivale necessariamente a un tick. Per il recupero extra e le varianti con durata diversa mantieni l’ultimo disegno fino al termine dello stato. Verifica camminata all’indietro, corsa in avanti e atterraggio.
- Aggiorna solo la voce savage_rex nel roster. Conserva i campi locali che il modulo non conosce. Nei dati, moves comprende i cinque normali e le cinque speciali, tech contiene chain_2, chain_3 e air_down. Incrocia gli ID. Elimina dal set attivo la vecchia inversione e lo scalcio. Aggiorna anche i testi della selezione e dell’elenco comandi. rules.json descrive il contesto della prova. Rispetta le opzioni e le regole globali del progetto completo.

## 2. Integra gli stati

Duel.gd e Play.gd sono una simulazione autonoma e un visualizzatore di riferimento. Porta i comportamenti nel sistema esistente con un solo aggiornamento fisico. Evita di sostituire il sistema comune con la simulazione a due personaggi identici. Usa la InputMap vera, i due dispositivi, lo stato della partita e i relativi limiti di arena. Le scorciatoie F, C, T e G sono riservate alla prova.

- Risolvi la direzione rispetto al verso iniziale della mossa. Priorità verticale. Da libero controlla schivata valida, speciale, normale e salto. Usa pressioni distinte e filtra l’autorepeat. Le mosse T richiedono terra, A aria, TA entrambe.
- Per i normali usa le finestre di Classic. Un solo seguito in memoria, anche durante l’hitstop. Richiedi il contatto riuscito, massimo 8 tick dopo il primo impatto. Primo e secondo colpo tengono vicino il rivale per 18 tick di stordimento. Se il giocatore interrompe la serie, lascia al difensore almeno 4 tick liberi prima di una nuova catena. Avanti + A a terra rilascia la spallata entro 36 tick, con bonus lineare tra 8 e 36 tick fino a +50% danno e +6 tick di recupero. A terra ↓A scivola, in aria attiva air_down. La codata copre entrambi i lati fino a 24 px d’altezza.
- B avvia l’urlo. Al primo tick attivo esegui una sola volta l’effetto sonoro roar.wav e la propagazione visiva. Il test di collisione è la distanza minima fra rettangolo bersaglio e centro (0,-24), raggio 48 px. Un solo impatto per attivazione, anche se il bersaglio è dietro. I cerchi più grandi sono solo grafica.
- ←B genera tre pietre al tick 16, dal punto (31 × verso, -16) relativo ai piedi. Leggi le tre velocità in fighter.json, sezione rocks. Nella simulazione h e vy positive sono verso l’alto. In coordinate Godot inverti la componente verticale una sola volta. Gravità 490 px/s², raggio 6, scadenza 65 tick. Distruggi ogni pietra al suolo, ai bordi e a fine round. Raggruppa i tre proiettili per lancio. Al primo colpo valido rimuovi l’intero gruppo nel duello, senza danni aggiuntivi della zampa. Rispetta schivata, contromosse e riflessione già presenti. Un riflesso cambia proprietario senza duplicare il danno. Se la preparazione viene interrotta prima del tick attivo non generare proiettili.
- →B avanza fino a 96 px in 14 tick attivi. Arresta la traslazione al primo impatto o al muro, conserva il recupero. Solo dopo un colpo riuscito accetta ↓B per 8 tick, incluso l’input durante l’hitstop. Se la rotazione è disponibile, avanza di 16 px con i normali limiti di collisione e avviala dall’inizio. Nessun seguito automatico. Non consumare la seconda ricarica prima del suo primo tick attivo.
- ↑B fa balzare con velocità iniziale 248 px/s verso l’alto e spostamento in avanti a 94 px/s durante i 7 tick attivi. Una volta per fase aerea. Ripristina al vero atterraggio. Interrompi le aree offensive aeree alla ricaduta senza annullare il recupero.
- ↓B è un giro singolo a raggio 42 px, centro (0,-17). Aggiungi 6 px in Rage. La spinta delle mosse circolari e della coda esce dal corpo verso il lato del bersaglio.
- Frenesia permanente nel round da 70 PV residui in giù. Corsa ×1,12 e Carica da 16 PV. In Frenesia soltanto, la Carica mancata recupera in 28 tick. Quella a segno recupera in 22. Rage è separata e opzionale, una sola volta dopo 100 PV persi per 360 tick. Azzera entrambi gli stati, le code di input, gli effetti e le ricariche al nuovo round. Nessuna guardia, presa o parata perfetta nuova.

## 3. Prove e consegna

Dalla cartella estratta, adatta il nome dell’eseguibile di Godot all’installazione locale.

```sh
node QA/test.cjs
node QA/verify.cjs
godot --headless --path Godot --import
godot --headless --path Godot --script res://savage_rex/Test.gd
godot --path Godot
```

Dopo l’integrazione esegui anche i test del progetto principale. Controlla che l’import delle texture e dell’audio non dia errori. Confronta il risultato con Prova_Tigrex.html. Esegui le prove seguenti sui due lati, al centro e al muro.

1. A 58 px tra i perni premi A ai tick 0, 6 e 14. Attesi 17 PV senza bonus. Prova il finale alto da 19 PV, il basso da 17 PV e la pressione mantenuta senza ripetizione.
2. A 120 px lancia →B al tick 0 e ↓B al tick 21. Attesi 25 PV, oppure 27 in Frenesia. Senza contatto iniziale il seguito non parte. Controlla muro, avversario in salto e rotazione già in ricarica.
3. A 180 px lancia ←B contro un avversario fermo. Attesi 9 PV, anche se più pietre lo intersecano. Verifica l’interruzione al tick 15, lo scambio simultaneo, la schivata e la riflessione di gale_crown nel gioco completo.
4. Urlo a distanza ravvicinata e fuori raggio. Una sola onda dannosa e un solo suono. Controlla ricariche, salto, schivata, doppio KO, rivincita, sprite specchiati e fronte corretto dopo il salto oltre l’avversario.
5. Concludi riportando file modificati, comandi di avvio, risultati effettivi dei test, errori residui e modifiche ai dati necessarie nel progetto reale.
