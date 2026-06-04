#!/usr/bin/env bash
set -eu

# Beispiel fuer die Decryptor-Seite:
#   proxy1/decryptor: 192.168.0.236
#   firewall innen:  192.168.0.12
#   proxy2/encryptor: 192.168.1.236
#
# Das Skript aendert Routen nur mit APPLY=1.

if [ "${APPLY:-0}" != "1" ]; then
    echo "Dry-run: sudo ip route replace 192.168.1.0/24 via 192.168.0.12"
    echo "Setze APPLY=1, um die Route zu setzen."
    exit 0
fi

ip route replace 192.168.1.0/24 via 192.168.0.12
