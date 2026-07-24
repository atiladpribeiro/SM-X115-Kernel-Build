#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

ZIP="${1:-}"
DEST="${2:-$DEFAULT_WORKSPACE}"
FORCE="${3:-}"

find_sources() {
  find "$PWD" "$PWD/.." "$HOME/Downloads" "$HOME/Documentos" \
    -maxdepth 6 -type f \
    \( -iname 'SM-X115*SWA*16*Opensource*.zip' -o -iname 'SM-X115*Opensource*.zip' \) \
    -print0 2>/dev/null | sort -zu
}

if [[ -z "$ZIP" || ! -f "$ZIP" ]]; then
  mapfile -d '' CANDIDATES < <(find_sources)
  if (( ${#CANDIDATES[@]} == 1 )); then
    ZIP="${CANDIDATES[0]}"
    msg "Fonte localizada automaticamente: $ZIP"
  elif (( ${#CANDIDATES[@]} > 1 )); then
    printf 'Foram encontrados vários ZIPs:\n' >&2
    printf '  %s\n' "${CANDIDATES[@]}" >&2
    die 'execute novamente informando o caminho exato do ZIP.'
  else
    die 'ZIP Samsung não encontrado. Baixe SM-X115_SWA_16_Opensource.zip do portal opensource.samsung.com e coloque em ~/Documentos/Kernel/.'
  fi
fi

ZIP="$(realpath_existing "$ZIP")"
mkdir -p "$DEST"
DEST="$(realpath "$DEST")"
PACKAGE="$DEST/package"
SOURCE_ROOT="$DEST/kernel_src"

if [[ -d "$SOURCE_ROOT" && -n "$(find "$SOURCE_ROOT" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
  if [[ "$FORCE" == '--force' ]]; then
    msg "Removendo workspace anterior: $SOURCE_ROOT"
    rm -rf "$SOURCE_ROOT" "$PACKAGE"
  else
    die "$SOURCE_ROOT já contém arquivos. Para recriar: bash scripts/02_extrair_fonte.sh '$ZIP' '$DEST' --force"
  fi
fi

mkdir -p "$PACKAGE" "$SOURCE_ROOT"
msg 'Validando o ZIP Samsung'
unzip -tq "$ZIP" >/dev/null
sha256sum "$ZIP" | tee "$DEST/FONTE-SAMSUNG.sha256"

msg 'Extraindo o pacote externo'
unzip -q "$ZIP" -d "$PACKAGE"
KERNEL_TAR="$(find "$PACKAGE" -maxdepth 2 -type f -name 'Kernel.tar.gz' -print -quit)"
[[ -n "$KERNEL_TAR" ]] || die 'Kernel.tar.gz não encontrado dentro do ZIP Samsung.'

msg 'Extraindo Kernel.tar.gz'
tar -xzf "$KERNEL_TAR" -C "$SOURCE_ROOT"
[[ -d "$SOURCE_ROOT/kernel-6.12" ]] || die 'árvore kernel-6.12 não encontrada após a extração.'
[[ -x "$SOURCE_ROOT/kernel/tools/bazel" ]] || die 'workspace Kleaf kernel/tools/bazel não encontrado.'

find "$PACKAGE" -maxdepth 2 -type f -name 'README_Kernel.txt' -exec cp -f {} "$SOURCE_ROOT/README_Kernel.txt" \; -quit
chmod -R u+rwX "$SOURCE_ROOT"

msg 'Registrando a origem da árvore stock'
ZIP_SHA256="$(sha256sum "$ZIP" | awk '{print $1}')"
cat > "$SOURCE_ROOT/.samsung-stock-source" <<MARKER
model=SM-X115
source_zip=$ZIP
source_sha256=$ZIP_SHA256
kernel=6.12.23
android=16
MARKER

printf '\nFONTE EXTRAÍDA OK\nFonte: %s\nWorkspace: %s\n' "$ZIP" "$SOURCE_ROOT"
printf 'Platform.tar.gz não é necessário para compilar o kernel.\n'
