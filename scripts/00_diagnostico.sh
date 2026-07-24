#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

msg 'Sistema'
printf 'Usuário: %s\n' "$USER"
printf 'Kernel host: %s\n' "$(uname -r)"
printf 'Arquitetura host: %s\n' "$(uname -m)"
if [[ -r /etc/os-release ]]; then
  grep -E '^(NAME|PRETTY_NAME|ID)=' /etc/os-release || true
fi

msg 'Espaço livre'
df -h "$HOME" | tail -n 1
FREE_KB="$(df -Pk "$HOME" | awk 'NR==2 {print $4}')"
if (( FREE_KB < 80 * 1024 * 1024 )); then
  warn 'há menos de 80 GiB livres no volume do HOME; o build Kleaf pode ficar sem espaço.'
fi

msg 'Comandos locais'
for cmd in git python3 unzip tar repo adb fastboot; do
  if command -v "$cmd" >/dev/null 2>&1; then
    printf '%-10s %s\n' "$cmd" "$(command -v "$cmd")"
  else
    printf '%-10s AUSENTE\n' "$cmd"
  fi
done

msg 'Fonte Samsung em locais comuns'
find "$HOME/Documentos" "$HOME/Downloads" "$PWD" -maxdepth 5 -type f \
  \( -iname 'SM-X115*SWA*16*Opensource*.zip' -o -iname 'SM-X115*Opensource*.zip' \) \
  -print 2>/dev/null | sort -u || true

cat <<'MSG'

O tablet não precisa estar conectado para as etapas 01 a 06.
Use o ADB somente a partir da coleta de estado e das etapas de instalação.
MSG
