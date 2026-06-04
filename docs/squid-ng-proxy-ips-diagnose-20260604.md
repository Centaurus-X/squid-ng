# squid-ng Proxy/IPS Diagnose - test01

Datum: 2026-06-04, ca. 03:25 Europe/Berlin  
Scope: Remote-Testumgebung `/home/philo/squid_ng_test/test01`, pfSense/Snort auf LAN0, Browser-Test über expliziten Proxy `192.168.0.236:3128`  
Code-Status: Erstdeploy ohne logische Codeaenderung; am 2026-06-04 wurde anschliessend ein minimaler Query-String-Fix in `squid-fork/squid/src/anyp/Uri.cc` gepatcht, neu gebaut und getestet.

## Kurzfazit

Das Ziel ist erreicht: Der Proxy-Split macht HTTPS-Nutzdaten im internen Transit sichtbar, Snort auf pfSense LAN0 erkennt den EICAR-Payload mit SID `1:37732`, und nach Aktivierung von Snort Subscriber IPS Policy Selection plus IPS Policy Mode `Policy` wird der relevante Traffic im Inline-IPS-Modus tatsächlich gedroppt.

Die aktuelle Umgebung ist damit als Sicherheitsnachweis erfolgreich. Der urspruenglich wichtigste offene Web-Kompatibilitaetsbefund wurde am 2026-06-04 minimal-invasiv gepatcht: Query-Strings werden im Squid-Origin-Form-Pfad nicht mehr als Pfadbestandteil `%3F` encodiert, sondern bleiben als `?`-Delimiter erhalten. Google Fonts, Heise-Bilder und YouTube/Googlevideo-Subrequests wurden danach erneut erfolgreich ueber die Proxy-Chain getestet.

## Patch-Update 2026-06-04

Status: gepatcht, remote neu gebaut, installiert und laufend getestet.

Geaenderte Kernstelle:

```text
squid-fork/squid/src/anyp/Uri.cc
```

Der Patch trennt in `AnyP::Uri::absolutePath()` den in Squid aktuell gemeinsam gespeicherten Wert `path?query` am ersten `?`:

- Pfadanteil: Encoding mit `PathChars()`
- Delimiter: `?` bleibt erhalten
- Query-Anteil: Encoding mit neuem `QueryChars()`

Dadurch wird aus:

```text
/css2?family=Roboto
```

nicht mehr:

```text
/css2%3Ffamily=Roboto
```

sondern korrekt:

```text
/css2?family=Roboto
```

Regressionstest im neuen Release:

```text
tests/test_squid_fork_contract.py::test_squid_fork_preserves_query_delimiter_in_origin_form
```

Remote-Teststand nach Neubuild:

```text
Remote install binary: /home/philo/squid_ng_test/test01/install/sbin/squid
Build/Install timestamp: 2026-06-04 04:07
Proxy1 listener: 192.168.0.236:3128
Proxy2 listener: 192.168.1.236:18081 im Namespace squidng-p2
```

Nach dem Neustart laufen:

```text
/home/philo/squid_ng_test/test01/install/sbin/squid -f /home/philo/squid_ng_test/test01/etc/squid-ng/decryptor/squid.conf
/home/philo/squid_ng_test/test01/install/sbin/squid -f /home/philo/squid_ng_test/test01/etc/squid-ng/encryptor/squid.conf
```

Durchgefuehrte Tests:

```powershell
curl.exe -k -x http://192.168.0.236:3128 "https://fonts.googleapis.com/css2?family=Roboto"
curl.exe -k -x http://192.168.0.236:3128 -I "https://www.heise.de/"
curl.exe -k -x http://192.168.0.236:3128 -I "https://www.youtube.com/generate_204?test=squidng"
curl.exe -k -x http://192.168.0.236:3128 -I "https://www.youtube.com/"
```

Ergebnisse:

```text
Google Fonts: 200 text/css, Body enthaelt @font-face
Heise:        200 text/html
YouTube 204:  204 No Content
YouTube:      200 text/html
EICAR:        Timeout mit 0/68 Bytes empfangen, erwartetes Inline-Drop-Verhalten
```

Squid-Logvergleich:

```text
Vor Patch:  GET https://fonts.googleapis.com/css2%3Ffamily=... -> 404 text/html
Nach Patch: GET https://fonts.googleapis.com/css2?          -> 200 text/css
```

Weitere Nachweise aus den Logs nach Patch:

```text
heise.cloudimg.io ... -> 200 image/webp, image/png, image/jpeg
i.ytimg.com ...       -> 200 image/jpeg / image/webp
googlevideo.com/videoplayback? -> 200 application/vnd.yt-ump
```

## Aktuelle Architektur

```text
Browser/Testclient
  -> HTTP/HTTPS Proxy: 192.168.0.236:3128
  -> squid-ng Decryptor / Proxy1
  -> Klartext-Transit HTTP/1.1
  -> pfSense LAN0 / Snort Inline IPS
  -> squid-ng Encryptor / Proxy2: 192.168.1.236:18081
  -> TLS zum Origin im Internet
```

Der relevante IPS-Response-Flow für EICAR ist:

```text
192.168.1.236:18081 -> 192.168.0.236:<ephemeral>
```

Darum ist WAN/pppoe0 für diesen EICAR-Nutzdaten-Nachweis nicht der entscheidende Ort. Auf WAN ist die Verbindung zum Origin wieder TLS-verschlüsselt. Die Payload-Erkennung muss auf dem Interface laufen, das den Klartext-Transit zwischen Proxy2 und Proxy1 sieht, also LAN0/igb0 in deinem Setup.

## Remote-Host Zustand

Remote-Host:

```text
philo@192.168.0.236
hostname: suricata
```

Installationspfad:

```text
/home/philo/squid_ng_test/test01
```

Squid-Build:

```text
Squid Cache: Version 8.0.0-VCS
OpenSSL: 3.0.13
configure: --prefix=/home/philo/squid_ng_test/test01/install --with-openssl --enable-ssl-crtd --disable-strict-error-checking --disable-translation --disable-arch-native
```

Laufende Prozesse:

```text
/home/philo/squid_ng_test/test01/install/sbin/squid -f .../decryptor/squid.conf
/home/philo/squid_ng_test/test01/install/sbin/squid -f .../encryptor/squid.conf
```

Proxy1 / Decryptor:

```text
Interface: ens18
IP:        192.168.0.236/24
Listener:  192.168.0.236:3128
Config:    /home/philo/squid_ng_test/test01/etc/squid-ng/decryptor/squid.conf
Log:       /home/philo/squid_ng_test/test01/var/log/squid-ng/decryptor/access.log
```

Proxy2 / Encryptor:

```text
Namespace: squidng-p2
Interface: squidng-p2-link
IP:        192.168.1.236/24
Route:     default via 192.168.1.12 dev squidng-p2-link
Listener:  192.168.1.236:18081
Config:    /home/philo/squid_ng_test/test01/etc/squid-ng/encryptor/squid.conf
Log:       /home/philo/squid_ng_test/test01/var/log/squid-ng/encryptor/access.log
```

MITM-Test-CA:

```text
Remote: /home/philo/squid_ng_test/test01/etc/squid-ng/ca/mitm-ca.crt
Lokal:  C:\Users\philo\Documents\Codex\Software_Projekte\squid-ng\squid-ng-test01-mitm-ca.crt
SHA256: F8:2F:E2:B4:31:2E:8B:94:92:36:BD:D4:A2:2D:E6:47:0A:E9:CB:67:B4:58:F0:EE:8B:83:D7:53:35:93:9E:E4
```

## Squid-Konfiguration im Test

Proxy1 nimmt Browser-Traffic auf `192.168.0.236:3128` an und nutzt `ssl-bump` mit dynamischen Host-Zertifikaten. Er leitet den entschlüsselten HTTP-Transit an Proxy2 weiter:

```text
http_port 192.168.0.236:3128 ssl-bump ...
ssl_bump bump all
cache_peer 192.168.1.236 parent 18081 ...
never_direct allow all
tcp_outgoing_address 192.168.0.236
cache deny all
```

Proxy2 akzeptiert nur den Decryptor als Peer und baut anschließend die Origin-Verbindung mit `192.168.1.236` als Quelladresse auf:

```text
http_port 192.168.1.236:18081
http_access allow decryptor_peer
tcp_outgoing_address 192.168.1.236
cache deny all
```

Aktuelle Timeout-Werte sind für einen Funktionstest okay, aber für Streaming und moderne Seiten knapp:

```text
read_timeout 60 seconds
request_timeout 30 seconds
connect_timeout 15 seconds
persistent_request_timeout 10 seconds
```

## pfSense/Snort Zustand

Beobachteter GUI-Zustand aus deinen Screenshots:

```text
WAN (pppoe0): läuft, Legacy Mode
LAN0 (igb0): läuft, Inline IPS
Pattern Match: AC-BNFA
LAN0 Home Net: default
LAN0 External Net: default
LAN0 Alert Suppression: default
Advanced Configuration Pass-Through: leer
```

Wichtig: In der pfSense Snort GUI wird die Inline-Auswahl offenbar erst sichtbar bzw. wirksam, wenn `Block Offenders` aktiv ist. Deine Beobachtung passt dazu:

```text
Block Offenders aus  -> Blocking Mode in Overview: DISABLED
Block Offenders an   -> IPS Mode auswählbar und Overview: INLINE IPS
```

Die tatsächliche Inline-Drop-Entscheidung hängt trotzdem an der Rule-Action. Regeln mit `alert` erzeugen Alerts, Regeln mit `drop` blockieren im Inline-Pfad. Bei den Snort Subscriber Rules hat in deinem Test erst die Kombination aus `Use IPS Policy`, `IPS Policy Selection` und `IPS Policy Mode = Policy` dafür gesorgt, dass die passenden Policy-Regeln als Drop-Regeln aktiv wurden.

Offizielle Referenzen:

- Netgate Snort Setup: https://docs.netgate.com/pfsense/en/latest/packages/snort/setup.html
- Netgate Snort Interface Settings: https://docs.netgate.com/pfsense/en/latest/packages/snort/interface-settings.html
- Snort Rule Doc `1:37732`: https://snort.org/rule_docs/1-37732
- Netgate Advanced Networking/Offloading: https://docs.netgate.com/pfsense/en/latest/config/advanced-networking.html
- Netgate Packet Capture Interface-Auswahl: https://docs.netgate.com/pfsense/en/latest/diagnostics/packetcapture/interface.html

## EICAR/IPS Ergebnis

Erkannte Regel:

```text
GID:SID: 1:37732
Message: POLICY-OTHER eicar test string download attempt
Quelle:  192.168.1.236:18081
Ziel:    192.168.0.236:<ephemeral>
```

Vor Inline-Policy-Drop:

```text
LAN0 Jun 04 02:46:34 192.168.1.236:18081 -> 192.168.0.236:53854
POLICY-OTHER eicar test string download attempt
```

Nach Inline-Policy-Drop:

```text
LAN0 Jun 04 03:01:06 192.168.1.236:18081 -> 192.168.0.236:41000
GID:SID 1:37732
Action: Drop
POLICY-OTHER eicar test string download attempt
```

Blockiert laut Browser-Test:

```text
eicar.com
eicar.zip
eicar2.zip
eicar3.zip
eicar4.zio
eicar.tar
```

Nicht blockiert laut Browser-Test:

```text
eicar.cab
eicar.com.gz
```

Bewertung:

Der IPS-Nachweis ist gültig. Snort blockiert echte Payload-Treffer im Klartext-Transit, nicht nur URL-Treffer. Dass `cab` und `gz` weiter funktionieren, ist kein Gegenbeweis zum IPS-Betrieb, sondern eine Coverage-Lücke der aktuell aktiven Regeln/Decoder/Policy. Komprimierte oder archivierte Dateien erfordern passende Decoder, Datei-Preprozessoren oder einen dedizierten AV-Scanner. Snort ist hier IPS-Signaturengine, aber kein vollständiger Malware-Unpacker für alle Containerformate.

## Http Inspect Alerts

Die Alerts wie:

```text
120:3  (http_inspect) NO CONTENT-LENGTH OR TRANSFER-ENCODING IN HTTP RESPONSE
120:28 (http_inspect) INVALID CHUNK SIZE OR CHUNK SIZE FOLLOWED BY JUNK CHARACTERS
```

sind Preprocessor-/HTTP-Normalisierungsalerts. Sie sind nicht der EICAR-Nachweis und sollten nicht pauschal auf `drop` gesetzt werden. Für die Testphase können sie als Warnsignal stehen bleiben. Wenn sie im laufenden Betrieb nur Rauschen erzeugen, später gezielt suppressen, aber nicht mit Malware-Blocking vermischen.

## Web-Kompatibilitätsbefund

Mehrere Browser- und Squid-Log-Zeilen zeigten vor dem Patch, dass URLs mit Query-String falsch beim Origin ankamen. Sichtbar war `%3F` statt `?`.

Beispiele aus dem Decryptor-Access-Log:

```text
GET http://192.168.0.12/vendor/jquery/jquery-3.7.1.min.js%3Fv=1756397406 -> 404 text/html
GET http://192.168.0.12/vendor/bootstrap/js/bootstrap.min.js%3Fv=1756397406 -> 404 text/html
GET https://www.youtube.com/error%3Fsrc=404&ifr=1&error= -> 404 text/html
GET https://www.wetter.com/metrics/%3Fid=GTM-M5C222WD -> 404 text/html
GET https://pubads.g.doubleclick.net/gampad/adx%3Fiu=... -> 404 text/html
```

Reproduzierbarer Minimaltest:

```powershell
curl.exe -k https://fonts.googleapis.com/css2?family=Roboto
```

Ergebnis direkt:

```text
HTTP 200
Content-Type: text/css
Body: @font-face { ... }
```

Gleicher Request über den Proxy:

```powershell
curl.exe -k -x http://192.168.0.236:3128 https://fonts.googleapis.com/css2?family=Roboto
```

Ergebnis über Proxy:

```text
HTTP 404
Content-Type: text/html
Google Error 404
```

Dieser Befund erklaerte mehrere deiner Beobachtungen:

- Firefox meldet MIME-Konflikte, weil CSS/JS-URLs als HTML-404 zurückkommen.
- pfSense-WebGUI-Ressourcen wurden über den Proxy angefordert und wegen `%3Fv=...` als falscher Pfad behandelt.
- Heise zeigt `Missing origin image`, wenn Bild-/CDN-/Responsive-Image-URLs mit Query-Parametern kaputtgehen.
- YouTube-Videostreams nutzen signierte `googlevideo.com/videoplayback?...` URLs. Wenn der Query-Delimiter verändert wird, ist die Signatur oder Resource-ID ungültig; daraus folgen CORS-Fehler, 403/404, Timeouts oder leere Player.

Dieser Befund ist im neuen 20260604-Query-Fix-Release behoben. Fuer weitere Optimierungen bleiben Streaming-Timeouts, HTTP/2-Kompatibilitaet und moegliche selektive Splice-Regeln relevante naechste Themen.

## Heise und YouTube Diagnose

### heise.de

Die Seite lädt grundsätzlich, aber Bilder fehlen. In den Browserlogs fallen viele fehlschlagende Third-Party-Subrequests auf, u. a. Kameleoon, Criteo, Rubicon, DoubleVerify, Userreport, Cleverpush, Prebid und weitere Ad-/Tracking-/Consent-Endpunkte. Ein Teil davon ist für den eigentlichen Seiteninhalt nicht kritisch.

Die fehlenden Origin-Bilder sind jedoch plausibel durch den Query-String-Befund erklärbar. Moderne Newsseiten laden Bilder häufig über CDN-URLs mit Varianten-, Größen-, Format- oder Cache-Querys. Wenn `?` als `%3F` im Pfad landet, liefert der Origin 404 oder einen Fallback. Der Browser zeigt dann Platzhalter statt Bild.

### YouTube

YouTube lädt die Oberfläche teilweise, aber Streams starten nicht zuverlässig. Das passt zu mehreren Faktoren:

- YouTube nutzt viele parallele Subrequests auf `youtube.com`, `ytimg.com`, `googlevideo.com`, `gstatic.com`, `googleusercontent.com`.
- Medienstreams laufen über signierte `googlevideo.com/videoplayback?...` URLs mit vielen Query-Parametern.
- Die signierten URLs sind empfindlich gegen jede Veränderung an Pfad oder Query.
- Der aktuelle Build wurde ohne sichtbare HTTP/2/nghttp2-Unterstützung gebaut.
- Die aktuellen Timeouts sind für lange Medienstreams knapp.
- TLS-Bump kann bei bestimmten Google-/YouTube-Flows, Zertifikatspinning, CORS, Range-Requests und Alt-Svc/HTTP3-Verhalten zusätzliche Reibung erzeugen.

Auch hier ist der Query-String-Fehler der erste Fixpunkt. Vorher ist jede Optimierung an Snort oder Timeouts nur begrenzt aussagekräftig.

## Sicherheitsbewertung

### Positiv

- Der Test beweist Payload-Sichtbarkeit im Proxy-Transit.
- Snort sieht den relevanten Response-Body auf LAN0.
- Inline IPS blockiert, sobald die Rule-Action durch IPS Policy Mode tatsächlich auf `drop` gesetzt wird.
- Der Test ist nicht URL-only validiert; vorher wurde ein payload-only Test gegen Transit-PCAP erfolgreich geführt.
- Proxy1 und Proxy2 sind IP-seitig sauber getrennt: `192.168.0.236` und `192.168.1.236`.

### Risiken und Grenzen

- `ssl_bump bump all` ist maximal invasiv und bricht erwartbar einzelne moderne Webdienste.
- Browser-, Admin- und Firewall-GUI-Traffic dürfen nicht durch den Testproxy laufen, wenn man Lockout- und GUI-Fehler vermeiden will.
- Snort Inline kann bei zu breiter Drop-Policy legitime Ressourcen blockieren.
- Pass Lists verhindern Snort-Blocklist-Einträge, aber sie sind kein vollständiger Bypass für Inline-Drop-Aktionen einzelner Pakete.
- CAB/GZ werden aktuell nicht blockiert; für breitere Malware-Abdeckung braucht es Decoder-/AV-Erweiterung.
- Der Remote-Test ist noch nicht als dauerhafter systemd/netns-Bootservice abgesichert.
- Access-Logs enthalten sensible Browsing-Daten und sollten für längere Tests rotiert oder eingeschränkt werden.

## Empfohlene Sofortmaßnahmen ohne Codeänderung

### 1. Browser No-Proxy-Liste setzen

In Firefox sollte der Testproxy nicht für pfSense, lokale Gateways oder Proxy-Hosts genutzt werden. Sonst wird die Firewall-GUI selbst durch SSL-Bump und den Query-String-Bug geschleust.

Empfohlene No-Proxy-Liste:

```text
localhost, 127.0.0.1, ::1, 192.168.0.0/16, 192.168.0.12, 192.168.1.12, 192.168.0.236, 192.168.1.236
```

Für reine Internettests reicht es, interne Netze komplett aus dem Proxy auszunehmen.

### 2. Pass List korrekt verwenden

Wenn `Block Offenders` aktiv ist, sollte die Pass List auf LAN0 zugewiesen sein und mindestens enthalten:

```text
192.168.0.34   Admin-Client
192.168.0.12   Gateway/FW
192.168.1.12   Gateway/FW
192.168.0.236  Proxy1
192.168.1.236  Proxy2
```

Die Pass List gehört in den Pass-List-Dropdown der Interface Settings. Sie gehört nicht in `Home Net` und nicht in `Advanced Configuration Pass-Through`.

### 3. Snort Policy konservativ halten

Für weitere Tests:

```text
Use IPS Policy: checked
IPS Policy Selection: Connectivity
IPS Policy Mode: Policy
Block Offenders: checked, weil pfSense GUI Inline daran koppelt
Home Net: default
External Net: default
Alert Suppression: default, solange EICAR validiert wird
Advanced Configuration Pass-Through: leer
```

Nicht sofort auf `Security` oder `Max-Detect` wechseln. Erst False Positives sammeln und gezielt suppressen.

### 4. Offloading

Unter `System > Advanced > Networking`:

```text
Disable hardware checksum offloading: checked
Disable hardware TCP segmentation offload: checked
Disable hardware large receive offload: checked
```

Bei virtuellen NICs kann es zusätzlich nötig sein, Offloading am Hypervisor/Host zu deaktivieren. Nach Änderungen an Offloading-Einstellungen ist ein Reboot oder mindestens ein sauberer Interface-/Snort-Neustart sinnvoll.

## Empfohlene nächste technische Fixes

### Priorität 1: Query-String-Handling im squid-ng Pfad korrigieren

Der Proxy darf beim Weiterleiten an den Origin aus:

```text
/css2?family=Roboto
```

nicht machen:

```text
/css2%3Ffamily=Roboto
```

Regressionstests, die vor jeder weiteren Web-Kompatibilitätsbewertung bestehen sollten:

```powershell
curl.exe -k -x http://192.168.0.236:3128 https://fonts.googleapis.com/css2?family=Roboto
```

Erwartung:

```text
HTTP 200
Content-Type: text/css
Body enthält @font-face
```

Weitere Testfälle:

```text
https://www.youtube.com/generate_204?test=1
https://www.heise.de/?wt_mc=test
https://pubads.g.doubleclick.net/gampad/adx?iu=test
http://192.168.0.12/vendor/jquery/jquery-3.7.1.min.js?v=1756397406
```

Bei jedem Test muss der Origin `?` als Query-Delimiter bekommen, nicht `%3F` im Pfad.

### Priorität 2: Timeouts für Streaming erhöhen

Nach dem Query-Fix sind diese Testwerte sinnvoller:

```text
read_timeout 10 minutes
request_timeout 5 minutes
connect_timeout 30 seconds
persistent_request_timeout 60 seconds
```

Damit werden Long-Polling, große Downloads und Medienstreams fairer getestet. Für Produktion später anhand realer Last enger einstellen.

### Priorität 3: HTTP/2-Unterstützung prüfen

Der aktuelle Build zeigt keine offensichtliche nghttp2/HTTP2-Option in `squid -v`. Viele moderne Seiten funktionieren über HTTP/1.1, aber YouTube und große CDNs profitieren stark von HTTP/2. Falls der Fork und Squid-Build das sauber unterstützen, sollte ein Build mit HTTP/2-Unterstützung separat getestet werden.

### Priorität 4: Selektives Splicing als Kompatibilitätsmodus

Als temporärer Workaround kann man stark problematische Domains splicen, z. B.:

```text
.youtube.com
.googlevideo.com
.ytimg.com
.gstatic.com
.googleusercontent.com
```

Das verbessert Kompatibilität, reduziert aber die Payload-Sichtbarkeit für genau diese Domains. Für Malware-Inspection ist Splicing also ein bewusster Security-Tradeoff und kein Ersatz für den Query-Fix.

### Priorität 5: Malware-Abdeckung über Snort hinaus erweitern

Für `eicar.cab`, `eicar.com.gz` und echte Malware-Archive ist ein dedizierter Datei-/AV-Pfad sinnvoll:

- ICAP/eCAP-Scanner am entschlüsselten Proxy-Pfad, z. B. ClamAV oder kommerzieller AV.
- Suricata/Snort File-Preprocessor und Dekompressionsoptionen gezielt prüfen.
- Custom-Regeln nur dort einsetzen, wo Payload tatsächlich in normalisierter Form sichtbar ist.
- Für komprimierte Archive nicht erwarten, dass eine einfache `content`-Regel zuverlässig greift.

## Betriebs- und Prüfbefehle

Remote-Prozesse:

```powershell
ssh philo@192.168.0.236 "pgrep -a squid"
```

Proxy1 Listener:

```powershell
ssh philo@192.168.0.236 "ss -ltnp"
```

Proxy2 Namespace:

```powershell
ssh philo@192.168.0.236 "sudo ip netns exec squidng-p2 ip addr"
ssh philo@192.168.0.236 "sudo ip netns exec squidng-p2 ip route"
ssh philo@192.168.0.236 "sudo ip netns exec squidng-p2 ss -ltnp"
```

Squid Logs:

```powershell
ssh philo@192.168.0.236 "tail -n 100 /home/philo/squid_ng_test/test01/var/log/squid-ng/decryptor/access.log"
ssh philo@192.168.0.236 "tail -n 100 /home/philo/squid_ng_test/test01/var/log/squid-ng/encryptor/access.log"
```

Proxy-Funktion:

```powershell
curl.exe -k -x http://192.168.0.236:3128 -I https://www.heise.de/
curl.exe -k -x http://192.168.0.236:3128 -I https://www.youtube.com/
```

Query-Bug-Repro:

```powershell
curl.exe -k https://fonts.googleapis.com/css2?family=Roboto
curl.exe -k -x http://192.168.0.236:3128 https://fonts.googleapis.com/css2?family=Roboto
```

pfSense Packet Capture für den Klartext-Transit:

```text
Interface: LAN0 / igb0
Filter: host 192.168.1.236 and port 18081
```

## Empfohlener weiterer Testablauf

1. Browser No-Proxy-Liste setzen, damit pfSense und lokale Systeme nicht mehr über den Testproxy laufen.
2. Snort LAN0 Inline IPS mit Connectivity/Policy aktiv lassen.
3. EICAR-Basisvarianten erneut testen und Drops bestätigen.
4. Query-String-Minimaltest mit Google Fonts durchführen.
5. Erst nach Query-Fix Heise/Youtube erneut testen.
6. Danach Timeouts erhöhen und YouTube-Streams separat prüfen.
7. Wenn Kompatibilität wichtiger als Inspection ist, selektives Splicing für Streaming-Domains testen.
8. Für CAB/GZ/Archive AV- oder File-Decoder-Strategie ergänzen.

## Gesamtbewertung

Die Architektur erfüllt den Kernzweck des Tests: HTTPS-Traffic wird für IDS/IPS sichtbar gemacht, Snort kann im Inline-Modus Payload-basiert blockieren, und der EICAR-Nachweis ist erbracht.

Für produktionsnahe Nutzung sind zwei Dinge vor allen anderen zu beheben:

1. Das Query-String-Handling im Proxy-Pfad muss korrekt werden.
2. Die Policy muss so eng bleiben, dass Snort nicht legitime Subrequests oder Admin-Zugriff blockiert.

Danach kann man sinnvoll über Performance, HTTP/2, Streaming-Kompatibilität, selektives Splicing und zusätzliche Malware-Dateiscanner entscheiden.
