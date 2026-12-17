---
name: regras
description: Descobre as regras de negócio que o código decidiu sozinho, pergunta quais valem e grava as aprovadas no CLAUDE.md.
argument-hint: "[pasta, arquivo ou funcionalidade]"
disable-model-invocation: true
---

# Regras do projeto

Alvo: $ARGUMENTS

O objetivo é deixar escrito **o quê** o sistema nunca pode errar. O passo a passo da conferência não entra aqui.

1. Leia o pedido, a documentação, o `CLAUDE.md` (se houver) e o código do alvo. Sem alvo, use o que mudou por último.
2. Separe as regras que ninguém escreveu e o código decidiu. Priorize dinheiro, dados, acesso, repetição (dois cliques, nova tentativa) e o que acontece quando algo falha.
3. Mostre no máximo 7, numeradas, cada uma com: o que o código faz hoje, onde (`arquivo:linha`) e a pergunta para decidir. Não altere nada ainda e espere a resposta.
4. Com a resposta, mostre o texto que vai gravar. Uma linha por regra, que dê para testar: "O mesmo pedido nunca é cobrado duas vezes, mesmo com dois cliques ao mesmo tempo". Nada de "o código deve ser seguro".
5. Depois do OK, grave na seção `## Regras do negócio` do `CLAUDE.md` da raiz. Se a seção existe, complete sem apagar nem repetir. Se a ferramenta do projeto usa `AGENTS.md`, grave nele.
6. Diga quais regras aprovadas o código ainda não cumpre ou não têm teste. Não corrija sem pedirem.
