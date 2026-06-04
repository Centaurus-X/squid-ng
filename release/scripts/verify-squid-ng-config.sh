#!/usr/bin/env bash
set -eu

prefix=${PREFIX:-/opt/squid-ng}
squid=${SQUID:-"$prefix/sbin/squid"}
decrypt_conf=${DECRYPT_CONF:-/etc/squid-ng/decryptor/squid.conf}
encrypt_conf=${ENCRYPT_CONF:-/etc/squid-ng/encryptor/squid.conf}

if [ ! -x "$squid" ]; then
    echo "Squid-Binary nicht gefunden oder nicht ausfuehrbar: $squid" >&2
    exit 1
fi

"$squid" -k parse -f "$encrypt_conf"
"$squid" -k parse -f "$decrypt_conf"

echo "Beide squid-ng Konfigurationen wurden erfolgreich geparst."
