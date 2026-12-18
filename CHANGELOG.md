# Changelog — Meu Ritmo

Todas as mudanças relevantes do Meu Ritmo são registradas aqui, versão a versão, em português e sem linguagem clínica. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) adaptado; as versões seguem [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

## [0.1.1] — 2026-12-18

Correções logo após a primeira versão: a tela inicial ficou alinhada, o aplicativo ganhou o ícone da coruja e a leitura passou por testes automáticos de ponta a ponta no Android e no iOS antes desta versão.

### Corrigido

- **Cabeçalho da tela inicial**: os atalhos **Progresso** e **Apoie** não ficam mais empilhados nem desalinhados em telas de celular; eles permanecem lado a lado, inclusive com a fonte do aparelho maior.

### Alterado

- **Ícone do aplicativo**: a coruja do Meu Ritmo, lendo um livro, agora é o ícone na tela inicial do aparelho, no lugar do ícone padrão.

### Qualidade

- Testes automáticos de integração passaram a rodar a cada mudança, no emulador Android e no simulador iOS, percorrendo o caminho principal de leitura antes de cada versão.

## [0.1.0] — 2026-12-17

Primeira versão pública do Meu Ritmo: terminar um texto, no seu ritmo. Leitor adaptativo em pt-BR com sessão de foco curta e compreensão leve, grátis no uso central, sem conta e funcionando sem internet depois de importar o texto.

### Adicionado

- **Onboarding** em 3 passos, pulável e sem cadastro, com nome opcional ("Prefiro não dizer" sempre visível) e saudação conforme o horário.
- **Home/Biblioteca** com textos prontos curtos em pt-BR e os textos importados, busca por título, continuar de onde parou e progresso em trechos ("12 de 200 trechos lidos · 6%").
- **Importar** colando texto, abrindo PDF ou fotografando a página (reconhecimento de texto no próprio aparelho), com prévia antes de salvar.
- **Configurar Leitura**: sessão de 5, 10 ou 15 minutos, fonte (Padrão, Atkinson Hyperlegible ou OpenDyslexic), tamanho, espaçamento, voz e modo foco, com prévia ao vivo.
- **Sessão de leitura** com voz em pt-BR do aparelho e destaque palavra a palavra, modo foco com um parágrafo em destaque e o resto esmaecido, barra de tempo visual e retomada no mesmo ponto ao sair e voltar.
- **Compreensão leve**: resumo simples por trecho e uma pergunta, sempre pulável, com "entendi / mais ou menos / não entendi" — sem nota e sem punição.
- **Pausa** guiada de 1 minuto ao fim da sessão, sem obrigatoriedade.
- **Progresso/Relatório**: minutos lidos, textos terminados e contagem por resposta; compartilhar só por toque explícito; "Apagar meus dados" dentro do app.
- **Apoie o projeto**: espaço de contribuição voluntária única, valor livre, fora do app. Nesta versão os canais de apoio ainda estão inativos, e nada no app depende de apoiar.
- **Download para Android** direto pela página oficial e pela GitHub Release (arquivo APK), enquanto o app não está nas lojas.

### Decisões desta versão

- Grátis no uso central: sem assinatura, sem paywall, sem anúncio e sem venda de dados.
- Sem conta obrigatória e sem sincronização: textos, posição de leitura e progresso ficam só no aparelho.
- Baixa estimulação: sem animação piscando, sem som alto, sem ranking e sem cobrança por parar ou pular.
- O app é um apoio para ler até o fim; não diagnostica, não trata e não promete melhora nem nota.

### Limitações conhecidas

- PDF em duas colunas: a ordem de leitura não é garantida; fotografar uma página por vez ou colar o trecho costuma funcionar melhor.
- Foto de página com pouca luz, torta ou com texto muito pequeno pode não ser reconhecida.
- O resumo de cada trecho é montado a partir das primeiras frases do próprio texto, sem inteligência artificial; quando não há resumo, aparece só a pergunta.
- A voz e o destaque palavra a palavra dependem do aparelho; sem voz disponível, a leitura visual continua.
- Sem sincronização: trocar de aparelho sem backup não carrega textos nem progresso.
- iPhone e iPad ainda não têm download; a versão para iOS chega em breve na Apple Store, sem data prometida.
