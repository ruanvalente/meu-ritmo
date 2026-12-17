import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lê o asset aprovado e devolve os 10 textos', () async {
    final texts = await AssetReadyTextsSource().load();

    expect(texts, hasLength(10));
    expect(texts.first.id, 'o-caminho-da-agua');
  });
}
