export interface NavLink {
  label: string;
  href: string;
}

export const navLinks: NavLink[] = [
  { label: 'Como funciona', href: '#como-funciona' },
  { label: 'Para quem é', href: '#para-quem' },
  { label: 'Privacidade', href: '#privacidade' },
  { label: 'Perguntas frequentes', href: '#faq' },
];

export const heroSteps: string[] = [
  'Importar',
  'Ajustar',
  'Ler',
  'Confirmar e pausar',
];

export interface Card {
  title: string;
  body: string;
}

export const oQueFaz: Card[] = [
  {
    title: 'Ler com guia',
    body: 'Ouça o texto em português enquanto cada palavra é destacada na tela. Ajuste a velocidade, a fonte e o espaçamento do seu jeito.',
  },
  {
    title: 'Focar em um trecho',
    body: 'Um parágrafo nítido por vez; o resto fica esmaecido, sem sumir. A barra de tempo mostra quanto falta: 5, 10 ou 15 minutos, você escolhe.',
  },
  {
    title: 'Confirmar o que ficou',
    body: 'Ao fim de cada trecho, um resumo curto e uma pergunta simples. Responda ou pule — sem nota, sem certo ou errado.',
  },
];

export const paraQuem: Card[] = [
  {
    title: 'Criança aprendendo a ler',
    body: 'Quando a leitura trava no meio da frase, blocos curtos, voz e destaque ajudam a seguir sem pressa e sem se sentir errada. Sempre com um adulto por perto.',
  },
  {
    title: 'Adulto que larga o texto no meio',
    body: 'Apostila, documento ou texto de estudo até o fim, em sessões de 5, 10 ou 15 minutos. Parou? Você continua depois, do mesmo ponto.',
  },
  {
    title: 'Quem acompanha',
    body: 'Família, professor ou quem apoia a leitura vê um resumo simples — minutos lidos e textos terminados — para acompanhar sem vigiar e sem transformar a leitura em avaliação.',
  },
];

export interface Step extends Card {
  phase: string;
}

export const comoFunciona: Step[] = [
  {
    phase: '01 · Importar',
    title: 'Traga o seu texto',
    body: 'Cole um texto, abra um PDF ou comece por um dos textos prontos. No app Android, você também pode fotografar uma página.',
  },
  {
    phase: '02 · Ajustar',
    title: 'Deixe a leitura confortável',
    body: 'Escolha a duração, a fonte, o tamanho, o espaçamento e a voz, vendo a prévia antes de começar.',
  },
  {
    phase: '03 · Ler',
    title: 'Leia com guia e tempo visível',
    body: 'Palavra por palavra, com um trecho em foco. Se parar, sua posição fica guardada onde você está lendo.',
  },
  {
    phase: '04 · Confirmar e pausar',
    title: 'Feche a sessão com calma',
    body: 'Resumo curto, uma pergunta que você pode pular e uma pausa sugerida de 1 minuto, sem obrigação.',
  },
];

export interface Screen {
  name: string;
  headline: string;
  lines: string[];
  button: string;
  caption: string;
  alt: string;
  dark?: boolean;
  highlight?: boolean;
}

export const telas: Screen[] = [
  {
    name: 'Home/Biblioteca',
    headline: 'Continuar de onde parei',
    lines: [
      '12 de 40 trechos lidos · 30%',
      'Meus textos · Textos prontos · Buscar por título',
    ],
    button: 'Continuar',
    caption:
      'Comece ou retome: seus textos e os textos prontos em um só lugar, com o progresso contado em trechos.',
    alt: 'Tela inicial do Meu Ritmo com um texto em andamento, o progresso em trechos e as listas de textos.',
  },
  {
    name: 'Sessão',
    headline: '8 minutos restantes',
    lines: [
      'ler uma palavra de cada vez',
      'Um trecho em foco; o resto esmaecido, sem sumir.',
    ],
    button: 'Pausar',
    caption: 'Leia ouvindo: destaque palavra por palavra e tempo visível, sem pressa.',
    alt: 'Tela de leitura do Meu Ritmo com uma palavra destacada, um trecho em foco e o tempo restante da sessão.',
    dark: true,
    highlight: true,
  },
  {
    name: 'Compreensão',
    headline: 'Resumo curto e uma pergunta',
    lines: ['Entendi · Mais ou menos · Não entendi'],
    button: 'Pular pergunta',
    caption: 'Confirme o que ficou, sem nota. Pular é sempre uma opção.',
    alt: 'Tela de compreensão do Meu Ritmo com resumo curto, uma pergunta e as opções Entendi, Mais ou menos e Não entendi.',
  },
];

export const gratisItems: string[] = [
  'Ler, importar, ouvir, focar e acompanhar seu progresso: grátis.',
  'Sem mensalidade, sem assinatura e sem funções bloqueadas.',
  'Sem anúncios e sem venda dos seus dados.',
  'Sem conta obrigatória e sem cartão para começar.',
  'Não é um teste gratuito com prazo: o uso principal não vira assinatura depois.',
];

export const privacidadeItems: string[] = [
  'No app, depois de importar, você lê sem internet.',
  'Seus textos, sua posição de leitura e seu progresso não são enviados para servidores.',
  'Nome é opcional, fica onde você usa o Meu Ritmo e pode ser apagado. Não pedimos idade, e-mail nem informações de saúde.',
  'Sem anúncios, sem venda de dados e sem rastreadores que acompanham sua leitura.',
  'O resumo de progresso só é compartilhado quando você toca para compartilhar.',
  'Em “Apagar meus dados”, você apaga o que está guardado.',
];

export const antesDaWeb: Card[] = [
  {
    title: 'Foto da página',
    body: 'Só no app Android. Na web, cole o texto ou abra um PDF.',
  },
  {
    title: 'Voz de leitura',
    body: 'É a do navegador e pode variar; sem voz, lê-se na tela, trecho por trecho.',
  },
  {
    title: 'Seus dados',
    body: 'Ficam neste navegador. Exporte a biblioteca para guardar uma cópia ou levar para outro navegador.',
  },
];

export const bomSaber: Card[] = [
  {
    title: 'PDF em uma coluna',
    body: 'Funciona melhor com o texto em uma única coluna, na ordem natural de leitura. Se o seu PDF tem duas colunas, fotografe uma página por vez ou cole o trecho que você quer ler.',
  },
  {
    title: 'Foto da página no Android',
    body: 'No app Android, com boa luz, página reta e letras legíveis, a foto vira texto para ler com guia. Se alguma parte não for reconhecida, aproxime a câmera, melhore a luz ou cole o texto.',
  },
  {
    title: 'Resumo de cada trecho',
    body: 'O resumo reúne as primeiras frases do trecho, para você retomar a ideia principal. Depois, uma pergunta simples ajuda a confirmar o que ficou — e você pode pulá-la quando quiser.',
  },
  {
    title: 'Voz de leitura',
    body: 'A voz é a do seu aparelho ou do navegador, em português, com velocidade ajustável. Se a voz não estiver disponível, você continua lendo na tela, com o trecho em foco e no seu ritmo.',
  },
  {
    title: 'Seu progresso fica com você',
    body: 'Textos e progresso ficam guardados onde você lê — no aparelho ou neste navegador — sem conta. Na web, você pode exportar a biblioteca e importar em outro navegador; o app Android guarda a dele separadamente.',
  },
];

export interface FaqItem {
  question: string;
  answer: string;
}

export const faq: FaqItem[] = [
  {
    question: 'Posso usar sem baixar nada?',
    answer:
      'Pode. Leia em /web, sem instalar e sem conta. A primeira visita precisa de internet para carregar.',
  },
  {
    question: 'É grátis mesmo? Vira assinatura depois?',
    answer:
      'É grátis no uso principal: ler, importar, ouvir, focar e acompanhar o progresso. Não é teste com prazo, não pede cartão e não vira assinatura depois.',
  },
  {
    question: 'Uso iPhone ou iPad. E agora?',
    answer:
      'O app chega em breve à App Store. Enquanto isso, você já pode ler pelo navegador, em /web, sem baixar nada.',
  },
  {
    question: 'Na web dá para fotografar uma página?',
    answer:
      'Ainda não. Na web, cole o texto ou abra um PDF. A foto de página está no app Android.',
  },
  {
    question: 'Meus textos sincronizam entre o navegador e o app?',
    answer:
      'Não automaticamente: cada um guarda a sua biblioteca, sem conta. A exportação e a importação da biblioteca funcionam entre navegadores; o app Android ainda não importa nem exporta essa cópia.',
  },
  {
    question: 'Meus textos vão para algum servidor?',
    answer:
      'Não. No app, ficam no seu aparelho; na web, neste navegador. Você pode apagar seus dados quando quiser.',
  },
  {
    question: 'O Meu Ritmo trata alguma condição ou garante nota melhor?',
    answer:
      'Não. Ele não diagnostica, não trata e não promete melhora nem nota. É um apoio para ler um texto até o fim, em sessões curtas e no seu ritmo, sem avaliação.',
  },
];
