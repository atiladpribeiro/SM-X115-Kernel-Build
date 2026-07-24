#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

PATCH_RECOVERY_COMMIT="${PATCH_RECOVERY_COMMIT:-d6c9388a380f7755b85729eaeec3257f695f4dcc}"
for cmd in git lz4 openssl python3 tar md5sum sha256sum file; do need_cmd "$cmd"; done

INPUT="${1:?Uso: bash scripts/14_patch_recovery_local.sh recovery.img-ou-vendor_boot.img [diretorio-saida]}"
OUT="${2:-$PWD/patched-recovery-output}"
INPUT="$(realpath "$INPUT")"
case "$(basename "$INPUT")" in
  vendor_boot.img|vendor_boot.img.lz4)
    PARTITION='vendor_boot'
    OUTPUT_IMAGE='vendor_boot.img'
    OUTPUT_TAR='fastbootd-vendor_boot.tar'
    ;;
  recovery.img|recovery.img.lz4)
    PARTITION='recovery'
    OUTPUT_IMAGE='recovery.img'
    OUTPUT_TAR='fastbootd-recovery.tar'
    ;;
  *)
    echo 'ERRO: use uma imagem chamada recovery.img(.lz4) ou vendor_boot.img(.lz4).' >&2
    exit 1
    ;;
esac

mkdir -p "$OUT"
OUT="$(realpath "$OUT")"
WORK="$OUT/work"
rm -rf "$WORK"
git clone https://github.com/solder3t/Patch-Recovery.git "$WORK"
git -C "$WORK" checkout --detach "$PATCH_RECOVERY_COMMIT"
printf "Patch-Recovery commit: %s\n" "$(git -C "$WORK" rev-parse HEAD)" | tee "$OUT/PATCH-RECOVERY-COMMIT.txt"
cd "$WORK"
chmod +x script1.sh script2.sh magiskboot avbtool

./script1.sh "$INPUT"
ORIGINAL_SIZE="$(stat -c%s r.img)"

# Guarda o binário recovery original para confirmar que o hexpatch fez alteração real.
mkdir verify-original
(
  cd verify-original
  ../magiskboot unpack ../r.img >/dev/null
  RAMDISK=ramdisk.cpio
  [[ -f vendor_ramdisk/recovery.cpio ]] && RAMDISK=vendor_ramdisk/recovery.cpio
  [[ -f vendor_ramdisk_recovery.cpio ]] && RAMDISK=vendor_ramdisk_recovery.cpio
  ../magiskboot cpio "$RAMDISK" extract >/dev/null
  test -s system/bin/recovery
  cp system/bin/recovery ../recovery-original.bin
)

./script2.sh 2>&1 | tee "$OUT/patch-recovery.log"
test -s r-patched.img

mkdir verify-patched
(
  cd verify-patched
  ../magiskboot unpack ../r-patched.img >/dev/null
  RAMDISK=ramdisk.cpio
  [[ -f vendor_ramdisk/recovery.cpio ]] && RAMDISK=vendor_ramdisk/recovery.cpio
  [[ -f vendor_ramdisk_recovery.cpio ]] && RAMDISK=vendor_ramdisk_recovery.cpio
  ../magiskboot cpio "$RAMDISK" extract >/dev/null
  test -s system/bin/recovery
  cmp -s system/bin/recovery ../recovery-original.bin && {
    echo 'ERRO: o binário recovery não mudou; nenhum padrão compatível foi aplicado.' >&2
    exit 1
  }
)

# Corrige o erro do workflow upstream: o arquivo real é r-patched.img.
python3 avbtool extract_public_key --key phh.pem --output phh.pub.bin
python3 avbtool add_hash_footer \
  --partition_name "$PARTITION" \
  --partition_size "$ORIGINAL_SIZE" \
  --image r-patched.img \
  --key phh.pem \
  --algorithm SHA256_RSA4096

cp r-patched.img "$OUT/$OUTPUT_IMAGE"
(
  cd "$OUT"
  tar -H ustar -cf "$OUTPUT_TAR" "$OUTPUT_IMAGE"
  cp "$OUTPUT_TAR" "$OUTPUT_TAR.md5"
  md5sum -t "$OUTPUT_TAR.md5" >> "$OUTPUT_TAR.md5"
  sha256sum "$OUTPUT_IMAGE" "$OUTPUT_TAR" "$OUTPUT_TAR.md5" > SHA256SUMS
)
cd "$OUT"
rm -rf "$WORK"
printf 'IMAGEM FASTBOOTD GERADA: %s/%s.md5\n' "$OUT" "$OUTPUT_TAR"
