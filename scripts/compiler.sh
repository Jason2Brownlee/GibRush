#!/bin/sh
# Build a local FTEQCC. No sudo, Homebrew or changes to PATH.
set -eu
mkdir -p .tools
cd .tools
archive=fteqcc_20251105.orig.tar.gz
digest=9a2fdbd732ea251ee744a734aec546512fc13b98f83640d2d4f64760d40809f6
url=https://deb.debian.org/debian/pool/main/f/fteqcc/$archive
work=$(mktemp -d "$PWD/compiler.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
echo "Fetching $url"
curl --fail --location --retry 2 --output "$work/$archive" "$url"
cd "$work"
if command -v shasum >/dev/null; then
    echo "$digest  $archive" | shasum -a 256 -c -
else
    echo "$digest  $archive" | sha256sum -c -
fi
tar -xzf "$archive"
# The upstream strip flag is unsuitable for Apple's linker.
make -C fteqcc-20251105 qcc BASE_LDFLAGS=-lz
mv fteqcc-20251105/fteqcc.bin ../fteqcc
cd ..
echo "Installed .tools/fteqcc"
