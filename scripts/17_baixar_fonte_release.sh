#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

URL='https://github.com/atiladpribeiro/SM-X115-Kernel-Build/releases/download/samsung-source-android16-6.12/SM-X115_SWA_16_Opensource.zip'
OUT="${1:-$HOME/Documentos/Kernel/SM-X115_SWA_16_Opensource.zip}"
need_cmd curl
mkdir -p "$(dirname "$OUT")"

msg 'Baixando o código-fonte Samsung da GitHub Release'
curl -fL --retry 5 --retry-delay 3 --continue-at - "$URL" -o "$OUT"
unzip -tq "$OUT" >/dev/null
sha256sum "$OUT"
printf '\nFONTE BAIXADA: %s\n' "$OUT"
