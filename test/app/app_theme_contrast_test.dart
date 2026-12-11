import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';

const double minContrast = 4.5;

double _linearChannel(int channel) {
  final c = channel / 255;
  return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4) as double;
}

double _luminance(Color color) {
  return 0.2126 * _linearChannel((color.r * 255).round()) +
      0.7152 * _linearChannel((color.g * 255).round()) +
      0.0722 * _linearChannel((color.b * 255).round());
}

double _contrast(Color foreground, Color background) {
  final light = math.max(_luminance(foreground), _luminance(background));
  final dark = math.min(_luminance(foreground), _luminance(background));
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  group('contraste do botão primário (DESIGN.md §7, item 12)', () {
    test('modo escuro: texto sobre primary ≥ 4,5:1', () {
      final ratio = _contrast(
        AppColorsDark.primaryText,
        AppColorsDark.primary,
      );
      expect(ratio, greaterThanOrEqualTo(minContrast));
    });

    test('modo claro: texto sobre primary ≥ 4,5:1', () {
      final ratio = _contrast(AppColors.primaryText, AppColors.primary);
      expect(ratio, greaterThanOrEqualTo(minContrast));
    });

    test('tema escuro usa o token de texto do primário escuro', () {
      expect(AppTheme.dark.colorScheme.onPrimary, AppColorsDark.primaryText);
      expect(
        AppTheme.dark.elevatedButtonTheme.style?.foregroundColor
            ?.resolve(const <WidgetState>{}),
        AppColorsDark.primaryText,
      );
    });
  });
}
