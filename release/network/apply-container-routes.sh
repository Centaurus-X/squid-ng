#!/usr/bin/env bash
set -eu

env_file=${1:-.env}
apply=${APPLY:-0}

if [ ! -f "$env_file" ]; then
    echo "Konfigurationsdatei nicht gefunden: $env_file" >&2
    exit 1
fi

set -a
# shellcheck disable=SC1090
. "$env_file"
set +a

p1_container=${SQUIDNG_P1_CONTAINER:-squid-ng-decryptor}
p2_container=${SQUIDNG_P2_CONTAINER:-squid-ng-encryptor}
transit_subnet=${SQUIDNG_TRANSIT_SUBNET:-${SQUIDNG_P2_SUBNET:-192.168.1.0/24}}

cmd1="docker exec $p1_container ip route replace $transit_subnet via ${SQUIDNG_P1_GATEWAY:-192.168.0.12}"
cmd2="docker exec $p2_container ip route replace default via ${SQUIDNG_P2_GATEWAY:-192.168.1.12}"

echo "$cmd1"
echo "$cmd2"

if [ "$apply" = "1" ]; then
    docker exec "$p1_container" ip route replace "$transit_subnet" via "${SQUIDNG_P1_GATEWAY:-192.168.0.12}"
    docker exec "$p2_container" ip route replace default via "${SQUIDNG_P2_GATEWAY:-192.168.1.12}"
else
    echo "Dry-run abgeschlossen. Setze APPLY=1, um die Routen in den Containern zu setzen."
fi
