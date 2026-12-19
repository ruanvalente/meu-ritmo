# Meu Ritmo na web — como os dados ficam e as limitações honestas

Issue #70 (WEB-06), 2026-12-19. Sem conta, sem envio para servidor:
a biblioteca da versão web fica guardada no próprio navegador.

## Onde os dados ficam

- Textos, progresso, sessões e respostas ficam num banco SQLite
  local do navegador (WebAssembly + IndexedDB), o mesmo esquema v4
  do aplicativo do celular. Fechar e reabrir o navegador mantém a
  biblioteca, no mesmo perfil.
- Nome da saudação e preferências ficam no armazenamento local do
  navegador, como no celular, e não entram no arquivo exportado.
- Quando o navegador oferece, o app pede armazenamento persistente
  (`navigator.storage.persist()`), que reduz a chance de o sistema
  apagar os dados por falta de espaço. Não é garantia.

## A cópia de segurança

Em Progresso, na web:

- **Exportar minha biblioteca** baixa um único arquivo
  `meu-ritmo-biblioteca-AAAA-MM-DD.json` (formato versionado,
  versão 1) com textos, trechos, progresso, sessões e respostas —
  sem nome e sem preferências. O arquivo tem os textos da pessoa:
  guardar com cuidado.
- **Importar biblioteca** valida o arquivo inteiro antes de tocar
  em qualquer dado, mostra a contagem (textos, em andamento,
  sessões) e só aplica depois da confirmação. Arquivo inválido ou
  de uma versão mais nova é recusado sem apagar nada. A mescla é
  por id, o mais recente vence, e nada que só existe no navegador
  atual é apagado.

## Limitações conhecidas

- **Limpar os dados do navegador apaga a biblioteca.** É o aviso
  mostrado em Importar e em Progresso. A cópia exportada é a rede
  de segurança; sem ela, não há como recuperar.
- **Foto da página (OCR) não existe na v1 web.** Continua no
  aplicativo do celular. Na web entram PDF (seletor ou arrastar e
  soltar no computador) e texto colado.
- **PDF de duas colunas** pode sair fora de ordem, como no celular;
  PDF só-imagem, sem texto, é recusado com frase honesta.
- **Primeiro carregamento mais pesado** que uma página comum: o app
  inteiro, o banco local e o leitor de PDF chegam na primeira
  visita. Depois dela, o app abre e lê a biblioteca sem rede
  (PWA instalável pelo navegador).
- **Voz varia por navegador** (fatia própria, issue #67): vozes
  disponíveis e destaque palavra a palavra dependem do navegador e
  do sistema.
- **Safari/iOS tem limites próprios** de PWA e de armazenamento:
  o sistema pode apagar dados de sites pouco usados, e a instalação
  é pelo menu de compartilhar. Exportar a cópia vale ainda mais lá.
- Renomear um texto sem relê-lo depois — pronto ou importado —
  pode não viajar no arquivo exportado (não há instante de
  renomeação guardado); o progresso e os textos importados viajam
  sempre.
- Cada navegador/perfil tem a sua biblioteca. Não há sincronização:
  levar a biblioteca para outro lugar é exportar aqui e importar lá.
