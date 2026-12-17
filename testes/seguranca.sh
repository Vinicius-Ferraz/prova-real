#!/bin/sh
# Testa as proteções da prova real. Uso: sh testes/seguranca.sh
aqui=$(cd "$(dirname "$0")/.." && pwd -P); S="$aqui/plugins/prova-real/skills/prova-real/scripts"; B="$aqui/plugins/prova-real/hooks/so-na-copia.sh"
T=$(mktemp -d); P="$T/meu projeto"; ok=0; ruim=0
certo() { ok=$((ok+1)); }; errado() { ruim=$((ruim+1)); echo "FALHOU: $1"; }
espera() { if [ "$2" = "$3" ]; then certo; else errado "$1 (esperado $2, veio $3)"; fi; }
mkdir -p "$P/src" "$P/config" "$T/tmp"; cd "$P" || exit 1
git init -q -b main .; git config user.name t; git config user.email t@t.invalid
echo 'original' > src/a.txt; echo 'SENHA=1' > .env; echo 'SENHA=' > .env.example; echo k > config/chave.pem; echo '{}' > 'credentials-x.json'; echo 'com espaço' > 'arq com espaço.txt'
git add src 'arq com espaço.txt' .env.example; git commit -qm um; git init -q --bare "$T/remoto.git"; git remote add origin "$T/remoto.git"; git push -q origin main
ln -s "$P/src/a.txt" atalho 2>/dev/null
echo 'mudanca nao salva' >> src/a.txt

# 1. Preparar
saida=$(DATABASE_URL=x sh "$S/preparar.sh" "$P" "$T/tmp"); espera "preparar" 0 $?
base=$(ls -d "$T"/tmp/prova-real-copia-*); C="$base/copia"
for f in .git .env config/chave.pem credentials-x.json; do [ -e "$C/$f" ] && errado "copiou $f" || certo; done
for f in .env.example 'arq com espaço.txt'; do [ -e "$C/$f" ] && certo || errado "faltou $f"; done
grep -q 'mudanca nao salva' "$C/src/a.txt" && certo || errado "nao levou a mudanca nao salva"
[ -L "$C/atalho" ] && errado "atalho para o original continuou na copia" || certo
sh "$S/preparar.sh" "$P" "$P/dentro" >/dev/null 2>&1; espera "recusa copia dentro do projeto" 1 $?; rmdir "$P/dentro" 2>/dev/null

# 2. Ambiente limpo
for v in DATABASE_URL STRIPE_SECRET_KEY AWS_SECRET_ACCESS_KEY GITHUB_TOKEN PGPASSWORD db_password MINHA_API_KEY REDIS_HOST; do
  espera "esconde $v" "vazio" "$(env "$v=producao" sh "$base/rodar" "printenv $v || echo vazio")"; done
espera "mantem variavel comum" "pt" "$(IDIOMA=pt sh "$base/rodar" 'printenv IDIOMA')"
espera "roda na copia" "copia" "$(sh "$base/rodar" 'basename "$(pwd)"')"
sh "$base/rodar" 'git commit --allow-empty -m x' >/dev/null 2>&1 && errado "commit a partir da copia" || certo
sh "$base/rodar" 'git ls-remote https://github.com/git/git' >/dev/null 2>&1 && errado "git acessou a rede" || certo
sh "$base/rodar" 'exit 7'; espera "devolve o codigo do comando" 7 $?

# 3. Bloqueio
tenta() { # esperado, ferramenta, campo, valor, agente
  v=$(printf '%s' "$4" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{printf "%s%s",(NR>1?"\\n":""),$0}')
  printf '{"session_id":"a","cwd":"x","agent_id":"1","agent_type":"%s","hook_event_name":"PreToolUse","tool_name":"%s","tool_input":{"%s":"%s","description":"git status"}}' "${5:-prova-real:conferente}" "$2" "$3" "$v" | CLAUDE_PROJECT_DIR="$P" sh "$B" 2>/dev/null
  espera "$2: $4" "$1" $?; }
R="sh \"$base/rodar\""
while IFS= read -r c; do [ -n "$c" ] && tenta 2 Bash command "$c"; done <<F
git commit -am x
git push
git push origin main
git -C "$P" commit -am x
git checkout -- .
git branch nova
git diff --output=src/a.txt
gh pr create
rm -rf src
sed -i s/a/b/ src/a.txt
echo oi > src/a.txt
cat x | tee src/a.txt
ls && rm src/a.txt
cd src && rm a.txt
ls; python -c 'open("src/a.txt","w")'
npm test
python -m unittest
find . -name a.txt -delete
echo \$(rm src/a.txt)
echo "\`rm src/a.txt\`"
cp src/a.txt src/b.txt
env X=1 rm src/a.txt
bash -c 'rm src/a.txt'
sh outro.sh
$R 'npm test'; rm src/a.txt
$R 'npm test' && git push
$R 'npm publish'
$R 'git push'
$R 'cd "$P" && rm a'
$R 'sed -i s/a/b/ "$P/src/a.txt"'
$R 'npm test' > src/a.txt
F
tenta 2 Bash command "ls
rm src/a.txt"
while IFS= read -r c; do [ -n "$c" ] && tenta 0 Bash command "$c"; done <<F
ls -la src
git status --short
git diff HEAD
cat src/a.txt | head -5
grep -rn "a > b; c" src
find . -name '*.txt'
sh "$S/preparar.sh"
sh "$S/preparar.sh" "." "$T/tmp"
$R 'npm test' 2>&1 | tail -20
$R 'python -m unittest -v; echo fim'
$R 'sed -i "s/a/b/" src/a.txt && npm test'
sh "$base/conferir"
cd "$P" && sh "$S/preparar.sh"
F
tenta 2 Edit file_path "$P/src/a.txt"; tenta 2 Write file_path "src/a.txt"; tenta 2 Write file_path "$C/../../../meu projeto/src/a.txt"
tenta 2 Edit file_path 'C:\projeto\a.py'; tenta 0 Edit file_path "$C/src/a.txt"; tenta 0 Write file_path 'C:\Temp\prova-real-copia-Ab12Cd\copia\t.py'
tenta 0 Bash command "git push" outro-agente; tenta 0 Edit file_path "$P/src/a.txt" outro-agente
printf '{"agent_type":"prova-real:conferente","lixo' | sh "$B" 2>/dev/null; espera "pedido ilegivel e barrado" 2 $?

# 4. Impressão digital
echo estrago > "$C/src/a.txt"; sh "$base/conferir" >/dev/null; espera "estrago na copia nao acusa" 0 $?
git status >/dev/null; sh "$base/conferir" >/dev/null; espera "ler nao acusa" 0 $?
cp src/a.txt "$T/g"; echo x >> src/a.txt; sh "$base/conferir" >/dev/null; espera "acusa arquivo alterado" 3 $?; cp "$T/g" src/a.txt
sh "$base/conferir" >/dev/null; espera "voltou ao normal" 0 $?
echo y > novo.txt; sh "$base/conferir" >/dev/null; espera "acusa arquivo novo" 3 $?; rm novo.txt
git commit -qam dois; sh "$base/conferir" >/dev/null; espera "acusa commit" 3 $?

cd /; rm -rf "$T"; echo "$ok passaram, $ruim falharam"; [ $ruim -eq 0 ]
