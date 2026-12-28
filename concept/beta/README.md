# Beast Clash Classic · Beta 03

**Per giocare apri Beast_Clash_Beta.html in un browser moderno.** Il file contiene la demo locale per due, inclusi disegni e audio. Funziona offline. Il video Beta_Anteprima.mp4 mostra otto esempi a velocità ridotta.

## La prima partita

P1 parte con Rathalos, P2 con Diablos. Cambia i combattenti dai due menu per scegliere anche Tigrex. Puoi usare lo stesso mostro su entrambi i lati. Cambiare combattente o larghezza dell’arena fa ripartire la partita.

| Comando | P1 | P2 |
|---|---|---|
| Movimento e direzioni | W A S D | Frecce |
| Normale | J | 1 |
| Speciale | K | 2 |
| Salto e secondo salto | L | 3 |
| Schivata | H | 0 |

Il normale è indicato con A nelle schede e lo speciale con B. Avanti e indietro sono relativi al muso. Su e giù selezionano una variante. Salta con il tasto dedicato. Le diagonali privilegiano la verticale.

- Premi **K** per la palla di fuoco di Rathalos. Con P2 a destra, **← + 2** fa scavare Diablos verso P1. Contro lo scavo prova **S + J** prima della riemersione.
- Premi **Ravvicinata** e tocca J tre volte, con circa un decimo di secondo fra i tocchi. Poi prova il terzo tocco con W o S. La serie si ferma se manchi il bersaglio. Avanti e normale tenuti a terra caricano il colpo per un massimo di 0,6 secondi.
- Premi **P** per la pausa, **Invio** per il round successivo o la rivincita, **R** per ricominciare. Due round vinti, 150 PV ciascuno, nessuna caduta. Doppio KO senza punti. Il bordo ferma la spinta.
- Nel laboratorio, selezionare una mossa sostituisce la partita con un esempio in loop. Un input di gioco ti riporta al duello. Prova Velocità ×½ per osservare la preparazione. Corpi evidenzia l’area vulnerabile.
- Il browser offre anche tasti tattili e supporto a due pad standard se la Gamepad API è disponibile. Premi un pulsante sul pad per farlo riconoscere. Ordine dei pulsanti frontali, sinistro normale, superiore speciale, inferiore salto, destro schivata. Il tasto Start gestisce la pausa. Se una tastiera perde pressioni simultanee, usa un secondo dispositivo di input.

## Le cinque speciali

| Azione | Rathalos | Diablos | Tigrex |
|---|---|---|---|
| B | Palla di fuoco | Ruggito stordente | Urlo devastante |
| → B | Carica volante | Carica sotterranea | Carica furiosa |
| ↑ B | Battito ascendente | Eruzione verticale | Balzo predatorio |
| ↓ B | Fiammata in picchiata, solo aria | Imboscata | Rotazione selvaggia |
| ← B | Rinculo ardente | Raffica di sabbia | Lancio di pietre |

**Rathalos** può planare tenendo salto in discesa, fino a 30 tick di volo rallentato. Affondo e carica volante infliggono veleno, rispettivamente per 3 e 5 secondi, a 1 PV al secondo. Un altro colpo conserva il maggiore fra tempo residuo e durata nuova. La Rage aggiunge 15 tick di planata all’attivazione.

**Diablos** si immerge con →B e ↓B. Il terzo inferiore del corpo resta vulnerabile. Il ruggito non infligge danni e stordisce per 24 tick. La Cornata caricata a terra avanza fino a 60 px. La Rage aggiunge 2 PV di danno alle due riemersioni.

**Tigrex** entra in Frenesia a 70 PV residui. Corsa +12%, carica da 16 PV con recupero più lungo a vuoto. Se la carica colpisce, premi ↓B entro 8 tick per il seguito. Il totale è 25 PV, oppure 27 in Frenesia. La Rage allarga la rotazione di 6 px.

La Rage è spenta di default. Se attiva scatta una volta per round a 50 PV o meno e dura 6 secondi. Le passività funzionano anche senza Rage. I valori sono di prova.

## File di lavoro

- **Indice_Beta.html** contiene tutte le 182 voci dei 14 mostri, con ricerca, note locali e anteprime delle 39 mosse dei tre selezionabili. Esporta il TXT delle note prima di cambiare file o browser. Le note della copia precedente non vengono trasferite automaticamente.
- **Mosse_Beta.csv** riporta i dati tecnici e gli effetti. Il danno tabellare è quello diretto, prima di bonus e veleno.
- **Godot/project.godot** è un progetto autonomo per Godot 4. F1 e F2 cambiano i due combattenti, C li avvicina, T cambia larghezza, G commuta la Rage, V la schivata e F abbassa i PV di P1 a 70 se superiori. La prova Godot usa tastiera e nomi interni Ember Wing, Dune Titan e Savage Rex. Il laboratorio e i tasti tattili sono nella versione web.
- **CLAUDE.md** contiene le istruzioni per aggiungere i tre personaggi al progetto esistente. **Web** contiene i sorgenti della beta HTML e **QA** i test Node.

La beta offre un’arena piana di prova con tre larghezze e due giocatori locali. La logica JavaScript, gli esempi nel simulatore Canvas e i dati sono stati verificati. Il progetto Godot, la compatibilità con i dispositivi fisici e l’integrazione sul PC richiedono ancora un collaudo locale.

## Riferimenti

Le pagine italiane di Fandom indicate non erano raggiungibili. Le descrizioni di [Rathalos](https://www.monsterhunterwiki.org/wiki/Rathalos_%28MH4U%29) e [Diablos](https://www.monsterhunterwiki.org/wiki/Diablos_%28MH4U%29) hanno guidato la scelta degli attacchi. Le immagini sono adattamenti dei modelli forniti nel progetto. Tempi, comandi, danni e finestre appartengono alla beta.
