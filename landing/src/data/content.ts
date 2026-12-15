export interface NavLink {
  label: string;
  href: string;
}

export const navLinks: NavLink[] = [
  { label: 'Como funciona', href: '#como-funciona' },
  { label: 'Para quem', href: '#para-quem' },
  { label: 'Privacidade', href: '#privacidade' },
  { label: 'FAQ', href: '#faq' },
];

export const heroSteps: string[] = ['Importar', 'Configurar', 'Ler', 'Pausar'];

export interface Card {
  title: string;
  body: string;
}

export const oQueFaz: Card[] = [
  {
    title: 'Ler com guia',
    body: 'O app lê em português e destaca cada palavra.',
  },
  {
    title: 'Focar em um trecho',
    body: 'Só um parágrafo fica nítido; o resto fica esmaecido, sem sumir. A barra mostra o tempo — 5, 10 ou 15 minutos, você escolhe e muda a velocidade quando quiser.',
  },
  {
    title: 'Confirmar o que ficou',
    body: 'Resumo curto e uma pergunta simples. Sem nota.',
  },
];

export const paraQuem: Card[] = [
  {
    title: 'Criança aprendendo a ler',
    body: 'Se a leitura trava no meio da frase, não é falta de vontade. Sempre com um adulto por perto.',
  },
  {
    title: 'Adulto que larga PDF no meio',
    body: 'Se você larga o PDF no meio, não é falta de esforço. Apostila, texto ou documento até o fim.',
  },
  {
    title: 'Quem acompanha',
    body: 'Quando você não sabe onde a leitura travou, fica difícil ajudar. Relatório simples, sem laudo.',
  },
];

export interface Step extends Card {
  phase: string;
}

export const comoFunciona: Step[] = [
  {
    phase: '01 · Importar',
    title: 'Importe o seu texto',
    body: 'Cole, abra um PDF, fotografe uma página ou use um texto pronto.',
  },
  {
    phase: '02 · Configurar',
    title: 'Ajuste a leitura',
    body: 'Duração, fonte, tamanho, espaçamento e voz, com prévia.',
  },
  {
    phase: '03 · Ler',
    title: 'Leia no seu ritmo',
    body: 'Palavra por palavra, tempo visível, retoma onde parou.',
  },
  {
    phase: '04 · Pausar',
    title: 'Confirme e pause',
    body: 'Resumo, pergunta pulável e pausa de 1 minuto, sem obrigação.',
  },
];

export interface Screen {
  name: string;
  headline: string;
  lines: string[];
  dark?: boolean;
  highlight?: boolean;
}

export const telas: Screen[] = [
  {
    name: 'Home / Biblioteca',
    headline: 'Continuar de onde parei',
    lines: [
      'Exemplo: 12 de 40 trechos lidos · 30%',
      'Meus textos e textos prontos, busca por título.',
    ],
  },
  {
    name: 'Sessão',
    headline: 'Exemplo: 8 min restantes',
    lines: [
      'ler uma palavra de cada vez',
      'A palavra lida fica destacada; o resto esmaecido, sem sumir.',
    ],
    dark: true,
    highlight: true,
  },
  {
    name: 'Compreensão',
    headline: 'Resumo curto e uma pergunta',
    lines: ['Entendi · Mais ou menos · Não entendi', 'Pular pergunta sempre visível.'],
  },
];

export const gratisItems: string[] = [
  'Ler, importar, ouvir, focar e acompanhar: grátis.',
  'Sem mensalidade, assinatura ou paywall.',
  'Sem anúncio. Sem venda de dados.',
  'Sem conta obrigatória.',
  'Não é teste grátis: não vira assinatura depois.',
];

export const privacidadeItems: string[] = [
  'Funciona sem internet após importar.',
  'Nada é enviado a servidor no MVP.',
  'Nome é opcional, fica no aparelho e pode ser apagado; não pede idade, diagnóstico ou e-mail.',
  'Sem anúncio, venda de dados ou analytics de terceiros.',
  'Relatório só é compartilhado por toque explícito.',
  '“Apagar meus dados” dentro do app.',
];

export const limitacoes: Card[] = [
  {
    title: 'PDF de 2 colunas',
    body: 'A ordem de leitura não é garantida no MVP. O app avisa e sugere fotografar a página.',
  },
  {
    title: 'Foto da página',
    body: 'Pouca luz, página torta ou letra pequena podem fazer a leitura falhar.',
  },
  {
    title: 'Resumo curto',
    body: 'Feito das primeiras frases. Nunca um resumo inventado.',
  },
  {
    title: 'Voz do aparelho',
    body: 'Depende da voz do sistema. Sem voz, a leitura visual continua.',
  },
  {
    title: 'Sem sincronização no MVP',
    body: 'O progresso vive no aparelho.',
  },
];

export interface FaqItem {
  question: string;
  answer: string;
}

export const faq: FaqItem[] = [
  {
    question: 'É grátis mesmo? Vira assinatura depois?',
    answer: 'É grátis no centro. Sem cartão, sem teste que vira assinatura.',
  },
  {
    question: 'Precisa de conta ou internet?',
    answer: 'Não. Sem conta obrigatória; depois de importar, funciona offline.',
  },
  {
    question: 'Meus textos vão para algum servidor?',
    answer: 'No MVP, não. Ficam no aparelho e você pode apagar seus dados.',
  },
  {
    question: 'Funciona com qualquer PDF ou foto?',
    answer: 'PDF de 1 coluna é o caminho seguro. Os limites estão na seção anterior, com alternativas.',
  },
  {
    question: 'O app trata alguma condição ou garante nota?',
    answer: 'Não diagnostica, não trata e não promete melhora. Ajuda a terminar um texto.',
  },
];
