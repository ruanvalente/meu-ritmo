import 'package:flutter/services.dart';

import 'ready_text.dart';
import 'ready_texts_parser.dart';

/// Fonte dos textos prontos empacotados com o app.
abstract class ReadyTextsSource {
  Future<List<ReadyText>> load();
}

/// Lê o asset JSON e delega ao parser. Erro de leitura é propagado; quem
/// chama decide como tratá-lo.
class AssetReadyTextsSource implements ReadyTextsSource {
  AssetReadyTextsSource({
    AssetBundle? bundle,
    this.assetKey = 'assets/texts/prontos.json',
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String assetKey;

  @override
  Future<List<ReadyText>> load() async {
    final json = await _bundle.loadString(assetKey);
    return parseReadyTexts(json);
  }
}
