# Testplan

## Automatisierte Unit Tests

Status: umgesetzt.

### Parser

- gueltige Request-Line origin-form.
- gueltige Request-Line absolute-form.
- ungueltige Request-Line.
- HTTP/2 Preface wird abgelehnt.
- Headernamen mit ungueltigen Zeichen.
- Header mit Nullbyte.
- obs-fold.
- doppelte gleiche Content-Length.
- doppelte unterschiedliche Content-Length.

### Normalizer

- Hop-by-hop Header werden entfernt.
- Per `Connection` benannte Header werden entfernt.
- `Accept-Encoding` wird `identity`.
- `Connection` wird `close`.
- Host aus URI und Host-Header stimmen ueberein.
- Host mismatch wird abgelehnt.

### Security

- CL.TE wird abgelehnt.
- TE.CL wird abgelehnt.
- `Transfer-Encoding` wird im MVP fail-closed abgelehnt.
- Upgrade wird abgelehnt.
- CONNECT intern wird abgelehnt.

### Zertifikate

- lokale CA wird erzeugt.
- Leaf-Zertifikate enthalten Subject Alternative Name.
- CA- und Leaf-Zertifikate enthalten Subject Key Identifier und Authority Key
  Identifier.
- Zertifikatscache verwendet versionierte Dateinamen.

## Automatisierte Integration Tests

Status: umgesetzt.

- Encryptor gegen lokalen TLS-Testserver.
- Decryptor + Encryptor gegen lokalen TLS-Testserver.
- POST Body wird korrekt weitergereicht.
- Response Body wird durch die Kette zurueckgegeben.
- Host-Mismatch wird vor jedem Upstream-Connect abgelehnt.
- WebSocket/Upgrade wird vor internem Forwarding abgelehnt.
- Lokales Evidence-Lab schreibt internen absolute-form Request und interne
  cleartext Response mit EICAR-Testinhalt.
- Suricata Detection-Lab erzeugt PCAP mit internem HTTP-Klartext und erwarteten
  SIDs.

## Noch offene Szenario- und IDS/IPS-Tests

Diese Punkte sind Pflicht vor einer Freigabe fuer das konkrete Zielsystem:

- PCAP-Nachweis: Suricata sieht HTTP Host.
- PCAP-Nachweis: Suricata sieht URI.
- PCAP-Nachweis: Suricata sieht User-Agent.
- PCAP-Nachweis: Suricata sieht Request Body.
- PCAP-Nachweis: Suricata sieht Response Body.
- EICAR- oder Malware-Testdatei wird im Klartextpfad sichtbar.
- Suricata File Extraction funktioniert fuer Response Bodies.
- Snort-Regeln triggern auf Host/Header/Body.
- IPS drop erzeugt kein Silent Allow.
- IPS reject/reset erzeugt kontrolliertes Fehlerverhalten.
- Timeout bei Drop mitten im Body wird kontrolliert behandelt.
- grosse Downloads werden in einem Lasttest gestreamt.
- chunked Responses bleiben bis zur Implementierung blockiert oder werden nach
  separater Chunked-Implementierung korrekt gestreamt.

## Lokales Evidence-Lab

Status: umgesetzt.

Das Evidence-Lab ist ein automatisierter Klartextnachweis ohne echtes IDS. Es
schreibt:

- `internal_request.http`
- `internal_response.http`
- `client_response.http`
- `summary.json`

Der Test ist erfolgreich, wenn alle Marker in `summary.json` true sind. Die
Szenariofreigabe braucht trotzdem den echten IDS/PCAP-Nachweis aus der Liste
oben.

## Suricata Detection-Lab

Status: umgesetzt als Offline-PCAP-Lab.

Das Lab erzeugt:

- `var/suricata-detection/internal_cleartext.pcap`
- `var/suricata-detection/summary.json`
- Evidence-Artefakte unter `var/suricata-detection/evidence/`

Wenn Suricata installiert ist, kann `scripts/run_suricata_detection_lab.sh` die
Engine direkt gegen die PCAP laufen lassen. Ein Live- oder Inline-IPS-Nachweis
bleibt offen.
