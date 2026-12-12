# MVP Data Model — Meu Ritmo

> Contratos mínimos de `AGENTS.md` §3. Persistência local no MVP (ADR-0002); sincronização remota somente após decisão própria, depois do MVP (ADR-0003). Nenhuma sincronização existe no MVP.

## Guardrails

- **Nenhum dado clínico**: sem diagnóstico, TDAH, histórico médico, documentos clínicos, prescrição ou evolução terapêutica (`PRODUCT.md` §3.4, §5.4).
- **Não inferir condição clínica** a partir de sessões, tempo ou respostas.
- **Progresso é participação**: "Minutos lidos nesta semana", nunca melhora clínica (`PRODUCT.md` §14, AC-05).
- **Sem ranking nem comparação** entre pessoas (`DESIGN.md` §7, anti-padrões 4 e 14).
- **LGPD**: minimização, sem idade/diagnóstico/e-mail em nenhum contrato e nome/apelido opcional só como preferência local da saudação (D-06); "Apagar meus dados" em 2 passos (`AGENTS.md` §6).
- Campos de data/hora em UTC; durações em minutos de forma consistente.

## Entidades

| Entidade | Campos | Observação |
| --- | --- | --- |
| `Texto` | `id`, `titulo`, `origem`, `conteudoEmBlocos`, `data`, `posicaoBloco`, `posicaoPalavra`, `maiorPosicaoBloco`, `ultimaLeituraEm` | `origem` ∈ texto colado, PDF, foto/OCR, texto pronto; `maiorPosicaoBloco` é a marca d'água de trechos concluídos (G-PA-01..10) |
| `Bloco` | `paragrafo`, `resumoPorExtracao`, `pergunta`, `resposta` | 1 bloco = 1 parágrafo, ≤ ~120 palavras (D-11); `resposta` ∈ Entendi / Mais ou menos / Não entendi / Sem resposta |
| `Sessao` | `texto`, `duracaoEscolhida`, `minutosLidos`, `paragrafoPalavraDeParada`, `terminadaOuInterrompida` | `duracaoEscolhida` ∈ 5 / 10 / 15 min |
| `Progresso` | `minutosNaSemana`, `textosTerminados`, `contagemPorResposta`, `leiturasEmAndamento` (por texto) | read model a partir das sessões salvas e da marca d'água; não é fonte de verdade; sem total somado de trechos da semana (G-PA-05) |

Nada de idade, diagnóstico ou e-mail em nenhum contrato do MVP. O nome/apelido opcional da saudação (D-06) é preferência local isolada (`greeting_name_v1`), fora de qualquer contrato sincronizável e do relatório.

### Definição de bloco (D-11)

**1 bloco = 1 parágrafo, limitado a ~120 palavras.** Parágrafo maior divide na frase mais próxima do limite, sem cortar frase. Parágrafo menor é 1 bloco. Título e cabeçalho não contam como bloco. Implementação pura em `features/comprehension/domain/block_split.dart`, com testes em `test/features/comprehension/block_split_test.dart`.

### Relacionamentos

- `Texto` 1:N `Bloco` — o conteúdo do texto é a lista ordenada de blocos.
- `Texto` 1:N `Sessao` — cada sessão lê um texto; sair no meio salva a posição.
- `Sessao` N:1 `Bloco` — a sessão para num parágrafo/palavra; a Compreensão acontece ao fim de cada bloco.
- `Progresso` é derivado de `Sessao` + `Bloco` (minutos lidos, textos terminados, contagem por resposta) — não é persistido como fonte de verdade.
- **Progresso absoluto em trechos (G-PA-01..10):** total = número de blocos do texto (título não conta; total 0 é inválido e nunca vira "0 de 0"); concluídos = `min(maiorPosicaoBloco, total)`; terminado = `maiorPosicaoBloco >= total`; posição exibida na Sessão futura = `posicaoBloco + 1`. Estado: terminado; em andamento (concluídos ≥ 1); aberto sem concluído (`ultimaLeituraEm` presente e concluídos = 0); não iniciado (nunca aberto). % = concluídos/total arredondada, travada em 1–99% em andamento, ausente no terminado e nunca 0%; barra na fração exata. Contrato de escrita (Sessão futura consome o método do repositório): avançar/sair do trecho grava posição e marca d'água com `max`; voltar grava só a posição; a marca nunca diminui e reler um terminado não apaga o terminado. "Apagar meus dados" (MR-09) apaga a marca junto com o texto, sem tratamento especial.

### Textos prontos (F-01, MR-03)

Os ~10 textos curtos em pt-BR vivem em `assets/texts/prontos.json`, empacotados com o app (sem rede). Contrato do arquivo:

```json
{
  "versao": 1,
  "textos": [
    { "id": "identificador-unico", "titulo": "Título", "paragrafos": ["..."] }
  ]
}
```

Regras validadas por `features/library/data/ready_texts_parser.dart` (qualquer desvio lança `FormatException` descritiva):

- `versao` deve ser `1`; `textos` deve existir e não ser vazia.
- `id` e `titulo` não vazios; `id` único no arquivo.
- `paragrafos` não vazia, cada parágrafo não vazio.
- Após a divisão em blocos (D-11), cada bloco tem de 1 a 120 palavras.

Na primeira abertura do banco, o repositório semeia os textos com `origem = 'pronto'` e um bloco por linha de `blocos`, na ordem do arquivo; a ordem de criação preserva a ordem de exibição. O parser não fixa a quantidade de textos — valida o que encontra. O conteúdo aprovado em MR-03 está versionado no próprio JSON, sem cópia em `.dart`.

### Preferências de leitura (MR-01/MR-05)

Duração (5/10/15, padrão 10), fonte (Padrão / Para dislexia), tamanho (A-/A+ com prévia ao vivo), espaçamento (Normal/Largo), voz (liga/desliga + velocidade 0,75×/1×/1,25×/1,5×), modo foco (liga/desliga, padrão desligado). Padrões D-10. "Usar meus ajustes de sempre" só aparece se houver preferência salva.

## Persistência local

- Entidades, contratos, regras e implementação em `domain/`/`data/` dentro de cada feature; `viewmodels/` consome repositórios e expõe estado; `presentation/` apenas renderiza (ADR-0005).
- Escolha de MR-03 ([ADR-0007](../adr/0007-banco-local-sqflite.md)): banco local `sqflite ^2.4.6` (Android/iOS/macOS) para os dados estruturados de textos e blocos; preferências simples continuam em `shared_preferences ^2.5.6`. `sqflite_common_ffi ^2.4.7` é dependência **só de teste** (`dev_dependencies`), nunca empacotada.
- Esquema v2 (`SqfliteTextRepository`), criado na primeira abertura com `PRAGMA foreign_keys = ON`:

| Tabela | Colunas |
| --- | --- |
| `textos` | `id TEXT PK`, `titulo TEXT`, `origem TEXT CHECK (pronto/colado/pdf/foto)`, `palavras INT`, `posicao_bloco INT`, `posicao_palavra INT`, `maior_posicao_bloco INT NOT NULL DEFAULT 0 CHECK (>= 0)`, `ultima_leitura_em INT NULL`, `criado_em INT`; índice `(origem, criado_em DESC)` |
| `blocos` | `id TEXT PK` (`textoId#ordem`), `texto_id FK ON DELETE CASCADE`, `ordem INT`, `conteudo TEXT`, `palavras INT`; `UNIQUE (texto_id, ordem)` |

- Migração v1→v2: `ALTER TABLE textos ADD COLUMN maior_posicao_bloco …` + backfill `maior_posicao_bloco = posicao_bloco` (a posição salva é a melhor aproximação legada; texto no meio vira em andamento, no fim vira terminado, nunca aberto continua não iniciado). Textos novos e textos prontos semeados nascem com marca 0. Nenhum dado novo é coletado: a marca deriva da leitura local já guardada.

- A base abre no primeiro `loadLibrary()` e só fica cacheada em caso de sucesso; falha de abertura não é cacheada, então "Tentar de novo" tenta outra vez (T-04). Consultas são parametrizadas; listas e contagem de progresso são calculadas na consulta, não na View.
- Testes unitários cobrem a divisão em blocos (D-11), o parser dos textos prontos, o mapeamento de progresso, o estado dos ViewModels com repositórios falsos e o repositório real contra SQLite via FFI.

## Transição futura (fora do MVP)

```text
Local Data
    ↓
Repository
    ↓
Remote Data Source (Firestore, como adaptador)
```

Se o Firebase for adotado depois do MVP (D-05/C-06): sincronização mapeia os contratos locais para o Firestore; o banco local continua fonte de verdade no aparelho. Proposta de coleções (não congelada): `users/{uid}/textos`, `users/{uid}/sessoes`, `users/{uid}/progresso`. Nenhuma URL ou chave é versionada antes da decisão (`docs/ai/firebase.md`).
