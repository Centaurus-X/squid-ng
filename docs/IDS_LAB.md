# IDS/IPS Lab-Nachweise

## Ziel

Der Core-Proxy-MVP beweist per automatisierten Tests, dass der Datenpfad

```text
Client TLS/H1 -> decryptor -> HTTP/1.1 cleartext -> encryptor -> TLS/H1 upstream
```

funktioniert. Fuer die Szenariofreigabe muss zusaetzlich im konkreten
Netzwerkpfad gezeigt werden, dass Suricata oder Snort den Klartext wirklich
sieht.

## Lokales Evidence-Lab

Das lokale Evidence-Lab ist ein reproduzierbarer Vorabnachweis. Es startet:

```text
Client TLS
  -> squid-ng-decrypt
  -> Lab-TCP-Tap
  -> squid-ng-encrypt
  -> TLS-Upstream-Testserver
```

Der Lab-TCP-Tap schreibt die echten internen Bytes mit. Er ist nur ein
Testwerkzeug und kein squid-ng Betriebsprotokoll.

Ausfuehrung ohne Installation:

```bash
PYTHONPATH=src python scripts/run_evidence_lab.py --output-dir var/evidence
```

Erwartete Marker in `var/evidence/summary.json`:

```json
{
  "all_markers_present": true
}
```

Wichtige Artefakte:

```text
var/evidence/internal_request.http
var/evidence/internal_response.http
var/evidence/client_response.http
var/evidence/summary.json
```

`internal_request.http` muss unter anderem enthalten:

```http
POST https://127.0.0.1:<port>/evidence/download.bin?case=cleartext HTTP/1.1
Host: 127.0.0.1:<port>
User-Agent: squid-ng-evidence-client
Accept-Encoding: identity
Connection: close
```

`internal_response.http` muss den EICAR-Teststring im Body enthalten. Damit ist
gezeigt, dass Request- und Response-Richtung im internen HTTP-Strom inspizierbar
sind.

## Echter Suricata/Snort-Nachweis

Ein offline Detection-Lab fuer Suricata ist in `docs/SURICATA_LAB.md`
dokumentiert. Es erzeugt eine PCAP aus dem internen Klartextpfad und prueft die
Regeln aus `lab/suricata/rules/local.rules`.

Der naechste Freigabeschritt fuer eine produktionsnahe Topologie muss ohne
Lab-TCP-Tap erfolgen. Decryptor und Encryptor muessen so platziert werden, dass
der interne TCP-Pfad von Suricata oder Snort live gesehen wird.

Beispiele:

```text
decryptor Host A -> Suricata/Snort inline -> encryptor Host B
```

oder lokal:

```text
decryptor -> Loopback/NFQUEUE/AF_PACKET/pcap Capture -> encryptor
```

Wenn beide Rollen nur ueber `127.0.0.1` sprechen, muss das IDS explizit auf
Loopback oder einen passenden Netfilter-/AF_PACKET-Pfad angesetzt werden.

## Pflichtmarker fuer PCAP/IDS

Vor einer Szenariofreigabe muessen diese Inhalte in PCAP, Suricata-Events oder
Snort-Alerts nachgewiesen werden:

- HTTP Host.
- URI.
- User-Agent.
- Request-Body.
- Response-Body.
- Dateiinhalt bei Download.
- EICAR-Testinhalt oder eine kontrollierte Testdatei.
- Drop/Reject/Reset/Timeout erzeugt kein Silent Allow.

## Beispielregeln

Suricata:

```text
lab/suricata/local.rules
```

Snort:

```text
lab/snort/local.rules
```

Die Regeln sind bewusst einfach gehalten. Sie beweisen Sichtbarkeit, nicht
Produktionsqualitaet.
