# IA no produto — Meu Ritmo

Onde está a IA neste produto — e onde ela não está. Fonte: `AGENTS.md` §1 (D-03, D-04, D-07), `PRODUCT.md` §5.1 e §11, `DESIGN.md` §4.6.

## O que existe no MVP

### Resumo por extração, sem LLM (D-07)

- Ao fim de cada bloco (D-11), o resumo é composto por **2 a 3 linhas das primeiras frases do bloco** — extração pura, sem rede, sem modelo, sem inventar texto.
- Fallback (C-05): sem resumo pronto, aparece só a pergunta — **nunca um resumo inventado**.
- O código do resumo vive em `features/comprehension` e é regra pura, testável sem Flutter.

### TTS do sistema, on-device (D-03)

- O TTS é o motor do sistema, em pt-BR, sem servidor de voz. Nenhum texto é enviado a serviço de voz em nuvem.
- O destaque palavra a palavra é karaokê sincronizado quando o motor expõe a fronteira de palavra; sem ela, o fallback é avanço por parágrafo, sem travar.
- O adaptador isola o motor do sistema em `core/tts`; a tela nunca chama o motor diretamente.

### OCR on-device (D-04)

- A foto da página é lida no aparelho, por reconhecimento de texto on-device. Nenhuma foto é enviada a nuvem.
- OCR "perfeito" não existe no MVP: foto com pouca luz, página torta ou texto muito pequeno pode não ser lida, e a mensagem de erro explica o que tentar.

## O que é proibido no MVP

- **Resumo por LLM** (IA de resumo) — fora do MVP (`PRODUCT.md` §5.4). Custo, rede, envio de texto a terceiro e alucinação.
- **Diagnóstico, recomendação clínica ou promessa de eficácia** — o app não diagnostica, não trata e não promete melhora de dislexia, TDAH ou qualquer transtorno de aprendizagem (`PRODUCT.md` §3.4).
- **Ranking, comparação ou avaliação** — sem nota, sem "Certo/Errado", sem vermelho por não entender, sem gamificação punitiva.
- **Envio de texto, foto ou comportamento de leitura a qualquer servidor** — por nenhuma dependência, em nenhum fluxo do MVP (`AGENTS.md` §6, §8).

## Depois do MVP

- Resumo por LLM, sincronização e conta são hipóteses futuras, fora do MVP — qualquer uma volta ao gate humano com base LGPD e tratamento definidos antes de entrar no produto.
- O Firebase (D-05/C-06) é infraestrutura de conta/backup/sincronização, não IA de resumo — ver [`firebase.md`](firebase.md).
