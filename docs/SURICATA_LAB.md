# Suricata Detection Lab

## Ziel

Dieses Lab erzeugt eine Suricata-lesbare PCAP aus dem internen squid-ng
Klartextpfad. Es ist ein Detection-Nachweis fuer HTTP-Host, URI, Request-Body
und Response-Body inklusive EICAR-Testinhalt.

Es ist noch kein Inline-IPS-Nachweis.

## Artefakte erzeugen

Ohne Installation:

```bash
PYTHONPATH=src python -m squid_ng.suricata_lab --output-dir var/suricata-detection
```

Mit Shell-Script:

```bash
bash scripts/run_suricata_detection_lab.sh var/suricata-detection
```

Erzeugte Dateien:

```text
var/suricata-detection/internal_cleartext.pcap
var/suricata-detection/summary.json
var/suricata-detection/evidence/internal_request.http
var/suricata-detection/evidence/internal_response.http
```

## Suricata ausfuehren

Wenn Suricata lokal installiert ist:

```bash
suricata \
  -r var/suricata-detection/internal_cleartext.pcap \
  -S lab/suricata/rules/local.rules \
  -l var/suricata-detection/suricata \
  -k none
```

Alternativ mit Docker Compose:

```bash
cd lab/suricata
docker compose run --rm suricata-detection
```

Vor dem Docker-Run muss `var/suricata-detection/internal_cleartext.pcap`
existieren.

## Erwartete Regeln

Regeldatei:

```text
lab/suricata/rules/local.rules
```

Erwartete SIDs:

```text
9900001  HTTP Host sichtbar
9900002  URI sichtbar
9900003  Request-Body sichtbar
9900004  EICAR Response-Body sichtbar
```

## Grenzen

Die PCAP wird aus dem Evidence-Lab erzeugt. Damit ist nachgewiesen, dass die
internen squid-ng HTTP-Bytes fuer eine IDS-Engine parsebar sind. Der naechste
Schritt fuer eine produktionsnahe Freigabe ist eine echte Topologie:

```text
decryptor -> Suricata/Snort live oder inline -> encryptor
```

Dann muessen Alerts aus Live-Traffic oder Inline-Drop/Reject nachgewiesen
werden.
