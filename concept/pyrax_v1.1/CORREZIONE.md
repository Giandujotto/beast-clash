# Per Claude Code · correzione 1.1

Se Pyrax è già installato, aggiorna solo sprites/walk.png e sprites/run.png, le durate di walk e run nel tuo SpriteFrames e le due voci in clips.json. Il .tres qui incluso è completo e usa res://Pyrax/. Se esistono personalizzazioni, preservale trasferendo solo questi due cicli. Tutti gli altri PNG di animazione sono identici alla versione iniziale.

Ogni ciclo ha 8 pose, nell’ordine da sinistra a destra, a 60 Hz con durate 3, 2, 3, 2, 3, 2, 3, 2 tick. In totale 20 tick per 32 px di camminata o 52 px di corsa, alle velocità di riferimento di 96 e 156 px/s. In Prova.html le tacche scorrono col terreno quando è abilitato Spostamento. Il movimento del terreno serve solo alla verifica.

Usa flip_h una sola volta e riproduzione positiva per avanzare in entrambi i versi. Se il combattente guarda l’avversario e arretra intenzionalmente, allora e solo allora percorri il ciclo a ritroso. Se serve sincronizzazione con velocità variabile, aggiorna la fase in base ai pixel realmente percorsi in orizzontale, escludendo knockback o teletrasporti. Non applicare allo stesso tempo variazione di velocità e controllo manuale del frame. Nessun cambio a fisica, input o attacchi.

Controlla F6 e la scena reale. In avanzamento il piede appoggiato deve rimanere quasi fermo rispetto al suolo, con piccoli scatti dovuti alle otto pose. Se risulta ancora invertito controlla speed_scale, play_backwards e l’ordine dei frame nel progetto.

source/Proporzioni_v2.png è soltanto una prova grafica indipendente. Non importarla come una striscia di animazione.
