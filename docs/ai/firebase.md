# Firebase — adiado para depois do MVP

Registra o adiamento do Firebase no Meu Ritmo (D-05/C-06). Fonte: `AGENTS.md` §1, §4, §6 e §7 (T-07..T-11), `PRODUCT.md` §11, ADR-0003.

## Decisão

- **Firebase só depois do MVP**, só plano gratuito Spark, só conta opcional/backup/sincronização (Firestore; Firebase Auth opcional; Cloud Storage só se aplicável). Fora do MVP.
- **Nenhum SDK Firebase é inicializado no build do MVP** — nem `firebase_core`, sem Firebase Analytics, sem Crashlytics (T-10, T-11). Nada é enviado ao Firebase no MVP porque o SDK nem é inicializado.
- **Projeto Firebase próprio**, a criar em demanda própria — nunca a conta ou o projeto do Ninho, nunca `project_ref` alheio.
- A persistência offline do Firestore **não** substitui o armazenamento local do MVP: o Firestore guarda cache local e sincroniza quando há rede; o MVP guarda dados num banco local, sem Firebase inicializado. Na fase futura, a sincronização mapeia os contratos locais para o Firestore; o banco local continua fonte de verdade no aparelho e a sincronização é um adaptador, não a base.
- As pastas `src/core/firebase/` e `src/features/sync/` são **futuras** e não existem no MVP.

## O que não existe neste repositório

`firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`, `firebase.json`, `service_account.json` — todos ignorados pelo `.gitignore`. Se qualquer um deles aparecer no repositório antes da demanda futura do Firebase, é falha a corrigir antes do gate.

## Regras para a demanda futura (quando o Firebase chegar)

- **Security Rules — negação por omissão, sempre.** As regras começam em `allow read, write: if false;` e só abrem o necessário: leitura e escrita apenas do próprio uid autenticado (`request.auth.uid == uid`), sem listagem de coleções alheias, sem leitura cruzada, sem escrita sem autenticação. Regras com leitura pública ou escrita sem autenticação são proibidas e são falha bloqueadora em revisão.
- **Validação nas regras, não só no cliente.** Tipos, tamanhos máximos e campos permitidos são validados também nas Security Rules; limitar o tamanho de texto e bloco e rejeitar campos fora do contrato (nome, idade, diagnóstico, e-mail).
- **Autenticação opcional futura, nunca obrigatória para ler.** O método decide-se na demanda futura; não se recomenda conta anónima automática (criaria identidade em nuvem silenciosa para criança sem consentimento explícito). Sem conta, sem sincronização — o app continua todo em local.
- **"Apagar meus dados" passa a ter duas camadas.** No MVP, apaga os dados locais; com sincronização, apaga também a cópia em nuvem (documentos Firestore e ficheiros Storage) — apagar só o local e deixar cópia na nuvem violaria a promessa.
- **Proposta de coleções (não congelada):** `users/{uid}/textos`, `users/{uid}/sessoes`, `users/{uid}/progresso` — um documento por entidade, sempre sob o uid do próprio utilizador, nunca coleção partilhada. O esquema só é congelado na demanda futura que trouxer o Firebase.
- **LGPD e crianças — Firebase como suboperador.** Na demanda futura, registar Firebase operado pela Google, região, retenção e eliminação; criança sempre com mediação de adulto; o app não pede nem infere idade.
- **Ameaças a tratar:** regras mal configuradas a expor dados de outros utilizadores; sincronização em ciclo a gerar leituras e escritas em ciclo e custo; ficheiro malicioso ou gigante enviado ao Storage — validar tipo e tamanho antes do envio e nas Storage Rules.
