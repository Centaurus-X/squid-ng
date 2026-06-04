#!/usr/bin/env bash
set -eu

# Beispiel fuer die Encryptor-Seite:
#   proxy2/encryptor: 192.168.1.236
#   upstream gateway: 192.168.1.12
#
# Das Skript aendert Routen nur mit APPLY=1.

if [ "${APPLY:-0}" != "1" ]; then
    echo "Dry-run: sudo ip route replace default via 192.168.1.12"
    echo "Setze APPLY=1, um die Route zu setzen."
    exit 0
fi

ip route replace default via 192.168.1.12
