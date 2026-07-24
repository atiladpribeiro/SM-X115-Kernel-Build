#!/usr/bin/env bash
set -Eeuo pipefail

AP_TAR="${1:?Uso: bash scripts/08_extrair_imagens_firmware.sh AP_X115....tar.md5 [diretorio-saida]}"
OUT="${2:-$PWD/x115-stock-images}"
AP_TAR="$(realpath "$AP_TAR")"
mkdir -p "$OUT"
OUT="$(realpath "$OUT")"

# tar ignora normalmente os bytes MD5 anexados ao final do .tar.md5.
tar -tf "$AP_TAR" > "$OUT/AP-CONTENTS.txt"
for name in boot.img.lz4 init_boot.img.lz4 recovery.img.lz4 vendor_boot.img.lz4 vbmeta.img.lz4 vbmeta_system.img.lz4 super.img.lz4; do
  if grep -qx "${name}" "$OUT/AP-CONTENTS.txt"; then
    tar -xf "$AP_TAR" -C "$OUT" "$name"
    lz4 -d -f "$OUT/$name" "$OUT/${name%.lz4}"
  fi
done

printf 'Imagens encontradas:\n'
find "$OUT" -maxdepth 1 -type f -printf '%f\n' | sort
[[ -f "$OUT/boot.img" ]] || {
  echo 'AVISO: boot.img não foi encontrado. Verifique AP-CONTENTS.txt; o aparelho pode usar outra partição de boot.' >&2
}
[[ -f "$OUT/recovery.img" || -f "$OUT/vendor_boot.img" ]] || {
  echo 'ERRO: não encontrei recovery.img nem vendor_boot.img no AP.' >&2
  exit 1
}
sha256sum "$OUT"/*.img 2>/dev/null | tee "$OUT/STOCK-IMAGES-SHA256SUMS" || true
