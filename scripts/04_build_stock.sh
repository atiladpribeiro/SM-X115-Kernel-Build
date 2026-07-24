#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

SOURCE_ROOT="$(source_root_or_default "${1:-}")"
cd "$SOURCE_ROOT"
[[ -x kernel/prebuilts/build-tools/linux_musl-x86/bin/py3-cmd ]] || die 'prebuilts não preparados. Rode scripts/03_sincronizar_prebuilts.sh.'
[[ -f kernel/kernel_device_modules-6.12/kernel/configs/ot11.config ]] || die 'overlay ot11.config ausente.'

msg 'Limpando somente as saídas do build anterior'
rm -rf out/target/product/gta9/obj/KLEAF_OBJ out/target/product/gta9/obj/KERNEL_OBJ

msg 'Gerando build.config stock do SM-X115'
cd kernel
python3 kernel_device_modules-6.12/scripts/gen_build_config.py \
  --kernel-defconfig mediatek-bazel_defconfig \
  --kernel-defconfig-overlays 'sec_ogki_fragment.config entry_level.config ot11.config mt6789_teegris_4_overlay.config' \
  --kernel-build-config-overlays '' \
  -m user \
  -o ../out/target/product/gta9/obj/KERNEL_OBJ/build.config

export DEVICE_MODULES_DIR='kernel_device_modules-6.12'
export BUILD_CONFIG='../out/target/product/gta9/obj/KERNEL_OBJ/build.config'
export OUT_DIR='../out/target/product/gta9/obj/KLEAF_OBJ'
export DIST_DIR='../out/target/product/gta9/obj/KLEAF_OBJ/dist'
export DEFCONFIG_OVERLAYS='sec_ogki_fragment.config entry_level.config ot11.config mt6789_teegris_4_overlay.config'
export PROJECT='mgk_64_k612'
export MODE='user'

msg 'Compilando kernel Samsung stock'
./kernel_device_modules-6.12/build.sh 2>&1 | tee ../build-stock.log

IMAGE="$SOURCE_ROOT/out/target/product/gta9/obj/KLEAF_OBJ/dist/kernel_device_modules-6.12/mgk_64_k612_kernel_aarch64.user/Image.gz"
[[ -s "$IMAGE" ]] || die 'Image.gz stock não foi gerada.'
file "$IMAGE"
sha256sum "$IMAGE" | tee "$SOURCE_ROOT/Image-stock.sha256"
printf '\nBUILD STOCK OK: %s\n' "$IMAGE"
