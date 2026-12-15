# AGENTS.md — Meu Ritmo

> **Produto:** Meu Ritmo — nome de trabalho, não marca registrada; decisão no gate humano.
> **Demanda:** MEU-RITMO-01
> **Data:** 2026-12-10 (retomada Firebase em 2026-12-10, revisão do Arquiteto Theo — PASS)
> **Estado:** documento de trabalho do MVP — guia quem implementa, revisa e testa; não é código, não é protótipo. FASE 2 incluída: landing page e lançamento gratuito (seção 12).
> **Fontes:** `factory/TASK-BRIEF.md`, `factory/PO-SPEC.md` (Roberta, PO — PASS), `factory/UX-BRIEF.md` (Luna, UX/UI — PASS), `factory/ARCHITECT-PLAN.md` (Theo, Arquiteto — PASS), `factory/ARCHITECT-PLAN-REV-FIREBASE.md` (Theo, revisão Firebase — PASS), `factory/PO-PHASE2-SPEC.md` (Roberta, PO — PASS, correção ronda 1/2), `factory/UX-PHASE2-SPEC.md` (Luna, UX/UI), `factory/ARCHITECT-PHASE2-PLAN.md` (Theo, Arquiteto — PASS), `factory/UX-LANDING-WIREFRAME-SPEC.md` (Luna, UX/UI — PASS).
> **Regra de consistência:** os nomes de telas, funcionalidades, escopo, definição de bloco e modelo de contribuição são idênticos neste arquivo, em `PRODUCT.md` e em `DESIGN.md`. A lista de fora do MVP está em `PRODUCT.md` (§5.4) e neste arquivo (§2), idêntica nos dois; `DESIGN.md` não a repete e remete a `PRODUCT.md` para o escopo. `DESIGN.md` é a fonte canônica dos valores de tokens (cores com hex, tipografia, espaçamento, raio); este arquivo cita nomes de tokens, nunca repete valores. Em caso de divergência, vale `PRODUCT.md` para produto e `DESIGN.md` para design — e a divergência é falha a corrigir antes do gate, não se decide sozinho qual vale.

## 1. Stack congelada (D-01..D-11, do Arquiteto — D-02 e D-05 revisadas para Firebase)

- **D-01 Flutter híbrido**, 1 código iOS + Android. Descartado: nativo Swift + Kotlin (dobro de código e manutenção); React Native (reconstruiria o cuidado de acessibilidade e baixa estimulação já existente em Flutter no Ninho); PWA/web primeiro (perde TTS e OCR offline do aparelho).
- **D-02 Offline-first, armazenamento local.** Descartado: cloud-first/Firebase como base do MVP. O core funciona sem internet após a importação; sem login obrigatório.
- **D-03 TTS do sistema**, em pt-BR, sem servidor de voz. Destaque palavra a palavra é karaokê sincronizado quando o motor do sistema expõe a fronteira de palavra; sem ela, o fallback é avanço por parágrafo, sem travar (AC-02 da PO). Descartado: TTS em nuvem / voz de IA paga (custo, latência, rede, envio de texto a terceiro).
- **D-04 Importação** de texto colado, PDF e foto com OCR básico on-device. Descartado: OCR em nuvem (envia foto a terceiro, custa, exige rede, amplia a superfície de LGPD); OCR "perfeito" (não existe no MVP).
- **D-05 Firebase só depois do MVP**, só plano gratuito Spark, só conta opcional/backup/sincronização (Firestore; Firebase Auth opcional; Cloud Storage só se aplicável). Fora do MVP. Substituição 1-para-1 da decisão anterior em função e momento — muda só o fornecedor e o nome do plano gratuito. O Ruan decidiu "usar Firebase para armazenamento de dados"; não decidiu trazer o Firebase para dentro do MVP, nem mudar offline-first, login ou escopo. Nenhum limite ou preço do plano Spark é afirmado neste arquivo.
- **D-06 Sem login obrigatório**, sem cadastro e sem coleta obrigatória antes da primeira leitura. Onboarding em 3 passos curtos, pulável em qualquer passo, só na primeira abertura, sem idade, diagnóstico ou e-mail e sem tutorial obrigatório (G-NI-01; reescrita na issue #19). **Exceção estreita aprovada pelo Ruan em 2026-12-12 (protótipo v2, "Pode implementar nessa branch"):** o único dado opcional antes da primeira leitura é o nome/apelido da saudação, no passo 3 de 3 adaptado, com "Prefiro não dizer" sempre visível, vazio entrando sem nome e sem pergunta repetida; só neste aparelho, sem conta, sem envio, sem analytics, fora de relatório, de backup do sistema e de sincronização futura. Editar/apagar em Progresso/Relatório fica pendente da MR-09, sem tela nova nem caminho temporário, porque o Ruan mandou implementar já nesta branch.
- **D-07 Resumo por extração, sem IA no MVP** (2 a 3 linhas das primeiras frases do bloco; sem resumo pronto, só a pergunta, sem inventar texto). Descartado: resumo por LLM (custo, rede, envio a terceiro, alucinação).
- **D-08 Sem pagamento/assinatura no MVP.** Contribuição voluntária fora do app (Pix/Apoia.se, valor livre, pagamento único, sem SDK, sem paywall, sem desbloqueio). Descartado: in-app purchase / assinatura; "Apoiar" com selo ou desbloqueio (proibido — anti-padrão 5 de `DESIGN.md`).
- **D-09 Sem ads, sem venda de dados, sem analytics de terceiros no MVP.** Sem SDK de ads/analytics. Estende-se ao Firebase: sem Firebase Analytics e sem Crashlytics no MVP (ver seção 6).
- **D-10 Padrões:** 5/10/15 min (padrão 10), fonte Padrão, voz ligada, modo foco desligado. Qualquer mudança de padrão vai ao gate humano.
- **D-11 Bloco:** 1 bloco = 1 parágrafo, limitado a ~120 palavras; parágrafo maior divide na frase mais próxima do limite, sem cortar frase; parágrafo menor é 1 bloco; título e cabeçalho não contam como bloco. Mesma definição em `PRODUCT.md` (§5.2) e em `DESIGN.md` (§2.1).

**Firebase não é dependência do MVP.** Nem `firebase_core` deve ser inicializado no build do MVP — inicializar sem uso é caminho para telemetria acidental. Nada é enviado ao Firebase no MVP porque o SDK nem é inicializado (garantia arquitetural, ver seção 6). A persistência offline do Firestore NÃO substitui o armazenamento local do MVP: o Firestore guarda cache local e sincroniza quando há rede; o MVP guarda dados num banco local, sem Firebase inicializado. Na fase futura, a sincronização mapeia os contratos locais para o Firestore; o banco local continua fonte de verdade no aparelho e a sincronização é um adaptador, não a base.

**Alinhamento com o Ninho (padrão, não código inspecionado):** mesmo stack Flutter/Dart/Firebase e plugins FlutterFire, mesma separação por funcionalidade e MVVM, mesmo padrão de dados por utilizador e regras com negação por omissão, mesma disciplina de LGPD e baixa estimulação. Não se reaproveita automaticamente: esquema de coleções, regras concretas e conta/projeto Firebase do Ninho — o Meu Ritmo precisa do seu próprio projeto Firebase, a criar em demanda própria.

## 2. Nomes fixos, escopo e modelo — idênticos aos outros dois arquivos; a lista de fora do MVP está aqui e em `PRODUCT.md` §5.4, idêntica nos dois (`DESIGN.md` não a repete)

Telas, mesma grafia nos 3 arquivos: `Home/Biblioteca`, `Importar`, `Configurar Leitura`, `Sessão`, `Compreensão`, `Pausa`, `Progresso/Relatório`, `Apoie`, mais `Onboarding` (3 passos curtos, pulável em qualquer passo, só na primeira abertura — G-NI-01). A `Splash` é abertura transitória fora da jornada e da lista de telas fixas (G-NI-08), não uma tela fixa. Não há tela de login no MVP, não há navegação inferior/abas (G-NI-02) e não há tela de visão geral do texto (G-NI-07).

Jornada: **Home/Biblioteca → Importar → Configurar Leitura → Sessão → Compreensão → Pausa → Progresso/Relatório → Apoie**

Funcionalidades (F-01..F-09, com a regra mínima em `PRODUCT.md` §5.1): F-01 Biblioteca (textos importados + 10 textos prontos + busca local por título só no aparelho, sem histórico/sugestões/rede, e prateleiras/chips por situação Continuar lendo / Meus textos / Textos prontos, sem categorias temáticas — G-NI-03/G-NI-04), F-02 Importação, F-03 Leitor adaptativo, F-04 Modo foco, F-05 Sessão de foco, F-06 Compreensão leve, F-07 Progresso sem culpa (inclui o progresso absoluto em trechos concluídos/total + %, sem restante/meta — G-PA-01..10), F-08 Apoie o projeto, F-09 Offline-first.

Fora do MVP — explícito, idêntico a `PRODUCT.md` §5.4 (os dois; `DESIGN.md` não repete a lista e remete a `PRODUCT.md` para o escopo): login obrigatório; sincronização em nuvem; conta para escolas; IA de resumo (resumo por LLM); flashcards avançados; assinatura, mensalidade, paywall; anúncios; venda de dados; jogos de alfabetização (Ideia 3); rotina visual completa de manhã/noite (só a pausa guiada da sessão entra); notificação ou lembrete com cobrança; badge vermelho; ranking; validação clínica; qualquer promessa de eficácia, diagnóstico ou tratamento; Firebase como base do MVP (só depois do MVP, só plano gratuito Spark, só conta opcional/backup/sincronização — ver D-05); capítulos detectados/inferidos do texto importado e navegação por capítulo (a unidade do MVP é o trecho, D-11 — G-PA-01/G-PA-06); progresso em páginas; meta diária/semanal de trechos; estimativa de trechos por sessão; total somado de trechos da semana no Progresso/Relatório (G-PA-05).

Modelo: core totalmente gratuito, sem mensalidade, sem assinatura, sem paywall, sem anúncio, sem venda de dados. Contribuição voluntária única, valor livre, fora do app (Pix/Apoia.se), sem bloquear função e sem desbloquear nada. Frase do app: "Apoiar é opcional. Nada muda no app se você não apoiar." Monetização futura só como hipótese H-05 (PRO opcional, B2B para escolas/clínicas, contribuição recorrente voluntária), sem preço definido, fora do MVP.

**Decisões da nova interface (G-NI-01..09, issue #19 — registrar nos documentos antes de implementar, G-NI-09):** Onboarding em 3 passos puláveis sem cadastro nem coleta obrigatória, com a exceção estreita do nome opcional local de D-06 (G-NI-01); sem navegação inferior (G-NI-02); busca local por título sem histórico/sugestões/rede (G-NI-03); prateleiras/chips por situação, sem categorias temáticas (G-NI-04); ilustrações calmas simples desenhadas com tokens, sem asset/dependência nova sem gate do Ruan (G-NI-05); cartões com painel calmo `surface-2`, sem capa comercial nem cor por texto (G-NI-06); sem tela de visão geral do texto (G-NI-07); Splash só como abertura transitória registrada (G-NI-08). Tokens novos só em `DESIGN.md` §3 e `src/core/design/` — este arquivo cita nomes, nunca valores.

**Progresso absoluto em trechos (G-PA-01..10, aprovado pelo Ruan em 2026-12-12, protótipo PDF v3 — semântica em `PRODUCT.md` §5.2, desenho em `DESIGN.md` §4.2):** unidade é o trecho (D-11), nunca "capítulo"; concluídos/total antes da porcentagem, sem zero à esquerda, singular/plural e milhar pt-BR; % = concluídos/total arredondada e travada em 1–99% durante a leitura, 100% só no terminado (frase sem %), 0% nunca exibido; barra na fração exata com mínimo visível; posição ("Trecho N de Y") só na Sessão futura; nunca restante de trechos nem meta. Estados: não iniciado, aberto sem concluído, em andamento, terminado — por texto, não por prateleira. Nesta branch (#19) só Home/Biblioteca existente + domínio/persistência (objeto de progresso único, formatador pt-BR visual/semântico e marca d'água `maior_posicao_bloco` com migração v1→v2); Configurar Leitura, Sessão, Pausa/fim, Progresso/Relatório (por texto, sem agregado semanal) e prévia de Importar ficam como pendências registradas das suas MRs, sem implementação aqui. Contrato de escrita da posição: avançar/sair do trecho atualiza posição e marca d'água (`max`); voltar só posição; a marca nunca diminui e reler terminado não apaga o terminado.

Requisitos não funcionais (RNF-01..RNF-07, de `PRODUCT.md` §5.5): RNF-01 offline-first; RNF-02 TTS do sistema, sem custo de servidor de voz no MVP; RNF-03 infraestrutura do MVP ~R$ 0; RNF-04 sem ads, sem venda de dados; RNF-05 LGPD desde o início, atenção redobrada a dados de criança; RNF-06 baixa estimulação; RNF-07 pt-BR em toda a interface.

## 3. Arquitetura de referência (não é código)

**Padrão:** separação por funcionalidade (feature-first), com separação apresentação / domínio / dados dentro de cada funcionalidade, na linha do MVVM já usado no Ninho. A apresentação não conhece armazenamento nem TTS diretamente; um ViewModel por tela coordena o caso de uso.

**Estrutura de pastas proposta:**

```
lib/
  main.dart
  src/
    core/
      design/        # tokens de DESIGN.md (cores, tipografia, espaçamento) — única fonte no código
      storage/       # acesso ao banco local e a preferências
      text/          # contagem de palavras e estimativa de tempo de leitura
      tts/           # adaptador do TTS do sistema
      platform/      # reduced motion, fonte do sistema, partilha (share)
      firebase/      # FUTURO, só na demanda futura: inicialização e adaptadores Firebase
    features/
      library/       # Home/Biblioteca — F-01
      import/        # Importar — F-02 (texto, PDF, foto/OCR)
      reader/        # Sessão + Configurar Leitura — F-03, F-04 (destaque, modo foco)
      focus/         # Sessão de foco — F-05 (timer visual, pausa)
      comprehension/ # Compreensão — F-06 (resumo por extração, 1 pergunta)
      progress/      # Progresso/Relatório — F-07 (minutos, textos, apagar dados)
      support/       # Apoie — F-08 (links externos Pix/Apoia.se)
      settings/      # preferências de leitura salvas (fonte, tamanho, espaçamento, voz, modo foco)
      sync/          # FUTURO, só na demanda futura: mapeamento dos contratos locais para o Firestore
```

A pasta `src/core/firebase/` e a funcionalidade `src/features/sync/` são futuras e não existem no MVP. A estrutura do MVP não muda por causa delas.

**`src/app/` — exceção documentada (D-R-07, confirmada no PLAN de MR-01; ADR-0006):** bootstrap (`main.dart` + `app.dart`), tema (`theme/app_theme.dart` — ThemeData a partir dos tokens, sem valor literal), rotas e a tela Onboarding + seu ViewModel. Não vive ali regra de domínio, acesso a armazenamento ou TTS direto, contrato de dados ou lógica de feature — se um arquivo de `src/app/` começar a conhecer regra de negócio, ele pertence a uma feature e a revisão o move.

**Onde vive cada coisa:**

- Leitor e TTS em `features/reader` + `core/tts` — o adaptador isola o motor do sistema; a tela nunca chama o motor diretamente.
- Timer em `features/focus` — fonte única de tempo da sessão; a barra visual só reflete esse estado, sem animação própria.
- Compreensão em `features/comprehension` — resumo por extração puro, sem rede; pergunta e resposta "Entendi / Mais ou menos / Não entendi / Sem resposta".
- Progresso em `features/progress` — agrega minutos e textos a partir das sessões salvas; o relatório é gerado localmente e só partilhado por toque explícito. O objeto de progresso em trechos (total, concluídos, posição, estado, %, fração) e o formatador pt-BR vivem no domínio da biblioteca e são a fonte única que Home e as telas futuras consomem — nenhuma tela recalcula a própria fórmula.
- Importação e OCR em `features/import` — validação de tipo e tamanho do arquivo antes de processar; OCR on-device; erro de OCR ou PDF é mensagem de Importar, não crash.
- Apoie em `features/support` — só abre link externo; nenhuma lógica de pagamento dentro do app.
- Sincronização futura em `features/sync` + `core/firebase` — mapeia os contratos locais para o Firestore; é adaptador, não base (ver seção 1).

**Contratos de dados mínimos (sem código):** `Texto` (id, título, origem, conteúdo em blocos, data, posição em parágrafo/palavra, marca d'água de trechos concluídos e última leitura — da marca derivam concluídos/total, estado e %; ver G-PA-01..10 acima); `Bloco` (parágrafo, ≤ ~120 palavras, resumo por extração, pergunta, resposta ou "sem resposta"); `Sessão` (texto, início, duração escolhida 5/10/15, extensões de 5 min, segundos lidos em primeiro plano — minutos derivados da soma, nunca arredondados para cima por sessão —, trecho/palavra de parada, desfecho terminada pelo tempo, terminada pelo texto ou interrompida; aberta = desfecho nulo, recuperada como interrompida na abertura seguinte; tabela `sessoes` do esquema v3, ADR-0009); `Progresso` (minutos na semana, textos terminados, contagem por resposta e, na MR-09, progresso absoluto por texto em andamento — sem total somado de trechos da semana); `Nome da saudação` (nome/apelido opcional, ≤ 30 caracteres percebidos, só local na chave `greeting_name_v1` de `shared_preferences`, ausência = sem nome) — **excluído do relatório compartilhado e da sincronização futura** (a lista de exclusão do contrato de sincronização nomeia o nome explicitamente; só entra com nova decisão de gate). Nada de idade, diagnóstico ou e-mail em nenhum contrato do MVP.

**Gestão de estado — decisão MR-01 (D-MR01-01, Theo — PLAN MR-01; a confirmar no gate humano G-MR01-03): nenhuma biblioteca externa de estado. `ChangeNotifier` + `ListenableBuilder`, ambos do SDK Flutter, com um ViewModel por tela — o mesmo padrão do Ninho.** Avaliação nos 5 critérios: (a) documentação — API do próprio SDK, documentada em `api.flutter.dev` e no guia oficial de arquitetura (o app de exemplo Compass usa ViewModels `extends ChangeNotifier`); (b) manutenção ativa — código do SDK, mantido pela equipe do Flutter a cada release stable; (c) compatibilidade com o canal stable — por construção, sem versão a pinar; (d) testabilidade do ViewModel sem a UI — classe Dart comum, testada com repositórios falsos (`test/app/onboarding_view_model_test.dart`); (e) adequação à evolução futura — cada feature ganha seu ViewModel; a sincronização futura vive em `features/sync/` + `core/firebase/` como adaptador sobre os repositórios e não depende de como a UI observa o estado. Alternativas descartadas para este MVP: `provider` ^6.1.5+1 (não acrescenta nada ao que o SDK já dá; última publicação 19/08/2025) — rota de fuga se o wiring justificar DI declarativa; `flutter_riverpod` ^3.5.0 (custo conceitual desproporcional ao MVP) — rota de fuga se o estado assíncrono composto justificar; `flutter_bloc` ^9.1.2 (boilerplate de eventos/estados por tela) — adoção só numa feature se auditoria de eventos justificar. Prova mínima de uso: `OnboardingViewModel` (`lib/src/app/onboarding_view_model.dart`), testado sem UI. Disciplina de performance: `ListenableBuilder` estreito + `child:` para o filho imutável; nenhum `setState()` no alto da árvore para o que um `ListenableBuilder` localizado resolve; nenhum trabalho pesado em `build()`; `const` onde for legal.

**Proposta de coleções Firestore — proposta para demanda futura, NÃO congelada:** `users/{uid}/textos`, `users/{uid}/sessoes`, `users/{uid}/progresso` — um documento por entidade, sempre sob o uid do próprio utilizador, nunca coleção partilhada. O esquema de coleções só é congelado na demanda futura que trouxer o Firebase; este arquivo não o congela.

**Desempenho e compatibilidade:** destaque de palavra muda de fundo 1 vez por palavra, sem transição de cor; barra de tempo muda por salto discreto quando reduced motion está ligado; sem animação, som ou vibração automática; respeitar a fonte do sistema até 200% sem cortar texto. Plataformas: iOS e Android — **versões mínimas definidas no setup (MR-01, D-MR01-02; a confirmar no gate humano G-MR01-02): iOS 15.0 e Android API 24 (Android 7.0).** São os pisos do Flutter 3.50 stable, não uma escolha de produto: o SDK canônico (`FlutterExtension.kt`) traz `minSdkVersion = 24` e o template traz `IPHONEOS_DEPLOYMENT_TARGET = 15.0`; a documentação oficial (`docs.flutter.dev/reference/supported-platforms`, Flutter 3.50, atualizada em 2026-11-11) dá Android suportado 24–37 e iOS suportado 15–27 — abaixo disso o Flutter 3.50 não suporta a plataforma. Piso abaixo não existe no stable corrente sem trocar de SDK; piso acima excluiria aparelhos sem necessidade (nenhuma dependência do MVP exige acima do piso). Onde o piso é imposto: Android — `android/app/build.gradle.kts`, `minSdk = flutter.minSdkVersion` (= 24), `targetSdk = flutter.targetSdkVersion` e `compileSdk = flutter.compileSdkVersion` (= 36); iOS — `ios/Runner.xcodeproj/project.pbxproj`, `IPHONEOS_DEPLOYMENT_TARGET = 15.0` nas 3 configurações (Debug, Release, Profile). Impacto no público: aparelhos com Android 6.0 ou anterior e iPhones com iOS 14 ou anterior não instalam o app (Android 7.0 é de 2016; iOS 15 cobre iPhones a partir do 6s, de 2015). Nenhum dado de mercado é alegado aqui. **Identificador do app (MR-01, D-MR01-03; a decidir no gate humano G-MR01-01): `--org com.ruanvalente` → `com.ruanvalente.meuRitmo`** (applicationId Android e bundle id iOS, o mesmo valor nas duas plataformas). Divergência do PLAN: o PLAN propunha `com.ruanvalente.meu_ritmo`, mas o `_` é inválido em bundle id iOS — o template do Flutter já gera `com.ruanvalente.meuRitmo`, e o Android foi alinhado a esse valor (namespace, applicationId e pacote Kotlin); `com.example.*` não existe em nenhum arquivo gerado.

## 4. Dependências — só candidatas, nenhuma afirmada como testada

Critério geral para qualquer dependência nova (regra do Ruan, 2026-12-05): bem documentada, ativamente mantida, adequada à evolução futura — e, sendo dependência nova, a escolha vai ao gate humano para confirmação explícita. Nenhuma dependência que envie texto, foto ou comportamento de leitura a servidor pode entrar no MVP.

| Necessidade | Candidatos a avaliar na implementação | Critério que decide |
|---|---|---|
| TTS do sistema — MVP | Adaptador de TTS do sistema (plugin de TTS) | Expõe fronteira de palavra quando o motor permite; sem rede; sem custo |
| Extração de texto de PDF — MVP | Extrator de texto de PDF | Ordem correta em 1 coluna; falha limpa em PDF só-imagem ou corrompido |
| OCR on-device — MVP | Reconhecimento de texto on-device (ex.: ML Kit on-device) | Roda no aparelho, sem envio a nuvem; licença e manutenção ativas |
| Armazenamento local — MVP | Banco local `sqflite` (adotado em MR-03, ADR-0007) + preferências `shared_preferences` (MR-01) | Dados estruturados de textos/sessões vs preferências simples; sem rede |
| Abrir link externo (Apoie) — MVP | Abridor de URL do sistema | Abre Pix/Apoia.se no navegador; fallback com chave Pix visível se falhar |
| Partilhar relatório — MVP | Partilha do sistema | Só por toque explícito; nada enviado sozinho |
| Armazenamento em nuvem — só depois do MVP | Cloud Firestore, via FlutterFire (`cloud_firestore` + `firebase_core`) | Documentos por utilizador, persistência offline nativa, Security Rules por utilizador, manutenção oficial |
| Autenticação — só depois do MVP, só se houver conta | Firebase Auth, via FlutterFire (`firebase_auth`) | Método a decidir em demanda própria (nunca obrigatório para ler); sem conta anónima automática silenciosa no MVP |
| Ficheiros — só depois do MVP, só se aplicável | Cloud Storage, via FlutterFire (`firebase_storage`) | Só se PDFs/fotos precisarem de backup; Storage Rules por utilizador; nunca no MVP |

Precisões: (1) nenhuma dependência Firebase entra no MVP — nem `firebase_core` deve ser inicializado no build do MVP; (2) o método de autenticação é "a decidir em demanda própria" — não se recomenda conta anónima automática, porque criaria identidade em nuvem silenciosa para criança sem consentimento explícito; (3) sem conta, sem sincronização — o app continua todo em local.

**Licenças de fonte (T-05):** verificadas em 2026-12-10 (MR-01, AC-07) nas fontes oficiais; o resultado está registrado abaixo e em `DESIGN.md` §3.3. Nenhuma fonte é distribuída sem licença verificada e sem cumprir as condições da licença.

**Verificação feita em 2026-12-10 (MR-01, AC-07):**

| Fonte | Licença | Verificado em | Conclusão |
|---|---|---|---|
| Atkinson Hyperlegible | SIL Open Font License 1.1 | `OFL.txt` no repositório oficial `github.com/googlefonts/atkinson-hyperlegible` (branch main; licença detetada OFL-1.1; copyright 2020 Braille Institute of America, Inc.) | Distribuição permitida nas condições da OFL 1.1 |
| OpenDyslexic | SIL Open Font License 1.1 | `OFL.txt` no repositório oficial `github.com/antijingoist/opendyslexic` (arquivado em 11/08/2025; licença detetada OFL-1.1; copyright © 2019-07-29 Abbie Gonzalez; Reserved Font Name "OpenDyslexic"); repositório atual em `forge.hackers.town/antijingoist/opendyslexic` ("recreated in SIL-OFL") | Distribuição permitida nas condições da OFL 1.1 |

Condições da OFL 1.1 que afetam a distribuição: a fonte pode ser usada, estudada, modificada e redistribuída (inclusive em app comercial), desde que não seja vendida sozinha, que o aviso de copyright e o texto da licença acompanhem os arquivos distribuídos, e que uma versão modificada da OpenDyslexic não use o Reserved Font Name "OpenDyslexic". Na MR-05 as fontes passaram a ser distribuídas no app (Regular e Bold de cada família, sem modificação nem subset, em `assets/fonts/`, com aviso de copyright e texto da OFL 1.1 em `assets/licenses/fonts/`); na página, o empacotamento é da MR-12.

**Avaliação de dependências do MVP — registo datado de MR-01 (2026-12-10), a revalidar na MR que a usará (H-MR01-05):** só entra no `pubspec.yaml` o que o setup usa de fato. Entrou nesta MR: `shared_preferences ^2.5.6` (lock 2.5.6; plugin oficial do Flutter; único uso: persistir a flag `onboarding_seen_v1` do Onboarding) — **dependência nova, pendente de confirmação explícita do Ruan no gate (G-MR01-04)**. `material_ui ^1.11.1` (lock 1.13.0) já estava no scaffold e já confirmada pelo Ruan no gate da MEU-RITMO-02 — não é dependência nova. Avaliadas por `flutter pub add --dry-run` com o SDK canônico (resolvem sob `sdk: ^3.14.0`; piso de plataforma de cada uma não verificado aqui — a revalidar na MR que a usará) e **não** adicionadas ao `pubspec.yaml`: TTS do sistema — `flutter_tts` 4.2.5 (MR-05); extração de texto de PDF — `syncfusion_flutter_pdf` 35.2.17 (MR-04; licença comercial a verificar na MR-04, nada afirmado aqui); OCR on-device — `google_mlkit_text_recognition` 1.0.3 (MR-04); banco local — `drift` 2.36.0 e `sqflite` 2.4.6 (MR-03); abridor de URL — `url_launcher` 6.3.3 (MR-10); partilha do sistema — `share_plus` 13.3.1 (MR-09). Nenhum Firebase em nenhuma hipótese no MVP.

**Avaliação de dependências — registo datado de MR-03 (2026-12-11, issue #3):** entrou no `pubspec.yaml` `sqflite ^2.4.6` (lock 2.4.6; plugin oficial do Flutter; banco local de textos e blocos, ADR-0007) — **dependência aprovada explicitamente pelo Ruan no gate G-MR03-01**. Entrou em `dev_dependencies` `sqflite_common_ffi ^2.4.7` (lock 2.4.7), **só para testes** contra SQLite real, nunca empacotado no app, também aprovada no gate G-MR03-01. `drift` não foi adotado — geração de código e `build_runner` desproporcionais ao esquema de duas tabelas (ADR-0007). Nenhum Firebase, analytics ou dependência de rede. `path_provider` não entrou: o banco usa o caminho padrão do plugin.

**Avaliação de dependências do leitor — MR-05 (2026-12-12, issue #5):** Ruan aprovou explicitamente no gate G-MR05-02 adicionar `flutter_tts: ^4.2.5` (MIT, lock 4.2.5) atrás do adaptador em `core/tts`, com voz somente local pt-BR já instalada no aparelho, sem permissão de internet nova e sem download de voz pelo app — ciente de que o motor de voz é do sistema e de que, sem voz local pt-BR ou sem fronteira de palavra, valem os fallbacks de leitura visual/por trecho. O plugin não declara permissão nem dependência de rede/analytics; a seleção de voz rejeita voz de rede (`network_required`) e voz não instalada. No Android, a única declaração nova é a `<queries>` de visibilidade do serviço de TTS. Fontes Atkinson Hyperlegible e OpenDyslexic (Regular e Bold, OFL 1.1) empacotadas na mesma MR (gate G-MR05-03), sem modificação. Nenhum Firebase, analytics ou dependência de rede. Ver ADR-0008.

**Avaliação de dependências de Importar — MR-04 (2026-12-11, issue #4):** Ruan aprovou explicitamente `pdfrx ^3.7.0` (PDFium local, Chromium 8125), `image_picker ^1.2.4` (câmera do sistema) e Tesseract4Android 4.9.0 com modelo português tessdata_fast 4.1.0. No iOS, o OCR usa Vision, do sistema. O seletor de PDF usa APIs do sistema com leitura limitada em ambas as plataformas. A extração usa somente bytes locais e os arquivos originais ficam fora do banco. ML Kit foi descartado por enviar métricas de utilização. As licenças nativas são empacotadas em `assets/licenses/pdfium/`, `android/app/src/main/assets/licenses/tesseract/` e `android/app/src/main/assets/tessdata/`. A aprovação das dependências não substitui o gate do diff.

## 5. Convenções de código — a qualidade é gate, não preferência

Regras da factory (ver `factory/SKILL.md` — seção "Code quality"), válidas para cada linha que a factory escrever:

- **Sem comentário desnecessário.** O código explica-se por nomes e estrutura. Comentar só o que o código não consegue dizer: o porquê de uma decisão não óbvia, um contrato ou uma armadilha. Nunca comentar o óbvio, nunca deixar código comentado.
- **Sem `try/catch` como fluxo de controle nem para silenciar erros.** Capturar só na fronteira onde existe uma recuperação definida (retry, fallback, erro visível ao usuário). Nunca catch vazio, nunca capturar e ignorar, nunca capturar para esconder um bug que deve ser corrigido.
- **Funções pequenas, componentes pequenos, uma responsabilidade.** Uma função faz uma coisa; quando cresce, extrair. Um componente/widget faz uma coisa; quando cresce, dividir. Preferir retorno antecipado a aninhamento profundo; manter a complexidade ciclomática baixa. Nada de função gigante nem componente de centenas de linhas com complexidade evitável.
- **Sem duplicação.** Reutilizar os padrões, helpers e componentes do projeto em vez de copiar e colar lógica; extrair um helper partilhado quando a mesma lógica aparece duas vezes.
- **Boas práticas do stack.** Seguir linter e formatador do projeto, convenções de nome e arquitetura (MVVM, na linha do Ninho); sem código morto, sem import não usado, sem número mágico sem constante nomeada onde o valor importa.

**Usabilidade, performance e dependências (regra do Ruan, 2026-12-05):** priorizar sempre a usabilidade e a performance do app. Quando uma biblioteca for necessária, escolher uma com boa documentação, mantida ativamente e adequada à evolução futura — e levar a escolha ao gate humano quando for dependência nova (confirmação explícita do Ruan). Dependência mal documentada, sem manutenção ou hostil à performance é achado numerado como qualquer outro.

**Design no código:** os tokens de `DESIGN.md` são a única fonte no código (`src/core/design/`). Nunca repetir valor de cor, tamanho ou espaçamento fora dessa pasta. Nunca usar no código os anti-padrões 1 a 15 de `DESIGN.md` §7 — qualquer um deles no código ou no protótipo reprova em QA de design.

## 6. Segurança e privacidade (LGPD / crianças)

Os itens 1 a 9 abaixo são os itens 1 a 9 do §5 do plano original do Arquiteto; o item 10 original foi substituído pela seção Firebase desta seção, conforme a revisão do Arquiteto.

1. **Dados mínimos.** No MVP, o app guarda só o necessário para ler e retomar — textos importados, posição de leitura, minutos e respostas de compreensão — e, só se a pessoa informar, o nome/apelido opcional da saudação (D-06), guardado só no aparelho e usado só na saudação da Home. Não guarda idade, diagnóstico, e-mail, localização ou contato.
2. **Local-first.** Tudo fica no aparelho. Nada é enviado a servidor no MVP. Não há conta, não há sincronização, não há backup em nuvem no MVP. O nome da saudação também fica fora do backup/transferência automático do sistema operacional (Android: `allowBackup=false` + exclusão do domínio `sharedpref` nas regras de extração; iOS: diretório de preferências marcado `isExcludedFromBackup`) — a frase "Fica só neste aparelho, sem conta e sem envio." precisa ser literalmente verdadeira (A-NS-01). Fail-closed: se a exclusão não for confirmada ao gravar ou ao arrancar, o nome não fica guardado nem é exibido nessa sessão e o app tenta remover/esvaziar o conteúdo; se a remoção também não confirmar, o conteúdo pode permanecer guardado sem exclusão confirmada até o arranque seguinte tentar de novo — sem fingir que apagou e sem bloquear a entrada.
3. **Nada obrigatório antes da primeira leitura.** O onboarding só convida ao nome/apelido opcional local (D-06), depois de explicar o app; nenhuma permissão é pedida antes de ser necessária (câmara só ao fotografar a página; microfone nunca). Quem abre o app neste aparelho vê o nome na Home — aparelho compartilhado é realidade do público.
4. **Sem ads, sem venda de dados, sem analytics de terceiros (D-09).** Sem rastreador de comportamento de leitura. Sem Firebase Analytics e sem Crashlytics no MVP.
5. **Relatório só por toque explícito.** "Compartilhar relatório simples" abre a partilha do sistema; nada é enviado sozinho, por e-mail ou por conta (C-04). O nome da saudação não vai no relatório.
6. **"Apagar meus dados".** Visível em Progresso/Relatório, confirmação em 2 passos com o texto do que será apagado, apaga os dados locais (UX-20) — incluindo o nome da saudação, dito explicitamente na confirmação. Editar/apagar só o nome (seção "Como posso te chamar") é pendência registrada da MR-09 (A-NS-02: falha ao salvar/apagar pede frase calma e honesta, confirmação só após escrita confirmada); até lá não há tela nova nem caminho temporário, por decisão do Ruan em 2026-12-12 de implementar já nesta branch.
7. **Sem linguagem clínica.** Nunca "seu TDAH", "déficit", "sintoma", "tratamento", "terapia", "paciente" (anti-padrão 10 de `DESIGN.md`). Usar "sua leitura", "seu ritmo", "seu foco". Nenhum dado clínico é inferido ou exibido (AC-05 da PO).
8. **Crianças.** A criança usa sempre com mediação de adulto (US-01); o app não pede nem infere idade; o relatório do acompanhante não expõe mais do que minutos, textos e contagem por resposta.
9. **Ameaças a tratar na implementação:** arquivo PDF ou foto malicioso ou gigante — validar tipo e tamanho antes de processar e falhar com mensagem clara; link externo (Pix/Apoia.se) — abrir só no navegador do sistema, nunca em webview dentro do app com acesso a dados locais; partilha do relatório — o conteúdo partilhado é só o relatório simples, nunca o texto integral importado; texto colado — sem execução, só texto.

**Firebase — só na demanda futura (substitui o item 10 do §5 do plano original):**

- **Firebase não inicializado no MVP.** Nada é enviado ao Firebase no MVP porque o SDK nem é inicializado. Sem `firebase_core`, sem Firebase Analytics, sem Crashlytics no MVP (ver seção 1).
- **Security Rules — negação por omissão, sempre.** As regras começam em `allow read, write: if false;` e só abrem o necessário: leitura e escrita apenas do próprio uid autenticado (`request.auth.uid == uid`), sem listagem de coleções alheias, sem leitura cruzada, sem escrita sem autenticação. Regras com leitura pública ou escrita sem autenticação são proibidas e são falha bloqueadora em revisão.
- **Validação nas regras, não só no cliente.** Tipos, tamanhos máximos e campos permitidos são validados também nas Security Rules; limitar o tamanho de texto e bloco e rejeitar campos fora do contrato (nome da saudação — excluído da sincronização, ver contrato acima —, idade, diagnóstico, e-mail).
- **Autenticação opcional futura, nunca obrigatória para ler.** O método decide-se na demanda futura; não se recomenda conta anónima automática (criaria identidade em nuvem silenciosa para criança sem consentimento explícito). Sem conta, sem sincronização — o app continua todo em local.
- **O que NÃO pode ir para a nuvem no MVP: tudo.** Textos, posição, minutos e respostas ficam no aparelho; na fase futura, só o que o utilizador com conta optar por sincronizar, só dados dos contratos mínimos.
- **"Apagar meus dados" passa a ter duas camadas na fase futura.** No MVP, apaga os dados locais (UX-20); com sincronização, apaga também a cópia em nuvem (documentos Firestore e ficheiros Storage) — apagar só o local e deixar cópia na nuvem violaria a promessa.
- **LGPD e crianças — Firebase como suboperador.** Na demanda futura, registar Firebase operado pela Google, região, retenção e eliminação; criança sempre com mediação de adulto (US-01); o app não pede nem infere idade; o relatório não expõe mais que minutos, textos e contagem por resposta. Nada disto é preciso no MVP, porque nada sai do aparelho.
- **Ameaças novas do Firebase:** regras mal configuradas a expor dados de outros utilizadores; sincronização em ciclo a gerar leituras e escritas em ciclo e custo; ficheiro malicioso ou gigante enviado ao Storage — validar tipo e tamanho antes do envio e nas Storage Rules; link externo continua só no navegador do sistema.
- **Projeto Firebase próprio.** O Meu Ritmo precisa do seu próprio projeto Firebase, a criar em demanda própria — não se usa a conta ou o projeto do Ninho.

## 7. Riscos técnicos (T-01..T-11)

- **T-01 TTS sem fronteira de palavra.** Nem todo motor ou voz expõe onde está cada palavra; o destaque pode degradar para avanço por parágrafo. Mitigação: fallback definido em D-03; exigir o fallback, não o destaque perfeito.
- **T-02 PDF de 2 colunas e OCR com pouca luz ou página torta.** Ordem errada ou texto ilegível (C-02, R-UX-03). Mitigação: mensagem honesta e alternativa de foto ou colar texto; nunca prometer ordem certa.
- **T-03 Resumo por extração truncado.** As primeiras frases podem cortar o sentido (R-UX-04). Mitigação: fallback C-05 — só a pergunta, sem resumo inventado.
- **T-04 Falha do armazenamento local.** A biblioteca não abre. Mitigação: estado de erro com mensagem clara e "Tentar de novo", sem perda silenciosa.
- **T-05 Licença de fonte.** A licença de cada fonte foi verificada em 2026-12-10 (ver seção 4); a distribuição só acontece cumprindo a SIL OFL 1.1 — aviso de copyright e texto da licença acompanham os arquivos distribuídos.
- **T-06 Crescimento de escopo na escrita.** IA, nuvem, escolas ou jogos voltarem pelos documentos. Mitigação: secção "fora do MVP" idêntica em `PRODUCT.md` §5.4 e neste arquivo (§2); `DESIGN.md` não a repete e remete a `PRODUCT.md` para o escopo; qualquer adição volta ao gate.
- **T-07 (novo, revisão Firebase) Security Rules mal configuradas expõem dados de outros utilizadores — risco novo mais grave.** Mitigação: negação por omissão, revisão por segundo par de olhos, testes de regras antes de ligar a sincronização, nunca publicar regras sem revisão. Verificação obrigatória em revisão.
- **T-08 (novo, revisão Firebase) Custo fora do plano Spark.** O Firestore cobra por operação; sincronização mal desenhada pode gerar muitas leituras e escritas. Sem afirmar valores, limites ou preços. Mitigação: plano Spark apenas; sem sincronização no MVP; na demanda futura, paginação, sem polling, sem ciclo, monitorização e alertas a definir.
- **T-09 (novo, revisão Firebase) Dependência de fornecedor (Google/Firebase).** Mitigação: o banco local continua fonte de verdade; a sincronização é adaptador substituível; os contratos não mudam; exportar e apagar continua possível.
- **T-10 (novo, revisão Firebase) Confundir cache offline do Firestore com banco local do MVP — trazer Firebase ao MVP pela porta das traseiras.** Mitigação: cache não substitui armazenamento local; o MVP não inicializa o Firebase.
- **T-11 (novo, revisão Firebase) Inicialização ou telemetria acidental do SDK Firebase no MVP.** Mitigação: sem `firebase_core`, sem Analytics, sem Crashlytics no MVP.

## 8. O que NÃO fazer

- Não reintroduzir os anti-padrões 1 a 15 de `DESIGN.md` §7 (vermelho vivo, animação piscando, contador punitivo, gamificação punitiva, selo por apoiar, texto justificado, fundo branco puro, pop-up de upsell, linguagem clínica, e os demais).
- Não trazer para o MVP nenhum item da lista de fora do MVP da seção 2 — em especial: login obrigatório, sincronização em nuvem, IA de resumo, conta para escolas, assinatura ou paywall.
- Não inicializar o Firebase no MVP, nem por acidente: sem `firebase_core`, sem Analytics, sem Crashlytics (T-10, T-11).
- Não escrever Security Rules com leitura pública ou escrita sem autenticação — é falha bloqueadora (ver seção 6).
- Não enviar texto, foto ou comportamento de leitura a nenhum servidor no MVP, por nenhuma dependência.
- Não prometer eficácia clínica, diagnóstico ou tratamento em código, texto de interface, mensagem de erro ou documento.
- Não decidir sozinho o que é do gate humano (ver seção 10).

## 9. Como validar — checklist de QA para os documentos e para o código futuro

Para os 3 arquivos (checklist do Arquiteto, a verificar pelo QA):

1. Os 3 arquivos existem em `~/workspace/meu-ritmo/` e usam os nomes fixos da seção 2, sem renomear tela ou funcionalidade.
2. AC-01 a AC-05 do Task Brief e AC-01 a AC-09 da PO estão cobertos, cada um com evidência no documento correspondente (não basta afirmar).
3. UX-01 a UX-20 verificáveis: contraste medido com ferramenta (não "parece legível"), alvos ≥ 48×48 dp, reduced motion, nenhum som sem toque, "Pular pergunta" sempre visível, Apoie nunca como pop-up nem ao fim de sessão, "Apagar meus dados" em 2 passos.
4. Anti-padrões 1 a 15 ausentes dos 3 arquivos — procurar ativamente cada um.
5. Tokens de `DESIGN.md` são a única fonte de valores; `PRODUCT.md` e este arquivo não repetem valores hex divergentes.
6. D-01 a D-11 registadas; C-01, C-02 e C-06 registadas como decididas pelo Ruan no gate de 2026-12-10 (ver seção 10). D-P2-01 a D-P2-09 registadas (ver seção 12); AC-P2-01..AC-P2-08 e UX-P2-01..UX-P2-10 cobertos, cada um com evidência no documento correspondente.
7. Nenhuma afirmação inventada: sem métrica, pesquisa, biblioteca testada, preço futuro ou participante de validação prometido; hipóteses marcadas como hipóteses (AC-05 do brief / AC-09 da PO).
8. LGPD e crianças: secção de privacidade presente nos 3 arquivos na medida de cada um, mencionando o nome opcional local; sem coleta obrigatória antes da primeira leitura (só a exceção estreita de D-06); sem ads ou venda de dados.
9. **QA extra da revisão Firebase:** zero ocorrências do nome do fornecedor anterior nos 3 arquivos (busca textual pelo nome do fornecedor substituído); P-01..P-03 aplicados exatamente em `PRODUCT.md`; `DESIGN.md` sem alteração por causa desta troca; este arquivo sem nenhuma menção ao fornecedor anterior e com secção Firebase completa (D-05 revisada, pastas futuras `core/firebase/` e `features/sync/`, dependências `cloud_firestore` / `firebase_auth` / `firebase_storage` marcadas "só depois do MVP", Firebase não inicializado no MVP); secção de segurança com Security Rules (negação por omissão, só próprio uid, validação nas regras, "Apagar meus dados" com cópia em nuvem na fase futura), sem Analytics ou Crashlytics no MVP; C-06 registada como decidida pelo Ruan no gate de 2026-12-10, conforme a recomendação "só depois do MVP".

Para o código futuro (quando houver implementação): testes focados durante o desenvolvimento, incluindo casos negativos; lint, typecheck e build; revisão de `git status` e diff, ficheiros novos, segurança, performance, acessibilidade e escopo antes de entregar. Ao corrigir um achado: reproduzir, corrigir a causa raiz, correr os testes afetados e os gates invalidados. Não declarar sucesso sem correr as verificações. Não abrir PR; preparar a sua descrição apenas, para o gate humano.

## 10. Decisões do gate humano — C-01, C-02 e C-06 decididas; restantes pendentes

- **C-01 — Pergunta sempre pulável.** Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto: sempre pulável, sem exceção (compatível com AC-04 da PO, UX-08/UX-09 e US-01).
- **C-02 — PDF de 2 colunas.** Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto: limitação conhecida do MVP, com mensagem honesta ("PDF de 2 colunas: ordem de leitura não garantida no MVP").
- **C-06 — Momento do Firebase.** Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto: só depois do MVP (mesmo momento do fornecedor anterior).
- **Nome final e marca.** "Meu Ritmo" é nome de trabalho.
- **Metas numéricas de validação e plano de teste com participantes reais.** A esposa do Ruan é disponibilidade, não compromisso; nenhum participante é prometido.
- **Preços futuros de monetização.** Só hipótese H-05, sem preço.
- **Escolha final de biblioteca de estado e de cada dependência candidata** — proposta em MR-01 (D-MR01-01: `ChangeNotifier` + `ListenableBuilder` do SDK, sem biblioteca externa; `shared_preferences ^2.5.6` como única dependência nova) e registada na seção 4; a confirmação explícita do Ruan no gate (G-MR01-03/G-MR01-04) ainda é pendente.
- **Esquema de coleções Firestore e método de Firebase Auth.** A proposta `users/{uid}/textos`, `users/{uid}/sessoes`, `users/{uid}/progresso` é proposta para demanda futura, não congelada; o método de Auth é "a decidir em demanda própria".
- **Versões mínimas de iOS e Android.** Propostas em MR-01 (D-MR01-02: iOS 15.0, Android API 24) e registadas na seção 3; a decisão do Ruan no gate (G-MR01-02) ainda é pendente.
- **Identificador do app (`--org` / applicationId / bundle id).** Proposto em MR-01 (D-MR01-03: `com.ruanvalente.meuRitmo`); a decisão do Ruan no gate (G-MR01-01) ainda é pendente.
- **Licenças das fontes.** Verificadas e registadas em MR-01 (ver seção 4, T-05): Atkinson Hyperlegible e OpenDyslexic sob SIL OFL 1.1, distribuição permitida nas condições da licença. Nenhuma fonte é distribuída antes da MR que trata das fontes.

## 11. Regras globais do Ruan — valem para este projeto

- Nada de push, merge, PR ou fecho de issue sem aprovação explícita do Ruan no gate humano, ligada ao diff final. Qualquer mudança depois da aprovação invalida a aprovação e volta para revisão.
- O Ruan aplica migrações e configurações de backend ele próprio, quando houver; a DEV nunca aplica nada em produção sem autorização explícita dele para aquele passo exato.
- "Sem mexer na CI" significa: nenhuma mudança que possa quebrar o que está a funcionar — manter o que funciona, a funcionar.
- Correções além do limite de 2 rondas da factory precisam de autorização explícita do Ruan, caso a caso.
- Quando um PR for aberto, abre como DRAFT, comenta-se `@codex review` para acionar a revisão do Codex e só se marca pronto quando CI verde + Codex OK; o merge exige Codex OK **e** aprovação do Ruan. Nada disto se aplica a esta demanda, que é só documentação — fica registado aqui para a implementação futura.

## 12. Landing page e lançamento gratuito (FASE 2)

### 12.1 Como construir a página

- **Página estática em Astro + TypeScript (decisão do Ruan, 2026-12-15; supera D-P2-02).** Build estático (`output: 'static'`), TypeScript `strict` com `astro check` obrigatório, **zero JavaScript no cliente** (sem islands, sem framework de UI, sem View Transitions, sem prefetch; FAQ em `<details>` nativo), sem backend, sem banco de dados, sem formulário, sem scripts de terceiros. As únicas interações são âncoras internas (Hero → seção 4; seção 4, passo 1 → seção 9), a FAQ nativa e botões em estado "em breve" que não fazem nada. Qualquer JavaScript futuro é avaliado na REVIEW como qualquer outra adição: sem dependência externa, sem envio de dados; motion que exija JavaScript vira gate do Ruan (ver `DESIGN.md` §12.3). Dependências exatas e fechadas da landing estão em `landing/package.json`; nada além sem gate do Ruan.
- **Estrutura de arquivos (implementada na MR-12, issue #11):** `landing/` com `astro.config.mjs`, `package.json`/`package-lock.json` (npm), `tsconfig.json` strict e `src/` — `pages/index.astro` monta as 11 seções + FAQ, um componente `.astro` por seção em `components/`, textos tipados em `data/content.ts`, mascote coruja em SVG (texto) em `assets/mascote/` e tokens da paleta v4 em `styles/global.css`. HTML semântico (1 `h1`, 1 `h2` por seção, listas reais). Sem `robots.txt` inventado, sem sitemap, sem manifesto — nada que o MVP não precise. O `landing/README.md` apenas resume a implementação e aponta para `DESIGN.md` §12, a especificação canônica da landing.
- **Fontes auto-hospedadas (D-P2-05, atualizado em 2026-12-15).** Serifada display nos títulos + Atkinson Hyperlegible no corpo (ver `DESIGN.md` §12.1), auto-hospedadas com `@font-face` local, nunca carregadas do Google Fonts ou de outro CDN de fontes — carregar fonte de terceiro envia o IP do visitante a esse terceiro a cada visita, incompatível com o padrão sem rastreamento (D-P2-03). Binários não viajam pelo snapshot-push do conector: os arquivos entram via upload pela interface web do GitHub pelo Ruan (gate; precedente MR-05); até lá a página usa pilha de fontes do sistema. OpenDyslexic não se aplica à página — é escolha de leitura dentro do app. Licença da Atkinson verificada em 2026-12-10 (SIL OFL 1.1; ver seção 4); nenhuma fonte é distribuída sem cumprir as condições da licença.
- **Tokens e regras de design da página — só `DESIGN.md` §12 (canônico).** A paleta v4, a tipografia serifada + Atkinson, o hero em degradê com mascote coruja SVG, as 11 seções + FAQ, os botões das lojas brancos só na landing, o motion (um loop calmo no hero; reduced motion desliga tudo) e a acessibilidade valem de `DESIGN.md` §12 — este arquivo não repete valores. Os tokens do app seguem `DESIGN.md` §3.1 até a issue #27 (fundação do novo padrão visual do app). **Modo claro só no lançamento (D-P2-06).** Sem favicon de marca até decisão de marca do Ruan — a página não inventa um. SEO mínimo, com texto existente: `<title>` e descrição com a frase do Hero — sem palavras-chave inventadas, sem dados estruturados inventados.
- **Botões "em breve" (D-P2-04).** Sem `href`, sem navegação, visual inativo, fora da ordem de foco, com explicação em texto real abaixo — o botão não parece clicável. Quando o app for publicado, os botões passam a links reais — a troca é 1 estado, não redesenho. Os badges oficiais das lojas entram na publicação, sem alterar (gate; binário via interface web se necessário).
- **Segurança e hospedagem da página.** Nada a proteger no servidor, porque não há servidor nem dado coletado. Links externos (Pix/Apoia.se, quando definidos) abrem no navegador do sistema, nunca em webview; a página não passa dado nenhum a esses links. **Hospedagem prevista: Vercel** (decisão do Ruan, 2026-12-15; supera D-P2-01), Root Directory `landing/`, preview por PR e produção só com aprovação do Ruan — **nenhum deploy, conta ou domínio foi criado nesta demanda**. Sem `@astrojs/vercel` (site estático não precisa de adapter), sem analytics (Vercel Web Analytics e Speed Insights desligados, sem pacotes), sem cookie, modal ou formulário. Antes de ativar links Pix/Apoia.se: confirmar os Termos da Vercel Hobby (uso pessoal/não comercial) com o suporte, ou Pro pago, ou fallback GitHub/Cloudflare Pages; ao conectar a conta, ativar o opt-out de treinamento de IA dos Termos §3.
- **Sem dependência que envie dado a servidor.** Qualquer dependência nova na página passa pelo mesmo critério da seção 4 (bem documentada, mantida, adequada à evolução) e pelo gate do Ruan.

### 12.2 Lançamento gratuito — decisões técnicas (D-P2-01..D-P2-09)

| ID | Decisão |
|---|---|
| D-P2-01 | ~~Host da landing page: GitHub Pages.~~ **Superada em 2026-12-15:** hospedagem prevista na **Vercel** (ver §12.1), sem deploy ainda; fallback GitHub/Cloudflare Pages. A restrição não comercial do Vercel Hobby segue como verificação antes de ativar links de contribuição. |
| D-P2-02 | ~~Página estática em HTML + CSS sem build.~~ **Superada em 2026-12-15:** **Astro + TypeScript** com build estático e zero JavaScript no cliente (ver §12.1). |
| D-P2-03 | Medição padrão: **nenhuma na página** (sem analytics, sem cookies). Medida de lançamento: instalações nas lojas, via Play Console e App Store Connect. |
| D-P2-04 | Botões "em breve" (ver seção 12.1). |
| D-P2-05 | Fontes auto-hospedadas (serifada display + Atkinson Hyperlegible), nunca de CDN; upload binário via interface web pelo Ruan, pilha do sistema até lá (ver §12.1). Licença da Atkinson verificada em 2026-12-10 (SIL OFL 1.1; ver seção 4). |
| D-P2-06 | Página só em modo claro no lançamento. |
| D-P2-07 | Lançamento no subdomínio gratuito do host. Domínio próprio só por decisão do gate, depois do nome final. |
| D-P2-08 | CI/build do app: GitHub Actions (plano gratuito, repositório público), padrão do Ninho adaptado. Cota a confirmar no setup. |
| D-P2-09 | Lojas: Google Play US$ 25 uma vez; App Store US$ 99/ano. Nenhuma conta criada nesta fase. |

**Custos verificados pelo Arquiteto em 2026-12-10 nas fontes oficiais** (`factory/ARCHITECT-PHASE2-PLAN.md` §7; confirmar cada valor no momento do pagamento): Google Play **US$ 25, uma única vez**; App Store **US$ 99/ano**; total do primeiro lançamento, nas duas lojas, sem domínio próprio: **US$ 124**; anos seguintes: **US$ 99/ano (só Apple)**. Domínio próprio .com.br **R$ 40/ano** no Registro.br, só se o gate decidir. Nenhum valor em reais das lojas é afirmado aqui. Hospedagem da landing page, infraestrutura do app no MVP (RNF-03) e CI/build (repositório público) são R$ 0, com os limites a confirmar no setup.

**O que precisa de verificação no setup (não é bloqueio, é checklist):** Termos da Vercel Hobby × links de contribuição voluntária Pix/Apoia.se (confirmar com o suporte antes de ativar; fallback GitHub/Cloudflare Pages sem redesenho) e opt-out de treinamento de IA (Termos §3) ao conectar a conta; regra do Play de 12 testadores por 14 dias para conta pessoal criada após 13/11/2023 (T-P2-04); comportamento exato da Apple quando a anuidade vence sem renovação (T-P2-03); cota do GitHub Actions (D-P2-08); versões mínimas de SDK alvo das lojas. Job de CI da landing é follow-up via interface web do GitHub (o aplicativo GitHub da Muse não tem permissão de workflows), decisão do Ruan — este PR não mexe na CI.

**O que precisa do Ruan (nada é criado nesta fase):** contas e pagamento nas lojas (conta Google + cartão; Apple Account com 2FA + cartão); documento de identidade para a verificação do Play Console; URL da política de privacidade para a ficha das duas lojas — proposta: a própria landing page (seção 8); e-mail de contato do desenvolvedor (visível na ficha da loja e no rodapé da página); tipo de conta em cada loja (pessoal ou organização); capturas de tela e descrição da loja quando o MVP existir (a descrição passa pelo mesmo filtro de linguagem clínica de `DESIGN.md` §7).

**Riscos técnicos da fase 2 (T-P2-01..T-P2-06):** Vercel Hobby e uso não comercial (links de contribuição); anuidade da Apple e disponibilidade do app; teste fechado do Play; sem medição de visitas (D-P2-03 — o alcance da página só é conhecido pelas instalações nas lojas); domínio próprio (expiração e WHOIS público — o Registro.br não oferece privacidade de WHOIS). O detalhe de cada risco está em `factory/ARCHITECT-PHASE2-PLAN.md` §10, com D-P2-01/D-P2-02 superadas conforme §12.1–12.2.

### 12.3 Pendências do gate da fase 2 — a DEV não decidiu nenhuma

C-P2-01..C-P2-06, com o estado de cada uma em `PRODUCT.md` §16.3. A P-01 (1 linha de dor por público na seção 3) foi decidida pelo Ruan no gate da fase 2 (2026-12-10 15:28 UTC) e aplicada — ver `PRODUCT.md` §16.3. Outras decisões do gate da fase 2 (`factory/ARCHITECT-PHASE2-PLAN.md` §9): confirmar o host (decidido em 2026-12-15: Vercel prevista, sem deploy ainda — ver §12.1); subdomínio gratuito ou domínio próprio; publicar nas duas lojas, em uma só, ou em nenhuma neste primeiro lançamento; tipo de conta em cada loja; canal e endereço de contato (L-06); links de apoio entram na página já ou só quando o app for publicado; manter nenhuma medição na página ou autorizar medição sem cookies (com ferramenta e dados coletados registrados antes); URL da política de privacidade das lojas.

### 12.4 O que NÃO fazer (fase 2)

- Não criar conta de desenvolvedor, domínio, link de loja, chave Pix ou publicação — nenhum é criado nesta fase; tudo depende de decisão do Ruan no gate.
- Não incluir analytics, cookie, pixel, script de terceiro ou formulário de "avise-me" na página — D-P2-03 e C-P2-06; medição só por decisão explícita do gate, com ferramenta e dados coletados registrados antes.
- Não mostrar preço na página — nem os valores verificados do Theo (Play US$ 25, App Store US$ 99/ano, .com.br R$ 40/ano) são conteúdo da página; são decisão de lançamento (`factory/UX-LANDING-WIREFRAME-SPEC.md` §4 item 3).
- Não inventar data de lançamento, métrica, depoimento, endereço de contato ou link — o que falta decidir fica marcado "[a definir]" ou "a verificar no setup".
- Não prometer eficácia clínica, diagnóstico ou tratamento no código, no texto da página, em mensagem de erro ou em documento — o filtro de `DESIGN.md` §7 vale para a página como vale para o app.
