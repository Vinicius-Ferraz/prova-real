#!/bin/sh
# Gera outras-ias/prova-real a partir da skill do plugin, para os dois textos nunca divergirem.
# Uso: sh ferramentas/gerar-avulsa.sh [--conferir]
cd "$(dirname "$0")/.." || exit 1
o=plugins/prova-real/skills/prova-real; d=outras-ias/prova-real; [ "$1" = --conferir ] && d=$(mktemp -d)/prova-real
rm -rf "$d"; mkdir -p "$d"; cp -r "$o/scripts" "$o/references" "$d/"
awk '/^---$/{n++} n<2 && /^(argument-hint|context|agent):/{next} {print}' "$o/SKILL.md" \
 | sed -e 's/^Pedido: \$ARGUMENTS$/O pedido é o que a pessoa escreveu ao chamar esta skill. Faça a conferência numa conversa nova, sem o histórico de quem escreveu o código./' \
       -e 's#\${CLAUDE_SKILL_DIR}/#<pasta desta skill>/#g' > "$d/SKILL.md"
if [ "$1" = --conferir ]; then diff -r "$d" outras-ias/prova-real && echo "outras-ias em dia"; fi
