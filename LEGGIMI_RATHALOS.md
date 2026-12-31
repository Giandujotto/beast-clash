# Beast Clash · Rathalos B2 · Revisione 19

Estrai tutta la cartella e importa il file project.godot in Godot 4.8. Lascia terminare l’importazione delle texture e avvia il progetto con F5. Seleziona Ember Wing (Rathalos) in Classic. Per vedere tutti gli sprite lascia disattivata la modalità di prova dei modelli statici.

Questa copia contiene il progetto completo basato sull’archivio fornito. Puoi aprirla separatamente senza installare gli aggiornamenti precedenti. I dati degli altri mostri sono invariati.

### EMBER WING · Rathalos B2

**142 PV · Controllo aereo**

**Volo.** Premi Salto o Su due volte, rilasciando il comando fra i due salti. Al culmine del secondo salto Rathalos resta in quota per 3 secondi. Puoi muoverti in entrambe le direzioni e attaccare. Il tempo continua a scorrere durante gli attacchi orizzontali. Subire un colpo o iniziare una mossa verticale interrompe il volo.

**Rage.** Una volta per attivazione, il volo in corso guadagna 3 secondi. Se non stai volando, il bonus si applica al primo volo che raggiunge il culmine durante la Rage. Il tempo già assegnato resta disponibile anche se la Rage termina. I quattro attacchi di fuoco infliggono 2 PV extra se la Rage è attiva all'inizio della fase attiva. Per i proiettili conta il momento del lancio.

**Veleno in Classic.** Spazzata bassa e Artigli in affondo applicano 1 PV al secondo per 3 secondi. Un altro colpo rinnova la durata senza sommarla. Carica volante non avvelena.

Le frecce orizzontali indicano i comandi quando Rathalos guarda a destra. Invertile quando guarda a sinistra. Avvio, fase attiva, recupero e ricarica sono espressi in tick a 60 Hz. I danni base escludono veleno e carica.

| Comando | Mossa | Uso | PV | PV in Rage | Avvio | Attivi | Recupero | Ricarica |
|---|---|---|---:|---:|---:|---:|---:|---:|
| A | Morso | Terra e aria | 6 | 6 | 6 | 4 | 13 | — |
| → A | Carica in avanti | Terra e aria | 9–13,5 | 9–13,5 | 10 | 5 | 19 | — |
| ↑ A | Atterraggio duro | Terra e aria | 8 | 8 | 9 | 6 | 18 | — |
| ↓ A | Spazzata bassa | Terra | 7 | 7 | 11 | 7 | 18 | — |
| ← A | Artigli in affondo | Terra e aria | 9 | 9 | 10 | 5 | 20 | — |
| B | Palla di fuoco | Terra e aria | 10 | 12 | 18 | 1 | 25 | 90 |
| → B | Carica volante | Terra e aria | 13 | 13 | 15 | 13 | 27 | 120 |
| ↑ B | Battito ascendente | Terra | 10 | 12 | 11 | 9 | 28 | — |
| ↓ B | Fiammata in picchiata | Terra e aria | 12 | 14 | 14 | 10 | 26 | 105 |
| ← B | Rinculo ardente | Terra e aria | 8 | 10 | 10 | 6 | 22 | 75 |
| A A | Unghiata | Terra | 4 | 4 | 5 | 4 | 12 | — |
| A A A | Colpo d’ala | Terra | 7 | 7 | 8 | 5 | 21 | — |
| ↓ A | Artigli in picchiata | Aria | 8 | 8 | 8 | 6 | 17 | — |

**Combo a terra in Classic**

- A A A infligge 17 PV con il Colpo d’ala.
- A A ↑ A infligge 18 PV con Atterraggio duro.
- A A ↓ A infligge 17 PV con Spazzata bassa, più il veleno.

La Carica in avanti si può caricare a terra. La Carica volante percorre fino a 105 px. Rinculo ardente arretra di 28 px e lancia un solo proiettile. In aria, ↓ A scatta con gli artigli in diagonale fino a 64 px in avanti e 60 px in discesa. Il contatto col suolo porta al recupero. Da una quota maggiore il recupero può cominciare in aria.

### Integrazione e controlli

Il modello, le due raccolte di animazioni, le texture e le mosse si trovano in `creatures/ember_wing/`. La logica del volo è in `ability.gd`. Il metodo `hold_altitude()` di `src/abilities/fighter_ability.gd` restituisce false per impostazione predefinita. Il controllo in `src/fighter/fighter.gd` si applica prima della gravità. Solo Rathalos attiva questa funzione. Per integrare il volo in una copia diversa occorrono anche questi due file condivisi.

Le 13 mosse occupano 482 tick di animazione complessivi, con varianti aeree in `frames_air.tres`. Le immagini di anteprima simulano le pose e i tempi e non sono acquisizioni di una partita.

Sono stati controllati file, riferimenti, ritagli e dati numerici delle mosse. Il timer è stato simulato separatamente. Godot non era disponibile durante la preparazione. I test di integrazione e le partite restano da eseguire. Le vecchie simulazioni di riferimento conservano gli esiti della versione precedente e possono dare risultati diversi.

Per ripetere i controlli in Godot dalla cartella del progetto, usa questi comandi con l’eseguibile di Godot 4.8 disponibile nel percorso di sistema.

```sh
godot --headless --editor --import --path .
godot --headless --path . res://tests/test_runner.tscn -- ember_glide classic_beta_glide classic_rage_glide_reserve classic_b2_bonus classic_beta_venom classic_reference_combo classic_beta_clips
```
