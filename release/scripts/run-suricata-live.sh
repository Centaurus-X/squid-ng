#!/usr/bin/env bash
set -eu

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <interface>" >&2
    exit 1
fi

iface=$1
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$script_dir/../.." && pwd)
rules=${RULES:-"$root_dir/release/suricata/local.rules"}
log_dir=${LOG_DIR:-"$root_dir/var/suricata-live"}

if ! command -v suricata >/dev/null 2>&1; then
    echo "suricata ist nicht installiert." >&2
    exit 1
fi

mkdir -p "$log_dir"

suricata -i "$iface" -S "$rules" -l "$log_dir" -k none
