# Implementierungsplan

## Phase 1 - Parser und Normalizer

Status: umgesetzt.

Module:

```text
squid_ng.http_parse
squid_ng.http_normalize
squid_ng.security
squid_ng.uri
```

Ergebnis:

- Request-Line und Response-Line werden strikt geparst.
- Header werden bytes-orientiert geparst.
- obs-fold, Nullbytes und bare LF/CR werden abgelehnt.
- Hop-by-hop Header und per `Connection` benannte Header werden entfernt.
- `Accept-Encoding: identity` und `Connection: close` werden gesetzt.
- absolute-form, origin-form und Host/URI-Abgleich sind getestet.

## Phase 2 - Encryptor

Status: umgesetzt.

Modul:

```text
squid_ng.encryptor
```

Ergebnis:

- TCP Listener fuer internen HTTP/1.1 cleartext.
- absolute-form und `https` werden erzwungen.
- Host-Header wird gegen absolute URI geprueft.
- Upstream-TLS nutzt SNI, ALPN `http/1.1` und Zertifikatsvalidierung.
- Upstream Request-Line wird zu origin-form umgeschrieben.
- Request-Body wird nach `Content-Length` gestreamt.
- Response wird bis EOF zurueckgestreamt.

## Phase 3 - Decryptor und CA

Status: umgesetzt.

Module:

```text
squid_ng.decryptor
squid_ng.cert_authority
```

Ergebnis:

- TLS Server Listener fuer Client-Verbindungen.
- Lokale CA wird geladen oder bei Erststart erzeugt.
- Dynamische Host-Zertifikate werden erzeugt und gecacht.
- ALPN-Angebot ist auf `http/1.1` begrenzt.
- Client Request wird zu interner absolute-form umgeschrieben.
- Header werden vor der Inspection-Zone normalisiert.
- Response vom Encryptor wird ueber die Client-TLS-Session zurueckgestreamt.

## Phase 4 - Lab

Status: lokales Evidence-Lab und Suricata Offline-PCAP-Lab umgesetzt. Live- oder
Inline-IDS-Nachweis offen.

Dateien:

```text
lab/docker-compose.yml
lab/suricata/local.rules
lab/suricata/rules/local.rules
lab/suricata/docker-compose.yml
lab/snort/local.rules
scripts/run_evidence_lab.py
scripts/run_suricata_detection_lab.sh
```

Hinweis: Das Lab dokumentiert die Klartextsichtbarkeit. Eine echte Inline-IPS
Topologie braucht weiterhin einen passenden Packet-I/O-Pfad wie NFQUEUE,
AF_PACKET, Bridge oder TAP.

Das lokale Evidence-Lab nutzt einen TCP-Tap nur als Testwerkzeug und schreibt
die internen HTTP-Bytes nach `var/evidence/`. Es ersetzt keinen IDS-Nachweis.

Das Suricata Detection-Lab erzeugt aus diesen Bytes eine Offline-PCAP und
Regeln fuer Host, URI, Request-Body und EICAR-Response-Body. Vor einer
produktionsnahen Szenariofreigabe muessen weiterhin Live- oder Inline-IDS-
Ergebnisse im konkreten Netzwerkpfad belegen, dass Drop/Reject/Reset korrekt
wirkt.

## Phase 5 - Hardening

Status: MVP-Hardening umgesetzt, weitere Produktionshaertung offen.

Umgesetzt:

- Request-Line Limit.
- Header Size Limit.
- Header Count Limit.
- Connect Timeout.
- Read Timeout.
- JSON-Zeilen-Logging.
- Kontrollierte HTTP-Fehlerantworten.

Offen fuer spaetere Iterationen:

- Chunked-Streaming.
- Prometheus-Metriken.
- Domain-Bypass-Policy.
- Lasttests mit sehr grossen Downloads.
- Produktionsreife Deployments fuer konkrete Inline-IPS-Pfade.

## Phase 6 - Squid-Fork

Status: Fork-Hook umgesetzt. Squid-6.14-Release-Patch remote gebaut und mit
zwei Squid-Instanzen gegen lokalen TLS-Upstream sowie Browser-CONNECT plus
SSL-Bump getestet.

Dateien:

```text
squid-fork/squid/src/squidng/Transit.h
squid-fork/squid/src/squidng/Transit.cc
squid-fork/squid/src/FwdState.cc
squid-fork/squid/src/http.cc
squid-fork/squid/src/Makefile.am
docs/SQUID_FORK.md
docs/SQUID_FORK_QUICKSTART.md
tests/test_squid_fork_contract.py
squid-fork/patches/squid-ng-squid-6.14.patch
release/
```

Ergebnis:

- Der dedizierte `cache_peer` mit Namen `squid-ng-encrypt` wird als
  squid-ng-Klartext-Transit erkannt.
- Squid sendet an diesen Peer absolute-form statt origin-form.
- Der Transit-Peer erhaelt `Accept-Encoding: identity`.
- Der Transit-Peer erhaelt `Connection: close`.
- `Upgrade` wird fuer den Transit-Peer entfernt.
- Request-Bodies ohne bekannte `Content-Length` werden fuer den Transit-Peer
  fail-closed abgelehnt, damit Squid kein internes Chunked ohne Dechunking
  erzeugt.
- Statische Tests schuetzen den Fork-Vertrag in dieser Workspace-Umgebung.
- Der Squid-6.14-Fork wurde remote mit `configure`, `make` und `make install`
  in einem isolierten Prefix gebaut.
- Der Squid-6.14-Fork dechunked chunked Requests und gibt intern
  `Content-Length` plus klare Body-Bytes weiter.
- Eine Squid-native Encryptor-Instanz akzeptiert absolute-form HTTPS und spricht
  TLS/H1 origin-form zum Upstream.
- Eine Zwei-Squid-Kette Decryptor-Transit -> Encryptor -> TLS-Upstream ist
  getestet.
- Browser-CONNECT plus SSL-Bump laeuft end-to-end durch dieselbe Zwei-Squid-
  Kette. Der Encryptor sieht POST/GET statt CONNECT, und der Upstream sieht
  origin-form ueber TLS/H1.
- Release-Artefakte fuer Build, CA-Erzeugung, Rollen-Konfiguration, systemd,
  Docker-Build und Suricata-Live-Test sind vorbereitet.

Offen:

- Response-Dekompression fuer unerwartet komprimierte Upstream-Antworten.
- Suricata/Snort-Live-Inline-Lab mit dem Squid-Binary nachweisen.
