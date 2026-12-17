#!/bin/sh
# Impressão digital de um projeto: conteúdo dos arquivos e estado do git. Só lê.
export LC_ALL=C GIT_OPTIONAL_LOCKS=0
cd "$1" || exit 1
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "git-commit $(git rev-parse HEAD 2>/dev/null)"
  git for-each-ref --format='git-ref %(refname) %(objectname)'
  git diff --cached --raw | sed 's/^/git-preparado /'
fi
find . \( -name .git -o -name node_modules -o -name .venv -o -name venv -o -name __pycache__ -o -name .pytest_cache -o -name target -o -name .gradle \) -prune \
  -o -type f -exec cksum {} + | sort -k3
