#!/usr/bin/env bash
set -eu

ca_dir=${1:-/etc/squid-ng/ca}
ca_key="$ca_dir/mitm-ca.key"
ca_cert="$ca_dir/mitm-ca.crt"

if ! command -v openssl >/dev/null 2>&1; then
    echo "openssl ist erforderlich." >&2
    exit 1
fi

if [ -e "$ca_key" ] || [ -e "$ca_cert" ]; then
    if [ "${FORCE:-0}" != "1" ]; then
        echo "CA existiert bereits. Setze FORCE=1 zum Ueberschreiben." >&2
        exit 1
    fi
fi

mkdir -p "$ca_dir"
chmod 700 "$ca_dir"

openssl req -x509 -newkey rsa:4096 -sha256 -nodes \
    -subj "/CN=squid-ng local MITM CA/O=squid-ng preproduction" \
    -days 3650 \
    -keyout "$ca_key" \
    -out "$ca_cert" \
    -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
    -addext "keyUsage=critical,keyCertSign,cRLSign" \
    -addext "subjectKeyIdentifier=hash"

chmod 600 "$ca_key"
chmod 644 "$ca_cert"

cat <<EOF
MITM-CA wurde erzeugt:
  Zertifikat: $ca_cert
  Schluessel: $ca_key

Importiere das Zertifikat in Firefox als Zertifizierungsstelle.
EOF
