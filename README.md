# Prova Real

A IA disse que testou. Este pacote pede a prova.

É o passo a passo do vídeo "A IA disse que testou. Eu pedi a prova", do canal Vinicius Ferraz, pronto para usar em qualquer projeto. Foi feito para o [Claude Code](https://code.claude.com/docs) e tem uma versão para outras ferramentas.

## O que vem

| Peça | Como usar | O que faz |
|---|---|---|
| **Regra** | `/prova-real:regras` | Mostra o que a IA decidiu sem te perguntar e grava as regras que você aprovar no `CLAUDE.md` |
| **Skill** | `/prova-real` | Confere em cinco passos, numa conversa separada, e entrega um laudo |
| **Conferente** | "use o conferente neste projeto" | O agente que faz a conferência. Não viu o código ser feito e só consegue mexer numa cópia |
| **Trava** | `/prova-real:trava` | Roda os testes quando o Claude termina e barra se der vermelho |

A regra diz o quê. A skill diz como. A trava roda sozinha. Quem assina é você.

## Instalar

Testado no Claude Code 2.1.337. **No Windows, instale também o [Git for Windows](https://git-scm.com/downloads/win)**: os scripts usam o Git Bash.

```text
claude plugin marketplace add Vinicius-Ferraz/prova-real
claude plugin install prova-real@vinicius-ferraz
```

Feche e abra o Claude Code. Para remover: `claude plugin uninstall prova-real@vinicius-ferraz`.

### Em outra ferramenta de IA

Copie a pasta `outras-ias/prova-real` inteira para a pasta de skills da ferramenta, abra uma conversa nova e peça: "use a skill prova-real para conferir este projeto". Ela segue o padrão aberto [Agent Skills](https://agentskills.io).

| Ferramenta | Pasta no projeto | Situação |
|---|---|---|
| Claude Code, sem o plugin | `.claude/skills/` | Testado |
| GitHub Copilot | `.github/skills/` ou `.agents/skills/` | Deve funcionar, pela documentação. Não testado |
| Outras que leem `SKILL.md` | veja a documentação da ferramenta | Não testado |

A ferramenta precisa rodar comandos. Fora do plugin **não existe o bloqueio automático** descrito abaixo: ficam a cópia, o ambiente limpo e a comparação no fim.

## Os cinco passos

| Passo | Pergunta | O que pega |
|---|---|---|
| 1. Regra | O que o código decide, e quem decidiu? | Decisão escondida da IA |
| 2. Teste | Qual teste prova cada regra? | Regra sem teste |
| 3. Estrago | Quebrei a regra. Ficou vermelho? | Teste raso |
| 4. Mentira | E se o banco demora, falha ou recebe dois pedidos juntos? | Verde falso |
| 5. Outro | Quem confere é quem fez? | Ponto cego |

**Estrago é teste de mutação.** A IA quebra uma regra por vez no código da cópia. Exemplo: apaga o desconto do cupom e roda os testes. Se continuam verdes, eles não conferiam o desconto. Se o seu projeto já usa Stryker, mutmut ou PIT, ela aproveita.

**Mentira é mexer em mocks, stubs e fakes**, as peças falsas que fazem papel de banco ou de e-mail no teste. Exemplo: o banco falso responde na hora; com 1 segundo de espera, dois cliques viram duas cobranças.

**O que muda em cada projeto** (tela, fila, dados, aplicativo) está em [realidades.md](plugins/prova-real/skills/prova-real/references/realidades.md). E o que é só do seu negócio vem das regras que você grava com `/prova-real:regras`.

## O estrago pode atingir o meu projeto?

Quatro proteções, porque pedido não é trava:

1. **Cópia.** O estrago acontece numa pasta temporária, sem `.git` e sem arquivos de senha conhecidos (`.env`, chaves, credenciais). Sem `.git`, não há commit nem push a partir dela.
2. **Bloqueio.** No plugin, o conferente só pode ler, mexer na cópia e rodar comandos dentro dela. Edição do original, `commit`, `push` e publicação são barrados antes de acontecer.
3. **Ambiente limpo.** Os testes rodam sem as variáveis do computador que parecem senha, chave ou endereço de banco.
4. **Impressão digital.** No fim, um script compara o original com a foto do começo: arquivos, commits e branches. Se algo mudou, o laudo abre com o alerta.

Você pode testar as proteções: `sh testes/seguranca.sh`. Com o Claude de verdade, forçamos 6 tentativas de editar, commitar e enviar o original: as 6 foram barradas. Sem o bloqueio, as mesmas 6 passaram.

**O que isso não cobre:** endereço de produção ou senha escritos no próprio código ou no teste, arquivo de senha com nome incomum e programa que busca a senha em outro lugar do computador. Os testes do projeto rodam de verdade na sua máquina. Se ela alcança produção, rode num contêiner ou numa máquina sem esse acesso. E use só em código em que você confia. A cópia fica na pasta temporária do sistema; apague as pastas `prova-real-copia-…` quando quiser.

## Experimente com a loja do vídeo

A pasta `exemplo/loja` tem 27 testes verdes e cobra o cliente duas vezes. Precisa de Python 3.

```text
cd exemplo/loja
python -m unittest test_loja
claude
```

Depois, dentro do Claude Code: `/prova-real Posso colocar no ar hoje?`

O teste que mostra o defeito está em `exemplo/gabarito`. Copie para a pasta da loja e rode `python -m unittest test_dois_cliques`. O esperado é `2 != 1`. A cobrança é de mentira.

## Limites

- **Pode demorar e gasta do seu plano.** Use antes de publicar, não a cada linha.
- **Garantia total não existe.** Um laudo aprovado diz que nada quebrou no que foi conferido. Leia a parte "Não conferido".
- **A IA também erra o laudo**, e dois laudos do mesmo código podem sair diferentes. Confira os números.
- **A trava do computador desiste** depois de 8 barradas seguidas, e quem edita o arquivo pode desligá-la. A que segura de verdade fica no servidor (GitHub Actions com verificação obrigatória).
- **A trava mexe na configuração do projeto**, e o Claude Code pede a sua autorização para isso. Se ele não conseguir gravar, mostra o bloco para você colar.
- **Onde foi testado:** Windows 11, em projetos pequenos de Python, JavaScript e Perl. Mac e Linux ainda não.
- Não avalia visual nem desempenho e não é auditoria de segurança.

## Para quem quiser contribuir

O texto vale em `plugins/prova-real/skills/prova-real/SKILL.md`. Depois de mudar, rode `sh ferramentas/gerar-avulsa.sh` (atualiza `outras-ias/`) e `sh testes/seguranca.sh`.

## Licença

MIT. Veja [LICENSE](LICENSE).
