# Linha de base da CI Flutter (#81)

## Antes da alteração

A [CI da main 50561077137](https://github.com/ruanvalente/meu-ritmo/actions/runs/50561077137)
(`f0cff2e`, primeira tentativa, Flutter 3.50.3 em Linux x64 e macOS arm64)
levou 20min03s no relógio. Os seis jobs somaram 44min34s de execução,
sem o multiplicador de cobrança das máquinas macOS.

| Caminho | Duração do job | Principais etapas |
| --- | ---: | --- |
| Integração iOS | 17min15s | Flutter 82s, Pub 12s, boot 115s, destino Xcode 128s, integração 659s |
| Integração Android | 9min35s | Flutter 37s, Pub 8s, APK debug 279s, integração 245s |

Nos runs [50542712525](https://github.com/ruanvalente/meu-ritmo/actions/runs/50542712525)
e [50554364867](https://github.com/ruanvalente/meu-ritmo/actions/runs/50554364867), o
primeiro job iOS foi cancelado após terminar build(s) Xcode, não na fila nem
no boot. As novas tentativas passaram em 14min20s e 13min57s.
Isso não identifica a causa dos cancelamentos nem justifica remover o teste.

## O que este recorte muda

- Fixar 3.50.3, a versão já medida; manter release e assinatura intactas.
- Armazenar em cache apenas SDK e Pub. As chaves incluem SO, arquitetura e
  versão; a action ainda adiciona o hash do lockfile à chave de Pub.
- Manter os seis jobs e `flutter pub get` também quando o cache acerta.
  Não reutilizar saída de Gradle, Xcode, emulador ou testes. Não alterar a
  política de cancelamento nesta rodada.

## Como medir o efeito

Medir ao menos três execuções frias e três quentes comparáveis, com o
mesmo SHA, SDK e imagem de runner; registrar arquitetura, versão da imagem,
número da tentativa e hits do cache nos logs de setup. Separar espera,
tempo de cada job e soma dos minutos dos seis jobs (o mesmo escopo do
baseline). Comparar mediana e cauda; não misturar cancelamentos com sucesso.
Confirmar que a suíte e os artefatos passam tanto em hit quanto em miss.
Se restaurar/gravar cache for mais caro que baixar SDK/Pub, retirar o cache
dos jobs em que isso se repetir. Não alegar ganho a partir deste baseline.
