#!/bin/sh
# Prepara a conferência: tira a impressão digital do projeto e faz uma cópia para estragar.
# Uso: sh preparar.sh [PASTA_DO_PROJETO] [PASTA_TEMPORARIA]
# A cópia sai sem .git (nada vira commit nem push) e sem arquivos de senha.
set -eu
export LC_ALL=C
proj=$(cd "${1:-.}" && pwd -P)
tmp=${2:-${TMPDIR:-/tmp}}
mkdir -p "$tmp"; tmp=$(cd "$tmp" && pwd -P)
case "$tmp/" in "$proj"/*) echo "ERRO: a pasta temporaria fica dentro do projeto. Informe outra." >&2; exit 1;; esac
[ "$proj" != / ] && [ "$proj" != "$HOME" ] || { echo "ERRO: rode na pasta do projeto, nao na pasta inteira do usuario." >&2; exit 1; }
base=$(mktemp -d "$tmp/prova-real-copia-XXXXXX")
aqui=$(cd "$(dirname "$0")" && pwd -P)
cp "$aqui/rodar.sh" "$base/rodar"; cp "$aqui/conferir.sh" "$base/conferir"; cp "$aqui/digital.sh" "$base/digital"
printf '%s\n' "$proj" > "$base/projeto"
sh "$base/digital" "$proj" > "$base/antes.txt"
mkdir "$base/copia" "$base/vazio"
(cd "$proj" && find . \( -name .git -o -name .aws -o -name .ssh -o -name .gnupg -o -name .kube \) -prune -print \
  -o \( -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.key' -o -name '*.p12' -o -name '*.pfx' -o -name 'id_rsa*' -o -name 'id_ed25519*' \
     -o -name '.npmrc' -o -name '.pypirc' -o -name '.netrc' -o -name 'credentials*.json' -o -name 'service-account*.json' -o -name 'secrets.*' \) \
     ! -name '*.example' ! -name '*.sample' ! -name '*.template' -print) > "$base/fora.txt"
(cd "$proj" && tar -cf - -X "$base/fora.txt" .) | (cd "$base/copia" && tar -xf -)
# Garante: se algo da lista passou, sai agora.
while IFS= read -r f; do [ -n "$f" ] && rm -rf "$base/copia/$f"; done < "$base/fora.txt"
# Atalho com caminho completo levaria o estrago de volta ao original.
find "$base/copia" -type l > "$base/atalhos.txt"
: > "$base/atalhos-fora.txt"
while IFS= read -r l; do
  case "$(readlink "$l")" in /*|[A-Za-z]:*) rm -f "$l"; echo "$l" >> "$base/atalhos-fora.txt";; esac
done < "$base/atalhos.txt"
mostra=$base; command -v cygpath >/dev/null 2>&1 && mostra=$(cygpath -m "$base")
echo "PREPARADO"
echo "Copia:    $mostra/copia"
echo "Rodar:    sh \"$mostra/rodar\" 'comando'"
echo "Conferir: sh \"$mostra/conferir\""
echo "Fora da copia (nomes):"; sed 's/^/  /' "$base/fora.txt"
[ -s "$base/atalhos-fora.txt" ] && { echo "Atalhos removidos:"; sed 's/^/  /' "$base/atalhos-fora.txt"; } || true
