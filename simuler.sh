#!/bin/bash
# Usage : bash simuler.sh fichier.vhd [circuit]
# Simule le banc de test, puis verifie que le circuit est fabricable (synthese par GHDL).
set -eo pipefail
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
ghdl -a --std=08 --workdir="$d" "$1"
ghdl -e --std=08 --workdir="$d" banc 2>/dev/null || true
ghdl -r --std=08 --workdir="$d" banc --assert-level=error --ieee-asserts=disable-at-0 ${ONDES:+--wave=$ONDES} 2>&1 | sed -E 's/^[^@]*@([0-9a-z]+):\([a-z]+ ([a-z]+)\): /\1 : /'
for c in ${@:2}; do
  ghdl --synth --std=08 --workdir="$d" "$c" >"$d/net" 2>"$d/err" && echo "synthese de $c : acceptee" || { echo "synthese de $c : REFUSEE"; cat "$d/err"; }
done
