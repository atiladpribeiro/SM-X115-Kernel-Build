#!/usr/bin/env bash
set -Eeuo pipefail

GSI="${1:?Uso: bash scripts/12_verificar_gsi.sh system.img-ou-system.img.xz}"
GSI="$(realpath "$GSI")"
command -v file >/dev/null
[[ -s "$GSI" ]] || { echo 'ERRO: GSI ausente ou vazia.' >&2; exit 1; }

case "$GSI" in
  *.xz)
    echo 'A imagem ainda está comprimida. Descompacte com:'
    printf '  xz -dk %q\n' "$GSI"
    exit 2
    ;;
  *.gz)
    echo 'A imagem ainda está comprimida. Descompacte com:'
    printf '  gzip -dk %q\n' "$GSI"
    exit 2
    ;;
esac

DESC="$(file -b "$GSI")"
printf 'Tipo: %s\n' "$DESC"
case "$DESC" in
  *Android*sparse*|*ext2*filesystem*|*ext3*filesystem*|*ext4*filesystem*|*EROFS*filesystem*) ;;
  *)
    echo 'ERRO: o arquivo não parece ser uma system.img Android reconhecível.' >&2
    exit 1
    ;;
esac
sha256sum "$GSI"
printf 'Imagem reconhecida. Isso não confirma compatibilidade com o X115; valide arquitetura arm64 e variante Android 16 no projeto da GSI.\n'
