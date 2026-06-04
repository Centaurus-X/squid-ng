#!/usr/bin/env bash
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$script_dir/../.." && pwd)

prefix=${PREFIX:-"$root_dir/install"}
build_dir=${BUILD_DIR:-"$root_dir/build/squid-ng-build"}
jobs=${JOBS:-$(nproc 2>/dev/null || echo 2)}
source_dir="$root_dir/squid-fork/squid"

missing=""
for tool in gcc g++ make perl pkg-config python3; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        missing="$missing $tool"
    fi
done

if [ -n "$missing" ]; then
    echo "Fehlende Build-Werkzeuge:$missing" >&2
    echo "Ubuntu/Debian: sudo apt-get install build-essential pkg-config perl python3" >&2
    exit 1
fi

if [ ! -d "$source_dir" ]; then
    echo "Squid-Fork-Quelle nicht gefunden: $source_dir" >&2
    exit 1
fi

mkdir -p "$build_dir"
rm -rf "$build_dir/source"
mkdir -p "$build_dir/source"

(cd "$source_dir" && tar --exclude=.git -cf - .) | (cd "$build_dir/source" && tar -xf -)

# Some release archives may preserve CRLF line endings from upstream mirrors.
# Normalize the temporary build copy so shell/autotools scripts execute reliably.
"$root_dir/release/scripts/normalize-text-line-endings.sh" "$build_dir/source"

cd "$build_dir/source"

if [ ! -x ./configure ]; then
    if [ ! -x ./bootstrap.sh ]; then
        echo "Weder configure noch bootstrap.sh gefunden." >&2
        exit 1
    fi
    ./bootstrap.sh
fi

./configure \
    --prefix="$prefix" \
    --with-openssl \
    --enable-ssl-crtd \
    --disable-strict-error-checking \
    --disable-translation \
    --disable-arch-native

make -j"$jobs"
make install

cat <<EOF
squid-ng Squid-Fork wurde gebaut.

Installationsprefix:
  $prefix

Wichtige Binaries:
  $prefix/sbin/squid
  $prefix/libexec/security_file_certgen
EOF
