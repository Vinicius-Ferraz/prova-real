# Cada realidade: o que quebrar e o que atrasar

Os cinco passos são os mesmos. Muda onde procurar. Use só a parte que combina com o projeto.

| Projeto | Estrago: o que quebrar | Mentira: o que atrasar, derrubar ou repetir |
|---|---|---|
| **API e serviço** | Validação, permissão, cálculo, limite (`<` no lugar de `<=`) | Banco e API externa lentos ou fora do ar; a mesma requisição duas vezes; resposta que chega depois do tempo limite |
| **Tela** | A condição que mostra ou esconde; o botão que deveria ficar desligado; a mensagem de erro | Resposta lenta com dois cliques; resposta com erro; respostas fora de ordem; lista vazia |
| **Fila e eventos** | A marca de "já processado"; a regra de nova tentativa | A mesma mensagem duas vezes; mensagens fora de ordem; queda depois de gravar e antes de confirmar |
| **Dados e relatórios** | Filtro, junção, agrupamento, arredondamento | Linha repetida, vazia ou atrasada; rodar o mesmo lote duas vezes; arquivo pela metade |
| **Aplicativo de celular** | Regra feita só no aparelho; permissão negada | Sem rede e depois com rede; o app vai para segundo plano no meio; relógio do aparelho errado |
| **Código com IA dentro** | A conferência da resposta do modelo; o limite de uso | Resposta vazia, cortada ou fora do formato; demora; recusa |

**Relógio:** teste a virada do dia, o último dia válido e outro fuso.

**Teste que abre navegador ou emulador:** se for lento, estrague poucas regras, as de maior risco, e rode só os testes ligados a elas. Se o ambiente não abre na cópia, diga isso no laudo; não troque por leitura de código como se fosse prova.

**Teste de imagem (snapshot):** ele acusa que mudou, não que está errado. Não conte como prova de regra de negócio.
