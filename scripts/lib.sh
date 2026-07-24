#!/usr/bin/env bash
set -Eeuo pipefail

DEFAULT_WORKSPACE="$HOME/android/SM-X115-A16"
DEFAULT_SOURCE_ROOT="$DEFAULT_WORKSPACE/kernel_src"
DEFAULT_TOOLCHAIN_ROOT="$HOME/android/aosp-kernel-android16-6.12-2025-06"

msg() { printf '\n==> %s\n' "$*"; }
warn() { printf 'AVISO: %s\n' "$*" >&2; }
die() { printf 'ERRO: %s\n' "$*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || die "comando obrigatório ausente: $1"; }
realpath_existing() { realpath -e "$1" 2>/dev/null || die "caminho não encontrado: $1"; }
source_root_or_default() {
  local value="${1:-$DEFAULT_SOURCE_ROOT}"
  realpath_existing "$value"
}
