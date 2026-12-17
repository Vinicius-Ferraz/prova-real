#!/bin/sh
# Roda um comando dentro da cópia, sem as senhas e os endereços do computador.
# Uso: sh rodar 'comando'
base=$(cd "$(dirname "$0")" && pwd -P)
[ $# -eq 1 ] || { echo "Uso: sh rodar 'comando' (um comando so, entre aspas simples)" >&2; exit 64; }
cd "$base/copia" || exit 1
for v in $(awk 'BEGIN{for(k in ENVIRON) if (k ~ /^[A-Za-z_][A-Za-z0-9_]*$/) { u=toupper(k)
  if (u ~ /TOKEN|SECRET|PASSW|PASSPHRASE|CREDENTIAL|WEBHOOK|DATABASE|CONNECTION|API_?KEY|_KEY$|_KEY_ID$|^DB_|_DB$|_DSN$|_URL$|_URI$|^PG[A-Z]|^MYSQL|^REDIS|^MONGO|^AWS_|^AZURE_|^GOOGLE_|^GCP_|^STRIPE|^SMTP|^MAIL|^TWILIO|^KUBECONFIG$|^SSH_AUTH_SOCK$|^GIT_/) print k }}'); do
  unset "$v"; echo "$v"
done > "$base/variaveis-fora.txt"
export GIT_ALLOW_PROTOCOL=nenhum GIT_TERMINAL_PROMPT=0 GIT_CEILING_DIRECTORIES="$base"
export GH_CONFIG_DIR="$base/vazio" NPM_CONFIG_USERCONFIG="$base/vazio/npmrc" DOCKER_CONFIG="$base/vazio" AWS_EC2_METADATA_DISABLED=true
export PROVA_REAL=1
exec sh -c "$1"
