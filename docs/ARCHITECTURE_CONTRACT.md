# Architekturvertrag — squid-ng

## 1. Systemgrenze

`squid-ng` besteht im MVP aus zwei spezialisierten Prozessen:

```text
squid-ng-decrypt
squid-ng-encrypt
```

Der Raum zwischen beiden Prozessen ist die Inspection-Zone. Diese Zone enthält optional Suricata oder Snort, passiv oder inline.

## 2. Datenvertrag

Zwischen Decryptor und Encryptor wird ausschließlich HTTP/1.1 cleartext übertragen.

### Request intern

```http
GET https://example.org/index.html HTTP/1.1
Host: example.org
Accept-Encoding: identity
Connection: close
```

### Response intern

```http
HTTP/1.1 200 OK
Content-Type: text/html
Content-Length: 1234
Connection: close

<body>
```

## 3. Verbotene interne Protokolle

- ICAP
- eCAP
- REST
- gRPC
- WebSocket
- CONNECT
- proprietäre Verdict-Protokolle
- Message Queue als Datenpfad

## 4. IDS/IPS-Entkopplung

Decryptor und Encryptor dürfen keine IDS/IPS-spezifische Semantik kennen.

Erlaubte Blocksignale sind ausschließlich Netzwerkverhalten:

```text
allow     Stream läuft weiter
drop      Timeout
reset     Connection reset
reject    Fehler beim Lesen oder Schreiben
```

## 5. Protokollgrenzen MVP

Erlaubt:

- HTTPS mit HTTP/1.1
- optional HTTP/1.0 im Parser, intern bevorzugt HTTP/1.1
- Content-Length
- chunked nur, wenn vollständig korrekt implementiert und getestet

Verboten:

- HTTP/2
- HTTP/3
- QUIC
- UDP/443
- WebSocket
- Upgrade
- internes CONNECT
- Pipelining im MVP

## 6. Header-Regeln

Folgende Hop-by-hop Header müssen entfernt oder kontrolliert neu gesetzt werden:

```text
Connection
Proxy-Connection
Keep-Alive
TE
Trailer
Transfer-Encoding
Upgrade
Proxy-Authenticate
Proxy-Authorization
```

Für MVP gilt:

```text
Connection: close
Accept-Encoding: identity
```

## 7. URI-Regeln

Intern muss die Request-Line absolute-form sein:

```text
METHOD https://host[:port]/path?query HTTP/1.1
```

Upstream muss origin-form sein:

```text
METHOD /path?query HTTP/1.1
```

Host aus absoluter URI und Host-Header müssen konsistent sein.

## 8. Fehlerphilosophie

Bei Mehrdeutigkeit wird abgebrochen.

Das System darf nicht versuchen, widersprüchliche HTTP-Nachrichten kreativ zu reparieren.
