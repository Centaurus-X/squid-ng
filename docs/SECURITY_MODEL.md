# Sicherheitsmodell

## Grundsatz

`squid-ng` ist ein TLS-MITM-System für kontrollierte Labor-, Appliance- und Unternehmensumgebungen. Es darf nur mit ausdrücklicher Berechtigung eingesetzt werden.

Der wichtigste Architekturvertrag:

```text
squid-ng macht Traffic sichtbar.
IDS/IPS entscheidet.
squid-ng erzeugt keinen Malware-Verdict und keine Malware-Blockseite.
```

## Verdict-Modell

Erlaubte Blocksignale sind ausschließlich Netzwerkereignisse:

```text
PASS   Stream läuft weiter
DROP   Timeout auf Proxy-/Client-Seite
RESET  Connection reset
REJECT Fehler beim Lesen oder Schreiben
```

Nicht erlaubt:

```text
REST Verdict API
gRPC Verdict API
ICAP/eCAP als Verdict-Pfad
Message Queue Verdict
Proxy-interne Malwareentscheidung
```

## MITM-Risiko

Der Decryptor erzeugt dynamische Zertifikate mit einer lokalen Root-CA. Der private CA-Schlüssel ist hochsensibel.

Pflichtmaßnahmen:

- CA-Schlüssel nur auf autorisierten Systemen speichern.
- Dateirechte restriktiv setzen.
- Backup, Rotation und Widerruf planen.
- CA-Zertifikat nur auf autorisierten Clients vertrauen lassen.
- Logs und PCAPs als sensible Daten behandeln.
- Bump-/Splice-/Bypass-Policy definieren.

## Bedrohungen

### HTTP Request Smuggling

Besonders kritisch:

```text
Content-Length + Transfer-Encoding
mehrere Content-Length Header
obs-fold Header
Whitespace-Tricks in Headernamen
absolute URI Host ungleich Host-Header
Nullbytes
```

Regel: ablehnen, nicht reparieren.

### Protokoll-Escape

Verboten:

```text
CONNECT intern
Upgrade
WebSocket
HTTP/2
HTTP/3
QUIC
```

UDP/443 muss im Netzpfad blockiert werden, wenn Clients HTTP/3/QUIC nutzen könnten.

### Kompression

Für IDS/IPS-Inspection ist Klartextinhalt entscheidend. Daher im MVP:

```text
Accept-Encoding: identity
```

Das ist eine Request-Präferenz. Origins können trotzdem komprimieren. Response-Dekompression bleibt ein produktionsrelevanter Meilenstein.

## Fail-Closed Verhalten

Bei Fehlern gilt:

```text
Parserfehler       -> 400 oder Verbindung schließen
Upstream Fehler    -> 502 oder Verbindung schließen
IPS DROP           -> Timeout sichtbar machen
TLS Fehler         -> Verbindung schließen
Policy Fehler      -> 403 oder Verbindung schließen
```

Kein Silent Allow.

## Produktionshärtung

- Decryptor-Port nur für erlaubte Client-Netze öffnen.
- Encryptor-Port nur für den Decryptor öffnen.
- Direkten Client-Ausgang auf 80/443/UDP443 kontrollieren.
- Snort/Suricata im Inline-Drop-Modus betreiben.
- Monitoring für Timeouts, Drops, TLS-Fehler und Squid-Prozesszustand ergänzen.
- Datenschutz- und Aufbewahrungsregeln für Logs definieren.
