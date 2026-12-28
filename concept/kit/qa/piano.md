# Accettazione

Esegui python3 tools/verify.py dalla cartella del kit. Verifica dati e integrità documentale. Per verificare anche la matematica con Godot 4 copia entrambi i file .gd in una cartella di prova res://tests/kit/ e da root esegui godot --headless --path . --script res://tests/kit/TestMath.gd con una build debug. Controlla che appaia CombatMath OK senza errori. Questi test non sostituiscono le partite.

## Batteria automatizzabile per ogni mossa

- Per entrambi i versi e per terra/aria prepara lo stato libero con risorse sufficienti. Invia la combinazione logica una volta. Controlla ID, ammissibilità, nessuna spesa in caso vietato. Sono 560 combinazioni.
- Ripeti con CD attivo, con risorse esaurite, in hitstun e durante pausa. Confronta S−1, S, S+A−1, S+A e fine recupero. Un bersaglio che resta nell’area riceve un solo impatto. Per i proiettili verifica separatamente creazione e impatto.
- Controlla lanci a 0% e 100% prima del colpo. A peso 100, D 10, KB 1, velocità 170,5 e 355,5. Sul peso 150 i risultati diminuiscono. A 150° il lancio è posteriore.
- Ripeti il test specifico della scheda con e senza Rabbia. Prova il caso specifico senza bonus per primo. Usa due istanze dello stesso combattente, verifica contatori indipendenti.

## Integrazione

1. Prova Dune Titan e Pyrax in idle, attacco e ritratto con la stessa camera. Confronta le tre scale intere e salva esempi. Controlla assenza di testo nelle texture e piedi fermi durante idle.
2. Due tastiere logiche sulla stessa tastiera, tastiera più pad e due pad distinti. Verifica che il salto non provochi su, che i tasti diagonali funzionino e che la pausa blocchi proiettili e micce.
3. Prova i quattro confini, rientro dal basso, doppio salto, B su singolo, respawn protetto, annullamento protezione attaccando e doppio KO finale.
4. Metti Gale Crown contro Ember Wing e Solar Ram contro Shadow Razor. Il campo devia la sfera. La detonazione ad area supera la schivata reattiva. Prova una presa di Thunder Ape contro Passo ombra e una carica di Savage Rex sulla pista.
5. Per il bilanciamento annota durata, percentuale media di eliminazione, colpi a vuoto, successi di recupero e vittorie scambiando lati e giocatori. Modifica un parametro per volta. Nessuna vittoria automatica assegnata dai test statici.

Nel rapporto registra build, scenario, input, esito atteso, osservato, eventuale riproduzione ed esito del nuovo test.
