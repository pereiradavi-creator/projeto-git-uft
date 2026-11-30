
PRAGMA foreign_keys = ON;   -- liga a conferência das ligações (FK) entre as tabelas

-- 1) Setores da cidade. A faixa de renda fica AQUI (e não no imóvel): cada setor tem uma só faixa.
CREATE TABLE setor_urbano (
    setor_id     INTEGER PRIMARY KEY,
    nome         TEXT NOT NULL UNIQUE,                                      -- UNIQUE: não repete nome
    faixa_renda  TEXT NOT NULL CHECK (faixa_renda IN ('baixa','media','alta'))   -- CHECK: só aceita estes valores
);

-- 2) Contribuintes. O código é EMBARALHADO (não é CPF). A coluna "origem_dado" diz se é exemplo ou real.
CREATE TABLE contribuinte (
    contribuinte_id TEXT PRIMARY KEY,
    origem_dado     TEXT NOT NULL CHECK (origem_dado IN ('exemplo','real'))
);

-- 3) Tributos (os tipos de imposto).
CREATE TABLE tributo (
    tributo_id INTEGER PRIMARY KEY,
    nome       TEXT NOT NULL UNIQUE
);

-- 4) Imóveis. REFERENCES = "FK": liga o imóvel ao seu dono e ao seu setor.
CREATE TABLE imovel (
    imovel_id           INTEGER PRIMARY KEY,
    contribuinte_id     TEXT    NOT NULL REFERENCES contribuinte(contribuinte_id),
    setor_id            INTEGER NOT NULL REFERENCES setor_urbano(setor_id),
    tipo_imovel         TEXT    NOT NULL CHECK (tipo_imovel IN ('residencial','comercial','industrial','terreno')),
    area_construida_m2  REAL    NOT NULL CHECK (area_construida_m2 >= 0),
    valor_venal         REAL    NOT NULL CHECK (valor_venal > 0),
    valor_iptu_anual    REAL    NOT NULL CHECK (valor_iptu_anual >= 0),
    distancia_centro_km REAL    NOT NULL CHECK (distancia_centro_km >= 0),
    iptu_social         INTEGER NOT NULL CHECK (iptu_social IN (0,1))
);

-- 5) Dívida ativa. "situacao" muda para QUITADA sozinha (pelo gatilho lá embaixo).
CREATE TABLE divida_ativa (
    divida_id                    INTEGER PRIMARY KEY,
    imovel_id                    INTEGER NOT NULL REFERENCES imovel(imovel_id),
    tributo_id                   INTEGER NOT NULL REFERENCES tributo(tributo_id),
    valor_consolidado            REAL    NOT NULL CHECK (valor_consolidado > 0),
    tempo_inadimplencia_dias     INTEGER NOT NULL CHECK (tempo_inadimplencia_dias > 0),
    exercicios_inadimplentes_5a  INTEGER NOT NULL CHECK (exercicios_inadimplentes_5a BETWEEN 1 AND 5),
    qtd_parcelamentos_anteriores INTEGER NOT NULL CHECK (qtd_parcelamentos_anteriores >= 0),
    parcelamento_rompido         INTEGER NOT NULL CHECK (parcelamento_rompido IN (0,1)),
    qtd_notificacoes             INTEGER NOT NULL CHECK (qtd_notificacoes >= 0),
    situacao                     TEXT    NOT NULL DEFAULT 'ABERTA' CHECK (situacao IN ('ABERTA','QUITADA'))
);

-- 6) Pagamentos. Fica VAZIA: não temos esse dado. Está pronta para uma base real.
CREATE TABLE pagamento (
    pagamento_id   INTEGER PRIMARY KEY,
    divida_id      INTEGER NOT NULL REFERENCES divida_ativa(divida_id),
    data_pagamento TEXT    NOT NULL,
    valor_pago     REAL    NOT NULL CHECK (valor_pago > 0)
);

-- 7) As duas respostas que a IA vai aprender. É EXEMPLO (vem da carteira fictícia).
CREATE TABLE rotulo_exemplo (
    imovel_id                      INTEGER PRIMARY KEY REFERENCES imovel(imovel_id),
    inadimplente_proximo_exercicio INTEGER NOT NULL CHECK (inadimplente_proximo_exercicio IN (0,1)),
    divida_recuperada_12m          INTEGER NOT NULL CHECK (divida_recuperada_12m IN (0,1))
);

-- 8) Indicadores do IBGE por setor. Fica VAZIA: ainda não temos esses dados.
CREATE TABLE indicador_socioeconomico (
    indicador_id INTEGER PRIMARY KEY,
    setor_id     INTEGER NOT NULL REFERENCES setor_urbano(setor_id),
    indicador    TEXT    NOT NULL,
    ano          INTEGER NOT NULL,
    valor        REAL    NOT NULL
);

-- 9) Órgãos da Prefeitura (o nome é guardado UMA vez só).
CREATE TABLE orgao (
    orgao_id INTEGER PRIMARY KEY,
    nome     TEXT NOT NULL UNIQUE
);

-- 10) Receita arrecadada (planilhas reais). "fonte" diz se veio da receita nova (mensal) ou antiga (anual).
CREATE TABLE arrecadacao_serie (
    arrecadacao_id   INTEGER PRIMARY KEY,
    fonte            TEXT    NOT NULL CHECK (fonte IN ('nova','antiga')),
    ano              INTEGER NOT NULL CHECK (ano BETWEEN 2010 AND 2026),
    mes              INTEGER CHECK (mes BETWEEN 1 AND 12),          -- vazio na receita antiga (que é anual)
    orgao_id         INTEGER REFERENCES orgao(orgao_id),            -- vazio na receita antiga (sem órgão)
    tributo_id       INTEGER REFERENCES tributo(tributo_id),        -- vazio por enquanto (classificar é delicado)
    codigo_receita   TEXT    NOT NULL,
    descricao        TEXT    NOT NULL,
    valor_arrecadado REAL    NOT NULL,
    valor_orcado     REAL,
    eh_total         INTEGER CHECK (eh_total IN (0,1)),             -- vazio na antiga (ainda não verificado)
    eh_deducao       INTEGER NOT NULL CHECK (eh_deducao IN (0,1)),
    -- Regra que liga a fonte aos campos vazios: nova TEM mês e órgão; antiga NÃO tem.
    CHECK ((fonte = 'nova'   AND mes IS NOT NULL AND orgao_id IS NOT NULL)
        OR (fonte = 'antiga' AND mes IS NULL     AND orgao_id IS NULL))
);

-- 11) Diário das cargas de dados (auditoria): quando, quantas linhas, se deu certo.
CREATE TABLE execucao_etl (
    execucao_id     INTEGER PRIMARY KEY,
    etapa           TEXT NOT NULL,
    inicio          TEXT NOT NULL,
    fim             TEXT NOT NULL,
    linhas_lidas    INTEGER NOT NULL,
    linhas_gravadas INTEGER NOT NULL,
    status          TEXT NOT NULL CHECK (status IN ('OK','ERRO'))
);

-- ÍNDICES: são como o índice de um livro. Deixam as buscas mais rápidas.
CREATE INDEX idx_imovel_contribuinte ON imovel(contribuinte_id);
CREATE INDEX idx_imovel_setor        ON imovel(setor_id);
CREATE INDEX idx_divida_imovel       ON divida_ativa(imovel_id);
CREATE INDEX idx_divida_tributo      ON divida_ativa(tributo_id);
CREATE INDEX idx_pagamento_divida    ON pagamento(divida_id);
CREATE INDEX idx_arrec_fonte_ano     ON arrecadacao_serie(fonte, ano);
CREATE INDEX idx_arrec_orgao         ON arrecadacao_serie(orgao_id);

-- GATILHO (TRIGGER): uma ação que o banco faz SOZINHO.
-- Quando entra um pagamento, se a soma paga já cobre a dívida, a situação vira QUITADA.
CREATE TRIGGER trg_pagamento_quita_divida
AFTER INSERT ON pagamento
BEGIN
    UPDATE divida_ativa
       SET situacao = 'QUITADA'
     WHERE divida_id = NEW.divida_id
       AND situacao = 'ABERTA'
       AND (SELECT SUM(valor_pago) FROM pagamento WHERE divida_id = NEW.divida_id) >= valor_consolidado;
END;
