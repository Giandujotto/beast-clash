# Beast Clash · Folgore

## Prova immediata

Apri Beast_Clash_Folgore.html offline. Scegli un'arena e premi Carica elettrica, Planata, Scavo o Carica + giro. Ciascun pulsante riavvia la prova e ripete una sequenza. Ricomincia torna al duello libero. Il laboratorio sotto il campo mostra le mosse dei due giocatori e permette di provarle singolarmente.

La beta comprende Zinogre, Diablos, Rathalos e Tigrex. I tempi rallentati sono già attivi per tutti e quattro. La casella «Velocità ×½» è una funzione di analisi aggiuntiva. Lasciala vuota per giudicare il ritmo.

| Azione | P1 | P2 |
|---|---|---|
| Direzioni | WASD | Frecce |
| Normale | J | 1 |
| Speciale | K | 2 |
| Salto e planata | L | 3 |
| Schivata | H | 0 |

## Zinogre · storm_fang

Usa K da fermo a terra per caricare la criniera. Quando la prima tacca è piena attendi la fine del recupero e della ricarica. Puoi premere K di nuovo dopo circa 1,2 s dal primo comando. Due tacche piene danno due usi potenziati. L'arco azzurro sulla zampa segnala la carica completa.

| Input P1 rivolto a destra | Azione | PV base | PV con energia |
|---|---|---:|---:|
| K | Accumulo | 0 | Aggiunge una tacca |
| D + K | Assalto voltaico | 11 | 13 |
| W + K | Balzo tonante | 9 | 11 |
| S + K | Schianto elettrico | 14 | 16 |
| A + K | Coda voltaica | 8 | 10 |

La direzione orizzontale si inverte dall'altro lato. Prova anche J, J, J sulla conferma dei colpi. La serie infligge 16 PV e conserva entrambe le tacche. Tieni premuto avanti e normale per caricare la zampata fisica. In salto usa giù e normale per la picchiata. Mosse.csv contiene i dati delle 52 azioni dei quattro lottatori. A indica normale, B speciale. I tempi sono espressi in tick a 60 Hz.

## Istruzioni per Claude Code

Integra le modifiche della beta Folgore nel progetto Godot 4 di Beast Clash. Confronta prima la scena di combattimento, i dati dei personaggi e il menu locali con il progetto di esempio in Godot/. Preserva il roster da 13 del menu, il suo ordine, le icone, i comandi e le modifiche locali. Il progetto allegato è una prova separata con i quattro lottatori pronti. Porta solo i file e i cambi necessari.

1. Porta storm_fang nella selezione giocabile usando il suo ID esistente. In Godot/bc_beta/storm_fang trovi atlas.png, frames.tres, clips.json e fighter.json. Le 56 celle sono 192 × 128 su otto colonne, con pivot al centro dei piedi (96,105). Le ultime 16 celle sono il ciclo di riposo. Usa filtro nearest senza mipmap. Registra spark.wav e le voci di rules.json relative a pose e punto di emissione del ruggito. Nella demo sono riutilizzati alcuni fotogrammi fra mosse e il ruggito già presente nella beta.
2. Porta la logica di Duel.gd e gli effetti di Play.gd. Ogni giocatore ha la propria riserva volt fra 0 e 2. Accumulo è a terra, interrompibile, privo di hitbox e bloccato a riserva piena. Accredita al primo tick attivo dopo 25 tick di avvio, 20 in Rage. La ricarica resta 45 tick dall'accredito. Ogni speciale offensiva con energia spende esattamente una tacca al primo tick attivo, anche a vuoto, con +2 danni. Se viene interrotta prima non spende nulla. Azzera al KO e all'inizio del round. Disegna le due tacche sotto i PV e gli archi sulla criniera. La Rage automatica sotto il 50% resta indipendente.
3. Per Diablos sostituisci l'atlante di combattimento dune_titan e controlla anche le risorse del menu. Se usi il vecchio sistema bc_idle/standard copia Fix_Idle/dune_titan.png e dune_titan.tres nella relativa cartella. Per altri percorsi adatta la riga ext_resource del .tres. Per i menu con immagine fissa usa dune_titan_base.png. Lo strip separato usa indici 0–15, l'atlante usa 40–55. Anche la cella 0 dell'atlante è corretta. La nuova animazione ha otto disegni di respirazione riprodotti in andata e ritorno. Entrambe le zampe poggiano sul terreno. Conserva le fauci aperte nei ruggiti.
4. Carica sotterranea entra in scavo al tick 4 ed esce al 40, con 64 pixel di movimento complessivo. Imboscata entra al 6 ed esce al 54 sul posto. L'area colpibile si riduce al terzo inferiore. Mantieni la scia e permetti ai colpi bassi di interrompere lo scavo. Controlla la separazione fra i corpi e i limiti dell'arena.
5. Rathalos plana tenendo premuto salto in discesa, con 84 tick di riserva base e velocità di caduta massima di 22 px/s mentre plana. La durata effettiva dipende dalla quota. Rilasciare il salto interrompe la planata. All'atterraggio ripristina la riserva base. In Rage ha una riserva aggiuntiva di 15 tick consumabile una sola volta entro la scadenza.
6. Applica lo stesso profilo di Tigrex a tutto il roster man mano che integri altri personaggi. Per i quattro inclusi i dati sono già rallentati. Evita un secondo moltiplicatore di velocità. Per i nuovi usa 0,8× per attacchi, attesa, passo, corsa, vittoria e KO. Dividi i tempi cumulativi delle fasi per 0,8 e arrotonda i confini. Sincronizza primo contatto, proiettili, effetti e recupero. Conserva spostamenti totali, input, schivata, gravità e velocità del motore. Mantieni a 60 Hz fisica e timer. Le modifiche esplicite a planata e scavo hanno precedenza.
7. Testa la sequenza di Zinogre con entrambe le orientazioni, interruzione, colpo a vuoto, piena carica, due Zinogre contrapposti, KO e rivincita. Verifica la nuova posa di Diablos in selezione e in partita. Conserva la selezione delle quattro arene e l'inquadratura Rage. Riporta le modifiche effettuate e i test superati.

## Progetto separato e controlli

Importa Godot/project.godot con Godot 4. F1 e F2 cambiano personaggio, F3 cambia arena, F4 alterna gli effetti, T modifica la lunghezza, F e B attivano le prove Rage, C avvicina, P mette in pausa e R riparte. In esportazione includi i file JSON. Dopo l'importazione, dalla cartella Godot si può eseguire `godot --headless --path . --script res://bc_beta/Test.gd`. Godot non era disponibile durante la preparazione.

Il comando `node Web/build.cjs` rigenera il file HTML. I test per Node sono QA/assets.cjs, QA/test.cjs, QA/charge.cjs, QA/rage.cjs. QA/lab.cjs richiede anche @napi-rs/canvas e simula l'interfaccia. Per giocare con l'HTML incluso basta un browser.

## Riferimenti

- https://monsterhunterwiki.org/wiki/Zinogre
- https://monsterhunterwiki.org/wiki/Diablos

Sono riferimenti per il comportamento dei mostri. Tempi, risorse e danni sono valori di prova per Beast Clash.
