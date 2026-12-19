import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

enum ResponsiveBand { phone, tablet, desktop }

/// Faixas da versão web (#65): desktop ≥1024 com coluna de até 720,
/// tablet 600–1023 com coluna de até 640 e celular <600 fluido.
/// Acima de 1440 a coluna continua 720; só o respiro cresce.
class ResponsiveLayout {
  const ResponsiveLayout._({
    required this.band,
    required this.columnMaxWidth,
    required this.readingMaxWidth,
    required this.topBarHeight,
  });

  factory ResponsiveLayout.forWidth(double width) {
    if (width >= desktopBreakpoint) {
      return const ResponsiveLayout._(
        band: ResponsiveBand.desktop,
        columnMaxWidth: desktopColumnMaxWidth,
        readingMaxWidth: desktopReadingMaxWidth,
        topBarHeight: desktopTopBarHeight,
      );
    }
    if (width >= tabletBreakpoint) {
      return const ResponsiveLayout._(
        band: ResponsiveBand.tablet,
        columnMaxWidth: tabletColumnMaxWidth,
        readingMaxWidth: tabletReadingMaxWidth,
        topBarHeight: compactTopBarHeight,
      );
    }
    return const ResponsiveLayout._(
      band: ResponsiveBand.phone,
      columnMaxWidth: null,
      readingMaxWidth: null,
      topBarHeight: compactTopBarHeight,
    );
  }

  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 1024;
  static const double desktopColumnMaxWidth = 720;
  static const double tabletColumnMaxWidth = 640;
  static const double desktopReadingMaxWidth = 640;
  static const double tabletReadingMaxWidth = 560;
  static const double desktopTopBarHeight = 72;
  static const double compactTopBarHeight = 64;

  final ResponsiveBand band;

  /// Teto da coluna central; `null` no celular, onde a largura é
  /// fluida e a margem vem das próprias telas.
  final double? columnMaxWidth;

  /// Teto da coluna de leitura; `null` no celular web, sem teto.
  final double? readingMaxWidth;

  final double topBarHeight;
}

/// Shell só-web: fundo papel em toda a viewport e o app dentro da
/// coluna central da faixa, sem padding próprio — as telas já têm
/// margem. Fora da web devolve o filho intacto, para o nativo ficar
/// pixel a pixel como hoje.
class ResponsiveColumn extends StatelessWidget {
  const ResponsiveColumn({required this.child, this.isWeb = kIsWeb, super.key});

  final Widget child;
  final bool isWeb;

  @override
  Widget build(BuildContext context) {
    if (!isWeb) return child;
    final layout = ResponsiveLayout.forWidth(MediaQuery.sizeOf(context).width);
    return ColoredBox(
      color: AppPalette.of(context).bg,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: layout.columnMaxWidth ?? double.infinity,
          ),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
