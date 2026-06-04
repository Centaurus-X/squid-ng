#!/usr/bin/env bash
set -eu

env_file=${1:-.env}
apply=${APPLY:-0}

if [ ! -f "$env_file" ]; then
    echo "Konfigurationsdatei nicht gefunden: $env_file" >&2
    echo "Beispiel: cp release/config/squid-ng.env.example .env" >&2
    exit 1
fi

set -a
# shellcheck disable=SC1090
. "$env_file"
set +a

require_value() {
    name=$1
    value=${!name:-}
    if [ -z "$value" ]; then
        echo "Erforderliche Variable fehlt: $name" >&2
        exit 1
    fi
}

create_network() {
    network=$1
    subnet=$2
    gateway=$3
    parent_if=$4

    if docker network inspect "$network" >/dev/null 2>&1; then
        echo "Docker-Netz existiert bereits: $network"
        return 0
    fi

    echo "docker network create -d macvlan --subnet $subnet --gateway $gateway -o parent=$parent_if $network"
    if [ "$apply" = "1" ]; then
        docker network create -d macvlan --subnet "$subnet" --gateway "$gateway" -o parent="$parent_if" "$network"
    fi
}

for name in \
    SQUIDNG_P1_NETWORK SQUIDNG_P1_PARENT_IF SQUIDNG_P1_SUBNET SQUIDNG_P1_GATEWAY \
    SQUIDNG_P2_NETWORK SQUIDNG_P2_PARENT_IF SQUIDNG_P2_SUBNET SQUIDNG_P2_GATEWAY; do
    require_value "$name"
done

create_network "$SQUIDNG_P1_NETWORK" "$SQUIDNG_P1_SUBNET" "$SQUIDNG_P1_GATEWAY" "$SQUIDNG_P1_PARENT_IF"
create_network "$SQUIDNG_P2_NETWORK" "$SQUIDNG_P2_SUBNET" "$SQUIDNG_P2_GATEWAY" "$SQUIDNG_P2_PARENT_IF"

if [ "$apply" != "1" ]; then
    echo "Dry-run abgeschlossen. Setze APPLY=1, um die Docker-macvlan-Netze anzulegen."
fi
