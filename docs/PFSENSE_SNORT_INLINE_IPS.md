# pfSense/Snort Inline-IPS für squid-ng

Dieses Dokument beschreibt die Firewall-/IPS-Seite der squid-ng-Architektur. Die Screenshots unter `docs/assets/` dokumentieren den getesteten pfSense/Snort-Stand.

## Zielpfad

```text
192.168.0.236:3128  Proxy1 / Decryptor
192.168.1.236:18081 Proxy2 / Encryptor

Klartext-Transit:
  192.168.0.236 <-> 192.168.1.236:18081
```

Das IDS/IPS muss genau diesen Transit sehen. Auf dem WAN ist der Payload wieder TLS-verschlüsselt und daher für EICAR/Malware-Payload-Erkennung nicht geeignet.

## Regelgrundsatz

```text
Clients dürfen zum Decryptor.
Decryptor darf zum Encryptor durch das IPS.
Encryptor darf zum Internet.
Clients sollen nicht direkt zu 80/443/UDP443 ins Internet.
```

## Regelplan

Erzeugen aus `.env`:

```bash
release/network/print-pfsense-rules.sh .env
```

Logische Regeln:

```text
PASS  TCP client_nets -> 192.168.0.236 port 3128
PASS  TCP 192.168.0.236 -> 192.168.1.236 port 18081
PASS  TCP 192.168.1.236 -> any port 80,443
BLOCK UDP client_nets -> any port 443
BLOCK TCP client_nets -> any port 80,443 optional, außer definierte Ausnahmen
```

## Snort/Suricata-Hinweise

- Interface: das Interface, das den Klartext-Transit sieht.
- Mode: Inline IPS / Drop, nicht nur Alert.
- Home Net: beide Proxy-Netze einschließen.
- Policy: Malware-/File-Regeln müssen Drop-Aktion haben.
- Test: EICAR muss im Response-Body erkannt und gedroppt werden.

## Erwartetes Blocking-Verhalten

```text
Snort/Suri erkennt Payload
  -> DROP
  -> TCP-Stream bleibt stehen
  -> Decryptor/Encryptor bekommt keinen sauberen Response
  -> Browser/curl läuft in Timeout oder Verbindungsfehler
```

`squid-ng` zeigt keine Malware-Seite an und fragt Snort nicht nach einem Verdict.

## Screenshot-Anhang

### Snort Alerts

![Snort Alerts](assets/pfsense-snort-alerts.png)

### Snort Interfaces

![Snort Interfaces](assets/pfsense-snort-interfaces.png)

### LAN0 Interface Settings

![Snort LAN0 Interface Settings](assets/pfsense-snort-lan0-interface-settings.png)

### LAN0 Categories

![Snort LAN0 Categories](assets/pfsense-snort-lan0-categories.png)

### Pass List

![Snort Pass List](assets/pfsense-snort-pass-list-edit.png)

### SID Management

![Snort SID Management](assets/pfsense-snort-sid-management.png)
