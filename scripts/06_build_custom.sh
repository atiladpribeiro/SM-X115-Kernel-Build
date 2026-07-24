#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

SOURCE_ROOT="$(source_root_or_default "${1:-}")"
DROOT="$SOURCE_ROOT/kernel/kernel_device_modules-6.12"
OVERLAYS='sec_ogki_fragment.config entry_level.config ot11.config mt6789_teegris_4_overlay.config ksun_susfs.config'
[[ -f "$SOURCE_ROOT/.ksun-susfs-integrated" ]] || die 'marcador de integração ausente. Rode scripts/05_integrar_ksun_susfs.sh.'
[[ -f "$DROOT/kernel/configs/ksun_susfs.config" ]] || die 'overlay ksun_susfs.config ausente.'
if find "$SOURCE_ROOT/kernel-6.12" -type f \( -name '*.rej' -o -name '*.orig' \) -print -quit | grep -q .; then
  die 'há rejeições de patch na árvore.'
fi

rm -rf "$SOURCE_ROOT/out/target/product/gta9/obj/KLEAF_OBJ" "$SOURCE_ROOT/out/target/product/gta9/obj/KERNEL_OBJ"
cd "$SOURCE_ROOT/kernel"

msg 'Gerando build.config com KernelSU Next + SUSFS'
python3 kernel_device_modules-6.12/scripts/gen_build_config.py \
  --kernel-defconfig mediatek-bazel_defconfig \
  --kernel-defconfig-overlays "$OVERLAYS" \
  --kernel-build-config-overlays '' \
  -m user \
  -o ../out/target/product/gta9/obj/KERNEL_OBJ/build.config

export DEVICE_MODULES_DIR='kernel_device_modules-6.12'
export BUILD_CONFIG='../out/target/product/gta9/obj/KERNEL_OBJ/build.config'
export OUT_DIR='../out/target/product/gta9/obj/KLEAF_OBJ'
export DIST_DIR='../out/target/product/gta9/obj/KLEAF_OBJ/dist'
export DEFCONFIG_OVERLAYS="$OVERLAYS"
export PROJECT='mgk_64_k612'
export MODE='user'

msg 'Compilando kernel customizado'
./kernel_device_modules-6.12/build.sh 2>&1 | tee ../build-ksun-susfs.log

IMAGE="$SOURCE_ROOT/out/target/product/gta9/obj/KLEAF_OBJ/dist/kernel_device_modules-6.12/mgk_64_k612_kernel_aarch64.user/Image.gz"
[[ -s "$IMAGE" ]] || die 'Image.gz custom não foi gerada.'

CONFIG=''
while IFS= read -r candidate; do
  if grep -qx 'CONFIG_KSU=y' "$candidate" && grep -qx 'CONFIG_KSU_SUSFS=y' "$candidate"; then CONFIG="$candidate"; break; fi
done < <(find "$SOURCE_ROOT/out/target/product/gta9/obj/KLEAF_OBJ" -type f -name '.config' -print)
[[ -n "$CONFIG" ]] || die 'nenhuma .config final com KSU+SUSFS foi localizada.'

for line in 'CONFIG_KSU=y' 'CONFIG_KSU_SUSFS=y' 'CONFIG_KPROBES=y' 'CONFIG_OVERLAY_FS=y' 'CONFIG_THREAD_INFO_IN_TASK=y'; do
  grep -qx "$line" "$CONFIG" || die "configuração final sem $line"
done

file "$IMAGE"
sha256sum "$IMAGE" | tee "$SOURCE_ROOT/Image-ksun-susfs.sha256"
printf '\nBUILD CUSTOM OK: %s\nCONFIG FINAL: %s\n' "$IMAGE" "$CONFIG"
