# Charakter- & Item-Korrektur 1.0

Eigenständiges Windows-64-Bit-Hilfsprogramm zum automatischen und manuellen Zuschneiden sowie Ausrichten von Figuren-, NPC- und Gegenstands-Bildern (**GIF**, **PNG**, **BMP**).

## Wofür ist das Programm gedacht?
Wenn Figuren- oder NPC-Bilder zu große leere (transparente oder weiße) Ränder rundherum – besonders unterhalb der Füße – enthalten, schweben Figuren über den Wegpunkten oder stoppen mit unnötigem Abstand. Dieses Programm korrigiert einzelne Bilder oder ganze Ordner in Sekunden und speichert die fertigen, verlustfreien transparenten PNGs in einem eigenen **`Korrigiert`**-Ordner (deine Originale bleiben immer unberührt!).

## Kurzanleitung
1. **`Bilder öffnen (GIF/PNG) …`** oder **`Ganzen Ordner laden …`** anklicken.
2. Rechts unter **1. Art der Bilder** wählen:
   - **Figur / NPC (Füße exakt auf Bodenlinie):** Entfernt überflüssige Ränder, setzt die Füße exakt auf die unterste Pixelzeile (`0 px` Abstand zum Wegpunkt) und bringt auf Wunsch alle Bilder einer Figur auf eine **einheitliche Größe** (kein Wackeln/Hüpfen beim Gehen!).
   - **Gegenstand / Item (eng zuschneiden):** Schneidet Items eng auf ihren sichtbaren Inhalt zu (optional quadratisch zentriert fürs Inventar).
3. **Falls ein Paint-Bild noch weißen Hintergrund hat:** Haken bei **`Außen-Hintergrund transparent`** setzen (nur der Außenrand wird per Flood-Fill entfernt – weiße Hemden oder Augen innerhalb schwarzer Konturen bleiben 100 % geschützt!). Für geschlossene weiße Innenlücken (z. B. zwischen den Beinen) kurz auf **`Zauberstab`** klicken und in die Lücke tippen.
4. **Manuelle Feinkorrektur (optional):** Den grünen Rahmen direkt mit der Maus an Ecken/Kanten ziehen oder rechts die Pixel-Ränder feinjustieren. Mit **`Fertiges Ergebnis (Nachher)`** und **`▶ Animation testen`** sofort die orange Bodenlinie prüfen.
5. **`Alle korrigieren & speichern`** anklicken → alle korrigierten PNGs liegen sauber im Ordner **`Korrigiert`** und können über **`Korrektur-Ordner öffnen`** sofort angesehen und in den Adventure Maker importiert werden.
