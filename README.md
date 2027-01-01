# sinnhaltig! C64 Breakout

Ein echtes C64-Spiel als PRG: Spielschleife, Kollisionen, SID-Sound und Steuerung sind 6502-Assembler in `game.asm`. BASIC wird nur zum Starten mit `SYS 2061` verwendet. Der VIC-II zeichnet Ball und Schläger als Sprites; Wortmarke und schattierte Farbziegel kommen aus einem eigenen Zeichensatz.

## Lokal starten

1. [64tass](https://sourceforge.net/projects/tass64/) installieren. Der Builder sucht in `PATH`, ueber `TASS64` und unter `%LOCALAPPDATA%\Programs\64tass`.
2. `python tools\build_prg.py`
3. `python -m http.server 8000`
4. `http://localhost:8000` im Browser öffnen und **In den Emulator laden** wählen.

Der Build erzeugt `SINNHALTIG.PRG` sowie eine Kompatibilitätskopie für ältere Browser-Caches. Für einen C64 mit Laufwerk 8 die Datei z. B. per SD2IEC laden:
`LOAD"SINNHALTIG",8,1` und anschließend `RUN`.

Der Browser lädt vc64web und ein C64-kompatibles ROM. Mit den Pfeiltasten den Schläger steuern; **Leertaste** startet das Spiel, das nächste Level oder nach dem Ende neu. Es gibt fünf Levels: Jedes neue Level ergänzt einen kollisionsgeprüften 2-Pixel-Substep pro PAL-Frame, Punkte und Leben bleiben erhalten. Treffer und Levelabschlüsse spielen SID-Soundeffekte.

`game-inline-asm.bas` ist die vorherige BASIC/Inline-Assembler-Fassung und bleibt als Lernreferenz erhalten; sie wird nicht in das aktuelle PRG gebaut.

## Emulator-Lizenz

Die Seite lädt den vc64web-Player von [vc64web.github.io](https://vc64web.github.io/) und nutzt das Projekt [vc64web/virtualc64web](https://github.com/vc64web/virtualc64web), lizenziert unter GPL-3.0. Der Emulator-Link `c64emulator.111mb.de` wurde nicht eingebaut: dessen Betreiber beschränkt die JavaScript-Emulator-Lizenz auf nicht-kommerzielle Nutzung.
