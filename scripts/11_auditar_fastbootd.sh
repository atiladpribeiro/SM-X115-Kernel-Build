#!/usr/bin/env bash
set -Eeuo pipefail

fastboot devices
{
  fastboot getvar is-userspace
  fastboot getvar current-slot
  fastboot getvar super-partition-name
  fastboot getvar is-logical:system
  fastboot getvar is-logical:system_a
  fastboot getvar is-logical:system_b
  fastboot getvar is-logical:product
  fastboot getvar is-logical:product_a
  fastboot getvar is-logical:product_b
  fastboot getvar all
} 2>&1 | tee fastbootd-vars.txt

grep -q 'is-userspace: yes' fastbootd-vars.txt || {
  echo 'ERRO: o aparelho não está em fastbootd userspace. Não faça flash da GSI.' >&2
  exit 1
}
printf 'Auditoria salva em fastbootd-vars.txt. Revise os nomes antes de qualquer flash.\n'
