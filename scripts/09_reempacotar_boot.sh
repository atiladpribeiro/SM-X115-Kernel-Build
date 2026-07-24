#!/usr/bin/env bash
set -Eeuo pipefail

BOOT_INPUT="${1:?Uso: bash scripts/09_reempacotar_boot.sh boot.img-ou-boot.img.lz4 Image.gz magiskboot [diretorio-saida]}"
IMAGE_GZ="${2:?Informe Image.gz compilada}"
MAGISKBOOT="${3:?Informe o binário magiskboot oficial}"
OUT_DIR="${4:-$PWD/boot-repack-output}"

BOOT_INPUT="$(realpath "$BOOT_INPUT")"
IMAGE_GZ="$(realpath "$IMAGE_GZ")"
MAGISKBOOT="$(realpath "$MAGISKBOOT")"
[[ -x "$MAGISKBOOT" ]] || { echo 'ERRO: magiskboot não é executável.' >&2; exit 1; }
mkdir -p "$OUT_DIR"
OUT_DIR="$(realpath "$OUT_DIR")"
WORK="$OUT_DIR/work"
rm -rf "$WORK"
mkdir -p "$WORK"
cd "$WORK"

case "$BOOT_INPUT" in
  *.lz4) lz4 -d "$BOOT_INPUT" boot.img ;;
  *) cp "$BOOT_INPUT" boot.img ;;
esac

cp boot.img boot-stock.img
"$MAGISKBOOT" unpack boot.img
[[ -s kernel ]] || { echo 'ERRO: magiskboot não extraiu o arquivo kernel.' >&2; exit 1; }
STOCK_KIND="$(file -b kernel)"
NEW_KIND="$(file -b "$IMAGE_GZ")"
printf 'Kernel stock: %s\nKernel novo:  %s\n' "$STOCK_KIND" "$NEW_KIND" | tee "$OUT_DIR/kernel-format.txt"

# Nesta árvore Samsung o artefato oficial é Image.gz. Não troque formatos às cegas.
if [[ "$STOCK_KIND" == *gzip* && "$NEW_KIND" != *gzip* ]]; then
  echo 'ERRO: kernel stock é gzip e o compilado não é. Pare.' >&2
  exit 1
fi
cp "$IMAGE_GZ" kernel
"$MAGISKBOOT" repack boot.img
[[ -s new-boot.img ]] || { echo 'ERRO: new-boot.img não foi criada.' >&2; exit 1; }

cp new-boot.img "$OUT_DIR/boot-ksun-susfs.img"
lz4 -B6 --content-size -f new-boot.img "$OUT_DIR/boot.img.lz4"
cd "$OUT_DIR"
tar -H ustar -cf boot-ksun-susfs.tar boot.img.lz4
cp boot-ksun-susfs.tar boot-ksun-susfs.tar.md5
md5sum -t boot-ksun-susfs.tar.md5 >> boot-ksun-susfs.tar.md5
sha256sum boot-ksun-susfs.img boot.img.lz4 boot-ksun-susfs.tar boot-ksun-susfs.tar.md5 > SHA256SUMS
printf 'PACOTES GERADOS:
  %s/boot-ksun-susfs.tar
  %s/boot-ksun-susfs.tar.md5
' "$OUT_DIR" "$OUT_DIR"
