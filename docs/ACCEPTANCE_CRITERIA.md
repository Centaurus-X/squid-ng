# Abnahmekriterien — squid-ng Squid-Fork Release

Stand: GitHub-Release-Kandidat 2026-06-04.

## Muss-Kriterien

### Architektur

- [x] Decryptor und Encryptor sind getrennte Rollen.
- [x] Interner Datenpfad ist HTTP/1.1 cleartext über TCP.
- [x] Interne Requests nutzen absolute-form.
- [x] Upstream-Requests nutzen origin-form.
- [x] Kein Verdict-Protokoll existiert im Datenpfad.
- [x] Snort/Suricata/pfSense/OPNsense wird nur über den Netzwerkpfad eingebunden.
- [x] IPS ist der einzige Verdict-Punkt.
- [x] IPS-DROP wird als Timeout/Verbindungsfehler sichtbar, nicht als Proxy-Blockseite.

### Squid-Fork

- [x] Eigene Fork-Komponente existiert unter `squid-fork/squid/src/squidng`.
- [x] Dedizierter Peer `squid-ng-encrypt` wird erkannt.
- [x] Nur dieser Peer erhält Transit-Sonderverhalten.
- [x] Für diesen Peer wird kein interner CONNECT-Tunnel aufgebaut.
- [x] Für diesen Peer wird nicht erneut TLS zum Parent aufgebaut.
- [x] Für diesen Peer wird absolute-form Request-Line verwendet.
- [x] Für Origin wird origin-form Request-Line verwendet.
- [x] `Accept-Encoding: identity` und `Connection: close` werden im Transit gesetzt.
- [x] Upgrade/WebSocket wird für den Transit abgelehnt.
- [x] Request-Body ohne bekannte Content-Length wird fail-closed abgelehnt.
- [x] Query-Delimiter `?` bleibt erhalten.

### TLS/MITM

- [x] Decryptor kann Client-TLS per SSL-Bump terminieren.
- [x] Lokale MITM-CA kann erzeugt werden.
- [x] Docker-Runtime kann CA in einem Volume erzeugen.
- [x] CA-Zertifikat kann für Browser exportiert werden.
- [x] Encryptor baut TLS zum Zielserver auf.

### Docker-Deployment

- [x] Multi-Stage-Dockerfile existiert.
- [x] `compose.yml` für zwei Runtime-Container existiert.
- [x] Zentrale `.env`-Beispielkonfiguration existiert.
- [x] Docker-macvlan-Netze können per Dry-Run/Apply-Skript erzeugt werden.
- [x] Container-Routen sind konfigurierbar.
- [x] Runtime-Entrypoint generiert Squid-Konfigurationen aus Environment-Werten.
- [x] Firewall-/pfSense-Regelplan kann aus `.env` ausgegeben werden.

### GitHub-Repository

- [x] Top-Level `LICENSE` entspricht Squid `COPYING`.
- [x] `CONTRIBUTING.md` existiert.
- [x] `SECURITY.md` existiert.
- [x] `CHANGELOG.md` existiert.
- [x] `.gitignore` und `.gitattributes` existieren.
- [x] GitHub-CI existiert.
- [x] Issue-/PR-Templates existieren.
- [x] README enthält Architektur, Deployment, Sicherheit, MITM, Limitationen und Verzeichnisstruktur.
- [x] Architekturdiagramm und pfSense/Snort-Screenshots sind unter `docs/assets/` enthalten.

### Tests

- [x] Repository-Vertrag wird mit `pytest` geprüft.
- [x] Shell-Syntax wird mit `bash -n` geprüft.
- [x] Patch-Export wurde per Dry-Run gegen rekonstruierte Clean-Quelle geprüft.
- [x] Compose-Datei wurde als YAML geparst.

## Soll-Kriterien

- [x] Docker-Build trennt Build-Stage und Runtime-Stage.
- [x] Host-/Docker-Netzwerksetup ist dry-run-fähig.
- [x] pfSense/Snort-Regelplan ist aus derselben `.env` ableitbar.
- [x] Dokumentation erklärt, warum WAN nicht der richtige Payload-Inspection-Punkt ist.
- [x] Dokumentation erklärt QUIC/HTTP3-Bypass und UDP/443-Block.
- [x] Dokumentation erklärt Docker-macvlan-Limitationen.
- [ ] Produktive Domain-Bump-/Splice-/Bypass-Policy finalisiert.
- [ ] Prometheus-/Metrik-Export ergänzt.
- [ ] Vollautomatischer Live-IPS-Test auf Zielhardware ergänzt.

## Nicht akzeptabel

- [x] Keine Verdict-API zwischen Proxy und IDS/IPS.
- [x] Kein Silent-Allow bei internen Fehlern.
- [x] Kein internes CONNECT im Transit.
- [x] Kein WebSocket/Upgrade im MVP.
- [x] Kein HTTP/2/HTTP/3/QUIC im MVP-Pfad.
- [x] Keine Veröffentlichung privater CA-Schlüssel.
- [x] Keine Malware-Blockseite durch den Proxy.

## Bewusste Restgrenzen

- Response-Kompression ist nur per `Accept-Encoding: identity` reduziert; Origins können trotzdem komprimieren.
- Produktivbetrieb braucht rechtliche, organisatorische und technische MITM-Freigabe.
- Docker wurde in dieser Ausführungsumgebung nicht real gebaut, weil kein Docker-Daemon installiert war.
- Der finale Live-DROP-Test muss auf dem Zielhost mit echtem pfSense/Snort- oder OPNsense/Suricata-Pfad erfolgen.
