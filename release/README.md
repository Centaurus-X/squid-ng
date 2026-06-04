# squid-ng Squid-Fork Release Quickstart

Dieses Paket enthaelt den Squid-Fork, einen getesteten Squid-6.14-Patch,
Build-Skripte und Beispielkonfigurationen fuer eine Pre-Production-Topologie.

## Zieltopologie

```text
Firefox Client
  -> HTTP/HTTPS Proxy 192.168.0.236:3128
  -> squid-ng-decrypt
  -> HTTP/1.1 cleartext absolute-form
  -> Firewall/IDS/IPS 192.168.0.12 <-> 192.168.1.12
  -> squid-ng-encrypt 192.168.1.236:18081
  -> HTTPS upstream ueber Gateway 192.168.1.12
```

Wichtig: Wenn `192.168.0.236` und `192.168.1.236` auf demselben Linux-Host
liegen, routet Linux lokale Verbindungen normalerweise intern ueber `lo`.
Dann sieht eine externe Firewall den Transit nicht. Fuer echte IDS/IPS-
Sichtbarkeit muessen die Rollen ueber getrennte Hosts, getrennte Namespaces,
ein Bridge-/veth-Setup oder einen echten gerouteten Firewall-Pfad laufen.

## Enthaltene Dateien

```text
squid-fork/squid/
  Vollstaendige Squid-Fork-Quelle

squid-fork/patches/squid-ng-squid-6.14.patch
  Getesteter Patch gegen Squid 6.14

release/config/decryptor-192.168.0.236.conf
  Squid-Konfiguration fuer die SSL-Bump-/Decrypt-Rolle

release/config/encryptor-192.168.1.236.conf
  Squid-Konfiguration fuer die Encrypt-/Upstream-Rolle

release/scripts/
  Build-, CA-, Runtime- und Testskripte

release/systemd/
  systemd Units fuer beide Rollen

release/suricata/
  Live-Testregeln fuer Suricata
```

## 1. Build-Abhaengigkeiten installieren

Ubuntu/Debian:

```bash
sudo apt-get update
sudo apt-get install -y \
  build-essential ca-certificates curl file pkg-config perl m4 \
  autoconf automake libtool bison flex python3 \
  libssl-dev libcap-dev libxml2-dev libcppunit-dev
```

## 2. Squid-Fork bauen

Aus dem Paket-Wurzelverzeichnis:

```bash
chmod +x release/scripts/*.sh
sudo PREFIX=/opt/squid-ng release/scripts/build-squid-ng.sh
```

Standard ohne `PREFIX` installiert lokal nach `./install`. Fuer systemd und die
mitgelieferten Konfigurationsdateien ist `/opt/squid-ng` vorgesehen.

## 3. Runtime-Verzeichnisse und CA erzeugen

```bash
sudo release/scripts/install-runtime-layout.sh
sudo release/scripts/create-mitm-ca.sh /etc/squid-ng/ca
```

Der CA-Schluessel liegt danach in:

```text
/etc/squid-ng/ca/mitm-ca.key
```

Diese Datei muss wie ein privater Root-CA-Schluessel behandelt werden.

## 4. Konfiguration installieren

```bash
sudo cp release/config/decryptor-192.168.0.236.conf /etc/squid-ng/decryptor/squid.conf
sudo cp release/config/encryptor-192.168.1.236.conf /etc/squid-ng/encryptor/squid.conf
```

Vor dem Start pruefen:

```bash
sudo PREFIX=/opt/squid-ng release/scripts/verify-squid-ng-config.sh
```

## 5. Routing fuer die Testtopologie setzen

Auf der Decryptor-Seite muss `192.168.1.236` ueber die Firewall-Seite
`192.168.0.12` erreichbar sein.

Beispiel fuer Proxy1/Decryptor:

```bash
sudo ip route replace 192.168.1.0/24 via 192.168.0.12
```

Auf der Encryptor-Seite muss der Upstream-Verkehr ueber `192.168.1.12` gehen.

Beispiel fuer Proxy2/Encryptor:

```bash
sudo ip route replace default via 192.168.1.12
```

Die Beispielskripte unter `release/network/` wenden diese Routen nur an, wenn
`APPLY=1` gesetzt ist.

## 6. Services installieren und starten

```bash
sudo cp release/systemd/squid-ng-decrypt.service /etc/systemd/system/
sudo cp release/systemd/squid-ng-encrypt.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now squid-ng-encrypt
sudo systemctl enable --now squid-ng-decrypt
```

Manueller Start ohne systemd:

```bash
sudo /opt/squid-ng/sbin/squid -z -f /etc/squid-ng/encryptor/squid.conf
sudo /opt/squid-ng/sbin/squid -f /etc/squid-ng/encryptor/squid.conf

sudo /opt/squid-ng/sbin/squid -z -f /etc/squid-ng/decryptor/squid.conf
sudo /opt/squid-ng/sbin/squid -f /etc/squid-ng/decryptor/squid.conf
```

## 7. Firefox einrichten

In Firefox:

```text
Einstellungen
  -> Netzwerk-Einstellungen
  -> Manuelle Proxy-Konfiguration
  -> HTTP-Proxy: 192.168.0.236
  -> Port: 3128
  -> Diesen Proxy auch fuer HTTPS verwenden: aktivieren
```

CA importieren:

```text
Einstellungen
  -> Datenschutz & Sicherheit
  -> Zertifikate
  -> Zertifikate anzeigen
  -> Zertifizierungsstellen
  -> Importieren
  -> /etc/squid-ng/ca/mitm-ca.crt
  -> "Dieser CA vertrauen, um Websites zu identifizieren" aktivieren
```

## 8. Schneller Funktionstest

Vom Client:

```bash
curl --proxy http://192.168.0.236:3128 \
  --cacert /etc/squid-ng/ca/mitm-ca.crt \
  https://example.org/
```

Im Encryptor-Access-Log darf kein CONNECT-Tunnel fuer den Transit erscheinen.
Der Encryptor soll normale `GET`/`POST`-Eintraege sehen.

```bash
sudo tail -f /var/log/squid-ng/decryptor/access.log
sudo tail -f /var/log/squid-ng/encryptor/access.log
```

## 9. Suricata Live-Test

Auf dem Firewall-/IDS-System oder auf dem Interface, das den Klartextpfad sieht:

```bash
sudo release/scripts/run-suricata-live.sh <interface>
```

Erwartung:

```text
HTTP Host sichtbar
URI sichtbar
Request Body sichtbar
EICAR/Testdatei im Response Body sichtbar
```

## Freigabegrenzen

Dieses Paket ist fuer Pre-Production-Tests gedacht. Vor Produktion bleiben
Pflichtpunkte:

```text
Live-Inline-IPS Drop/Reject/Reset testen
produktive Domain-Policy fuer bump/deny/splice definieren
CA-Schluessel absichern und ausrollen
Response-Dekompression fuer komprimierte Upstream-Antworten bewerten
Regression gegen eure bestehende Squid-Nutzung fahren
```
