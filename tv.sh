#!/usr/bin/env bash
# Körs i Home Assistants terminal: bash tv.sh <kommando>
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"
export HOME="$BASE/home"            # sparar ADB-nyckel mellan omstarter
export TV_HOST="${TV_HOST:-192.168.1.27}"
UP="$BASE/upstream"
tv() { "$UP/tools/venv/bin/python" -I "$UP/tools/tv.py" "$@"; }
ja() { read -r -p "$1 Skriv ja: " a; [ "$a" = ja ] || { echo "Avbrutet."; exit 1; }; }

# Terminalen glömmer Python när tillägget startas om. Lägg då tillbaka det först.
case "${1:-}" in
  kolla|stada|installera|byt|tema|nyar|angra|klart)
    if ! "$UP/tools/venv/bin/python" -c '' 2>/dev/null; then
      echo "Lägger tillbaka Python, tar någon minut..."
      bash "$BASE/tv.sh" forbered
    fi ;;
esac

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
  byt)
    # Engångsbyte: tar bort den gamla appen (annan signatur) så att den nya kan installeras.
    ja "Byta ut startsidan? Originalskärmen visas en kort stund."
    tv 'pm enable --user 0 com.google.android.tvlauncher'
    tv 'pm uninstall com.gathin.tvhome'
    APK_URL=https://github.com/Energiplan/Toshibatv/releases/latest/download/app-release.apk bash "$BASE/tv.sh" installera
    bash "$BASE/tv.sh" tema ;;
  tema)
    # Dölj alla appar utom brickraden. De nås via knappen Övriga appar.
    GEN="$BASE/backup/gen/tema"
    rm -rf "$GEN"; mkdir -p "$(dirname "$GEN")"; cp -r "$BASE/tema" "$GEN"
    Q='cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category'
    { tv "$Q.LEANBACK_LAUNCHER"; tv "$Q.LAUNCHER"; } > "$BASE/backup/startbara.txt"
    python3 - "$GEN/config.json" "$BASE/backup/startbara.txt" <<'PY'
import json, re, sys
cfg = json.load(open(sys.argv[1], encoding="utf-8"))
found = set(re.findall(r"^\s*([A-Za-z][\w.]+)/", open(sys.argv[2], encoding="utf-8").read(), re.M))
if not found:
    sys.exit("Hittade inga appar på tv:n, avbryter.")
cfg["hidden_apps"] = sorted(found - set(cfg["dock_apps"]) - {"com.gathin.tvhome"})
json.dump(cfg, open(sys.argv[1], "w", encoding="utf-8"), indent=2, ensure_ascii=False)
print("Döljer", len(cfg["hidden_apps"]), "appar från startsidan")
PY
    "$UP/tools/theme.sh" "$GEN" ;;
  nyar)    "$UP/tools/theme.sh" "$UP/themes/new-year" ;;
  angra)
    ja "Återställa tv:n till originalskärmen?"
    "$UP/tools/restore.sh" "$BASE/debloat.txt" com.google.android.tvlauncher ;;
  klart)
    echo "Stäng nu av USB- och nätverksfelsökning på tv:n och starta om den."
    read -r -p "Tryck retur när tv:n startat om. " _
    "$UP/tools/venv/bin/python" -I "$UP/tools/adb-closed.py" "$TV_HOST" ;;
  *) echo "Kommandon: forbered kolla stada installera byt tema nyar angra klart" ;;
esac
