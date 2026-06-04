```text
squid-ng Proxy Chain

[ Browser / Client ]
        |
        | 1. HTTPS vom Browser zum Proxy
        |    Browser spricht mit Proxy1 als explizitem HTTP/HTTPS-Proxy.
        |    Ziel im Browser: 192.168.0.236:3128
        |    TLS wird durch Proxy1 per MITM-Zertifikat beendet.
        v
[ Proxy1 / Decryptor ]
  IP:   192.168.0.236
  Port: 3128
  Host: gleiche Linux-Maschine, normaler Network Namespace

        |
        | 2. Decrypted Klartext-Transit
        |    Proxy1 sendet den entschlüsselten HTTP-Request weiter.
        |    Hier liegt die Malware-Payload im Response später sichtbar vor.
        |    Dieser Datenstrom läuft über pfSense/Snort IPS.
        v
[ pfSense / Snort IPS ]
  Interface: LAN0 / igb0
  Sieht Flow:
    192.168.0.236 <-> 192.168.1.236:18081

  Aufgabe:
    Payload inspizieren
    Snort-Regeln auswerten
    Bei Treffer: DROP
    Ohne Treffer: PASS

        |
        | 3. Klartext weiter zu Proxy2
        |    Nur wenn Snort nicht blockt.
        v
[ Proxy2 / Encryptor ]
  IP:   192.168.1.236
  Port: 18081
  Host: gleiche Linux-Maschine, separater Network Namespace squidng-p2
  Interface: virtuelles macvlan Interface

        |
        | 4. Re-Encrypt zum Origin
        |    Proxy2 baut die echte TLS-Verbindung zur Website auf.
        |    Ab hier ist der Traffic wieder verschlüsselt.
        v
[ Internet / Origin Server ]
  Beispiele:
    heise.de
    youtube.com
    secure.eicar.org
```

```text
Datenstrom A: Browser -> Internet

Browser
  verschlüsselt HTTPS zum Ziel, aber über expliziten Proxy
  |
  v
Proxy1 / Decryptor
  entschlüsselt Browser-TLS mit lokaler squid-ng CA
  erzeugt HTTP-Klartext-Transit
  |
  v
pfSense / Snort IPS
  sieht Klartext
  prüft Payload
  erlaubt oder blockt
  |
  v
Proxy2 / Encryptor
  nimmt Klartext entgegen
  verschlüsselt wieder per TLS zum echten Zielserver
  |
  v
Internet / Origin
```

```text
Datenstrom B: Internet -> Browser / Downloads

Internet / Origin
  sendet HTTPS Response an Proxy2
  |
  v
Proxy2 / Encryptor
  entschlüsselt Origin-TLS
  gibt Response als HTTP-Klartext in den Transit
  |
  v
pfSense / Snort IPS
  sieht Response-Body im Klartext
  erkennt z. B. EICAR-Payload
  bei Treffer: DROP
  ohne Treffer: weiterleiten
  |
  v
Proxy1 / Decryptor
  nimmt erlaubte Klartext-Response entgegen
  verschlüsselt sie wieder mit dem Browser-MITM-Zertifikat
  |
  v
Browser
  sieht normale HTTPS-Webseite oder Download
```

```text
Wichtiges Prinzip

squid-ng entscheidet nicht, ob Malware blockiert wird.

squid-ng:
  - entschlüsselt kontrolliert
  - macht Payload im Transit sichtbar
  - verschlüsselt danach wieder

Snort IPS:
  - ist der Verdict-Punkt
  - erkennt Payload
  - blockt bei Regel-Treffer

Damit gilt:
  Malware-Download erkannt  -> Snort DROP -> Browser erhält Datei nicht
  Kein Treffer              -> Traffic läuft weiter
```