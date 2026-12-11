# ADR-0007: Banco local com sqflite para textos e blocos

## Status

Accepted — decisão técnica de MR-03. Ruan aprovou `sqflite` e `sqflite_common_ffi` no gate humano G-MR03-01.

## Date

2026-12-11

## Context

A Home/Biblioteca (F-01, MR-03) precisa guardar textos importados e os 10 textos prontos, com posição de leitura por bloco/palavra, e retomar de onde a pessoa parou (D-02, D-06, RNF-01). Os dados são estruturados e consultados por origem e por última leitura; preferências simples continuam em `shared_preferences` (MR-01). Nada sai do aparelho (`AGENTS.md` §6). A escolha precisa ser testável sem emulador e não pode enviar texto a servidor.

## Decision

O MVP usa **`sqflite ^2.4.6`** como banco local, atrás do contrato `TextRepository` (`features/library/domain/`) e da implementação `SqfliteTextRepository` (`features/library/data/`). Os ViewModels dependem só do contrato; a apresentação não conhece SQLite.

- **Uma base SQLite por app** (`meu_ritmo.db`), versão de esquema `1`, aberta no primeiro `loadLibrary()` e cacheada apenas em caso de sucesso. Falha de abertura não fica cacheada, para que "Tentar de novo" funcione (T-04).
- **Esquema v1:** `textos` (id, título, origem com `CHECK`, palavras, posição de bloco/palavra, última leitura, criação) e `blocos` (id `textoId#ordem`, FK `ON DELETE CASCADE`, ordem, conteúdo, palavras), com `UNIQUE (texto_id, ordem)` e índice `(origem, criado_em DESC)`; `PRAGMA foreign_keys = ON` na configuração.
- **Semeadura única:** na criação da base, os textos prontos de `assets/texts/prontos.json` entram numa única transação, com `origem = 'pronto'`, blocos já divididos por D-11 e contagem de palavras persistida. O JSON é a fonte do conteúdo; nenhum texto é copiado para `.dart`.
- **Consultas parametrizadas:** os três carregamentos (Meus textos, Textos prontos, Continuar de onde parei) calculam total de blocos e palavras por subconsulta, sem montar SQL com dado do usuário.
- **Testes com `sqflite_common_ffi ^2.4.7`**, apenas em `dev_dependencies`, contra uma base temporária real — nunca empacotado no app.

## Alternatives Considered

### Drift

- Prós: queries tipadas e verificação em tempo de compilação.
- Contras: geração de código e `build_runner` para um esquema de duas tabelas; custo conceitual e de build desproporcional ao MVP.
- Rejeitado nesta fase; pode ser reavaliado se o esquema crescer e a manutenção manual passar a doer.

### Só `shared_preferences`/arquivos JSON

- Prós: nenhuma dependência de banco.
- Contras: sem consulta relacional nem integridade referencial; ordenar por última leitura e agregar blocos viraria lógica manual e frágil; risco de corromper o arquivo inteiro numa escrita.
- Rejeitado.

### Firebase/Firestore como base

- Contras: proibido no MVP (D-05, C-06, T-10); o cache offline do Firestore não substitui banco local e exigiria inicializar o SDK.
- Rejeitado.

## Consequences

- **Exclusão de backup do banco:** no Android, o manifesto desativa backups e as regras do Android 12 ou superior excluem o diretório de bancos das cópias em nuvem e transferências entre aparelhos. No iOS, o app marca o diretório `Documents` (caminho padrão de bancos do plugin) com `isExcludedFromBackup` antes de abrir SQLite. A marcação abrange a base e seus arquivos auxiliares sem alterar o caminho existente. Se a preparação falhar, a Biblioteca oferece “Tentar de novo” sem abrir a base. A Apple descreve essa marcação como [uma orientação ao sistema de backup](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup), cujo comportamento cabe ao iOS.
- **Migrações:** mudar o esquema exige subir `version` e implementar `onUpgrade`; os textos prontos só são semeados na criação, então acrescentar ou corrigir textos depois exige estratégia de atualização (não existe no MVP).
- **Testabilidade:** o repositório real é exercitado nos testes via FFI, sem emulador; o app usa o plugin nativo. O pacote `sqlite3` 3.x empacota o SQLite via build hooks — não foi preciso instalar `libsqlite3` no macOS para os testes.
- **Privacidade:** tudo fica no aparelho; "Apagar meus dados" (MR-09) apaga o banco local e as preferências, em 2 passos. Nenhum dado além do necessário é guardado.
- **Custo:** nenhuma infraestrutura, nenhum servidor, nenhuma conta. `sqflite` é plugin oficial do Flutter, mantido, sem código de rede.
