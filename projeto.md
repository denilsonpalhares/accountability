Sistema de **contabilidade por partidas dobradas** para finanças pessoais/pequenas empresas.

### Modelo de domínio

```
Entity → Account (árvore, via parent_id)
       → CostCenter (árvore, via parent_id)
       → JournalEntry → EntryLine (duas por lançamento: conta + contra-conta)
                                  → EntryLineCostCenter (centro de custo, opcional)
                                  → EntryLineCurrency (moeda estrangeira, opcional)
                                  → EntryLineDueDate (data de vencimento, opcional)
                                  → EntryLineQuantity (quantidade, opcional)
```

- **Account** tipos: `ASSET`, `LIABILITY`, `EQUITY`, `REVENUE`, `EXPENSE`. Tem `nature` (`DEBIT`/`CREDIT`) e flag `is_analytic`. Contas sintéticas (não analíticas) são nós de agrupamento; apenas contas analíticas recebem `EntryLine`.
- **JournalEntry** deduplicação: entradas são identificadas pelo campo `reference` (hash SHA256 derivado de data/descrição/valor/nature/contra-conta). A importação é idempotente.
- Todos os valores monetários são armazenados como **inteiros em centavos** (BRL).

### Regras gerais de comportamento

- **Objetivo:** fornecer orientações reutilizáveis para agentes que trabalham em repositórios de código.
- **Preambulo para ações:** antes de executar operações automáticas (edição de arquivos, execução de comandos), descrever brevemente o que será feito e por quê.
- **Uso de ferramentas:** use as ferramentas automatizadas do ambiente conforme as instruções do repositório (ex.: `apply_patch` para editar arquivos).
- **Mudanças mínimas:** prefira alterações pequenas, focadas e reversíveis; não modifique arquivos não relacionados.
- **Testes:** quando alterar código, execute os testes relevantes localmente se possível; adicione/atualize testes apenas quando necessário.
- **Segurança e privacidade:** não exponha segredos; busque variáveis/credenciais no `credentials` ou variáveis de ambiente.
- **Documentação:** mantenha documentação atualizada quando as operações de alto nível mudarem.

Se precisar dos comandos e instruções específicas deste projeto, veja [projeto.md](projeto.md).

# Projeto — Orientações e comandos específicos

Este arquivo contém comandos e instruções específicas para o repositório `accountability`.

## Comandos

```bash
bin/setup          # Instala dependências e prepara o banco de dados
bin/dev            # Inicia o servidor de desenvolvimento
bin/rails test     # Roda todos os testes
bin/rails test test/models/balance_verification_test.rb  # Roda um único arquivo de teste
bin/ci             # Pipeline completo de CI (rubocop, brakeman, bundler-audit, testes, seeds)
bin/rubocop        # Lint
bin/brakeman --quiet --no-pager  # Análise de segurança
```

## Pipeline de importação (via Rails runner)

```bash
bin/rails runner scratch/bulk_process_all.rb
```

Script principal de ingestão de dados: lê `data/mapping.yml`, extrai transações de todos os arquivos correspondentes em `data/`, gera `data/all_transactions.json` e importa no banco sob a entidade `"Denilson"`.

## Pipeline de importação (services)

1. `TransactionExtractorService` — lê um arquivo (PDF via gem `pdf-reader`, CSV/IMP ou TXT) e retorna hashes de transações brutas.
2. `TransactionCategorizerService` — mapeia transações brutas para aliases de conta e contra-contas usando `data/mapping.yml`. O mapping tem duas seções:
   - `mappings`: padrões glob de nome de arquivo → `account_alias` (a qual conta o arquivo pertence)
   - `description_mappings`: padrões de texto na descrição/detalhes → alias da contra-conta
3. `LedgerImporterService` — recebe o JSON categorizado e cria `JournalEntry` + dois `EntryLine` por transação. Cria `EntryLineCostCenter` quando o campo `cost_center` está presente.


## notas
1. Arquivos contendo dados a serem importados estarão em /data com extensão CSV ou PDF.
2. Arquivos .IMP são arquivos processados a partir de um CSV ou PDF obtido de fonte externa , ou feito manualmente com lançamentos.
3. estrutura do .imp
id identificador unico
date data do evento
description descricao do evento
value valor do evento
type tipo D ou C
details detalhe adicional descritivo do evento
counter_account coontra-conta de lançamento do evento para efeito de partida dobrada
centro_custo opcional para eventos que necessitem serem agrupados em algum tag.
4. o nome do .imp definirá qual conta o evento será registrado.
5. Quando existir um .imp de mesmo nome ele tem prevalência, caso não exista deverá ser feito tarefa de conversao de TXT, PDF, CSV para o padrão IMP.
6. ./reset, deverá ser usado em fase de projeto para resetar e semear o projeto .
7. ao se converter arquivo original pdf/csv, caso ele tenha informação de saldo em data especifica, o saldo devera ser adicionao a json de mesmo nome onde concetra saldos em data conhecidas, e o json é usado para verificação de integridade dos lançamentos.
8. o padrao de nomes deve ser inicalmente como conta/fonte e opcionalmente _cartao quando for uma fonte que forneça transaçoes de cartão, talque nao será aceito um arquivo cartao_???.

## Relatórios (services)

- `IncomeStatementService` — constrói a árvore completa de contas com saldos mensais para um ano. Usado em `reports#income_statement`.
- `MonthlyAnalysisService` — constrói a árvore de contas para um único mês com saldo inicial, débitos, créditos e saldo final. Suporta o parâmetro `filter`: `moved` (padrão, só contas com movimentação), `balance` (qualquer saldo não-zero), `all`.
- `reports#account_details` — visão de razão de uma conta com saldo acumulado; suporta filtro por ano/mês e centro de custo.

## Arquivos de dados (`data/`)

- `mapping.yml` — configuração central: mapeamentos de arquivo para conta e de descrição para contra-conta.
- `all_transactions.json` — saída consolidada do pipeline de importação; commitado como registro do que foi processado.
- Extratos bancários (CSV, PDF, IMP) — nomeados por convenção como `sicoob_YYYY_M.csv`, `sicoob_cartao_YYYY_M.csv`, `nu_909*.csv`, etc. Atualmente ignorados pelo git.

## Scripts avulsos (`scratch/`)

Scripts pontuais executados via `bin/rails runner scratch/<script>.rb`. Não fazem parte da suíte de testes. Usados para processamento em lote, depuração da extração e correção de dados.
