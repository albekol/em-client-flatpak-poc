#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(realpath "$0")")"

VERSION="10.4.5674"
APP_ID="com.emclient.Wine"
MSI="emclient-${VERSION}.msi"
URL="https://www.emclient.com/dist/v${VERSION}/setup.msi"

export FONT_SOURCE="${FONT_SOURCE:-}"
export FONT_BASE_URL="${FONT_BASE_URL:-https://raw.githubusercontent.com/Chinchilla-Software-Com/em-client-wine-port/bacf7bd86d6be68415070ab30b0cdcda9c38e52a/fonts}"

BUNDLE=false
CLEAN=false
INTERACTIVE=true

for ARG in "$@"; do
    case "$ARG" in
        --bundle) BUNDLE=true; INTERACTIVE=false ;;
        --direct) BUNDLE=false; INTERACTIVE=false ;;
        --clean) CLEAN=true ;;
        *)
            echo "Unknown option: $ARG"
            exit 1
            ;;
    esac
done

echo "=== eM Client Flatpak Builder ==="
echo
echo "Special thanks to Grover (Chinchilla Software)"
echo "for his excellent eM Client Wine compatibility patches."
echo "This proof of concept would not have been possible without his work."
echo "https://github.com/Chinchilla-Software-Com/em-client-wine-port"
echo
echo "Thanks also to the WineHQ, Flatpak and Flathub communities"
echo "and to Colin Percival for BSDiff."
echo

if "$INTERACTIVE"; then
    echo "[a] Make Flatpak (proof of concept) and install"
    echo "[b] Install directly (quicker)"
    echo

    while true; do
        read -rp "Select [a/b]: " CHOICE

        case "$CHOICE" in
            a|A) BUNDLE=true; break ;;
            b|B) BUNDLE=false; break ;;
            *) echo "Please enter a or b." ;;
        esac
    done
fi

# Check and install dependencies

# Mandatory legal acknowledgment
echo
echo "=== IMPORTANT - Legal Disclaimer ==="
echo
echo "Redistribution of the generated Flatpak is not permitted"
echo "without prior authorization from the respective rights holders."
echo
echo "You must comply with all applicable copyright and licensing terms."
echo "Use entirely at your own risk."
echo

read -rp "Do you accept these conditions? [y/N]: " ACCEPT

case "$ACCEPT" in
    y|Y)
        echo "Conditions accepted."
        ;;
    *)
        echo "Conditions not accepted. Build aborted."
        exit 1
        ;;
esac

echo "=== Checking dependencies ==="
bash scripts/dependencies.sh

mkdir -p downloads work dist

if "$CLEAN"; then
    rm -rf build-dir .flatpak-builder
fi

# Download original installer
echo "=== Downloading original installer ==="

if [ ! -f "downloads/$MSI" ]; then
    curl -fL --retry 3 "$URL" \
        -o "downloads/$MSI.part"

    mv "downloads/$MSI.part" "downloads/$MSI"
fi

# Verify installer
(
    cd downloads
    sha256sum -c ../checksums/installer.sha256
)

# Extract original installer
echo "=== Extracting MSI ==="

rm -rf work/extracted payload
mkdir -p work/extracted payload/emclient payload/fonts

msiextract -C work/extracted "downloads/$MSI" \
    > work/msiextract.log

cp -a "work/extracted/Program Files/eM Client/." \
    payload/emclient/

# Verify original DLLs
echo "=== Verifying original DLLs ==="

(
    cd payload/emclient
    sha256sum -c ../../checksums/original-dlls.sha256
)

# Apply binary patches
echo "=== Applying binary patches ==="

for DLL in MailClient.dll MailClient.Common.UI.dll; do
    bspatch \
        "payload/emclient/$DLL" \
        "work/$DLL" \
        "patches/$DLL.bsdiff"

    mv "work/$DLL" "payload/emclient/$DLL"
done

# Install community helper libraries
cp helpers/MailClient.Wine.dll payload/emclient/

cp helpers/MailClient.Licensing.BouncyCastlePatch.dll \
    payload/emclient/

# Verify patched DLLs
echo "=== Verifying patched DLLs ==="

(
    cd payload/emclient
    sha256sum -c ../../checksums/patched-dlls.sha256
)

# Download and verify fonts
echo "=== Preparing fonts ==="
bash scripts/fonts.sh

# Extract original application icons
bash scripts/icons.sh

# Build and install Flatpak
echo "=== Building Flatpak ==="

flatpak-builder \
    --user \
    --install \
    --install-deps-from=flathub \
    --force-clean \
    --repo=repo \
    build-dir \
    com.emclient.Wine.yml

# Optionally create portable Flatpak bundle
if "$BUNDLE"; then
    echo "=== Creating Flatpak bundle ==="

    flatpak build-bundle \
        repo \
        "dist/eM-Client-${VERSION}-x86_64.flatpak" \
        "$APP_ID" master
fi

echo
echo "=== Build successful ==="

if "$BUNDLE"; then
    echo "Flatpak file:"
    realpath "dist/eM-Client-${VERSION}-x86_64.flatpak"
    ls -lh "dist/eM-Client-${VERSION}-x86_64.flatpak"
fi

echo
echo "Launch: flatpak run $APP_ID"
