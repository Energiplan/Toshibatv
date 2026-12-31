#!/usr/bin/env bash
# Körs i Home Assistants terminal: bash tv.sh <kommando>
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"
export HOME="$BASE/home"            # sparar ADB-nyckel mellan omstarter
export TV_HOST="${TV_HOST:-192.168.1.27}"
UP="$BASE/upstream"
tv() { "$UP/tools/venv/bin/python" -I "$UP/tools/tv.py" "$@"; }
ja() { read -r -p "$1 Skriv ja: " a; [ "$a" = ja ] || { echo "Avbrutet."; exit 1; }; }

case "${1:-}" in
  forbered)
    apk add --no-cache bash git python3 py3-pip coreutils grep sed gawk
    mkdir -p "$HOME"
    [ -d "$UP" ] || git clone https://github.com/Gathin23/cleanyourtv "$UP"
    git -C "$UP" checkout bd19f087e7cad689bceea9c2f1d95c7c92c11d82
    python3 -m venv "$UP/tools/venv"
    "$UP/tools/venv/bin/pip" install -r "$UP/tools/requirements.txt"
    echo "Klart. Kör: bash tv.sh kolla" ;;
  kolla)
    tv --probe
    mkdir -p "$BASE/backup"
    tv 'pm list packages' > "$BASE/backup/paket.txt"
    tv 'pm list packages -d' > "$BASE/backup/avstangda.txt"
    tv 'getprop' > "$BASE/backup/getprop.txt"
    echo "--- Installerade appar utöver systemet:"
    tv 'pm list packages -3' ;;
  stada)
    grep -v '^#' "$BASE/debloat.txt"
    ja "Stänga av ovanstående (går att ångra)?"
    "$UP/tools/disable.sh" "$BASE/debloat.txt" ;;
  installera)
    : "${APK_URL:?Ange APK_URL=https://github.com/Energiplan/Toshibatv/releases/latest/download/app-release.apk}"
    mkdir -p "$UP/launcher/app/build/outputs/apk/release"
    wget -O "$UP/launcher/app/build/outputs/apk/release/app-release.apk" "$APK_URL"
    SKIP_BUILD=1 "$UP/launcher/build-and-install.sh" ;;
  tema)    "$UP/tools/theme.sh" "$BASE/tema" ;;
  nyar)    "$UP/tools/theme.sh" "$UP/themes/new-year" ;;
  angra)
    ja "Återställa tv:n till originalskärmen?"
    "$UP/tools/restore.sh" "$BASE/debloat.txt" com.google.android.tvlauncher ;;
  klart)
    echo "Stäng nu av USB- och nätverksfelsökning på tv:n och starta om den."
    read -r -p "Tryck retur när tv:n startat om. " _
    "$UP/tools/venv/bin/python" -I "$UP/tools/adb-closed.py" "$TV_HOST" ;;
  *) echo "Kommandon: forbered kolla stada installera tema nyar angra klart" ;;
esac
