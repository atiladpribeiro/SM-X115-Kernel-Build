#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/lib.sh"

VARS="${1:-fastbootd-vars.txt}"
GSI="${2:-/caminho/para/system.img}"
[[ -f "$VARS" ]] || die "arquivo de auditoria ausente: $VARS. Rode scripts/11_auditar_fastbootd.sh em fastbootd."
grep -q 'is-userspace: yes' "$VARS" || die 'a auditoria não confirma fastbootd userspace.'

slot="$(sed -nE 's/.*current-slot:[[:space:]]*([^[:space:]]+).*/\1/p' "$VARS" | tail -n1)"
target=''
if grep -q 'is-logical:system: yes' "$VARS"; then
  target='system'
elif [[ "$slot" == 'a' ]] && grep -q 'is-logical:system_a: yes' "$VARS"; then
  target='system_a'
elif [[ "$slot" == 'b' ]] && grep -q 'is-logical:system_b: yes' "$VARS"; then
  target='system_b'
fi
[[ -n "$target" ]] || die 'não foi possível determinar automaticamente a partição system; revise fastbootd-vars.txt.'

cat <<PLAN
PLANO GERADO — NÃO EXECUTADO

Partição detectada: $target
Slot detectado: ${slot:-sem slot A/B}
GSI: $GSI

1. Confirme que a base Samsung instalada é Android 16 e que a GSI é ARM64.
2. Confirme que a GSI foi validada por scripts/12_verificar_gsi.sh.
3. Mantenha o kernel Android 16 stock no primeiro boot da GSI.
4. Execute manualmente, uma linha por vez:

fastboot erase $target
fastboot flash $target "$GSI"
fastboot -w
fastboot reboot

Não apague product por padrão. Só redimensione ou remova partições após erro explícito de espaço e revisão do layout de super.
Depois que a GSI iniciar corretamente com kernel stock, reempacote e instale o boot com KernelSU Next + SUSFS.
PLAN
