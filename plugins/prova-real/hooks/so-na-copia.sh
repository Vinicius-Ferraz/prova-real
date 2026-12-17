#!/bin/sh
# Bloqueio da prova real. Só age quando quem chama é o agente conferente.
# Lista do que PODE: ler, preparar a cópia, rodar dentro dela e conferir. O resto é barrado.
export LC_ALL=C
entrada=$(cat)
case "$entrada" in *'"agent_type":"prova-real:conferente"'*|*'"agent_type": "prova-real:conferente"'*) ;; *) exit 0;; esac
printf '%s' "$entrada" | CLAUDE_PROJECT_DIR="${CLAUDE_PROJECT_DIR:-}" awk '
function nao(m) { print "PROVA REAL BARROU: " m > "/dev/stderr"; saiu=1; exit 2 }
function campo(s, nome,   p, i, c, r) {           # valor de texto de um campo JSON
  p = index(s, "\"" nome "\":"); if (!p) return "\001"
  s = substr(s, p + length(nome) + 3); sub(/^[ \t]*/, "", s); if (substr(s,1,1) != "\"") return "\001"
  r = ""
  for (i = 2; i <= length(s); i++) { c = substr(s,i,1)
    if (c == "\"") return r
    if (c == "\\") { i++; c = substr(s,i,1); if (c=="n"||c=="r") c="\n"; else if (c=="t") c=" "; else if (c=="u") { i+=4; c="?" } }
    r = r c }
  return "\001" }
function norma(s) { s=tolower(s); gsub(/\\/,"/",s); gsub(/\/+/,"/",s); while (match(s,/[a-z]:\//)) s=substr(s,1,RSTART-1) "/" substr(s,RSTART,1) "/" substr(s,RSTART+3); return s }
function trecho(t,   w, n, p) {                   # um comando simples, já sem o texto entre aspas
  gsub(/[ \n]+/," ",t); sub(/^ /,"",t); sub(/ $/,"",t); if (t=="") return
  n = split(t,w," "); p = w[1]
  if (p=="sh" || p=="bash") {
    if (w[2] ~ /\/skills\/prova-real\/scripts\/preparar\.sh$/) return
    if (w[2] ~ /\/prova-real-copia-[A-Za-z0-9]+\/(rodar|conferir)$/) return
    nao("use sh \"<pasta>/rodar\" seguido do comando entre aspas simples.") }
  if (p ~ /^(cd|ls|cat|head|tail|wc|grep|rg|diff|cmp|file|pwd|echo|printf|which|true|test|stat|tree)$/) return
  if (p=="find") { if (t ~ / -(delete|exec|execdir|ok|okdir|fprint|fprintf|fls)/) nao("find so para listar."); return }
  if (p=="git") { if (w[2] ~ /^(status|diff|log|show|ls-files|rev-parse|blame)$/ && t !~ /--output|--ext-diff/) return; nao("do git, so leitura: status, diff, log, show, ls-files, blame.") }
  nao("\"" p "\" fora da copia. Rode com: sh \"<pasta>/rodar\" seguido do comando entre aspas simples.") }
{ tudo = tudo $0 "\n" }
END { if (saiu) exit 2
  ferramenta = campo(tudo,"tool_name"); p = index(tudo,"\"tool_input\":"); dentro = substr(tudo,p)
  if (!p || ferramenta=="\001") nao("nao entendi o pedido.")
  if (ferramenta=="Edit" || ferramenta=="Write") {
    a = norma(campo(dentro,"file_path"))
    if (a !~ /\/prova-real-copia-[a-z0-9]+\// || a ~ /\/\.\.(\/|$)/) nao("edicao fora da copia. O original nao pode ser alterado.")
    exit 0 }
  cmd = campo(dentro,"command"); if (cmd=="\001") nao("nao entendi o comando.")
  c = norma(cmd); proj = norma(ENVIRON["CLAUDE_PROJECT_DIR"]); sub(/\/$/,"",proj)
  if (c ~ /(^|[^a-z0-9_-])(git +(-[^ ]+ +)*(commit|push|remote|tag|merge|rebase|reset|checkout|stash)|gh +|npm +publish|pnpm +publish|yarn +(npm +)?publish|twine|cargo +publish|docker +push|kubectl|terraform|vercel|netlify|firebase|gcloud|heroku|flyctl|aws +|az +|ssh +|scp +|rsync +)/) nao("commit, envio ou publicacao nao fazem parte da conferencia.")
  # separa o que esta entre aspas do resto
  t=""; asp=""; q=""
  for (i=1;i<=length(cmd);i++) { k=substr(cmd,i,1)
    if (asp=="\047") { if (k=="\047") { asp=""; t=t "Q" } else q=q k; continue }
    if (asp=="\"") { if (k=="\"") { asp="" } else { if (k=="`" || (k=="$" && substr(cmd,i+1,1)=="(")) nao("comando embutido. Use aspas simples."); t=t (k ~ /[;&|<> \n]/ ? "_" : k) } ; continue }
    if (k=="\047" || k=="\"") { asp=k; continue }
    if (k=="`" || (k=="$" && substr(cmd,i+1,1)=="(")) nao("comando embutido. Use aspas simples.")
    if (k=="\\") { t=t "/"; continue }
    t=t k }
  if (asp!="") nao("aspas abertas.")
  gsub(/2>&1/,"",t); gsub(/[12]?> *\/dev\/null/,"",t)
  if (t ~ /[<>]/) nao("gravar arquivo fora da copia. Use Write dentro dela ou rode pelo rodar.")
  if (proj!="" && t ~ /\/rodar/) { r=norma(q); while (i=index(r,proj)) { r=substr(r,i+length(proj)); if (r=="" || substr(r,1,1) !~ /[a-z0-9_.-]/) nao("o comando cita a pasta original. Trabalhe so na copia.") } }
  gsub(/&&|\|\||[;&|\n]/,"\n",t); n=split(t,partes,"\n"); for (i=1;i<=n;i++) trecho(partes[i])
  exit 0 }'
r=$?
[ $r -eq 0 ] && exit 0
[ $r -eq 2 ] || echo "PROVA REAL BARROU: o bloqueio falhou (codigo $r), entao nada passa." >&2
exit 2
