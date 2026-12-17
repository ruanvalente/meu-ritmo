import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

import 'package:meu_ritmo/src/core/platform/report_sharer.dart';

void main() {
  test('desfechos da folha do sistema viram silêncio ou partilha', () {
    expect(
      shareOutcomeFromStatus(ShareResultStatus.success),
      ShareOutcome.shared,
    );
    expect(
      shareOutcomeFromStatus(ShareResultStatus.dismissed),
      ShareOutcome.cancelled,
    );
    // Folha abriu mas a plataforma não diz o que a pessoa fez:
    // silêncio honesto, nunca frase de falha.
    expect(
      shareOutcomeFromStatus(ShareResultStatus.unavailable),
      ShareOutcome.shared,
    );
  });
}
