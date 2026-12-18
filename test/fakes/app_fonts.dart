import 'package:flutter/services.dart';

/// Fontes reais do app: a fonte de teste tem métricas muito
/// diferentes e esconderia o corte a 200%.
Future<void> loadAppFonts() async {
  final atkinson = FontLoader('Atkinson Hyperlegible')
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
  await atkinson.load();
  final display = FontLoader('Noto Serif Display')
    ..addFont(rootBundle.load('assets/fonts/NotoSerifDisplay-SemiBold.ttf'));
  await display.load();
}
