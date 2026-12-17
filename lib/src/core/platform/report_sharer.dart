import 'package:share_plus/share_plus.dart';

/// Desfecho de uma partilha pedida por toque explícito (MR-09):
/// cancelar é silêncio, falhar é a frase calma da tela.
enum ShareOutcome { shared, cancelled, failed }

/// Partilha do relatório simples pela folha do sistema. A
/// apresentação não conhece o plugin; só este adaptador o chama.
abstract class ReportSharer {
  Future<ShareOutcome> shareText(String text);
}

/// Implementação com `share_plus` (gate G-MR09-02 aprovado pelo
/// Ruan; versão e licença registradas em AGENTS.md §4). Só texto,
/// sem arquivo temporário e sem permissão nova.
class SharePlusReportSharer implements ReportSharer {
  const SharePlusReportSharer();

  @override
  Future<ShareOutcome> shareText(String text) async {
    try {
      final result = await SharePlus.instance.share(ShareParams(text: text));
      return shareOutcomeFromStatus(result.status);
    } on Exception {
      return ShareOutcome.failed;
    }
  }
}

/// `unavailable` é "a folha abriu, mas a plataforma não diz o que a
/// pessoa fez" — silêncio honesto, nunca frase de falha.
ShareOutcome shareOutcomeFromStatus(ShareResultStatus status) {
  return switch (status) {
    ShareResultStatus.success => ShareOutcome.shared,
    ShareResultStatus.unavailable => ShareOutcome.shared,
    ShareResultStatus.dismissed => ShareOutcome.cancelled,
  };
}
