# sinnhaltig C64 Breakout

Ein echtes Commodore-64-BASIC-V2-Programm (`sinnhaltig-breakout.prg`) wird beim Start in den vc64web-Browser-Emulator geladen. Ein eigener C64-Zeichensatz zeichnet Logo, farbige Blöcke, Schläger und Ball. Die fünf Brick-Reihen sind türkis, blau, rot, orange und gelb; das Logo bleibt anthrazit und blau.

## Lokal starten

1. `python tools\build_prg.py`
2. `python -m http.server 8000`
3. `http://localhost:8000` im Browser öffnen und **In den Emulator laden** wählen.

Der Emulator wird beim Start von `vc64web.github.io` geladen und verwendet dessen C64-kompatible Pascual-Open-ROMs. Im Spiel steuern die C64-Joystick-Tasten links/rechts den Schläger; Feuer (Leertaste) startet nach Game Over neu.

## Emulator-Lizenz

Die Seite lädt den vc64web-Player von [vc64web.github.io](https://vc64web.github.io/) und nutzt das Projekt [vc64web/virtualc64web](https://github.com/vc64web/virtualc64web), lizenziert unter GPL-3.0. Der Emulator-Link `c64emulator.111mb.de` wurde nicht eingebaut: dessen Betreiber beschränkt die JavaScript-Emulator-Lizenz auf nicht-kommerzielle Nutzung.

## PRG bauen

`game.bas` ist die lesbare BASIC-V2-Quelle. Das kleine Python-Skript tokenisiert die BASIC-Schlüsselwörter und schreibt ein C64-PRG ohne zusätzliche Pakete.
"# sinnhaft-breakout" 
