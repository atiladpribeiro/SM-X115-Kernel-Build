#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

SOURCE_ROOT="$(source_root_or_default "${1:-}")"
KROOT="$SOURCE_ROOT/kernel-6.12"
DROOT="$SOURCE_ROOT/kernel/kernel_device_modules-6.12"
WORK="$SOURCE_ROOT/.ksun-susfs-sources"
PATCH_FILE="$WORK/susfs4ksu/kernel_patches/50_add_susfs_in_gki-android16-6.12.patch"
[[ -f "$SOURCE_ROOT/.samsung-stock-source" ]] || die 'marcador da fonte Samsung ausente.'

if [[ -f "$SOURCE_ROOT/.ksun-susfs-integrated" ]]; then
  [[ -f "$PATCH_FILE" ]] || die 'patch original não encontrado para reversão. Reextraia a fonte com scripts/02_extrair_fonte.sh ... --force.'
  msg 'Testando reversão exata do patch SUSFS'
  patch --batch --fuzz=0 -R -d "$KROOT" -p1 --dry-run < "$PATCH_FILE"
  patch --batch --fuzz=0 -R -d "$KROOT" -p1 < "$PATCH_FILE"
fi

msg 'Removendo arquivos adicionados por KernelSU Next/SUSFS'
rm -rf \
  "$KROOT/KernelSU-Next" \
  "$KROOT/drivers/kernelsu" \
  "$KROOT/fs/susfs.c" \
  "$KROOT/include/linux/susfs.h" \
  "$DROOT/kernel/configs/ksun_susfs.config" \
  "$SOURCE_ROOT/out/target/product/gta9/obj/KLEAF_OBJ" \
  "$SOURCE_ROOT/out/target/product/gta9/obj/KERNEL_OBJ"
sed -i '/^obj-$(CONFIG_KSU) += kernelsu\/$/d' "$KROOT/drivers/Makefile"
sed -i '/^source "drivers\/kernelsu\/Kconfig"$/d' "$KROOT/drivers/Kconfig"
find "$KROOT" -type f \( -name '*.rej' -o -name '*.orig' \) -delete
rm -f "$SOURCE_ROOT/.ksun-susfs-integrated"
printf 'FONTE RESTAURADA OK\nDownloads em .ksun-susfs-sources foram mantidos.\n'
