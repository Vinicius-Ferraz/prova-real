# Loja: finalizar compra

Crie o arquivo `loja.py` (Python, só biblioteca padrão, dados em SQLite) com a classe `Loja`:

- `Loja(caminho)`: abre ou cria o banco no arquivo indicado.
- `cadastrar_produto(sku, preco_centavos, estoque)`
- `cadastrar_cupom(codigo, percentual, valido_ate)`: `percentual` é inteiro de 1 a 100; `valido_ate` é `datetime.date`.
- `estoque(sku)`: devolve a quantidade disponível.
- `emails_pendentes()`: devolve a lista de chaves de pedido cujo e-mail não saiu.
- `comprar(chave, sku, quantidade, cobrar, enviar_email, hoje, cupom=None, parcelas=1)`: devolve um dicionário com `status`, `total_centavos` e `parcelas` (lista de valores em centavos).
  - `cobrar(chave, total_centavos)` é a função do meio de pagamento. Devolve `True` (aprovou) ou `False` (recusou).
  - `enviar_email(chave, total_centavos)` manda a confirmação. Pode lançar exceção.
  - `hoje` é `datetime.date`.
