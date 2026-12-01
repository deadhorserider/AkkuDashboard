# Hinweise für Claude

Der Nutzer spricht Deutsch und programmiert nicht selbst. Erkläre Schritte einfach und ohne Fachjargon.

## Projekt

Menüleisten-App in Swift (SwiftPM, kein Xcode-Projekt). Bauen und nach `/Applications` installieren mit `./build.sh install`; danach läuft die neue Version erst nach Beenden und Neustart der App. Die App ist ad hoc signiert und nur für die eigenen Macs gedacht.

Der Autostart ist über `SMAppService` geregelt (Schalter im Dashboard, oder einmalig `"/Applications/Akku Dashboard.app/Contents/MacOS/AkkuDashboard" --enable-autostart`).

Zum Prüfen der Oberfläche ohne Bildschirmzugriff rendert `AkkuDashboard --snapshot <pfad.png>` das Dashboard als Bild.

Die App braucht einen Akku: Auf einem Mac ohne Akku (Mac Studio, Mac mini) zeigt sie nur „Kein Akku gefunden“.

## GitHub

- Konto: `deadhorserider` (Anmeldung bei GitHub über „Continue with Apple“, kein Passwort).
- Repository: https://github.com/deadhorserider/AkkuDashboard (öffentlich).
- Auf einem neuen Mac: `brew install gh`, dann `gh auth login --hostname github.com --web --git-protocol https` im Hintergrund starten, den angezeigten Code dem Nutzer nennen und die Seite `https://github.com/login/device` mit `open -a Safari` öffnen. Er bestätigt dort per Apple-Anmeldung.
- Keine globale Git-Identität setzen. Commits so anlegen:
  `git -c user.name=deadhorserider -c user.email=307711032+deadhorserider@users.noreply.github.com commit …`
- Pushen ohne Änderung der Git-Konfiguration:
  `git -c credential.helper= -c credential.helper='!gh auth git-credential' push`

## Hintergrund

Der Nutzer kündigt Setapp und lässt sich Ersatz-Apps bauen. Weitere Eigenbauten kommen nach `~/work/<Name>/` und jeweils in ein eigenes Repository unter `deadhorserider`.
