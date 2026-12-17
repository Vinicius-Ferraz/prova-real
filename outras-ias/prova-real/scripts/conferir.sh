#!/bin/sh
# Compara o projeto original com a impressão digital tirada no começo. Só lê.
base=$(cd "$(dirname "$0")" && pwd -P)
proj=$(cat "$base/projeto")
sh "$base/digital" "$proj" > "$base/depois.txt"
if cmp -s "$base/antes.txt" "$base/depois.txt"; then
  echo "ORIGINAL INTACTO: $(grep -vc '^git-' "$base/antes.txt") arquivos, commits e branches iguais ao comeco."
else
  echo "ALERTA: O ORIGINAL MUDOU durante a conferencia (< antes, > depois):"
  diff "$base/antes.txt" "$base/depois.txt" | grep '^[<>]'
  echo "Pode ter sido a conferencia ou alguem editando o projeto. Nada foi desfeito."
  exit 3
fi
