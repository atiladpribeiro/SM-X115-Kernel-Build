#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

SOURCE_ROOT="$(source_root_or_default "${1:-}")"
KROOT="$SOURCE_ROOT/kernel-6.12"
DROOT="$SOURCE_ROOT/kernel/kernel_device_modules-6.12"
WORK="$SOURCE_ROOT/.ksun-susfs-sources"

[[ -d "$KROOT/drivers" ]] || die 'kernel-6.12 inválido.'
[[ -f "$DROOT/kernel/configs/ot11.config" ]] || die 'árvore gta9/ot11 não encontrada.'
[[ -f "$SOURCE_ROOT/.samsung-stock-source" ]] || die 'marcador da fonte stock ausente. Rode scripts/02_extrair_fonte.sh.'
for path in "$KROOT/KernelSU-Next" "$KROOT/drivers/kernelsu" "$KROOT/fs/susfs.c" "$KROOT/include/linux/susfs.h" "$DROOT/kernel/configs/ksun_susfs.config"; do
  [[ ! -e "$path" && ! -L "$path" ]] || die "integração anterior detectada em $path. Rode scripts/13_restaurar_fonte_stock.sh ou reextraia com --force."
done

mkdir -p "$WORK"
msg 'Obtendo KernelSU Next com integração SUSFS'
if [[ ! -d "$WORK/KernelSU-Next/.git" ]]; then
  git clone --depth=1 --branch dev-susfs --single-branch \
    https://github.com/pershoot/KernelSU-Next.git "$WORK/KernelSU-Next"
else
  git -C "$WORK/KernelSU-Next" fetch --depth=1 origin dev-susfs
  git -C "$WORK/KernelSU-Next" reset --hard FETCH_HEAD
fi

msg 'Obtendo SUSFS específico para Android 16 / kernel 6.12'
if [[ ! -d "$WORK/susfs4ksu/.git" ]]; then
  git clone --depth=1 --branch gki-android16-6.12-dev --single-branch \
    https://gitlab.com/simonpunk/susfs4ksu.git "$WORK/susfs4ksu"
else
  git -C "$WORK/susfs4ksu" fetch --depth=1 origin gki-android16-6.12-dev
  git -C "$WORK/susfs4ksu" reset --hard FETCH_HEAD
fi

KSUN_COMMIT="$(git -C "$WORK/KernelSU-Next" rev-parse HEAD)"
SUSFS_COMMIT="$(git -C "$WORK/susfs4ksu" rev-parse HEAD)"
printf 'KernelSU Next: %s\nSUSFS: %s\n' "$KSUN_COMMIT" "$SUSFS_COMMIT" | tee "$SOURCE_ROOT/ksun-susfs-commits.txt"

msg 'Integrando o driver KernelSU Next'
rm -rf "$KROOT/KernelSU-Next" "$KROOT/drivers/kernelsu"
cp -a "$WORK/KernelSU-Next" "$KROOT/KernelSU-Next"
rm -rf "$KROOT/KernelSU-Next/.git"
ln -s ../KernelSU-Next/kernel "$KROOT/drivers/kernelsu"
grep -Fqx 'obj-$(CONFIG_KSU) += kernelsu/' "$KROOT/drivers/Makefile" || printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> "$KROOT/drivers/Makefile"
grep -Fqx 'source "drivers/kernelsu/Kconfig"' "$KROOT/drivers/Kconfig" || sed -i '$i source "drivers/kernelsu/Kconfig"' "$KROOT/drivers/Kconfig"

PATCH_FILE="$WORK/susfs4ksu/kernel_patches/50_add_susfs_in_gki-android16-6.12.patch"
[[ -f "$PATCH_FILE" ]] || die "patch esperado não encontrado: $PATCH_FILE"

msg 'Testando o patch SUSFS sem permitir fuzz'
patch --batch --forward --fuzz=0 -d "$KROOT" -p1 --dry-run < "$PATCH_FILE" 2>&1 | tee "$SOURCE_ROOT/susfs-dry-run.log"

msg 'Copiando arquivos SUSFS e aplicando o patch'
cp -av "$WORK/susfs4ksu/kernel_patches/fs/." "$KROOT/fs/"
cp -av "$WORK/susfs4ksu/kernel_patches/include/linux/." "$KROOT/include/linux/"
patch --batch --forward --fuzz=0 -d "$KROOT" -p1 < "$PATCH_FILE" 2>&1 | tee "$SOURCE_ROOT/susfs-apply.log"

if find "$KROOT" -type f \( -name '*.rej' -o -name '*.orig' \) -print -quit | grep -q .; then
  find "$KROOT" -type f \( -name '*.rej' -o -name '*.orig' \) -print
  die 'o patch gerou rejeições; não compile esta árvore.'
fi

CONFIG="$DROOT/kernel/configs/ksun_susfs.config"
cat > "$CONFIG" <<'CONFIGEOF'
CONFIG_KPROBES=y
CONFIG_KSU=y
CONFIG_KSU_THRONE_TRACKER_ALWAYS_THREADED=y
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_PATH=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
# CONFIG_KSU_SUSFS_ENABLE_LOG is not set
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_KSU_SUSFS_SUS_MAP=y
CONFIGEOF

for symbol in KSU KSU_SUSFS KSU_SUSFS_SUS_PATH KSU_SUSFS_SUS_MOUNT KSU_SUSFS_SUS_KSTAT KSU_SUSFS_SPOOF_UNAME KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG KSU_SUSFS_OPEN_REDIRECT KSU_SUSFS_SUS_MAP; do
  grep -q "^config $symbol$" "$KROOT/drivers/kernelsu/Kconfig" || die "a branch atual não possui a opção $symbol."
done
[[ -f "$KROOT/fs/susfs.c" ]] || die 'fs/susfs.c ausente.'
[[ -f "$KROOT/include/linux/susfs.h" ]] || die 'include/linux/susfs.h ausente.'

cat > "$SOURCE_ROOT/.ksun-susfs-integrated" <<MARKER
ksun_commit=$KSUN_COMMIT
susfs_commit=$SUSFS_COMMIT
patch=$(basename "$PATCH_FILE")
MARKER
printf '\nINTEGRAÇÃO OK\nOverlay: %s\n' "$CONFIG"
