# ADR-0004: Resumo por extração, sem LLM

## Status

Accepted

## Date

2026-12-10

## Context

Ao fim de cada bloco, a Compreensão leve (F-06) mostra um resumo simples + 1 pergunta, sempre pulável, sem nota (`PRODUCT.md` §5.1, §14 AC-04). O MVP é offline-first, sem envio de texto a servidor (D-02, D-09) e sem custo de servidor de IA (RNF-03).

## Decision

**Resumo por extração, sem IA no MVP** (D-07): 2 a 3 linhas das primeiras frases do bloco. Sem resumo pronto, só a pergunta — nunca um resumo inventado (fallback C-05). O resumo é regra pura em `features/comprehension`, sem rede.

## Alternatives Considered

### Resumo por LLM

- Prós: resumo mais fluente e adaptado.
- Contras: custo, rede, envio de texto a terceiro, alucinação — e contradiz offline-first e D-09.
- Rejeitado.

### Sem resumo, só a pergunta

- Prós: menos código.
- Contras: perde a confirmação do que ficou do bloco, que é o propósito da Compreensão leve.
- Rejeitado: o resumo por extração cumpre o propósito sem os custos do LLM.

## Consequences

- O resumo pode sair truncado (T-03): o fallback C-05 cobre — só a pergunta, sem resumo inventado.
- Nenhum texto do usuário é enviado a servidor no MVP por causa do resumo.
- Resumo por LLM, se um dia entrar, é hipótese futura fora do MVP e volta ao gate humano com base LGPD definida.
