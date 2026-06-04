# Suricata Live-Testprofil

Dieses Profil ist ein Sichtbarkeitsnachweis fuer den squid-ng-Klartextpfad. Es
ist keine Produktionsregelbasis.

## Ausfuehrung

```bash
sudo release/scripts/run-suricata-live.sh <interface>
```

Beispiel:

```bash
sudo release/scripts/run-suricata-live.sh eth1
```

Die Alerts werden in `var/suricata-live/eve.json` geschrieben, sofern kein
anderes `LOG_DIR` gesetzt ist.

## Erwartete SIDs

```text
9901001  HTTP Host sichtbar
9901002  URI sichtbar
9901003  Request-Body sichtbar
9901004  EICAR Response-Body sichtbar
```

## EICAR-Test

Eine harmlose EICAR-Testdatei muss ueber den Browser oder curl durch den
Proxy-Pfad geladen werden. Der Response-Body muss im Klartextpfad zwischen
Encryptor und Decryptor sichtbar sein.
