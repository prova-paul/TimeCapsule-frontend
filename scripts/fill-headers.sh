#!/usr/bin/env bash
# Puts the environment's API and R2 origins into a built _headers file.
# shortcut: hosts are placeholders until the domain is fixed; hard-code them in web/_headers then.
set -euo pipefail
file="${1:-build/web/_headers}"
: "${API_ORIGIN:?set API_ORIGIN, e.g. https://api.example.com}"
: "${R2_ORIGIN:?set R2_ORIGIN, e.g. https://<account>.r2.cloudflarestorage.com}"
sed -i.bak -e "s|__API_ORIGIN__|$API_ORIGIN|g" -e "s|__R2_ORIGIN__|$R2_ORIGIN|g" "$file"
rm "$file.bak"
if grep -q '__[A-Z0-9_]*__' "$file"; then echo "Unfilled placeholder in $file" >&2; exit 1; fi
