#!/usr/bin/env bash
set -Eeuo pipefail

STOCK_VBMETA="${1:?Uso: bash scripts/10_criar_vbmeta_disabled.sh vbmeta.img [diretorio-saida]}"
OUT="${2:-$PWD/vbmeta-disabled-output}"
STOCK_VBMETA="$(realpath "$STOCK_VBMETA")"
command -v avbtool >/dev/null || {
  echo 'ERRO: avbtool não encontrado. Instale android-tools.' >&2
  exit 1
}
[[ -s "$STOCK_VBMETA" ]] || { echo 'ERRO: vbmeta stock inválida.' >&2; exit 1; }
mkdir -p "$OUT"
OUT="$(realpath "$OUT")"
SIZE="$(stat -c%s "$STOCK_VBMETA")"
(( SIZE >= 4096 && SIZE % 4096 == 0 )) || {
  printf 'ERRO: tamanho inesperado da vbmeta stock: %s bytes. Não vou gerar imagem genérica.\n' "$SIZE" >&2
  exit 1
}

# Flag 2 = AVB verification disabled. Mantemos exatamente o tamanho da imagem stock.
avbtool make_vbmeta_image \
  --output "$OUT/vbmeta.img" \
  --flags 2 \
  --padding_size "$SIZE"

[[ "$(stat -c%s "$OUT/vbmeta.img")" -eq "$SIZE" ]] || {
  echo 'ERRO: vbmeta gerada com tamanho diferente da stock.' >&2
  exit 1
}
avbtool info_image --image "$OUT/vbmeta.img" | tee "$OUT/vbmeta-info.txt"
grep -Eq 'Flags:[[:space:]]+2([[:space:]]|$)' "$OUT/vbmeta-info.txt" || {
  echo 'ERRO: avbtool não confirmou flags=2.' >&2
  exit 1
}

(
  cd "$OUT"
  tar -H ustar -cf vbmeta_disabled_R.tar vbmeta.img
  cp vbmeta_disabled_R.tar vbmeta_disabled_R.tar.md5
  md5sum -t vbmeta_disabled_R.tar.md5 >> vbmeta_disabled_R.tar.md5
  sha256sum vbmeta.img vbmeta_disabled_R.tar vbmeta_disabled_R.tar.md5 > SHA256SUMS
)
printf 'VBMETA GERADA EM: %s\n' "$OUT"
printf 'ATENÇÃO: esta imagem só deve ser usada com bootloader desbloqueado e firmware stock exata correspondente.\n'
