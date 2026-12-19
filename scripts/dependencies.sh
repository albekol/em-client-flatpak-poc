#!/usr/bin/env bash
set -euo pipefail

MISSING=()

for CMD in flatpak flatpak-builder curl msiextract \
           bspatch sha256sum wrestool icotool python3; do
    if ! command -v "$CMD" >/dev/null; then
        MISSING+=("$CMD")
    fi
done

if [ "${#MISSING[@]}" -gt 0 ]; then
    echo "Missing dependencies: ${MISSING[*]}"

    read -rp "Install required packages? [Y/n]: " ANSWER

    case "$ANSWER" in
        n|N|no|NO) exit 1 ;;
    esac

    PACKAGES=(flatpak flatpak-builder curl msitools
              bsdiff coreutils icoutils)

    if command -v dnf >/dev/null; then
        sudo dnf install -y "${PACKAGES[@]}" python3
    elif command -v apt-get >/dev/null; then
        sudo apt-get update
        sudo apt-get install -y "${PACKAGES[@]}" python3
    elif command -v pacman >/dev/null; then
        sudo pacman -S --needed "${PACKAGES[@]}" python
    elif command -v zypper >/dev/null; then
        sudo zypper install "${PACKAGES[@]}" python3
    else
        echo "Unsupported package manager."
        exit 1
    fi
fi

for CMD in flatpak flatpak-builder curl msiextract \
           bspatch sha256sum wrestool icotool python3; do
    command -v "$CMD" >/dev/null || {
        echo "Missing dependency: $CMD"
        exit 1
    }
done

flatpak remote-add --user --if-not-exists \
    flathub https://flathub.org/repo/flathub.flatpakrepo

echo "All dependencies available."
