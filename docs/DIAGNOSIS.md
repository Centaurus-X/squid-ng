# Diagnose und Release-Prüfung

Datum: 2026-06-04

## Kurzfazit

Das Ausgangsarchiv war grundsätzlich strukturell verwendbar: Squid-Fork, Patch, Release-Konfigurationen, Skripte und statische Tests waren vorhanden. Für ein öffentliches GitHub-Repository fehlten jedoch mehrere Release-Bausteine: Top-Level-Lizenz, GitHub-orientierte Dokumentation, Contribution-/Security-Dateien, ein vollständiger Docker-Runtime-Pfad, eine zentrale Netzwerk-Konfiguration und ein komfortabler macvlan-/Firewall-Regelpfad.

Diese Punkte wurden ergänzt. Außerdem wurden zwei technische Release-Risiken korrigiert: CRLF-Zeilenenden in der Squid-Quelle und ein nicht mehr sauber zur Quelle passender Patch-Export.

## Was das System macht

`squid-ng` teilt TLS-Inspection in zwei Squid-Rollen:

```text
Proxy1 / Decryptor
  - Browser-facing expliziter Proxy
  - SSL-Bump/MITM mit lokaler CA
  - leitet entschlüsselte HTTP/1.1 Requests im Klartext an Proxy2

IDS/IPS
  - sieht den internen Klartextpfad
  - entscheidet als einziger Verdict-Punkt
  - blockiert bei Malware/SID-Treffer per DROP/RESET/REJECT

Proxy2 / Encryptor
  - akzeptiert nur Decryptor als Peer
  - baut wieder TLS/HTTPS zum Origin auf
```

Der Proxy-Code erkennt keine Malware. Ein Malware-Block ist nur ein Netzereignis des IPS. Bei DROP läuft der Client in einen Timeout beziehungsweise Proxy-/Client-Timeout.

## Code-Diagnose

### Squid-Fork

Der eigentliche Fork ist klein gehalten. Die wichtigste neue Komponente ist:

```text
squid-fork/squid/src/squidng/Transit.h
squid-fork/squid/src/squidng/Transit.cc
```

Sie markiert genau einen Peer-Namen:

```text
squid-ng-encrypt
```

Nur für diesen Peer wird das Transit-Sonderverhalten aktiviert.

### FwdState.cc

Korrekte Aufgabe:

- SSL-Bump-/CONNECT-Tunnelentscheidung für normale Peers unverändert lassen.
- Für den Transit-Peer verhindern, dass Squid wieder CONNECT oder TLS zum Parent aufbaut.
- Dadurch bleibt der Pfad Decryptor → Encryptor HTTP/1.1 cleartext.

### http.cc

Korrekte Aufgabe:

- Für normale Origin-Verbindungen origin-form verwenden.
- Für den Transit-Peer absolute-form verwenden.
- Transit-Header-Policy anwenden:
  - `Accept-Encoding: identity`,
  - `Connection: close`,
  - kein Upgrade/WebSocket.
- Request-Body ohne bekannte Länge fail-closed ablehnen.
- Transit-Keepalive deaktivieren.

### anyp/Uri.cc

Der Query-Fix trennt Pfad und Query am ersten `?`. Dadurch bleibt der Query-Delimiter erhalten:

```text
/css2?family=Roboto     korrekt
/css2%3Ffamily=Roboto   falsches Verhalten vor dem Fix
```

### Konfiguration

```text
release/config/decryptor-192.168.0.236.conf
release/config/encryptor-192.168.1.236.conf
```

Die Decryptor-Konfiguration akzeptiert Client-Traffic auf `192.168.0.236:3128`, verwendet SSL-Bump und sendet alles an den Parent `squid-ng-encrypt`. Die Encryptor-Konfiguration akzeptiert nur `192.168.0.236` und blockiert internes CONNECT.

## Korrigierte Release-Befunde

### 1. GitHub-Repository-Dateien fehlten

Ergänzt:

```text
LICENSE
COPYING
CONTRIBUTING.md
SECURITY.md
CHANGELOG.md
.gitignore
.gitattributes
.github/workflows/ci.yml
.github/ISSUE_TEMPLATE/*
.github/pull_request_template.md
```

### 2. Lizenz war nicht Top-Level sichtbar

Squid verwendet GPLv2+. Die originale Datei `squid-fork/squid/COPYING` wurde unverändert als Top-Level `LICENSE` und `COPYING` übernommen.

### 3. Docker war nur Build-Hinweis, nicht Deployment

Vorher existierte nur ein Build-Dockerfile. Ergänzt wurden:

```text
compose.yml
release/docker/Dockerfile
release/docker/entrypoint.sh
release/config/squid-ng.env.example
release/network/apply-docker-macvlan.sh
release/network/apply-container-routes.sh
release/network/print-pfsense-rules.sh
```

Damit ist der Ablauf jetzt:

```bash
cp release/config/squid-ng.env.example .env
sudo APPLY=1 release/network/apply-docker-macvlan.sh .env
docker compose build --no-cache
docker compose up -d
```

### 4. Netzwerk-/Firewall-Konfiguration war nicht zentral

Ergänzt wurde eine zentrale `.env`-basierte Topologie-Konfiguration. Sie enthält Proxy-IPs, Ports, macvlan-Parent-Interfaces, Gateways, Subnetze und Timeout-Werte.

### 5. CRLF-Zeilenenden in Squid-Quelle

Einige Squid-Quell-/Build-Dateien hatten CRLF-Zeilenenden. Das kann `./bootstrap.sh` auf Linux brechen. Korrigiert wurde:

- finale Repository-Dateien auf LF normalisiert,
- `.gitattributes` ergänzt,
- Build-Skript normalisiert die temporäre Build-Kopie vor `bootstrap.sh`.

### 6. Patch-Export war nicht sauber releasefähig

Der Patch unter `squid-fork/patches/squid-ng-squid-6.14.patch` wurde neu erzeugt und per Dry-Run gegen eine rekonstruierte Clean-Quelle geprüft.

## Durchgeführte Prüfungen

```text
unzip -tq Ausgangsarchiv: OK
python3 -m pytest -q: 22 passed
bash -n release/scripts/*.sh release/network/*.sh release/docker/*.sh: OK
compose.yml YAML Parse: OK
patch --dry-run -p2 gegen rekonstruierte Clean-Quelle: OK
```

Docker selbst war in der Ausführungsumgebung nicht installiert. Deshalb wurde kein realer `docker compose build` ausgeführt. Der Docker-Pfad ist statisch geprüft und dokumentiert, muss aber auf dem Zielhost mit Docker-Daemon final gebaut werden.

## Release-Grenzen

Für Produktion bleiben bewusst offene Punkte:

```text
CA-Lifecycle und Schlüsselhärtung
Domain-Bump-/Splice-/Bypass-Policy
rechtliche/organisatorische Freigabe für MITM
Response-Dekompression bei Origins, die trotz identity komprimieren
Live-IPS-Drop-Test auf Zielhardware
Monitoring/Metriken
Datenschutz für Logs und PCAPs
```

## Akzeptanzkriterien für den Zielhost

Ein Zielhost gilt als korrekt deployt, wenn:

```text
1. docker compose ps zeigt beide Container healthy.
2. Browser nutzt 192.168.0.236:3128 als HTTP/HTTPS-Proxy.
3. Browser vertraut der exportierten squid-ng MITM-CA.
4. Encryptor-Log zeigt GET/POST, nicht CONNECT, für den Transit.
5. Snort/Suricata sieht Host/URI/Response-Body im Klartextpfad.
6. EICAR erzeugt IPS-DROP.
7. Browser/curl erhält keine EICAR-Datei, sondern Timeout/Fehler.
```
