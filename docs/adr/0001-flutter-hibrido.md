# ADR-0001: Flutter híbrido

## Status

Accepted

## Date

2026-12-10

## Context

O Meu Ritmo precisa rodar em iOS e Android com 1 código só, mantendo o cuidado de acessibilidade e baixa estimulação já existente em Flutter no Ninho. O MVP precisa de TTS e OCR offline do aparelho (`PRODUCT.md` §11, D-01).

## Decision

**Flutter híbrido**, 1 código iOS + Android (D-01).

## Alternatives Considered

### Nativo Swift + Kotlin

- Prós: acesso direto a cada plataforma.
- Contras: dobro de código e manutenção.
- Rejeitado.

### React Native

- Prós: 1 código.
- Contras: reconstruiria o cuidado de acessibilidade e baixa estimulação já existente em Flutter no Ninho.
- Rejeitado.

### PWA / web primeiro

- Prós: distribuição simples.
- Contras: perde TTS e OCR offline do aparelho.
- Rejeitado.

## Consequences

- Scaffold só Android + iOS no MVP; sem web, linux, macOS ou windows (D-R-02).
- Versões mínimas de iOS/Android a definir no primeiro setup do projeto (MR-01); nenhuma versão é inventada neste ADR.
- Stack: Flutter/Dart, Material 3 com tokens próprios (`DESIGN.md` §3).
