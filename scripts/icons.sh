#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(realpath "$0")")/.."

echo "=== Extracting original application icons ==="

mkdir -p work/icons payload/icons

wrestool -x -t 14 -n 32512 \
    payload/emclient/MailClient.exe \
    -o work/icons/

ICO="work/icons/MailClient.exe_14_32512_0.ico"

for SIZE in 16 20 24 32 48 64 128 256; do
    mkdir -p "payload/icons/${SIZE}x${SIZE}"

    icotool -x -w "$SIZE" -h "$SIZE" \
        -o "payload/icons/${SIZE}x${SIZE}/com.emclient.Wine.png" \
        "$ICO"
done

echo "Application icons extracted successfully."
