# Remote-Preproduction-Ergebnisse

Datum: 2026-06-03

Arbeitsverzeichnis auf dem Testhost:

```text
/home/philo/squid-ng/codex-squid-fork-20260603
```

Alle erzeugten Dateien, Builds, Logs und Runtime-Artefakte lagen innerhalb
dieses Unterverzeichnisses.

## Lokale Repository-Checks

```text
python -m compileall -q src tests scripts: OK
python -m ruff check src tests scripts: OK
python -m ruff format --check src tests scripts: OK
python -m ruff check .: OK
python -m pytest -q: 80 passed
```

## Remote-Build

```text
Squid-Version: 6.14
Tarball-SHA-256: 9eafe06f58a199b918e79d33d8aa03afb9ae0c11d18974dca0b44c2669cab6dd
Patch: squid-fork/patches/squid-ng-squid-6.14.patch
patch --dry-run gegen Clean-Quelle: OK
configure: OK
make: OK
make install in isolierten Prefix: OK
```

## Remote-Runtime-Tests

```text
Decryptor-Transit-Hook gegen Fake-Peer: OK
chunked Request -> dechunked -> Content-Length: OK
Squid-native Encryptor absolute-form HTTPS -> TLS/H1 upstream: OK
Zwei-Squid-Kette Decryptor -> Encryptor -> TLS-Upstream: OK
Python Evidence-Lab: all_markers_present = true
Suricata Offline-PCAP-Test: 4/4 SQUID-NG Alerts
Browser-CONNECT plus SSL-Bump Release-Gate: OK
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

Browser-CONNECT plus SSL-Bump wurde mit Squid-nativer Konfiguration getestet:

```text
CONNECT akzeptiert: OK
Decryptor nutzt Parent squid-ng-encrypt: OK
Encryptor sieht POST statt CONNECT: OK
Upstream sieht TLS/H1 origin-form: OK
Upstream sieht keine absolute-form: OK
Accept-Encoding wird zu identity normalisiert: OK
Request-Body erreicht Upstream: OK
Response-Body erreicht Browser-Client: OK
```

## Noch offen

```text
Response-Dekompression bei unerwarteter Upstream-Kompression
Suricata/Snort Live-Inline-IPS-Test mit Drop/Reject/Reset
Produktionskonfiguration fuer CA, Domain-Policy und Bypass/Splice
```
