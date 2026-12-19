#!/bin/bash
set -euo pipefail

export WINEPREFIX="$XDG_DATA_HOME/wine"
export WINEDEBUG="-all"
export WINEDLLOVERRIDES="winemenubuilder.exe=d;windows.applicationmodel=d"

APP="$WINEPREFIX/drive_c/Program Files (x86)/eM Client"

if [ ! -f "$WINEPREFIX/.emclient-initialized" ]; then
    mkdir -p "$WINEPREFIX"

    wineboot --init
    wineserver -w

    mkdir -p "$APP"
    cp -a /app/share/emclient/. "$APP/"

    wine reg add \
        'HKCU\Software\Wine' \
        /v Version /t REG_SZ /d win10 /f

    touch "$WINEPREFIX/.emclient-initialized"
fi


# Install Windows fonts once
if [ ! -f "$WINEPREFIX/.emclient-fonts-v1" ]; then
    mkdir -p "$WINEPREFIX/drive_c/windows/Fonts"

    cp /app/share/emclient-fonts/*.ttf \
        "$WINEPREFIX/drive_c/windows/Fonts/"

    wine regedit /S /app/share/emclient-fonts/fonts.reg
    wineboot -u
    wineserver -w

    touch "$WINEPREFIX/.emclient-fonts-v1"
fi


# Disable native window decorations for eM Client.
# Prevents the window manager from covering the application's search bar.
if [ ! -f "$WINEPREFIX/.emclient-decoration-v1" ]; then
    wine reg add \
        'HKCU\Software\Wine\AppDefaults\MailClient.exe\X11 Driver' \
        /v Decorated /t REG_SZ /d N /f
    wineserver -w
    touch "$WINEPREFIX/.emclient-decoration-v1"
fi

cd "$APP"
exec wine "$APP/MailClient.exe" "$@"
