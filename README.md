# Akku Dashboard

Eine kleine Menüleisten-App für macOS, die den Zustand des MacBook-Akkus anzeigt.

In der Menüleiste steht die aktuelle Akkuleistung in Watt. Ein Klick öffnet das Dashboard mit:

- Ladestand, Status und Restzeit
- Stromfluss: Leistung von Netzteil, Verbrauch des Systems, Laden oder Entladen des Akkus
- Verlauf des Ladestands der letzten 6 Stunden
- maximale Kapazität, Ladezyklen, Temperatur, Spannung und Strom
- Warnung bei zu schwachem Netzteil
- Anzeige des Energiesparmodus, Autostart-Schalter und Knopf zu den Batterie-Einstellungen

Die App liest nur Werte aus und ändert nichts am Ladeverhalten. Ein Ladelimit lässt sich in macOS selbst einstellen (Systemeinstellungen → Batterie).

## Voraussetzungen

- Mac mit Apple-Chip, macOS 14 oder neuer
- Xcode oder die Command Line Tools (`xcode-select --install`)

## Bauen und installieren

```bash
./build.sh
```

baut die App nach `build/Akku Dashboard.app`.

```bash
./build.sh install
```

kopiert sie zusätzlich nach `/Applications`.

## Hinweise

- Die Akkutemperatur stammt aus den Temperatursensoren des Systems. Dafür nutzt die App eine nicht dokumentierte Apple-Schnittstelle, die sich mit einem macOS-Update ändern kann. Fällt sie weg, zeigt das Dashboard „–“.
- Der Verlauf wird unter `~/Library/Application Support/AkkuDashboard/history.json` gespeichert und umfasst höchstens 24 Stunden.
- Die App ist nur ad hoc signiert und daher für den eigenen Mac gedacht.
