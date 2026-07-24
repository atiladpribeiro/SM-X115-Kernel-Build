#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

command -v pacman >/dev/null 2>&1 || die 'este script é específico para CachyOS/Arch Linux.'

msg 'Instalando dependências no CachyOS/Arch'
sudo pacman -Syu --needed \
  base-devel git repo python perl bc bison flex openssl libelf pahole \
  cpio lz4 zstd rsync zip unzip tar wget curl file dtc \
  android-tools android-udev

msg 'Validando dependências'
for cmd in git repo python3 perl bc bison flex openssl pahole cpio lz4 zstd rsync unzip tar wget curl file adb fastboot; do
  need_cmd "$cmd"
done

git --version
repo version 2>&1 | head -n 3 || true
python3 --version
adb version | head -n 1
fastboot --version

cat <<'MSG'

Dependências instaladas.
O tablet NÃO precisa estar conectado para extrair ou compilar o kernel.
MSG
