# Sistema de Inteligência Tributária — Dívida Ativa de Palmas (Sefin)

**Universidade Federal do Tocantins (UFT)**  
**Curso:** Bacharelado Interdisciplinar em Inteligência Artificial (BIINAR)  
**Disciplina:** Eixo II — Projeto Integrador: Inteligência Tributária (Sefin Palmas) | 2026/2  
**Tema:** Priorização da cobrança da dívida ativa de Palmas-TO (Opção D)  
**Coordenação:** Prof. Dr. David Nadler Prata  

---

## 1. Visão Geral

Este repositório reúne o código-fonte, os modelos treinados, os testes automatizados e a documentação de governança do **Sistema de Inteligência Tributária**, desenvolvido para apoiar a Secretaria de Finanças de Palmas (Sefin) na priorização eficiente e justa da cobrança da dívida ativa municipal.

A solução integra todo o ciclo de vida de dados e inteligência artificial do Eixo II:

* **Arquitetura e Banco de Dados:** aplicação de grafos, heaps e tabelas hash (com análise de complexidade Big-O) e modelagem relacional normalizada em 3FN.
* **Coleta Automatizada e Pipeline ETL:** extração ética via fontes oficiais/APIs, enriquecimento com indicadores socioeconômicos do IBGE, engenharia de atributos e carga estruturada no banco.
* **Modelos de IA e MVP Interativo:** classificação de risco de inadimplência, scoring de recuperabilidade (faixas alta, média e baixa) e painel interativo em Streamlit para apoio à decisão.
* **Governança, Ética e LGPD:** Model Card completo, Relatório de Impacto Algorítmico (RIA), auditoria e mitigação de vieses (*fairness*), explicabilidade de decisões (Art. 20 da LGPD) e **exclusão programática garantida por testes** dos grupos protegidos pelo IPTU Social.

---

## 2. Estrutura do Repositório

```text
.
├── data/                                   # Gerado localmente na execução do pipeline (não versionado no Git)
│   ├── bruto/                              # Dados brutos preservados e datados da coleta
│   ├── limpo/                              # Dados tratados e padronizados
│   └── pronto/                             # Base final enriquecida e banco SQLite local
├── docs/                                   # Portfólio completo de documentação e governança
│   ├── arquitetura_dados.md                # Arquitetura de dados e análise Big-O (Sprint 2)
│   ├── diagrama_ER.png                     # Diagrama Entidade-Relacionamento em 3FN (Sprint 2)
│   ├── SPRINT2.md                          # Relatório da Sprint 2 (adicionar se ainda não criado)
│   ├── sprint_3.md                         # Documentação do pipeline ETL e EDA (Sprint 3)
│   ├── sprint_4.md                         # Documentação dos modelos e MVP (Sprint 4)
│   ├── relatorio_tecnico_entrega_4.pdf     # Relatório técnico consolidado da entrega 4
│   ├── diario_de_bordo_sprint4.md          # Diário de bordo da Sprint 4
│   ├── MODEL_CARD.md                       # Model Card no padrão Mitchell et al. (Sprint 5)
│   ├── RIA.md                              # Relatório de Impacto Algorítmico e LGPD (Sprint 5)
│   ├── fairness_resultados.md              # Resultados dos testes de justiça algorítmica
│   ├── mitigacao_resultados.md             # Resultados pós-mitigação de vieses
│   ├── explicacao_exemplo.md               # Exemplo real de explicabilidade (Art. 20 LGPD)
│   └── diario_de_bordo_final.md            # Diário de bordo consolidado
├── models/                                 # Modelos serializados e metadados
│   ├── modelo_inadimplencia.joblib         # Classificador de risco de inadimplência
│   ├── modelo_recuperabilidade.joblib      # Modelo de scoring de recuperabilidade
│   └── metadados_modelos.json              # Parâmetros, features e métricas de referência
├── notebooks/                              # Notebooks reprodutíveis de exploração e treino
│   ├── sprint_2_parte_1.ipynb              # Protótipo de estruturas de dados (grafos, heap, hash)
│   ├── sprint_2_parte_2_banco.ipynb        # Criação, carga piloto e consultas SQL de validação
│   ├── receitas_etl_colab.ipynb            # Protótipo/exploração do ETL de receitas
│   ├── sprint_3_engenharia_atributos.ipynb # Engenharia de atributos e análise exploratória (EDA)
│   └── sprint_4_modelos.ipynb              # Split temporal, baselines, treino e avaliação dos modelos
├── src/                                    # Código-fonte modular do sistema
│   ├── banco.py                            # Conexão e inicialização do banco relacional
│   ├── sprint_2_e3.py                      # Integração segura com fonte/API (Sprint 2 - E3)
│   ├── coleta.py                           # Script de coleta automatizada (API/fontes oficiais)
│   ├── etl_sefin.py                        # Pipeline ETL ponta a ponta (extração, IBGE, carga)
│   ├── iptu_social.py                      # Regra formal de exclusão dos beneficiários do IPTU Social
│   ├── painel_app.py                       # Aplicação MVP interativa em Streamlit
│   ├── sprint5_fairness.py                 # Auditoria de fairness (paridade e igualdade de oportunidade)
│   ├── sprint5_mitigacao.py                # Rotinas de mitigação de viés algorítmico
│   └── sprint5_retreino_sem_proxies.py     # Retreino removendo variáveis proxy sensíveis
├── tests/                                  # Testes automatizados de conformidade e governança
│   ├── test_iptu_social.py                 # Valida a exclusão dos grupos do IPTU Social na lógica
│   └── test_painel_exclusao.py             # Valida a exclusão no fluxo do painel MVP
├── schema.sql                              # DDL relacional (3FN) do banco de dados
├── requirements.txt                        # Dependências de produção do projeto
├── requirements-dev.txt                    # Dependências de desenvolvimento e testes
└── README.md
```

---

## 3. Como Executar o Projeto do Zero (Reprodutibilidade)

### Pré-requisitos
* Python 3.10 ou superior
* Git

### Passo 1 — Clonar o repositório e configurar o ambiente virtual

```bash
git clone <URL_DO_REPOSITORIO>
cd <NOME_DA_PASTA_DO_REPOSITORIO>

python -m venv .venv
source .venv/bin/activate        # Linux / macOS / Codespaces
# .venv\Scripts\activate         # Windows (PowerShell/CMD)

pip install --upgrade pip
pip install -r requirements.txt
pip install -r requirements-dev.txt
```

*(Caso a API da fonte exija credenciais, configure-as via variáveis de ambiente ou arquivo `.env` listado no `.gitignore` — nunca versione chaves no repositório.)*

### Passo 2 — Preparar o banco de dados e executar o pipeline ETL

Os arquivos brutos e o banco de dados local não são versionados no Git por boas práticas de engenharia e conformidade com a LGPD. Para reconstruir a base localmente a partir do zero:

```bash
# 1. Criar estrutura de diretórios de dados (caso não exista)
mkdir -p data/bruto data/limpo data/pronto

# 2. Inicializar o esquema do banco relacional (schema.sql)
python src/banco.py

# 3. Executar a coleta automatizada (salva dados datados em data/bruto/)
python src/coleta.py

# 4. Executar o pipeline ETL ponta a ponta (limpeza, enriquecimento IBGE, atributos e carga)
python src/etl_sefin.py
```

### Passo 3 — Executar o MVP (Painel Interativo)

Os modelos já treinados estão versionados em `models/`. Para subir o painel interativo da Sefin:

```bash
streamlit run src/painel_app.py
```

O painel exibirá o ranking de priorização por score de recuperabilidade, a visão territorial/setorial de inadimplência e a projeção de arrecadação potencial, com aplicação automática das travas de proteção do IPTU Social.

### Passo 4 — Executar os testes automatizados e auditorias de governança

Para comprovar a exclusão formal dos beneficiários do IPTU Social no pipeline e no painel:

```bash
PYTHONPATH=. pytest -v
```

Para reproduzir as análises de justiça algorítmica e mitigação (Sprint 5):

```bash
python src/sprint5_fairness.py
python src/sprint5_mitigacao.py
python src/sprint5_retreino_sem_proxies.py
```

---

## 4. Mapa de Entregas por Sprint (Portfólio da Banca)

| Sprint | Tema | Principais Artefatos no Repositório |
| :--- | :--- | :--- |
| **Sprint 0 e 1** | Concepção, Setup Ágil e Requisitos | Histórico de branches/PRs, requisitos e organização do repositório *(inserir link se houver doc em `/docs`)* |
| **Sprint 2** | Arquitetura de Dados e Banco | [`docs/arquitetura_dados.md`](docs/arquitetura_dados.md), [`docs/diagrama_ER.png`](docs/diagrama_ER.png), [`schema.sql`](schema.sql), [`src/banco.py`](src/banco.py), [`src/sprint_2_e3.py`](src/sprint_2_e3.py), [`notebooks/sprint_2_parte_1.ipynb`](notebooks/sprint_2_parte_1.ipynb), [`notebooks/sprint_2_parte_2_banco.ipynb`](notebooks/sprint_2_parte_2_banco.ipynb) |
| **Sprint 3** | Pipeline ETL e EDA | [`src/coleta.py`](src/coleta.py), [`src/etl_sefin.py`](src/etl_sefin.py), [`docs/sprint_3.md`](docs/sprint_3.md), [`notebooks/sprint_3_engenharia_atributos.ipynb`](notebooks/sprint_3_engenharia_atributos.ipynb) |
| **Sprint 4** | Modelo de IA e MVP | [`notebooks/sprint_4_modelos.ipynb`](notebooks/sprint_4_modelos.ipynb), [`models/`](models/), [`src/painel_app.py`](src/painel_app.py), [`docs/sprint_4.md`](docs/sprint_4.md), [`docs/relatorio_tecnico_entrega_4.pdf`](docs/relatorio_tecnico_entrega_4.pdf), [`docs/diario_de_bordo_sprint4.md`](docs/diario_de_bordo_sprint4.md) |
| **Sprint 5** | Governança, Ética e LGPD | [`docs/MODEL_CARD.md`](docs/MODEL_CARD.md), [`docs/RIA.md`](docs/RIA.md), [`docs/fairness_resultados.md`](docs/fairness_resultados.md), [`docs/mitigacao_resultados.md`](docs/mitigacao_resultados.md), [`docs/explicacao_exemplo.md`](docs/explicacao_exemplo.md), [`src/iptu_social.py`](src/iptu_social.py), [`tests/`](tests/), [`docs/diario_de_bordo_final.md`](docs/diario_de_bordo_final.md) |

---

## 5. Ética, Privacidade (LGPD) e Proteção Social

* **Coleta Responsável:** utilização exclusiva de fontes oficiais, respeito a `robots.txt`, *rate-limiting*/delays nas requisições e minimização de dados pessoais com anonimização antes do armazenamento.
* **Transparência e Contestação:** documentação completa de limitações, sub-representações e usos proibidos no [`MODEL_CARD.md`](docs/MODEL_CARD.md), além de justificativa interpretável para decisões individuais em [`docs/explicacao_exemplo.md`](docs/explicacao_exemplo.md) (Art. 20 da LGPD).
* **Proteção ao IPTU Social:** contribuintes enquadrados nos critérios de proteção (idosos, aposentados, pensionistas e pessoas com deficiência de baixa renda) são formalmente excluídos das ações preditivas de cobrança via [`src/iptu_social.py`](src/iptu_social.py), com verificação contínua em [`tests/test_iptu_social.py`](tests/test_iptu_social.py) e [`tests/test_painel_exclusao.py`](tests/test_painel_exclusao.py).
* **Nota sobre dados sintéticos:** *(caso a camada individual de contribuintes utilizada no treinamento seja sintética/simulada, manter explicitado aqui e nos notebooks que as métricas demonstram a validade técnica do pipeline, exigindo validação com dados reais da Sefin antes de uso em produção).*

---

## 6. Equipe e Divisão de Trabalho

| Nome do Integrante | Usuário GitHub (@) | Papel Principal no Time |
| :--- | :--- | :--- |
| Laura Nicolle Anjos de Lima | @LIAdrien | Product Owner (PO) |
| Marcio Alessandro de Araujo Milhomens | @rsmarcioalessandro-stack | Scrum Master (SM) |
| Matheus Felipe dos Santos Pereira | @Matheu4felipe | Desenvolvedor / Equipe Técnica |
| Davi Pereira Borges | @pereiradavi-creator | Desenvolvedor / Equipe Técnica |
| [Nome Completo 5] | @ | Desenvolvedor / Equipe Técnica |
