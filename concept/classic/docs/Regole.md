# Beast Clash · Classic

## Round e comandi

### G01 · Duello locale a vita

1 contro 1, 150 PV ciascuno, vince chi conquista 2 round. Nessun limite di tempo nella prova. Non si può cadere o essere eliminati per distanza. La vita scende col danno. A zero PV finisce il round.

### G02 · Fine round

Risolvi tutti i colpi simultanei prima di assegnare il punto. Un doppio KO fa ripetere il round senza punti. Nel round successivo ripristina vita, risorse, salti, ricariche e stati. Elimina dal campo trappole, pozze ed effetti. Nessun respawn durante il round.

### G03 · Comandi

P1 si muove con WASD, J normale, K speciale, L salto, Maiusc sinistro schivata. P2 usa frecce, 1 normale, 2 speciale, 3 salto, Maiusc destro schivata. A e B indicano le azioni logiche. Su non fa saltare. Mantieni pad e rimappature. Nella demo di prova B è riservato.

### G04 · Direzioni

Guarda il rivale in stato libero. Blocca il verso per la durata di una mossa. → indica avanti, ← indietro. In diagonale prevale la verticale. Due direzioni opposte si annullano. Da libero la priorità è schivata, speciale, normale, salto.

### G05 · Mobilità

Due salti compreso quello da terra. Torni sullo stesso piano dopo il salto. B↑ diventa una risalita offensiva utilizzabile una volta per fase aerea. Un vero atterraggio la ripristina. Un colpo aereo già iniziato conserva il recupero a terra.

### G06 · Arena chiusa

Pavimento continuo e muri laterali invisibili. Il centro resta fra metà larghezza del corpo e larghezza arena meno quella metà. A contatto con un muro si annulla la velocità diretta fuori. Vale anche per prese, scavi e scatti. Niente rimbalzo automatico. Telecamera condivisa. Piano y=203. Ampiezze 374, 640 e 800 px.

### G07 · Scenari

Cascate di Giada, Dune dei Giganti, Caldera Cremisi, Fiordo delle Aurore, Santuario dei Ciliegi, Grotta di Ametista e Baia delle Zanne. Particelle e movimento dello sfondo si possono disattivare. Niente danni ambientali. La baia ha un ciclo di 12 s con barche, gabbiani, pesci e riflessi.

### G08 · Difese individuali

Nessuna guardia, parata perfetta o presa universale. Il contrattacco resta a Nargacuga, le prese a Rajang e la riflessione dei proiettili a Kushala Daora. La schivata è un’opzione comune disattivabile.

## Come leggere un colpo

### G09 · Tempi e condizioni

1 secondo = 60 tick di simulazione. La terna indica avvio, attività e recupero. Con 5/3/10 il colpo parte al tick 5, tocca nei tick 5–7 e termina al 18. CD è la ricarica in tick dal primo istante attivo. CD 0 non annulla il recupero. Terra o Aria indicano un vincolo. Entrambi consente tutte e due le posizioni.

### G10 · Spesa e interruzione

La spesa e la ricarica partono al primo tick attivo, salvo requisiti a contatto. Se mancano risorse la mossa vincolata non parte. Un’interruzione cancella le aree offensive e lo spostamento residuo, senza rimborso. Atterrare conserva il recupero già previsto, senza una seconda penalità. Pausa e blocco d’impatto fermano i timer.

### G11 · Danni e spinta

Ogni punto di danno toglie 1 PV prima di eventuali difese. Nessun accumulo di percentuale o lancio crescente. Angolo 0° avanti, 90° in alto, 180° indietro. La spinta ha un limite fisso e non può causare un KO al muro.

### G12 · Colpi simultanei

Ignora bersagli protetti e impatti già contati. Risolvi prima riflessi e contromosse. Due prese si annullano. Un colpo diretto simultaneo interrompe una presa prima dell’aggancio. Due colpi diretti possono scambiarsi. Un impatto per attivazione e bersaglio. Mine e marchi hanno un nuovo impatto. Fonti diverse sommano danni ma applicano solo il lancio più forte.

### G13 · Spinta controllata

Per i colpi normali fuori catena usa una velocità iniziale di (90 + 5 × danno effettivo) × KB × √(100 / peso), al massimo 250 px/s. La componente orizzontale si smorza di un fattore 0,85 per tick. La spinta verticale si applica ai lanci alti e ai bersagli in aria.

### G14 · Impatto

3 tick di fermo immagine per un colpo dannoso. I primi due colpi della catena trattengono a distanza ravvicinata e stordiscono per 18 tick. Per gli altri colpi usa 8 + metà del danno effettivo arrotondata, con massimo 22 tick. I colpi senza danno conservano solo gli effetti espliciti.

### G15 · Zone di contatto

Il perno è ai piedi. Con corpo largo w e alto h, le aree base verso destra sono neutra 22×16 a (w/2+5, −h/2), avanti 32×20 a (w/2+10, −h/2), alta 30×24 a (6, −h−4), bassa 36×12 a (w/2, −6), dietro 30×18 a (−w/2−8, −h/2). Specchia x a sinistra. Le forme delle singole mosse hanno precedenza.

### G16 · Proiettili ed effetti

Un proiettile standard parte dalla bocca, ha diametro 14 px e velocità costante. Sparisce a impatto, scadenza o uscita. Il contatto vale anche per un solo tick attivo. Se una mossa da 0 PV crea un effetto, leggi la descrizione per danni ritardati o risorse.

## Rage e idee in sospeso

### G17 · Rage facoltativa

Spenta nella prova. Se attivata nel gioco completo, scatta dopo 100 PV persi nel round per 6 s, una sola volta. Reset a inizio round. L’effetto di ogni mostro rimane quello della scheda. La Frenesia di Tigrex resta indipendente.

### G18 · Variante da confrontare

Proposta successiva, ancora da scegliere. Stessa soglia e una volta per round, ma per 12 s, con +10% ai danni, +5% alla velocità di movimento e bonus unico. Nessuna invulnerabilità. Ruggito, particelle e vibrazione all’attivazione senza bloccare la partita. Resta da decidere se sommare speciali potenziate e bonus generali.

### G19 · Trasformazioni

Ogni scheda distingue il bonus originale dall’aspetto ipotizzato. Per alcuni mostri abbiamo discusso una speciale diversa in Rage. Dove manca una proposta specifica lo indico esplicitamente. Le trasformazioni estetiche non modificano da sole portate o collisioni.

### R01 · Rathalos · Veleno da valutare

Artigli in affondo applicherebbe veleno per 3 s e Carica volante per 5 s. Danno di 1 punto al secondo, senza lancio, stordimento o cumulo. Va deciso se un nuovo colpo rinnova il tempo. Era un’idea aggiuntiva per gli artigli, indipendente dalla Rage.

### R02 · Rathalos · Cinque speciali in Rage

B emetterebbe tre palle di fuoco. B→ aggiungerebbe artigli incendiari e scia, B↑ un’esplosione al decollo, B↓ un cono più ampio e B← una zona di fuoco temporanea sul terreno. Danni, ampiezza, durata e numero di impatti non sono fissati.

### R03 · Rathalos · Catena nuova

Premi tre volte il normale per Morso, Unghiata e Colpo d’ala. Al terzo comando puoi deviare verso Ala ascendente o Spazzata bassa. Il veleno resta da valutare.

### G20 · Animazioni

Idle aggiornati a 16 fotogrammi. Le sequenze grafiche per i due colpi successivi, la carica, la schivata e gli aerei bassi sono da produrre. In prova si usano pose, effetti di impatto e indicatori di stato. Nessuna animazione di blocco obbligatoria.

### G21 · Verifica consigliata

Prova vicino a entrambi i muri. Verifica A ripetuto e tenuto, colpi a vuoto, cariche interrotte, attacchi in aria, schivata attiva e spenta, chiusura del round per PV e doppio KO. Scambia i giocatori.

## Combo, carica e schivata

### C01 · Tre pressioni distinte

A neutro a terra apre la serie. Ripremi A per il secondo colpo e una terza volta per il finale. Ogni pressione può accodare un solo seguito. Tenere A fermo non ripete gli attacchi. Un colpo a vuoto, un’interruzione o un cambio di stato spezzano la serie.

### C02 · Finestra e finale

Puoi anticipare la pressione durante l’avvio del colpo in corso o inserirla entro 8 tick dal primo contatto riuscito, fermo immagine escluso. Il seguito parte dopo il contatto. A, A, A conclude in avanti. A, A, ↑A lancia in alto. A, A, ↓A chiude basso. Il terzo colpo termina sempre la serie. Se non concateni, il recupero dei primi due colpi dura almeno fino a 22 tick dal contatto. Il rivale torna libero 4 tick prima di un nuovo attacco da neutro.

### C03 · Carica a terra

Da libero tieni avanti + A. Rilascia prima di 8 tick per il colpo base. Da 8 a 36 tick il bonus cresce linearmente fino a +50% danno. Al tick 36 la mossa parte da sola. Il recupero aumenta fino a 6 tick. Nessuna armatura. Un colpo interrompe la preparazione. A neutro resta immediato.

### C04 · Attacchi aerei

Durante il salto usa A, avanti, alto o dietro + A per le mosse già compatibili. ↓A in aria attiva un colpo dedicato diretto verso il basso. Non sostituisce la mossa a terra né B↓. La catena a tre e la carica restano terrestri.

### C05 · Schivata sperimentale

Solo a terra e da libero. Maiusc più una direzione sposta di 42 px, senza direzione arretra. Durata 22 tick. Invulnerabilità ai colpi e ai proiettili dal tick 3 all’8 inclusi, contando da 0. Le prese restano valide. Ricarica 60 tick dall’inizio. Nessun attraversamento degli avversari.

### C06 · Limiti della prova

La demo 1 contro 1 isola i normali, i salti, le catene, la carica, la schivata e i round. Tutte le schede mantengono le speciali e le passive per l’integrazione nel gioco completo. I valori sono iniziali e modificabili.