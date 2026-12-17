---
name: prova-real
description: Confere um código antes de publicar e testa os próprios testes dele. Use quando pedirem para conferir, validar, revisar os testes ou liberar algo feito com IA.
---

# Prova real

O pedido é o que a pessoa escreveu ao chamar esta skill. Faça a conferência numa conversa nova, sem o histórico de quem escreveu o código.

"Os testes passaram" não é resposta. A resposta é a evidência: o comando, a saída e o que ficou vermelho.

## Antes de começar
1. **Prepare a cópia**, na pasta do projeto:

   `sh "<pasta desta skill>/scripts/preparar.sh"`

   O script fotografa o original e cria uma cópia sem `.git` e sem arquivos de senha. Ele mostra a pasta da cópia e os dois comandos que você vai usar. Se falhar, pare e entregue só isso: sem a cópia não há conferência.
2. **Trabalhe só na cópia.** Edite apenas arquivos dela. Todo comando que não seja leitura roda com `sh "<pasta>/rodar" 'comando'`, entre aspas simples: ele entra na cópia e esconde senhas e endereços do computador. Escreva o caminho completo em cada comando, sem guardar em variável. Texto longo ou comando com aspas simples dentro: grave um arquivo na cópia e rode o arquivo. Nunca faça commit, push, deploy ou publicação.
3. **Nunca toque em serviço real.** Teste que fala com banco, pagamento, e-mail ou API de verdade não roda: anote como "não conferido". Antes de rodar, procure endereços fixos no código e nos testes.
4. **Rode os testes sem mexer em nada.** Guarde o comando e o total que a ferramenta imprimiu. Se já começa vermelho ou não roda, diga isso primeiro.
5. **Prove que o teste usa a cópia.** Ponha um erro proposital num arquivo importante da cópia, rode, veja ficar vermelho e desfaça. Se continuou verde, os testes estão lendo outro lugar: pare e explique.

**O que conferir:** o que o pedido disser. Se não disser, as mudanças ainda não enviadas (`git diff` no original) ou, sem mudanças, o projeto. Em projeto grande, até 15 regras, começando por dinheiro, dados, acesso e o que não dá para desfazer. Diga o que ficou de fora.

## Os cinco passos
1. **Regra.** Liste as regras de negócio, uma por linha, e quem decidiu cada uma. "Você": está no pedido, na documentação, no `CLAUDE.md` ou no `AGENTS.md`, e você cita onde. "IA": o código faz, mas ninguém escreveu.
2. **Teste.** Ao lado de cada regra, o nome do teste que a confere. Sem teste: "SEM TESTE", e o passo 3 não se aplica a ela.
3. **Estrago** (teste de mutação). Para cada regra com teste, quebre a regra no código da cópia, rode e anote se ficou vermelho. Desfaça antes da próxima.
   - Se o projeto já usa uma ferramenta de mutação (Stryker, mutmut, PIT), aproveite. Não instale nada novo.
   - Falhou por erro de sintaxe ou de importação: o estrago não valeu, refaça.
   - Continuou verde: veja se a regra parou mesmo de valer. Se parou, é "RASO". Se outra parte ainda barra (uma restrição do banco, por exemplo), quebre as duas e rode de novo.
4. **Mentira** (mocks, stubs e fakes). Liste o que é de mentira nos testes: pagamento, e-mail, relógio, rede, banco. Na cópia, faça cada um demorar 1 segundo, depois falhar, e rode com duas chamadas ao mesmo tempo. Se nenhum teste cobre isso, escreva um na cópia. O que quebrar aqui estava escondido por um verde falso.
5. **Outro.** Você é o outro: não fez este código. Não aceite como prova comentário, documentação ou resposta anterior. Só vale o que você rodou.

Se o projeto não é uma API simples (tela, fila, dados, aplicativo), leia `<pasta desta skill>/references/realidades.md` antes dos passos 3 e 4.

**Projeto sem testes:** faça o passo 1, escolha as 5 regras mais arriscadas e escreva na cópia um teste para cada uma que der. O resultado é INCONCLUSIVO, ou REPROVADO se achar defeito confirmado.

## O laudo
Antes de escrever, rode `sh "<pasta>/conferir"`. Se ele disser que o original mudou, o laudo começa com esse alerta.

Entregue nesta ordem, em linguagem simples:

1. **Resultado:** APROVADO, REPROVADO ou INCONCLUSIVO, e o motivo em uma frase. Defeito confirmado em dinheiro, dados ou acesso é REPROVADO. Regra sem teste, sozinha, não é defeito: é falta de prova.
2. **Tabela:**

| Regra | Quem decidiu | Teste | Com a regra quebrada |
|---|---|---|---|
| … | você (onde está) ou IA | nome do teste ou SEM TESTE | vermelho, RASO, não conferido ou "não se aplica" (SEM TESTE) |

3. **Defeitos:** só o que contraria uma regra escrita ou causa dano claro, e que você viu acontecer. Para cada um: como ver, o esperado, o que aconteceu e o trecho da saída. Não achou: escreva "nenhum defeito encontrado no que foi conferido".
4. **Para você decidir:** as regras que a IA decidiu sozinha e que mudam o resultado.
5. **Não conferido:** o que ficou de fora e por quê.
6. **Para repetir:** os comandos e, para cada defeito, o código curto do teste que o mostra, pronto para copiar. A pasta temporária some: não dependa dela.
7. **Original:** a linha que o `conferir` imprimiu.

Cada número do laudo é copiado de uma saída. Não corrija o código: isso é decisão de quem pediu.
