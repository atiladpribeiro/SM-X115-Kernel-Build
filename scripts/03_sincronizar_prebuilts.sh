#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

SOURCE_ROOT="$(source_root_or_default "${1:-}")"
TOOLCHAIN_ROOT="${2:-$DEFAULT_TOOLCHAIN_ROOT}"
KERNEL_WORKSPACE="$SOURCE_ROOT/kernel"
[[ -x "$KERNEL_WORKSPACE/tools/bazel" ]] || die "workspace Kleaf inválido: $KERNEL_WORKSPACE"
need_cmd repo
need_cmd git

mkdir -p "$TOOLCHAIN_ROOT"
TOOLCHAIN_ROOT="$(realpath "$TOOLCHAIN_ROOT")"
cd "$TOOLCHAIN_ROOT"

msg 'Inicializando manifest oficial AOSP Android 16 / kernel 6.12'
repo init \
  -u https://android.googlesource.com/kernel/manifest \
  -b common-android16-6.12-2025-06 \
  --depth=1

msg 'Sincronizando somente toolchains e prebuilts necessários'
repo sync -c --no-tags --no-clone-bundle --fail-fast -j"$(nproc)" \
  prebuilts/clang/host/linux-x86 \
  prebuilts/gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8 \
  prebuilts/build-tools \
  prebuilts/clang-tools \
  prebuilts/kernel-build-tools \
  prebuilts/rust \
  prebuilts/jdk/jdk11 \
  prebuilts/ndk-r26

if [[ -e "$KERNEL_WORKSPACE/prebuilts" && ! -L "$KERNEL_WORKSPACE/prebuilts" ]]; then
  die "$KERNEL_WORKSPACE/prebuilts existe e não é link simbólico; não será sobrescrito."
fi
rm -f "$KERNEL_WORKSPACE/prebuilts"
ln -s "$TOOLCHAIN_ROOT/prebuilts" "$KERNEL_WORKSPACE/prebuilts"

CLANG="$KERNEL_WORKSPACE/prebuilts/clang/host/linux-x86/clang-r536225/bin/clang"
RUST="$KERNEL_WORKSPACE/prebuilts/rust/linux-x86/1.82.0/bin/rustc"
PY3="$KERNEL_WORKSPACE/prebuilts/build-tools/linux_musl-x86/bin/py3-cmd"
BAZEL="$KERNEL_WORKSPACE/prebuilts/kernel-build-tools/bazel/linux-x86_64/bazel"

for file in "$CLANG" "$PY3" "$BAZEL"; do
  [[ -x "$file" ]] || die "prebuilt obrigatório ausente: $file"
done

if [[ ! -x "$RUST" ]]; then
  msg 'Rust 1.82.0 exato ausente no checkout atual; fixando snapshot AOSP conhecido'
  git -C "$TOOLCHAIN_ROOT/prebuilts/rust" fetch --depth=1 \
    https://android.googlesource.com/platform/prebuilts/rust \
    b43f2904deb0730623b20e5b592ea37e18808e6e
  git -C "$TOOLCHAIN_ROOT/prebuilts/rust" checkout --detach FETCH_HEAD
fi
[[ -x "$RUST" ]] || die "Rust 1.82.0 não encontrado em $RUST"

msg 'Versões efetivamente selecionadas'
"$CLANG" --version | head -n 1
"$RUST" --version
"$PY3" --version
"$BAZEL" --version || true
printf '\nPREBUILTS OK: %s\n' "$KERNEL_WORKSPACE/prebuilts"
