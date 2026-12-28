# Beast Clash · Rage e prova Tigrex

## Prova immediata

Apri Beast_Clash_Rage.html offline. Tigrex è P1, Diablos P2. «Carica + giro» ripete la sequenza. Cambia il selettore Tigrex per confrontare la stessa prova a 80% e 100%. Prova anche Urlo devastante, Lancio di pietre e la serie di tre normali dal laboratorio. Per tornare al duello premi Ricomincia. La casella «Velocità ×½» è il rallentatore globale di analisi. Lasciala vuota per il confronto.

«Prova Rage P1» e «Prova Rage P2» riavviano la partita portando il personaggio a 74 PV. Seleziona un altro mostro per cambiare inquadratura. Per provare l'attivazione in un vero scambio premi Ravvicinata e attacca. I comandi per i due giocatori sono sotto l'arena. Cambiare profilo, Rage, combattenti o arena riavvia la partita o la prova.

## Richiesta per Claude Code

Integra nel progetto Godot 4 di Beast Clash la Rage automatica e i tempi di prova di Tigrex. Il progetto nella cartella Godot è una beta indipendente a tre combattenti che mostra la soluzione. Confronta gli script con quelli del progetto principale e porta solo le modifiche necessarie. Conserva la selezione a 13 mostri, l'ordine, i ritratti, le arene, le assegnazioni di input e i salvataggi del progetto principale. Mantieni le modifiche locali e i nomi degli ID. Nel gioco finale attiva la Rage per impostazione predefinita. Metti i comandi che forzano i PV solo nel laboratorio.

### Regole da integrare

1. Aggiungi per ogni combattente uno stato di utilizzo per round e un contatore in tick. A fine tick risolvi danni simultanei, proiettili, veleno e KO. Se il round è ancora in corso, attiva con PV positivi strettamente inferiori al 50% dei PV massimi e utilizzo ancora disponibile. La condizione di riferimento è 0 < PV < PV_massimi × 0,5. Con 150 PV, 75 è ancora fuori soglia. Se entrambi entrano in Rage insieme, riproduci una sola scena con due soggetti. Resetta a ogni round, compreso il pareggio.
2. Usa un contatore separato a 60 Hz per il primo piano. Vedi Duel.gd, _update_rage e l'inizio di step. Per 54 tick congela tutta la simulazione, compresi colpi attivi, spostamenti, stordimento, ricariche, invulnerabilità, proiettili e hitstop. Mantieni il rendering e il suono. Scarta i nuovi impulsi d'attacco durante la scena. Conserva la coda già registrata e rileggi gli assi alla ripresa. La pausa manuale sospende anche il primo piano.
3. In Play.gd, _draw_cut mostra come ingrandire il personaggio sullo sfondo fermo, usare le sue pose, emettere un ruggito al tick 13 e tornare alla situazione precedente. La scena non infligge danni e non consuma il ruggito speciale. Non cambiare coordinate fisiche o stato della mossa. Evita di azzerare la velocità globale del motore. I tre mostri usano il suono esistente con intonazione diversa e pose dei propri atlas. Per estendere il sistema agli altri mostri, mappa le loro pose di ruggito o vittoria e i rispettivi suoni prima di accedere alla tabella. Non usare indici dei tre atlas per un altro personaggio. Se una clip è assente usa il suo idle come ripiego.
4. Applica 360 tick di combattimento effettivo dopo la scena. La barra e i secondi rimasti devono essere visibili anche in caso di veleno. Conserva i bonus specifici. Tigrex passa da 42 a 48 px di raggio nella rotazione. La Frenesia a 70 PV resta una passiva distinta. Diablos infligge +2 nelle due riemersioni. Rathalos dispone di 15 tick di planata aggiuntivi totali, consumabili dopo la riserva normale e persi allo scadere. Non aggiungere un moltiplicatore universale di danno.
5. Il profilo di prova è in Godot/bc_beta/savage_rex. Usa insieme fighter.json, clips.json e frames.tres. Il confronto usa fighter_100.json e clips_100.json e gli stessi indici delle pose. La beta legge le durate dai JSON e seleziona manualmente il frame. Se nel progetto principale usi AnimatedSprite2D in riproduzione automatica, usa le durate del profilo scelto una sola volta. Non applicare un secondo fattore 0,8.
6. Il tempo dei 13 attacchi, incluse combo e picchiata, cresce di circa il 25%. A 60 Hz arrotonda i confini cumulativi per evitare deriva. Sincronizza preparazione, intervallo attivo, recupero, effetti e comparsa delle pietre. Dividi lo spostamento totale per la nuova durata attiva mantenendo le distanze. Le animazioni di attesa, passo, corsa, vittoria e KO sono più lente. La velocità fisica della corsa, la gravità, la carica tenuta, la schivata e gli stati reattivi restano invariati. Lascia gli altri combattenti ai loro tempi originali.
7. Prova entrambe le versioni e riporta file modificati e risultati. Controlla in particolare se il morso si legge meglio e se la carica lascia ancora il tempo giusto per la rotazione. Il file Tigrex_Tempi.csv contiene la tripla preparazione/attività/recupero in tick e la durata in secondi a vuoto, prima dei modificatori.

## Progetto di prova Godot 4

Importa Godot/project.godot come progetto separato. Avvia la scena principale. F1 e F2 cambiano personaggio. F e B provano la Rage di P1 e P2. Y alterna il profilo di Tigrex, G attiva o disattiva la regola e C avvicina. R ricomincia, P mette in pausa, Invio prosegue dopo il KO. Per l'esportazione includi i file *.json nelle risorse. Dal percorso Godot, dopo l'importazione, il controllo automatico è `godot --headless --path . --script res://bc_beta/Test.gd`. Il motore Godot non era disponibile durante la preparazione.

## Verifiche web

Dalla radice del pacchetto esegui `node Web/build.cjs` per ricostruire il file HTML. Usa `node QA/assets.cjs`, `node QA/test.cjs` e `node QA/rage.cjs` per i controlli del motore. Il controllo `node QA/lab.cjs` usa Node con @napi-rs/canvas e una simulazione del DOM. Il file HTML già incluso è autonomo e funziona senza Node.
