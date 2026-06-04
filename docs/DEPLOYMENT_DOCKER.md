# Docker-Deployment

Dieses Dokument beschreibt den Docker-Releasepfad. Der Docker-Pfad ist der bevorzugte Weg, weil Build und Runtime getrennt werden und die beiden Proxy-Rollen jeweils eigene Network Namespaces erhalten.

## Ziel

```text
Client-Netz
  -> squid-ng-decryptor Container 192.168.0.236:3128
  -> pfSense/OPNsense Inline-IPS
  -> squid-ng-encryptor Container 192.168.1.236:18081
  -> Internet
```

## Dateien

```text
compose.yml
release/config/squid-ng.env.example
release/docker/Dockerfile
release/docker/entrypoint.sh
release/network/apply-docker-macvlan.sh
release/network/apply-container-routes.sh
release/network/print-pfsense-rules.sh
```

## Konfiguration

```bash
cp release/config/squid-ng.env.example .env
nano .env
```

Wichtig sind die Parent-Interfaces. Sie müssen auf deinem Docker-Host existieren:

```bash
ip link show
```

Beispiel:

```text
SQUIDNG_P1_PARENT_IF=ens18
SQUIDNG_P2_PARENT_IF=ens19
```

Bei VLANs können die Parent-Interfaces zum Beispiel `eno1.10` und `eno1.20` heißen.

## Docker-Netze erzeugen

Dry-Run:

```bash
release/network/apply-docker-macvlan.sh .env
```

Anwenden:

```bash
sudo APPLY=1 release/network/apply-docker-macvlan.sh .env
```

macvlan ist bewusst gewählt, damit die Container wie echte Hosts im jeweiligen Netz auftreten. Dadurch kann eine externe Firewall den Klartext-Transit sehen. Ein rein lokales Docker-Bridge-Netz wäre für einen realen Inline-IPS-Nachweis meist falsch, weil der Verkehr nicht zwingend durch die Firewall läuft.

## Image bauen

```bash
docker compose build --no-cache
```

Der Build nutzt:

```text
Ubuntu 24.04 Build-Stage
  -> Squid-Fork kompilieren
  -> make install nach /opt/squid-ng
Ubuntu 24.04 Runtime-Stage
  -> nur Runtime-Pakete + /opt/squid-ng
```

## Start

```bash
docker compose up -d
```

Logs:

```bash
docker compose logs -f decryptor
docker compose logs -f encryptor
```

Health:

```bash
docker compose ps
```

## CA exportieren

```bash
docker cp squid-ng-decryptor:/etc/squid-ng/ca/mitm-ca.crt ./squid-ng-mitm-ca.crt
```

Der private Schlüssel bleibt im Docker-Volume und darf nicht exportiert werden:

```text
/etc/squid-ng/ca/mitm-ca.key
```

## Runtime-Konfiguration anzeigen

```bash
docker exec squid-ng-decryptor cat /etc/squid-ng/decryptor/squid.conf
docker exec squid-ng-encryptor cat /etc/squid-ng/encryptor/squid.conf
```

Alternativ vor dem Start:

```bash
SQUIDNG_PRINT_CONFIG=1 docker compose up decryptor
```

## Routen

Die Container setzen Routen beim Start, wenn `SQUIDNG_APPLY_ROUTES=1` gesetzt ist:

```text
Decryptor:
  ip route replace 192.168.1.0/24 via 192.168.0.12

Encryptor:
  ip route replace default via 192.168.1.12
```

Manuell nachziehen:

```bash
sudo APPLY=1 release/network/apply-container-routes.sh .env
```

## Prüfung

```bash
curl -x http://192.168.0.236:3128 \
  --cacert ./squid-ng-mitm-ca.crt \
  https://example.org/
```

Encryptor-Log prüfen:

```bash
docker exec squid-ng-encryptor tail -n 50 /var/log/squid-ng/encryptor/access.log
```

Der Encryptor soll normale HTTP-Methoden sehen, keinen CONNECT-Transit.

## IPS-DROP-Test

Ein EICAR-Download muss vom IPS im Klartextpfad erkannt und gedroppt werden. Erwartetes Verhalten:

```text
Snort/Suricata Alert + DROP
Browser/curl bekommt keine Datei
Client sieht Timeout oder Verbindungsfehler
squid-ng erzeugt keinen Malware-Verdict
```

## Typische Fehler

### Firewall sieht keinen Klartext

Ursache: beide Proxy-IP-Adressen liegen lokal auf demselben Host und Linux routet über `lo` oder eine lokale Bridge.

Abhilfe: macvlan, VLANs, separate Parent-Interfaces oder getrennte Hosts verwenden. Der Pfad `Proxy1 -> Proxy2` muss physisch/logisch durch die Firewall laufen.

### Browser akzeptiert Zertifikat nicht

Ursache: MITM-CA nicht als vertrauenswürdige CA importiert oder falsches Zertifikat exportiert.

Abhilfe:

```bash
docker cp squid-ng-decryptor:/etc/squid-ng/ca/mitm-ca.crt ./squid-ng-mitm-ca.crt
```

Danach in Firefox unter Zertifizierungsstellen importieren.

### YouTube/ moderne Seiten umgehen Inspection

Ursache: QUIC/HTTP/3 über UDP/443 oder App-spezifisches Pinning.

Abhilfe: UDP/443 im Client-Netz blockieren und Bypass-/Deny-Policy definieren.

### IPS alertet nur, blockiert aber nicht

Ursache: Snort/Suricata läuft nicht im Inline-Drop-Modus oder die Policy ist nur Alert.

Abhilfe: Inline-IPS aktivieren, Drop-Regeln/SID-Policy prüfen, Flow-Richtung und Interface prüfen.
