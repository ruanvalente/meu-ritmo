# MVP Data Model — Meu Ritmo

> Contratos mínimos de `AGENTS.md` §3. Persistência local no MVP (ADR-0002); sincronização remota somente após decisão própria, depois do MVP (ADR-0003). Nenhuma sincronização existe no MVP.

## Guardrails

- **Nenhum dado clínico**: sem diagnóstico, TDAH, histórico médico, documentos clínicos, prescrição ou evolução terapêutica (`PRODUCT.md` §3.4, §5.4).
- **Não inferir condição clínica** a partir de sessões, tempo ou respostas.
- **Progresso é participação**: "Minutos lidos nesta semana", nunca melhora clínica (`PRODUCT.md` §14, AC-05).
- **Sem ranking nem comparação** entre pessoas (`DESIGN.md` §7, anti-padrões 4 e 14).
- **LGPD**: minimização, sem nome/idade/diagnóstico/e-mail em nenhum contrato; "Apagar meus dados" em 2 passos (`AGENTS.md` §6).
- Campos de data/hora em UTC; durações em minutos de forma consistente.

## Entidades

| Entidade | Campos | Observação |
| --- | --- | --- |
| `Texto` | `id`, `titulo`, `origem`, `conteudoEmBlocos`, `data`, `progressoEmParagrafoPalavra` | `origem` ∈ texto colado, PDF, foto/OCR, texto pronto |
| `Bloco` | `paragrafo`, `resumoPorExtracao`, `pergunta`, `resposta` | 1 bloco = 1 parágrafo, ≤ ~120 palavras (D-11); `resposta` ∈ Entendi / Mais ou menos / Não entendi / Sem resposta |
| `Sessao` | `texto`, `duracaoEscolhida`, `minutosLidos`, `paragrafoPalavraDeParada`, `terminadaOuInterrompida` | `duracaoEscolhida` ∈ 5 / 10 / 15 min |
| `Progresso` | `minutosNaSemana`, `textosTerminados`, `contagemPorResposta` | read model agregado a partir das sessões salvas; não é fonte de verdade |

Nada de nome, idade, diagnóstico ou e-mail em nenhum contrato do MVP.

### Definição de bloco (D-11)

**1 bloco = 1 parágrafo, limitado a ~120 palavras.** Parágrafo maior divide na frase mais próxima do limite, sem cortar frase. Parágrafo menor é 1 bloco. Título e cabeçalho não contam como bloco. Implementação pura em `features/comprehension/domain/block_split.dart`, com testes em `test/features/comprehension/block_split_test.dart`.

### Relacionamentos

- `Texto` 1:N `Bloco` — o conteúdo do texto é a lista ordenada de blocos.
- `Texto` 1:N `Sessao` — cada sessão lê um texto; sair no meio salva a posição.
- `Sessao` N:1 `Bloco` — a sessão para num parágrafo/palavra; a Compreensão acontece ao fim de cada bloco.
- `Progresso` é derivado de `Sessao` + `Bloco` (minutos lidos, textos terminados, contagem por resposta) — não é persistido como fonte de verdade.

### Textos prontos (F-01, MR-03)

~10 textos curtos em pt-BR, de níveis diferentes, em `assets/texts/` — conteúdo de MR-03, não do scaffold; formato a propor pela DEV em MR-03. O diretório existe vazio no scaffold (com `.gitkeep`) porque `pubspec.yaml` o declara como asset.

### Preferências de leitura (MR-01/MR-05)

Duração (5/10/15, padrão 10), fonte (Padrão / Para dislexia), tamanho (A-/A+ com prévia ao vivo), espaçamento (Normal/Largo), voz (liga/desliga + velocidade 0,75×/1×/1,25×/1,5×), modo foco (liga/desliga, padrão desligado). Padrões D-10. "Usar meus ajustes de sempre" só aparece se houver preferência salva.

## Persistência local

- Entidades, contratos, regras e implementação em `domain/`/`data/` dentro de cada feature; `viewmodels/` consome repositórios e expõe estado; `presentation/` apenas renderiza (ADR-0005).
- A biblioteca concreta de persistência (banco local + preferências) é escolhida em MR-01 entre as candidatas de `AGENTS.md` §4 — nenhuma dependência entra sem confirmação explícita do Ruan.
- Testes unitários cobrem a divisão em blocos (D-11), o resumo por extração e o estado dos ViewModels com repositórios falsos.

## Transição futura (fora do MVP)

```text
Local Data
    ↓
Repository
    ↓
Remote Data Source (Firestore, como adaptador)
```

Se o Firebase for adotado depois do MVP (D-05/C-06): sincronização mapeia os contratos locais para o Firestore; o banco local continua fonte de verdade no aparelho. Proposta de coleções (não congelada): `users/{uid}/textos`, `users/{uid}/sessoes`, `users/{uid}/progresso`. Nenhuma URL ou chave é versionada antes da decisão (`docs/ai/firebase.md`).
