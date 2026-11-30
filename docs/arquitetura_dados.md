# Arquitetura de Dados — Sprint 1

**Projeto Integrador (UFT/BIINAR) — Opção D: Inteligência Tributária (priorização da dívida ativa de Palmas-TO)**

- **Equipe:** _[preencher]_  |  **Scrum Master (rodízio):** _[preencher]_  |  **Data:** _[preencher]_

> ⚠️ **Aviso sobre os dados.** Os dados de **contribuintes** vêm da `carteira_contribuintes.csv`, uma base **fictícia** (de exemplo) fornecida pelo professor. Nenhum resultado obtido com ela vale para Palmas de verdade. Os dados de **receita** vêm das planilhas **reais** do portal de transparência. O banco marca a origem (`origem_dado`, `fonte`).

---

## 1. Visão geral

```
 Planilhas reais (receita)  ─┐
                             ├─►  Banco SQLite  ─►  Estruturas em memória  ─►  Modelo (Sprint 3) ─► Painel
 Carteira de exemplo        ─┘   (guarda tudo)      (hash, heap, grafo)
```

- O **banco** guarda tudo de forma organizada e protegida (seção 3).
- As **estruturas em memória** deixam o sistema **rápido** em três tarefas: achar uma inscrição, escolher quem cobrar primeiro e ver as dívidas do mesmo dono (seção 2).
- Diagramas: `docs/er.png` (banco) e `docs/estruturas_dados.png` (estruturas).

---

## 2. Estruturas de dados (código e testes: `Sprint1_Passo2_Construir_as_estruturas.ipynb`)

Notação: **n** = número de itens; **k** = quantos queremos pegar; **V** = pontos do grafo; **E** = ligações.

### 2.1 Tabela hash — "fichário com gavetas"

**Para que serve no projeto:** achar uma inscrição de dívida pela chave (`contribuinte|tributo|exercício`) sem ler a lista toda.
**Como foi feita:** vetor de gavetas; cada gaveta é uma lista (**encadeamento** para tratar colisões). Função hash: polinomial de base 31 sobre os caracteres da chave, com resto da divisão pelo número de gavetas (20.011 para 16.604 fichas).

| Operação | Custo médio | Pior caso | Observação |
|---|---|---|---|
| Guardar | O(1) | O(n) | Pior caso: todas as fichas na mesma gaveta |
| Buscar | O(1) | O(n) | Procura só dentro de uma gaveta |
| Espaço | O(n) | | Uma ficha por inscrição + as gavetas |

**Evidência medida:** todas as 16.604 buscas devolveram a ficha certa; chave inexistente devolveu "nada". Maior gaveta: **7** fichas. Em 200 buscas, o hash levou cerca de **0,35 ms** contra cerca de **50 ms** lendo a lista inteira (mais de **100 vezes** mais rápido; os tempos variam de computador para computador).
**Cuidado documentado (colisões):** com poucas gavetas a maior gaveta cresce:

| Gavetas | Maior gaveta | Média por gaveta usada |
|---|---|---|
| 100 | 197 | 166,0 |
| 1.000 | 29 | 16,6 |
| 20.011 | 7 | 1,5 |

### 2.2 Heap máximo — "fila do pronto-socorro"

**Para que serve:** manter a **fila de cobrança**: a dívida de **maior nota** fica sempre no topo, e pegamos os **k primeiros** (top-k) sem ordenar tudo.
**Como foi feito:** árvore binária guardada numa lista (o pai do lugar `i` está em `(i-1)//2`). Nesta etapa a **nota é de teste** (o valor da dívida). A nota de verdade (score de recuperabilidade) nasce no Sprint 3.

| Operação | Custo | Observação |
|---|---|---|
| Ver o topo | O(1) | O maior já está na frente |
| Inserir | O(log n) | "Sobe" até a posição certa |
| Retirar o topo | O(log n) | "Desce" até a posição certa |
| **Top-k** | **O(k log n)** | Retira k e devolve k |
| Montar com n inserções | O(n log n) | Poderia ser O(n) com a construção em bloco (`heapify`) |
| Espaço | O(n) | |

**Evidência medida:** a regra "nenhum filho é maior que o pai" valeu em toda a árvore; o topo foi a maior dívida (R$ 92.848,24); os 10 primeiros foram idênticos aos de uma lista ordenada. Passos de comparação (n = 16.604; ordenar tudo ≈ n × log₂ n ≈ **232.776**):

| k | Passos com o heap |
|---|---|
| 1 | 40 |
| 10 | 369 |
| 100 | 2.951 |
| 1.000 | 28.869 |

**Pendência (Sprint 3):** quando o score de uma dívida **mudar**, a atualização será feita por **remoção preguiçosa** (*lazy deletion*): insere-se a nota nova e ignora-se a antiga ao retirar. Ainda **não implementado**.

### 2.3 Grafo — "mapa de ligações"

**Para que serve:** ligar **contribuinte → imóvel → dívida** e contar quantas dívidas o mesmo dono tem (uma possível variável para o modelo).
**Como foi feito:** **lista de adjacência** (cada ponto guarda o conjunto dos seus vizinhos). Busca em largura (**BFS**) para o "alcance" a até 2 passos e para separar o mapa em "ilhas" (componentes conexos).

| Operação | Custo | Observação |
|---|---|---|
| Ligar dois pontos | O(1) | |
| Alcance por BFS (percorrer tudo) | O(V + E) | Cada ponto e cada ligação uma vez |
| Separar em ilhas | O(V + E) | |
| Espaço | O(V + E) | |

**Evidência medida:** na amostra **simulada** (1.468 donos sorteados, com 1 a 4 imóveis), o grafo contou **certo** as inscrições de todos os donos. O custo cresceu em proporção a V + E:

| Imóveis | V + E | Tempo medido |
|---|---|---|
| 2.000 | 10.000 | ≈ 2,7 ms |
| 16.000 | 80.000 | ≈ 26,6 ms |

**Limitação:** na carteira de exemplo, **cada contribuinte tem 1 imóvel** e no máximo 1 dívida. O grafo real tem 56.604 pontos, 36.604 ligações e **20.000 ilhas** (sem "cadeias"). Por isso o teste de cadeias usou a amostra simulada.

### 2.4 Por que essas três (e não outras)

| Necessidade | Estrutura | Alternativa descartada | Motivo |
|---|---|---|---|
| Achar por chave | Hash | Lista ou busca binária | Lista = O(n). Busca binária exige manter ordenado. |
| Pegar os k maiores | Heap | Ordenar tudo | Ordenar = O(n log n); heap = O(k log n) |
| Relações dono–imóvel–dívida | Grafo | Tabelas planas em memória | O grafo responde "quem está ligado a quem" direto |

Uma **árvore balanceada / índice ordenado** é opcional no enunciado. Ela já existe de fato dentro do banco: o índice do SQLite é uma árvore B (seção 3.5).

---

## 3. Banco de dados (código e testes: `Sprint1_Passo3_Construir_o_banco.ipynb`)

### 3.1 Escolha: SQLite no MVP
O enunciado prefere **PostgreSQL** e aceita **SQLite** para o MVP. Escolhemos SQLite porque o banco é **um arquivo**, não precisa instalar servidor e roda em qualquer computador. O esquema usa SQL padrão e pode ser levado ao PostgreSQL com pequenas adaptações (por exemplo, tipos e geração automática de números). O esquema fica em `db/schema.sql`, e as mudanças futuras entram como novos arquivos em `db/migracoes/`.

### 3.2 As 11 tabelas

| Tabela | O que guarda | Origem | Linhas |
|---|---|---|---|
| `setor_urbano` | Os setores e a faixa de renda de cada um | Carteira (exemplo) | 8 |
| `contribuinte` | Código embaralhado (não é CPF) + `origem_dado` | Carteira (exemplo) | 20.000 |
| `imovel` | Tipo, área, valor venal, IPTU anual, distância ao centro, IPTU Social | Carteira (exemplo) | 20.000 |
| `tributo` | Catálogo: IPTU, ISS, ITBI | Definido por nós | 3 |
| `divida_ativa` | Dívida de cada imóvel + `situacao` (ABERTA/QUITADA) | Carteira (exemplo) | 16.604 |
| `pagamento` | Pagamentos de cada dívida | Sem dado | **0** |
| `rotulo_exemplo` | Os dois alvos do modelo (inadimplente no ano seguinte; dívida recuperada em 12 meses) | Carteira (exemplo) | 20.000 |
| `indicador_socioeconomico` | Indicadores do IBGE por setor | Sem dado | **0** |
| `orgao` | Órgãos da Prefeitura | Receita real | 50 |
| `arrecadacao_serie` | Linhas de receita (nova mensal e antiga anual) | Receita real | 180.535 |
| `execucao_etl` | Diário das cargas (quando, quantas linhas, status) | Gerada pelo sistema | 4 |

### 3.3 Terceira forma normal (3FN)
Cada informação é guardada **uma vez só**. As decisões foram **conferidas nos dados**:

| Decisão | Evidência |
|---|---|
| Faixa de renda em `setor_urbano`, não em `imovel` | Cada um dos 8 setores tem uma única faixa de renda |
| Nome do órgão em `orgao` | Cada um dos 50 códigos tem um só nome |
| Descrição da receita na própria linha de `arrecadacao_serie` | O mesmo código aparece com descrições diferentes (ex.: "IPTU - PROPRIO1" e "IPTU - PROPRIO1 - ESTORNO"); uma tabela código→descrição estaria errada |
| `mes` e `orgao_id` vazios na receita antiga | A receita antiga é anual e não traz órgão; a regra está num `CHECK` ligado à coluna `fonte` |

**Mudança em relação ao desenho do Passo 1:** foi acrescentada a coluna `situacao` em `divida_ativa`, necessária ao gatilho. O `er.png` já a inclui.

### 3.4 Chaves, regras (`CHECK`) e gatilho
- **Chaves primárias e estrangeiras (FK)** em todas as ligações; `PRAGMA foreign_keys = ON`.
- **`CHECK`s:** valores positivos onde fazem sentido; IPTU Social e rótulos só 0 ou 1; tipo de imóvel e faixa de renda numa lista fechada; mês de 1 a 12; `situacao` só ABERTA ou QUITADA; e a regra "receita **nova** tem mês e órgão; receita **antiga** não tem".
- **Gatilho `trg_pagamento_quita_divida`:** depois de inserir um pagamento, se a soma paga cobre o `valor_consolidado`, a dívida vira **QUITADA**.
  Testado (em "rascunho" desfeito com `ROLLBACK`): metade paga → continua ABERTA; total pago → QUITADA; duas parcelas que somam o total → QUITADA.
- **O banco recusou os 5 dados errados** testados: pagamento negativo, imóvel de contribuinte inexistente, tipo de imóvel inventado, setor com nome repetido e receita "nova" sem mês e sem órgão.

### 3.5 Índices e custo (Big-O) no banco
O índice do SQLite é uma **árvore B**; por isso as buscas por chave custam **O(log n)**.

| Operação | Com índice ou chave | Sem índice |
|---|---|---|
| Buscar por chave primária | O(log n) | |
| Buscar por coluna indexada (m resultados) | O(log n + m) | O(n) (lê a tabela toda) |
| Inserir uma linha | O(log n) por índice | |
| Junção (`JOIN`) usando índice | O(n log m) | O(n × m) |
| Agrupar e somar (`GROUP BY`) | O(n) (+ ordenar os grupos) | |
| Gatilho de pagamento | O(log n + p), com p = pagamentos da dívida | |

| Índice | Serve para |
|---|---|
| `idx_imovel_contribuinte` | Achar os imóveis de um contribuinte |
| `idx_imovel_setor` | Agrupar e filtrar imóveis por setor |
| `idx_divida_imovel` | Achar as dívidas de um imóvel |
| `idx_divida_tributo` | Filtrar dívidas por tributo |
| `idx_pagamento_divida` | Somar os pagamentos de uma dívida (usado pelo gatilho) |
| `idx_arrec_fonte_ano` | Receita por fonte e ano |
| `idx_arrec_orgao` | Receita por órgão |

**Evidência medida (`EXPLAIN QUERY PLAN`):** com `idx_divida_imovel`, o plano é `SEARCH ... USING INDEX`; sem ele, `SCAN`. Em 500 buscas, a diferença foi de **dezenas de vezes** (cerca de 3 ms contra cerca de 200 ms). Os planos das consultas 3 e 8 usam índices e chaves primárias.

### 3.6 As 10 consultas de validação
Cada uma foi conferida com o pandas e/ou com o Sprint 2:
1. Linhas por tabela (as 8 contagens esperadas). 2. Contribuinte ou imóvel "solto" (0 e 0). 3. Inadimplência por setor (37,2% a 62,8%). 4. Inadimplência por anos sem pagar (25,4% a 88,4%). 5. Recuperação por idade da dívida (66,5% a 19,1%). 6. IPTU Social em setores de renda baixa (59,8% e 58,6%). 7. Valor médio e total da dívida por tipo de imóvel. 8. Receita por ano (só partes). 9. Cinco órgãos que mais arrecadaram em 2025. 10. Recuperação sem dívida (0 casos).
Além disso: `foreign_key_check` vazio e `integrity_check = ok`.

### 3.7 Privacidade (LGPD)
- `contribuinte_id` na carteira de exemplo é um código **embaralhado**, não é CPF.
- Com uma base **real**, o CPF/CNPJ deve ser **pseudonimizado** antes de entrar no banco (hash com **sal secreto**, guardado **fora** do repositório). A coluna `origem_dado` separa o que é exemplo do que é real.
- Dados pessoais das planilhas reais (servidores, contratados) **não** são usados.
- O arquivo do banco e os cadernos com resultados **não** devem ir para repositório público.

---

## 4. Segurança da integração com a API

**Situação encontrada:** a API da Prefeitura (`http://integracao.palmas.to.gov.br/apirest/`) respondeu **erro 404** quando testada (novembro de 2026). Usamos as planilhas já extraídas como contingência documentada. Não testamos se existe uma versão `https` do serviço.

**Recomendações para o coletor (Sprint 2/3):**

| Tema | Regra |
|---|---|
| Canal | Usar **HTTPS**; **nunca** desligar a verificação do certificado. Pedir à Prefeitura o endereço `https`, já que o endereço que temos é `http` |
| Autenticação | Se houver chave/token, guardar em **variável de ambiente**, nunca no código nem no repositório |
| Tempo limite | Sempre `timeout` (conexão e leitura), para o coletor não travar |
| Repetição | Poucas tentativas, com espera crescente (*backoff*); parar após o limite |
| Educação com o servidor | Pausa entre pedidos, `User-Agent` identificado, consultar e registrar o `robots.txt` |
| Respostas | Conferir o código de status; validar colunas e tipos antes de gravar; limitar o tamanho da resposta |
| Dados | Salvar o bruto **sem alterar**, com data no nome; não registrar dados pessoais nos logs |
| Falhas | Registrar o erro (como o 404) e usar a contingência, sem esconder o problema |

---

## 5. O que o Sprint 1 pedia e onde está

| Pedido | Onde | Situação |
|---|---|---|
| Diagrama ER e diagrama das estruturas, antes do código | `docs/er.png`, `docs/estruturas_dados.png` | ✅ |
| Grafo, heap e hash, com testes em amostra simulada | Caderno do Passo 2 | ✅ |
| Big-O de cada operação e justificativa de cada estrutura | Seção 2 | ✅ |
| Banco em 3FN, chaves, índices, `CHECK`s | Seção 3 e `db/schema.sql` | ✅ |
| Esquema versionado e migrações | `db/schema.sql`, `db/migracoes/001_esquema_inicial.sql` | ✅ (só a migração inicial) |
| ≥ 1 gatilho | `trg_pagamento_quita_divida` | ✅ |
| ≥ 8 consultas de validação, com `EXPLAIN` | 10 consultas + planos | ✅ |
| Banco populado, com contagens e validações | Caderno do Passo 3 | ✅ |
| Contribuinte pseudonimizado | Seção 3.7 | ⚠️ Carteira já embaralhada; falta aplicar o hash salgado a uma base real |
| Estudo de segurança da API | Seção 4 | ✅ (recomendações; API não testável) |

---

## 6. Limitações e pendências

- A **carteira é fictícia**; cada contribuinte tem **1 imóvel e no máximo 1 dívida**. O grafo só mostra cadeias na amostra **simulada**.
- A carteira **não tem coluna de ano nem de tributo**: a chave do hash usa `IPTU` e `atual` como valores fixos.
- `pagamento` e `indicador_socioeconomico` estão **vazias** (sem dados).
- `arrecadacao_serie.tributo_id` está **vazio**: classificar cada linha por tributo é delicado (mesma descrição com códigos diferentes; totais e partes) e será feito quando necessário.
- Na **receita antiga**, `eh_total` está vazio: a checagem de totais e partes nela ainda **não foi feita**.
- Na receita nova, `eh_deducao` = 1 quando o valor é negativo.
- A **nota do heap é de teste**; a atualização por *lazy deletion* fica para o Sprint 3.
- SQLite no MVP; migração para PostgreSQL fica como evolução.
- Os tempos citados vêm da nossa execução e **variam** de computador para computador; as contagens de passos não variam.
