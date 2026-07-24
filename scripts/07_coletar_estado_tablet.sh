#!/usr/bin/env bash
set -Eeuo pipefail

cat <<'MSG'
Esta etapa é OPCIONAL durante a compilação e exige o tablet conectado, ligado e com ADB autorizado.
Ela não precisa ser executada antes dos builds stock/custom.
Pressione Ctrl+C agora caso queira somente compilar.
MSG

adb wait-for-device
{
  echo '=== adb devices ==='
  adb devices -l
  echo '=== uname ==='
  adb shell uname -a | tr -d '\r'
  echo '=== propriedades ==='
  for p in \
    ro.product.model ro.product.device ro.product.cpu.abi ro.boot.hardware \
    ro.build.display.id ro.build.fingerprint ro.vendor.build.fingerprint \
    ro.build.version.release ro.build.version.security_patch ro.bootloader \
    ro.treble.enabled ro.boot.dynamic_partitions ro.virtual_ab.enabled \
    ro.boot.slot_suffix ro.boot.vbmeta.device_state ro.boot.verifiedbootstate \
    ro.boot.flash.locked; do
    printf '%s=' "$p"
    adb shell getprop "$p" | tr -d '\r'
  done
} | tee estado-tablet-x115.txt

grep -q 'ro.product.model=SM-X115' estado-tablet-x115.txt || {
  echo 'ERRO: o aparelho conectado não se identificou como SM-X115.' >&2
  exit 1
}

CURRENT_KERNEL="$(sed -n 's/^Linux localhost \([^ ]*\).*/\1/p' estado-tablet-x115.txt | head -n1)"
printf 'Estado salvo em estado-tablet-x115.txt\n'
printf 'Kernel atualmente instalado: %s\n' "${CURRENT_KERNEL:-não identificado}"
cat <<'MSG'
O kernel instalado pode ser 5.10 enquanto você apenas compila a fonte Android 16/6.12.
A correspondência com firmware/vendor Android 16 será obrigatória somente antes de gravar o boot customizado.
MSG
