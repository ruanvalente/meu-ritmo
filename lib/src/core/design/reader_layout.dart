import 'package:flutter/foundation.dart';

import 'responsive_layout.dart';

class ReaderLayout {
  const ReaderLayout._();

  static const double contentMaxWidth = 640;

  /// Teto da coluna de leitura por faixa na web (#65): 640 no
  /// desktop, 560 no tablet e sem teto no celular. Fora da web,
  /// sempre [contentMaxWidth], como hoje.
  static double contentMaxWidthFor(double width, {bool isWeb = kIsWeb}) {
    if (!isWeb) return contentMaxWidth;
    return ResponsiveLayout.forWidth(width).readingMaxWidth ?? double.infinity;
  }

  static const double voiceButtonSize = 72;
  static const double voiceIconSize = 36;
  static const double topBarSideWidth = 72;
  static const double readingCardPadding = 20;
  static const double screenBottomPadding = 32;
  static const double textPanelWidth = 56;
  static const double textPanelHeight = 56;
  static const double choiceChipHeight = 52;
  static const double titleGap = 4;
  static const double controlIconSize = 28;
  static const double controlLabelGap = 8;
  static const double largeTextCardMinHeight = 220;
  static const double largeTextCardMaxHeight = 400;
  static const double largeTextCardHeightFraction = 0.30;
}
