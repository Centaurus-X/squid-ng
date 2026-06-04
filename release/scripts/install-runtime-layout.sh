#!/usr/bin/env bash
set -eu

etc_dir=${ETC_DIR:-/etc/squid-ng}
var_dir=${VAR_DIR:-/var/lib/squid-ng}
log_dir=${LOG_DIR:-/var/log/squid-ng}
squid_user=${SQUID_USER:-proxy}

mkdir -p \
    "$etc_dir/ca" \
    "$etc_dir/decryptor" \
    "$etc_dir/encryptor" \
    "$etc_dir/policy" \
    "$var_dir/decryptor/cache" \
    "$var_dir/decryptor/ssl_db" \
    "$var_dir/encryptor/cache" \
    "$log_dir/decryptor" \
    "$log_dir/encryptor"

chmod 700 "$etc_dir/ca"

if id "$squid_user" >/dev/null 2>&1; then
    chown -R "$squid_user:$squid_user" \
        "$var_dir/decryptor" \
        "$var_dir/encryptor" \
        "$log_dir/decryptor" \
        "$log_dir/encryptor"
else
    echo "Hinweis: Benutzer '$squid_user' existiert nicht; chown wurde uebersprungen." >&2
fi

cat <<EOF
Runtime-Layout ist bereit:
  $etc_dir
  $var_dir
  $log_dir
EOF
