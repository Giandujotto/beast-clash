# Beast Clash · Integrazione Classic in Godot 4

Lavora nel progetto del gioco già esistente. Applica le modifiche ai file, lancia i test disponibili e restituisci un riepilogo delle modifiche, dei test eseguiti e delle parti da finire. Obiettivo principale è il combattimento locale 1 contro 1 su piano continuo. Si vince portando a zero la vita del rivale.

## Prima della modifica

1. Individua il project.godot del gioco completo, la scena di combattimento, i controlli, l’HUD, gli stati dei personaggi, le arene, le risorse e i test. Controlla le modifiche locali. Conservale. La cartella Godot di questo pacchetto contiene un progetto di prova autonomo. Non sovrascrivere il project.godot del gioco con quello della prova e non annidare due progetti.
2. Leggi docs/Regole.md e docs/Catene.md. Usa data/rules.json e data/roster.json come riferimento di bilanciamento. Il CSV agevola la revisione. Schede.html serve per le note del giocatore. Le varianti grafiche e le idee in sospeso restano escluse. Le azioni e le animazioni già più complete nel progetto vanno conservate.
3. Mantieni i 14 ID, gli alias, i dispositivi locali, le rimappature, il selettore, gli scenari animati e i salvataggi. Se nel gioco trovi pyrax, mappalo a ember_wing senza rompere i vecchi dati. Usa gli ID delle mosse e dei combattenti per la fusione, mai gli indici di due liste esterne. Confronta i valori precedenti e preserva le personalizzazioni dell’utente estranee a questa modifica.
4. Imposta Classic come modalità predefinita. Isola il vecchio codice di espulsione dietro la modalità precedente se esiste. Non introdurre nuovi menu per la modalità precedente. Evita cancellazioni dei file di lavoro.

## 1 · Round, arena e HUD

- Simulazione a 60 Hz. Inizia con round_hp 150 a testa, primo a due round, senza timer. Leggi i parametri da una configurazione condivisa. Cambia la barra in PV residui, due indicatori di round per parte e ricarica della schivata quando attiva. Conserva i decimali interni, arrotonda in alto solo per il testo dei PV. Niente percentuale di lancio, vite residue, zone di espulsione o rinascita in Classic.
- Un solo pavimento continuo. Usa la larghezza dello scenario scelto e il suo piano di appoggio. Nella prova le larghezze sono 374, 640 e 800 px, il riferimento è y=203 a 480×270. Estendi anche il disegno del suolo fino ai muri, conservando il parallasse. Limita la x dei piedi tra metà larghezza del corpo e larghezza arena meno quella metà. Usa la larghezza del corpo, senza ali e coda. Azzera la spinta diretta fuori. Applica il limite anche a carica, scatto, presa, scavo, teletrasporto e lancio. Nessun danno o rimbalzo extra contro il muro.
- Risolvi le sovrapposizioni mantenendo l’ordine dei corpi. Se uno è al muro, sposta l’altro. Permetti il cambio di lato saltando sopra la testa. Aggiorna il verso quando tornano liberi. La telecamera condivisa contiene entrambi, con margini per gli sprite. HUD indipendente dallo zoom, filtro nearest.
- Raccogli gli impatti dei due giocatori prima di applicare i danni. Elaborali una sola volta per attivazione e bersaglio. Annulla le azioni interrotte. A fine tick valuta il KO, compresi i danni ritardati. Doppio KO ripete il round a punteggio invariato. Un solo vincitore prende un punto. Blocca la simulazione durante il risultato. Al nuovo round azzera proiettili, pozze, mine, segni, risorse temporanee, timer, comandi accodati, salti, velocità e vincoli di presa. Rivincita azzera anche il punteggio.

## 2 · Input e normali

Usa le azioni per giocatore già presenti in InputMap. A è il normale, B lo speciale. Per le direzioni simultanee annulla gli opposti e dai precedenza alla verticale. Fissa il verso all’avvio. Ordine da stato libero, dalla priorità più alta alla più bassa, schivata valida, B, A, salto. Un pulsante premuto produce un solo evento. Separa pressione, mantenimento e rilascio. Niente ripetizione del sistema operativo. Durante i 3 tick di fermo immagine congela i timer di gioco, conservando la singola pressione utile alla catena.

| Comando | Risultato |
|---|---|
| A neutro a terra | normal_neutral, primo colpo immediato |
| A dopo il primo impatto | chain_2 |
| A dopo il secondo impatto | chain_3 e fine serie |
| ↑A oppure ↓A al terzo input | normal_up oppure normal_down e fine serie |
| Avanti + A a terra | normal_forward alla fine della carica, anche con tocco rapido |
| Salto seguito da A | normale aereo secondo direzione e compatibilità |
| ↓A in aria | air_down dedicato |
| Schivata a terra | passo nella direzione orizzontale o arretramento da fermo |

- Un solo seguito in memoria per colpo. Salva la verticale al momento della pressione. Accetta l’anticipo durante l’avvio e fino a 8 tick dopo il primo contatto riuscito. Consuma l’input soltanto dopo un impatto valido. Svuota la memoria su colpo mancato, interruzione, uscita dallo stato o fine round. Un attacco tenuto non genera altre pressioni. Lo speciale resta indipendente.
- I primi due colpi della catena danno 18 tick di stordimento e spinta orizzontale iniziale di 14 px/s, ridotta ogni tick del 15%. Il seguito avanza di 5 px prima della separazione dei corpi. Verifica una portata funzionale di almeno 48 px verso il rivale sui seguiti. Se non concateni, il tuo recupero finisce almeno 4 tick dopo lo stordimento rivale. Il terzo colpo chiude sempre e applica il recupero intero. Nessun annullamento diretto verso un altro primo colpo. In caso di bonus o modifiche ai tempi controlla le ripetizioni al muro.
- Avanti + A da terra avvia la carica. Al rilascio calcola q = clamp((tick - 8) / 28.0, 0, 1). Danno base × (1 + 0,5 × q), recupero extra round(6 × q). Al tick 36 rilascia automaticamente. La direzione rimane fissata, il tasto A decide il rilascio. Nessuna armatura. Un colpo interrompe la preparazione. Mostra una barra o una variazione cromatica. Il neutro parte subito.
- Salto a pulsante separato e secondo salto mantenuto. In aria niente carica o catena terrestre. Alla ricaduta chiudi le aree offensive aeree e completa il recupero residuo una sola volta. B↑ diventa una risalita offensiva, una volta per fase aerea, con ripristino al vero atterraggio. Mantieni le eccezioni individuali già definite. La gravità continua anche durante le mosse salvo eccezioni esplicite.

## 3 · Difese, speciali e passive

- L’unica difesa comune nuova è una schivata sperimentale disattivabile nelle opzioni della partita. Solo da libero a terra. Sposta di 42 px in 22 tick. Evita i colpi e i proiettili nei tick 3–8 inclusi da zero. Le prese possono afferrarla. Ricarica 60 tick dall’inizio. Nessun attraversamento dei corpi. Nessuna cancellazione in attacco prima della fine. Disattivandola rimuovi l’indicatore e ignora l’input.
- Nessuna guardia, parata perfetta o presa generale. Conserva le prese di thunder_ape, la contromossa di shadow_razor e la riflessione di gale_crown. Controlla le eccezioni prima del danno. Applica le regole G10–G16 anche alle mosse speciali. Gli effetti successivi di mine e marchi sono eventi distinti.
- Conserva le 5 speciali direzionali per combattente e le passive. Le voci moves sono le dieci mosse storiche. Integra le tre voci tech per ciascun ID. I flag use valgono T terra, A aria, TA entrambe. Il campo desc specifica gli effetti, le risorse e le eccezioni da implementare in codice. Non dedurre il danno totale delle speciali dai soli danni iniziali. Non sommare due volte il bonus di carica.
- Usa il danno effettivo in PV. Le difese si applicano prima del calcolo della spinta. Rimuovi la dipendenza della spinta dal danno accumulato. La Frenesia di savage_rex diventa attiva dopo 80 PV persi, anche con Rage spenta. Rage facoltativa spenta di default. Se disponibile e attivata, scatta dopo 100 PV persi nel round per 360 tick, una sola volta per round. Conserva gli effetti individuali. Accumula il danno effettivo subito, senza dipendere da eventuali cure. Non attivare G18 o le idee in sospeso.
- Mantieni la grafica già presente. Per mosse prive di clip usa temporaneamente pose compatibili e un effetto leggibile all’impatto. Elenca le clip mancanti per ID. Nessuna collisione ricavata dall’area trasparente dello sprite. Tempi di attacco indipendenti dai fotogrammi grafici.

## 4 · Implementazione di riferimento

Godot/bc_classic/Duel.gd contiene la logica della prova. step riceve due dizionari con x e y in −1, 0, 1 (y negativa verso l’alto), normal, jump e dodge come nuove pressioni e held come mantenimento del normale. Lo stato p contiene h come altezza positiva dal terreno. La coordinata dello schermo usa piano meno h. La prova ha contatti semplificati e usa la velocità di corsa direttamente. Integra tempi e regole nella macchina a stati esistente, mantenendo le collisioni specifiche delle mosse, l’accelerazione e gli effetti del gioco. Evita un secondo ciclo fisico parallelo. Play.gd è il banco di prova locale e ha tasti propri. Nel gioco usa i comandi della scheda G03 e conserva il supporto ai controller.

Se adotti la lettura JSON a runtime, includi i file JSON nei filtri di esportazione e verifica una build esportata. Le risorse dinamiche di bc_idle vanno incluse nella build se usate. Quando modifichi i parametri del kit modifica data una volta ed esegui node src/build.cjs per riallineare la copia della prova Godot e rigenerare la prova web. La scheda HTML e il CSV sono fotografie della revisione consegnata.

## 5 · Collaudo richiesto

Dalla cartella Classic esegui i comandi disponibili. Adatta il nome dell’eseguibile di Godot all’installazione locale.

```sh
node qa/test.cjs
node qa/pairs.cjs
godot --headless --path Godot --import
godot --headless --path Godot --script res://bc_classic/Test.gd
godot --headless --path Godot --script res://bc_idle/Test.gd
godot --path Godot
```

Ripeti i controlli nel progetto vero dopo la migrazione. I test del pacchetto coprono i prototipi.

1. Prova ember_wing contro dune_titan a 58 px fra i perni. Con pressioni ai tick reali 0, 6 e 14 la catena neutra di base fa 6 + 4 + 7 = 17 PV. Il bersaglio senza bonus resta a 133 PV. Prova anche i finali alto e basso sui due lati.
2. Tieni premuto A senza direzioni. Esce un solo colpo. A vuoto la catena non prosegue. Una carica di ember_wing va da 9 a 13,5 PV prima dei bonus. Interrompila con un colpo, prova anche il rilascio automatico.
3. Prova la schivata ai tick 2, 3, 8, 9. Verifica blocco durante il recupero, ricarica, opzione spenta, comportamento contro prese, proiettili e muri.
4. Verifica attacchi in aria e cambio lato, poi spinte, prese e scatti ai due estremi di ciascuna arena. Nessuna uscita. Verifica che il difensore possa tornare libero al muro.
5. Con entrambi a 1 PV provoca un colpo simultaneo. Nessun punto. Poi vinci due round, scegli rivincita, verifica risorse e UI. Ripeti con due pad, tastiera e la build esportata.
6. Consegna un elenco dei file cambiati, un modo per avviare il gioco aggiornato, esito di ciascun test e discrepanze residue. Distingui sempre i test realmente eseguiti da quelli da eseguire.
