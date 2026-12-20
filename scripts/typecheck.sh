#!/usr/bin/env bash
# Cek tipe --!strict seluruh src/ dengan definisi API Roblox (pengganti Script Analysis di luar Studio).
# Butuh: rojo (rokit install) dan luau-lsp di PATH. Definisi diunduh sekali ke .cache/.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .cache
DEFS=.cache/globalTypes.d.luau
if [ ! -f "$DEFS" ]; then
	curl -sSL -o "$DEFS" https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
luau-lsp analyze --definitions="$DEFS" --sourcemap=sourcemap.json --platform=roblox src
