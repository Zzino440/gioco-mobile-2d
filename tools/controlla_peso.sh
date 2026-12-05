#!/usr/bin/env bash
# Confronta il peso di uno o più file con il budget in tools/budget.json.
# Uso: tools/controlla_peso.sh <voce del budget> <file>...
#   es. tools/controlla_peso.sh web_totale_mb build/web/*
# Sopra "avviso" stampa un avviso di GitHub Actions, sopra "massimo" esce con 1.
set -euo pipefail
voce="$1"; shift
budget="$(dirname "$0")/budget.json"
avviso=$(jq -r ".${voce}.avviso" "$budget")
massimo=$(jq -r ".${voce}.massimo" "$budget")
byte=$(du -cb "$@" | tail -1 | cut -f1)
mb=$(awk -v b="$byte" 'BEGIN { printf "%.1f", b / 1048576 }')
riga="${voce}: ${mb} MB (avviso ${avviso}, massimo ${massimo})"
echo "$riga"
[ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "- ${riga}" >> "$GITHUB_STEP_SUMMARY"
if awk -v v="$mb" -v m="$massimo" 'BEGIN { exit !(v > m) }'; then
  echo "::error::${voce} = ${mb} MB supera il massimo di ${massimo} MB (tools/budget.json). Alleggerisci gli asset o chiedi a Lorenzo di alzare il budget."
  exit 1
elif awk -v v="$mb" -v a="$avviso" 'BEGIN { exit !(v > a) }'; then
  echo "::warning::${voce} = ${mb} MB supera la soglia di avviso di ${avviso} MB (tools/budget.json)."
fi
