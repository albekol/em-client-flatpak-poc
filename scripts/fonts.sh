#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(realpath "$0")")/.."

mkdir -p downloads/fonts payload/fonts

while read -r HASH FONT; do

    if [ -n "${FONT_SOURCE:-}" ] &&
       [ -f "$FONT_SOURCE/$FONT" ]; then

        cp "$FONT_SOURCE/$FONT" "downloads/fonts/$FONT"

    elif [ ! -f "downloads/fonts/$FONT" ]; then

        echo "Downloading $FONT"

        curl -fL --retry 3 \
            "${FONT_BASE_URL%/}/$FONT" \
            -o "downloads/fonts/$FONT.part"

        mv "downloads/fonts/$FONT.part" \
           "downloads/fonts/$FONT"
    fi

    printf '%s  %s\n' "$HASH" "downloads/fonts/$FONT" \
        | sha256sum -c -

    cp "downloads/fonts/$FONT" "payload/fonts/$FONT"

done < checksums/fonts.sha256

cp fonts.reg payload/fonts.reg

echo "All fonts verified successfully."
