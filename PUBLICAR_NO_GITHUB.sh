#!/usr/bin/env bash
set -Eeuo pipefail

REPOSITORY='atiladpribeiro/SM-X115-Kernel-Build'
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

if ! command -v gh >/dev/null 2>&1; then
  command -v pacman >/dev/null 2>&1 || { echo 'Instale o GitHub CLI (gh) e execute novamente.' >&2; exit 1; }
  sudo pacman -S --needed github-cli
fi

if ! gh auth status >/dev/null 2>&1; then
  echo 'O navegador será aberto para autenticar o GitHub CLI.'
  gh auth login --hostname github.com --git-protocol https --web
fi
gh auth setup-git

if [[ ! -d .git ]]; then
  git init -b main
fi
git config user.name 'atiladpribeiro'
git config user.email 'atiladpribeiro@users.noreply.github.com'

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "https://github.com/$REPOSITORY.git"
else
  git remote add origin "https://github.com/$REPOSITORY.git"
fi

if git ls-remote --exit-code --heads origin main >/dev/null 2>&1; then
  git fetch origin main
  git rebase origin/main
fi

git add README.md LICENSE docs scripts .github .gitignore PUBLICAR_NO_GITHUB.sh
if git diff --cached --quiet; then
  echo 'Nenhuma alteração nova para publicar.'
else
  git commit -m 'Add SM-X115 kernel build toolkit'
fi
git push -u origin main
printf '\nREPOSITÓRIO PUBLICADO:\nhttps://github.com/%s\n' "$REPOSITORY"
