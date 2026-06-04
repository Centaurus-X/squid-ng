# Squid-Fork Quickstart

Die nutzbaren Release-Artefakte liegen unter:

```text
release/
```

Der schnellste Weg fuer die Testtopologie:

```bash
chmod +x release/scripts/*.sh release/network/*.sh
sudo PREFIX=/opt/squid-ng release/scripts/build-squid-ng.sh
sudo release/scripts/install-runtime-layout.sh
sudo release/scripts/create-mitm-ca.sh /etc/squid-ng/ca
sudo cp release/config/decryptor-192.168.0.236.conf /etc/squid-ng/decryptor/squid.conf
sudo cp release/config/encryptor-192.168.1.236.conf /etc/squid-ng/encryptor/squid.conf
sudo PREFIX=/opt/squid-ng release/scripts/verify-squid-ng-config.sh
```

Firefox wird auf `192.168.0.236:3128` als HTTP- und HTTPS-Proxy gesetzt. Das
CA-Zertifikat `/etc/squid-ng/ca/mitm-ca.crt` muss in Firefox als
Zertifizierungsstelle importiert werden.

Die ausfuehrliche Anleitung steht in:

```text
release/README.md
```
