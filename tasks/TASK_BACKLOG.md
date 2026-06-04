# squid-ng Task Backlog fuer Codex

## Aktueller Stand

- T0 bis T6 sind als Core-Proxy-MVP umgesetzt und getestet.
- T7 ist als Beispiel-Lab vorhanden, aber nicht als produktive Inline-IPS
  Topologie automatisiert.
- Lokales Evidence-Lab fuer internen Klartextrequest und Klartextresponse ist
  automatisiert.
- Suricata Detection-Lab erzeugt eine Offline-PCAP fuer den internen
  Klartextpfad.
- Erster echter Squid-Fork liegt unter `squid-fork/squid` und erzwingt fuer den
  Peer `squid-ng-encrypt` absolute-form sowie Transit-Header-Policy.
- Squid-6.14-Release-Patch liegt unter
  `squid-fork/patches/squid-ng-squid-6.14.patch` und wurde remote gebaut.
- Browser-CONNECT plus SSL-Bump laeuft im Remote-Release-Gate durch die
  Zwei-Squid-Kette.
- Release-Artefakte fuer Build, CA, systemd, Docker-Build, Rollen-Konfiguration
  und Suricata-Live-Test liegen unter `release/`.
- T8 ist fuer MVP-Hardening umgesetzt.
- `Transfer-Encoding` wird im MVP fail-closed abgelehnt, bis Chunked-Streaming
  korrekt implementiert und getestet ist.
- Letzter erfolgreicher Check: `compileall`, `pytest -q`, `ruff check .`.
- Szenariofreigabe bleibt offen, bis PCAP-/IDS-Nachweise fuer den konkreten
  Netzwerkpfad erbracht sind.

## T0 - Repository vorbereiten

- [x] `pyproject.toml` pruefen.
- [x] Paketstruktur unter `src/squid_ng/` vervollstaendigen.
- [x] `pytest` lauffaehig machen.
- [x] `python -m compileall src tests` muss funktionieren.

## T1 - HTTP Parser

- [x] `parse_request_line` implementieren.
- [x] `parse_response_line` implementieren.
- [x] `parse_headers` implementieren.
- [x] Headernamen validieren.
- [x] obs-fold ablehnen.
- [x] Nullbytes ablehnen.
- [x] Tests ergaenzen.

## T2 - Security Validator

- [x] `validate_no_smuggling` implementieren.
- [x] CL.TE ablehnen.
- [x] TE.CL ablehnen.
- [x] unterschiedliche Content-Length ablehnen.
- [x] Upgrade ablehnen.
- [x] internes CONNECT ablehnen.
- [x] Tests ergaenzen.

## T3 - URI Normalisierung

- [x] absolute URI parsen.
- [x] Host/Port/Scheme extrahieren.
- [x] Host-Header abgleichen.
- [x] origin-form erzeugen.
- [x] absolute-form erzeugen.
- [x] Tests ergaenzen.

## T4 - Header Normalizer

- [x] Hop-by-hop Header entfernen.
- [x] `Accept-Encoding: identity` setzen.
- [x] `Connection: close` setzen.
- [x] Proxy-Header entfernen.
- [x] Tests ergaenzen.

## T5 - Encryptor MVP

- [x] TCP Listener implementieren.
- [x] cleartext HTTP Request lesen.
- [x] absolute-form erzwingen.
- [x] TLS upstream verbinden.
- [x] origin-form upstream senden.
- [x] Response zurueckstreamen.
- [x] Integrationstest ergaenzen.

## T6 - Decryptor MVP

- [x] TLS Server Listener implementieren.
- [x] CA laden oder bei Erststart erzeugen.
- [x] dynamische Zertifikate erzeugen.
- [x] Client Request lesen.
- [x] absolute-form intern senden.
- [x] Response zurueckgeben.
- [x] Integrationstest ergaenzen.

## T7 - Lab und IDS

- [x] Docker Compose Lab ergaenzen.
- [x] Suricata Beispielregeln ergaenzen.
- [x] Snort Beispielregeln ergaenzen.
- [x] Lokales Evidence-Lab fuer Request-/Response-Klartext ergaenzen.
- [x] Suricata Detection-Lab mit PCAP und Regeln ergaenzen.
- [ ] EICAR Testskript automatisieren.
- [x] Drop/Timeout Verhalten dokumentieren.

## T8 - Hardening

- [x] Header Size Limit.
- [x] Request Line Limit.
- [x] Header Count Limit.
- [x] Idle/Read Timeout.
- [x] Connect Timeout.
- [x] Logging verbessern.
- [x] Fehlerseiten vorbereiten.

## T9 - Abschluss

- [x] README aktualisieren.
- [x] Akzeptanzkriterien abhaken.
- [x] Sicherheitsmodell pruefen.
- [x] `pytest -q`, `ruff check .` und `compileall` ausfuehren.

## T10 - Squid-Fork

- [x] Offizielle Squid-Quelle unter `squid-fork/squid` ablegen.
- [x] Eigenes squid-ng Transit-Modul ergaenzen.
- [x] Peer `squid-ng-encrypt` als dedizierten Klartext-Transit markieren.
- [x] Squid-Upstream-Request-Line fuer diesen Peer auf absolute-form schalten.
- [x] `Accept-Encoding: identity`, `Connection: close` und Upgrade-Entfernung
  fuer den Transit-Peer erzwingen.
- [x] Request-Body ohne bekannte Content-Length fuer Transit-Peer fail-closed
  ablehnen.
- [x] Statische Tests fuer den Fork-Vertrag ergaenzen.
- [x] Fork-Status und offene Grenzen dokumentieren.
- [x] Squid-6.14-Fork auf Linux mit Build-Abhaengigkeiten kompilieren.
- [x] Chunked Request im Squid-6.14-Fork dechunked mit Content-Length
  weitergeben.
- [x] Encryptor-Rolle Squid-native als TLS-Upstream-Bridge testen.
- [x] Zwei-Squid-Kette mit lokalem TLS-Upstream testen.
- [x] Browser-CONNECT plus SSL-Bump End-to-End-Test fuer Squid-Fork ergaenzen.
- [x] SSL-Bump Secure-Connect-Phase so routen, dass CONNECT-Browsertraffic
  durch die Zwei-Squid-Kette statt direkt als Parent-Tunnel laeuft.
- [x] Build-Skript fuer den Squid-Fork ergaenzen.
- [x] Decryptor-/Encryptor-Konfiguration fuer die Test-IP-Topologie ergaenzen.
- [x] Firefox-/CA-Step-by-step-Anleitung ergaenzen.
- [x] systemd Units und Docker-Buildfile ergaenzen.
- [x] Suricata-Live-Testprofil ergaenzen.
- [ ] Squid-Fork mit Suricata/Snort im Live-Inline-Lab testen.

## Spaetere Folgearbeit

- [ ] Chunked-Streaming korrekt implementieren und testen.
- [ ] Prometheus-Metriken ergaenzen.
- [x] Domain-Deny-Policy definieren.
- [ ] Domain-Splice/Bypass-Policy mit Raw-Tunnel definieren.
- [ ] Lasttests mit grossen Downloads automatisieren.
- [x] Offline-PCAP-Test fuer Host, URI, Header, Request-Body und Response-Body.
- [ ] EICAR/Malware-Download-Test ueber Response-Body/File-Extraction.
- [ ] IPS-Drop/Reset/Timeout-Verhalten im echten Inline-Pfad testen.
- [ ] Snort-Lab mit ausfuehrbarem Testpfad ergaenzen.
- [ ] Squid-Fork-CI fuer Linux-Buildhost ergaenzen.
