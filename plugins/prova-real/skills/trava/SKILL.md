---
name: trava
description: Liga uma trava que roda os testes do projeto sozinha quando o Claude termina e não deixa encerrar com teste vermelho.
argument-hint: "[comando de teste, se quiser informar]"
disable-model-invocation: true
---

# Trava

Comando informado: $ARGUMENTS

Regra e skill são pedidos. A trava é automação: roda mesmo que ninguém lembre.

1. **Ache o comando de teste** (informado acima, `package.json`, `pyproject.toml`, `Makefile`, CI). Rode uma vez. Se estiver vermelho, não ligue a trava: mostre a falha e pare. Se demorar mais de 1 minuto, proponha um conjunto menor e rápido.
2. **Confira que é seguro repetir.** A trava roda ao fim de cada resposta. Se os testes falam com serviço real, não ligue e explique.
3. **Mostre o que vai entrar** no `.claude/settings.json` do projeto e espere o OK. Se o arquivo existe, junte ao que está lá; nunca substitua nem apague outros hooks.

   Com macOS, Linux ou Git Bash no Windows (troque `COMANDO`):

   ```json
   {
     "hooks": {
       "Stop": [
         {
           "hooks": [
             { "type": "command", "command": "cd \"$CLAUDE_PROJECT_DIR\" && { COMANDO; } >&2 || exit 2", "timeout": 300 }
           ]
         }
       ]
     }
   }
   ```

   No Windows sem Git Bash, troque a linha do `command` por:

   ```json
   { "type": "command", "shell": "powershell", "command": "Set-Location $env:CLAUDE_PROJECT_DIR; $s = cmd /c 'COMANDO 2>&1'; if ($LASTEXITCODE -ne 0) { [Console]::Error.WriteLine(($s -join \"`n\")); exit 2 }", "timeout": 300 }
   ```

   O código 2 é o que barra. O código 1, que a maioria das ferramentas de teste devolve, não barra: por isso o `exit 2`.
4. **Prove que a trava trava.** Rode o comando do hook no terminal com os testes verdes (código 0). Depois, numa cópia em pasta temporária, quebre uma regra e rode de novo: precisa dar 2. Mostre as duas saídas.
5. **Ofereça a segunda trava.** A do computador insiste, mas desiste: depois de 8 barradas seguidas o Claude Code encerra mesmo com vermelho, e quem edita o arquivo pode desligá-la. A que barra a entrada do código fica no servidor: se o projeto está no GitHub, ofereça `.github/workflows/testes.yml` rodando o mesmo comando a cada `pull_request`, e avise que ela só barra depois que a pessoa marcar a verificação como obrigatória nas regras do branch.

Termine dizendo como desligar: apagar o bloco `Stop` do `.claude/settings.json`.
