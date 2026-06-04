#!/usr/bin/env bash
set -eu

env_file=${1:-.env}

if [ ! -f "$env_file" ]; then
    echo "Konfigurationsdatei nicht gefunden: $env_file" >&2
    exit 1
fi

set -a
# shellcheck disable=SC1090
. "$env_file"
set +a

client_nets=${SQUIDNG_CLIENT_NETS:-192.168.0.0/24}
p1_ip=${SQUIDNG_P1_IP:-192.168.0.236}
p1_port=${SQUIDNG_P1_PORT:-3128}
p2_ip=${SQUIDNG_P2_IP:-192.168.1.236}
p2_port=${SQUIDNG_P2_PORT:-18081}
p1_gateway=${SQUIDNG_P1_GATEWAY:-192.168.0.12}
p2_gateway=${SQUIDNG_P2_GATEWAY:-192.168.1.12}

cat <<EOF_RULES
pfSense/Snort Regelplan fuer squid-ng
=====================================

Netze/IPs:
  Clients:          $client_nets
  Proxy1/Decryptor: $p1_ip:$p1_port
  Proxy2/Encryptor: $p2_ip:$p2_port
  FW LAN0/Gateway:  $p1_gateway
  FW LAN1/Gateway:  $p2_gateway

Firewall-Pass-Regeln, logisch:
  1. PASS TCP from $client_nets to $p1_ip port $p1_port
     Zweck: Browser duerfen nur den expliziten Proxy erreichen.

  2. PASS TCP from $p1_ip to $p2_ip port $p2_port
     Zweck: Klartext-Transit Decryptor -> Encryptor.
     Dieses Interface muss durch Snort/Suricata inline inspiziert werden.

  3. PASS TCP from $p2_ip to any port {80,443}
     Zweck: Encryptor darf Origin-HTTP/HTTPS aufbauen.

  4. BLOCK/REJECT UDP from $client_nets to any port 443
     Zweck: QUIC/HTTP3 umgehen den HTTP/1.1-Proxy und muessen fuer Inspection weg.

  5. Optional: BLOCK TCP from $client_nets to any port {80,443}
     Ausnahme: definierte Ziele, Updates oder Bypass-Policy.

Snort/pfSense IPS-Hinweise:
  - Snort Interface: das Interface, das $p1_ip <-> $p2_ip:$p2_port als Klartext sieht.
  - IPS Mode: Inline/Drop, nicht nur Alert.
  - Home Net muss beide Transit-Netze abdecken.
  - Bei Malware-Regeltreffer: DROP erzeugt Timeout auf Proxy-/Client-Seite.
  - squid-ng selbst erzeugt keinen Malware-Verdict und keine Blockseite.

Dieses Skript ist bewusst read-only und schreibt keine pfSense-Konfiguration.
EOF_RULES
