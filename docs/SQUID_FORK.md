# Squid-Fork-Umsetzung

Dieses Repository enthaelt neben der Python-Referenzimplementierung einen
echten Squid-Fork-Hook unter:

```text
squid-fork/squid
```

Die Quelle wurde aus dem offiziellen Squid-Repository geklont. Der Fork ist
kein reines Konfigurationsprofil, sondern enthaelt eigenen Code unter:

```text
squid-fork/squid/src/squidng/Transit.h
squid-fork/squid/src/squidng/Transit.cc
squid-fork/squid/src/FwdState.cc
squid-fork/squid/src/http.cc
squid-fork/squid/src/Makefile.am
```

Baseline:

```text
Squid HEAD: d808a7c
```

Zusaetzlich liegt der auf Squid 6.14 getestete Release-Patch hier:

```text
squid-fork/patches/squid-ng-squid-6.14.patch
```

Die direkt nutzbaren Build-, Konfigurations- und Testartefakte liegen unter:

```text
release/
```

Der Einstieg fuer den Aufbau der Testtopologie ist:

```text
release/README.md
docs/SQUID_FORK_QUICKSTART.md
```

## Ziel des ersten Fork-Schritts

Der erste Squid-Patch setzt den internen Request-Vertrag fuer den dedizierten
Transit-Peer um:

```text
squid SSL-Bump/decrypt role
  -> HTTP/1.1 absolute-form cleartext
  -> cache_peer name=squid-ng-encrypt
  -> squid-ng-encrypt role
```

Der Peer-Name ist bewusst fest definiert:

```text
squid-ng-encrypt
```

Nur dieser Peer wird als squid-ng-Klartext-Transit behandelt. Alle anderen
Squid-Pfade behalten das normale Squid-Verhalten.

## Geaenderter Squid-Pfad

In `src/http.cc` entscheidet Squid beim Bauen des Upstream-Requests, ob die
Request-Line als origin-form oder absolute-form geschrieben wird.

Normaler Squid-Pfad:

```text
GET /path HTTP/1.1
```

squid-ng-Transit-Pfad:

```text
GET https://example.org/path HTTP/1.1
```

Dazu erkennt der Fork den ausgewaehlten `cache_peer` und erzwingt fuer
`squid-ng-encrypt`:

```text
absolute-form Request-Line
Accept-Encoding: identity
Connection: close
kein Upgrade-Header
kein Request-Body mit unbekannter Laenge
```

## Beispielkonfiguration fuer die Decrypt-Rolle

Die konkrete Squid-Konfiguration haengt von der lokalen TLS-/CA-Ausstattung ab.
Der relevante Teil ist der interne Peer:

```squidconf
cache_peer 10.0.20.20 parent 18081 0 no-query no-digest name=squid-ng-encrypt
never_direct allow all
cache_peer_access squid-ng-encrypt allow all
```

Der Decryptor muss weiterhin per SSL-Bump oder transparenter TLS-Umleitung
Client-TLS terminieren und HTTP/1.1 zum Squid-Fork-Pfad bringen.

Bei Browser-CONNECT plus SSL-Bump verhindert der Fork fuer genau diesen
Transit-Peer, dass Squid erneut einen CONNECT-Tunnel oder TLS zur Parent-
Instanz aufbaut. Der Parent `squid-ng-encrypt` bekommt nach dem Bump normalen
HTTP/1.1-Klartext in absolute-form.

## Fail-Closed-Grenzen im Fork

Der Fork bricht den Transit fuer diese Faelle ab, bevor ein interner Request an
`squid-ng-encrypt` gesendet wird:

```text
Upgrade/WebSocket
Request-Body ohne bekannte Content-Length
```

Damit wird verhindert, dass Squid fuer den internen Transit einen Body mit
unklarer Laenge sendet. Im getesteten Squid-6.14-Fork wurde zusaetzlich
nachgewiesen:

```text
chunked Client-Request
  -> Squid dechunked
  -> interner Transit mit Content-Length
  -> Body-Bytes unveraendert sichtbar
```

Ein reiner Header-Remove ohne Body-Dechunking wird nicht verwendet.

## Remote-Verifikation

Der Patch `squid-fork/patches/squid-ng-squid-6.14.patch` wurde auf einem
Linux-Testhost ausschliesslich unter diesem Arbeitsverzeichnis gebaut und
getestet:

```text
/home/philo/squid-ng/codex-squid-fork-20260603
```

Build:

```text
Squid 6.14 Release-Tarball
SHA-256: 9eafe06f58a199b918e79d33d8aa03afb9ae0c11d18974dca0b44c2669cab6dd
configure: OK
make: OK
make install in isolierten Prefix: OK
```

Runtime-Tests:

```text
Decryptor-Transit-Hook gegen Fake-Peer: OK
chunked Request wird dechunked und mit Content-Length weitergegeben: OK
Encryptor-Squid akzeptiert absolute-form HTTPS und spricht TLS/H1 upstream: OK
Zwei-Squid-Kette Decryptor -> Encryptor -> TLS-Upstream: OK
Python Evidence-Lab remote: all_markers_present = true
Suricata Offline-PCAP-Test remote: 4/4 SQUID-NG Alerts
Browser-CONNECT plus SSL-Bump Release-Gate remote: OK
```

Der Browser-CONNECT-Gate prueft konkret:

```text
CONNECT wird mit 200 Connection established akzeptiert
Decryptor nutzt FIRSTUP_PARENT/127.0.0.1
Encryptor sieht POST und keinen CONNECT-Tunnel
Upstream erhaelt TLS/H1 origin-form
Upstream erhaelt keine absolute-form
Accept-Encoding wird zu identity normalisiert
Request-Body und Response-Body laufen end-to-end
```

Remote-Artefakte:

```text
runtime/squid-fork-transit-contract
runtime/squid-fork-transit-chunked-dechunk
runtime/squid-fork-encryptor-contract
runtime/squid-fork-full-chain
runtime/python-evidence
runtime/suricata-detection
runtime/browser-connect-release-gate
```

## Noch nicht fertig im Squid-Fork

Der aktuelle Fork-Schritt ist pre-production-testbar, aber noch nicht
automatisch produktionsfertig. Noch offen fuer echte Produktion sind:

```text
Response-Dekompression im Squid-Fork
Policy-Aktionen bump/deny/splice im Squid-Fork
Suricata/Snort-Inline-IPS-Lab mit Drop/Reject/Reset
finale Produktionsfreigabe fuer Zertifikats-CA, SSL-Bump und Domain-Policy
```

Wichtig: `Transfer-Encoding` wird nicht per Header-Policy entfernt. Ein reines
Entfernen des Headers ohne Body-Dechunking wuerde den HTTP-Body korrumpieren.
Der Squid-6.14-Runtime-Test zeigt, dass chunked Requests dechunked und intern mit
`Content-Length` weitergegeben werden.

## Verifikation im Release-Kandidaten

Der GitHub-Release-Kandidat wurde statisch geprüft:

```text
python3 -m pytest -q
bash -n release/scripts/*.sh release/network/*.sh release/docker/*.sh
patch --dry-run -p2 gegen rekonstruierte Clean-Quelle
```

Der Docker-/Squid-Build muss auf dem Zielhost mit Docker-Daemon oder nativer Linux-Build-Toolchain final ausgeführt werden:

```bash
docker compose build --no-cache
# oder
PREFIX=/opt/squid-ng release/scripts/build-squid-ng.sh
```
