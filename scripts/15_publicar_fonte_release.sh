#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

REPOSITORY='atiladpribeiro/SM-X115-Kernel-Build'
TAG='samsung-source-android16-6.12'
ZIP="${1:-}"

need_cmd gh
if ! gh auth status >/dev/null 2>&1; then
  die 'GitHub CLI não autenticado. Execute: gh auth login --web'
fi

if [[ -z "$ZIP" || ! -f "$ZIP" ]]; then
  mapfile -d '' CANDIDATES < <(find "$PWD" "$PWD/.." "$HOME/Downloads" "$HOME/Documentos" -maxdepth 6 -type f \
    \( -iname 'SM-X115*SWA*16*Opensource*.zip' -o -iname 'SM-X115*Opensource*.zip' \) -print0 2>/dev/null | sort -zu)
  (( ${#CANDIDATES[@]} == 1 )) || die 'não foi possível identificar um único ZIP Samsung; informe o caminho como argumento.'
  ZIP="${CANDIDATES[0]}"
fi
ZIP="$(realpath_existing "$ZIP")"
ASSET_NAME='SM-X115_SWA_16_Opensource.zip'
sha256sum "$ZIP"

if gh release view "$TAG" --repo "$REPOSITORY" >/dev/null 2>&1; then
  msg 'Release existente; substituindo o asset de fonte'
  gh release upload "$TAG" "$ZIP#$ASSET_NAME" --repo "$REPOSITORY" --clobber
else
  msg 'Criando GitHub Release para o código-fonte Samsung'
  gh release create "$TAG" "$ZIP#$ASSET_NAME" \
    --repo "$REPOSITORY" \
    --title 'Samsung SM-X115 Android 16 kernel source' \
    --notes 'Espelho do pacote de código-fonte aberto Samsung usado pelos scripts deste repositório.'
fi

printf '\nFONTE PUBLICADA:\nhttps://github.com/%s/releases/download/%s/%s\n' "$REPOSITORY" "$TAG" "$ASSET_NAME"
