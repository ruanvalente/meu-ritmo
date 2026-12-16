import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';

const double minContrast = 4.5;

double _linearChannel(int channel) {
  final c = channel / 255;
  return c <= 0.03928
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4) as double;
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
      final ratio = _contrast(AppColorsDark.primaryText, AppColorsDark.primary);
      expect(ratio, greaterThanOrEqualTo(minContrast));
    });

    test('modo claro: texto sobre primary ≥ 4,5:1', () {
      final ratio = _contrast(AppColors.primaryText, AppColors.primary);
      expect(ratio, greaterThanOrEqualTo(minContrast));
    });

    test('tema escuro usa o token de texto do primário escuro', () {
      expect(AppTheme.dark.colorScheme.onPrimary, AppColorsDark.primaryText);
      expect(
        AppTheme.dark.elevatedButtonTheme.style?.foregroundColor?.resolve(
          const <WidgetState>{},
        ),
        AppColorsDark.primaryText,
      );
    });
  });

  group('contraste do modo foco (AC-MR06-04)', () {
    final focusPairs = <String, (Color, Color, double)>{
      'claro vizinho esmaecido text-muted/surface': (
        AppColors.textMuted,
        AppColors.surface,
        7.45,
      ),
      'escuro vizinho esmaecido text-muted-dark/surface-dark': (
        AppColorsDark.textMuted,
        AppColorsDark.surface,
        9.59,
      ),
      'claro trecho atual text/surface': (
        AppColors.text,
        AppColors.surface,
        14.63,
      ),
      'escuro trecho atual text-dark/surface-dark': (
        AppColorsDark.text,
        AppColorsDark.surface,
        13.23,
      ),
    };

    for (final entry in focusPairs.entries) {
      test('${entry.key} ≥ 4,5:1, na referência medida', () {
        final ratio = _contrast(entry.value.$1, entry.value.$2);
        expect(ratio, greaterThanOrEqualTo(minContrast));
        expect(ratio, closeTo(entry.value.$3, 0.05));
      });
    }
  });

  group('contraste das telas refeitas (AC-12, claro e escuro)', () {
    final pairs = <String, (Color, Color)>{
      'claro text/bg': (AppColors.text, AppColors.bg),
      'claro text/surface': (AppColors.text, AppColors.surface),
      'claro text/surface-2 (chip)': (AppColors.text, AppColors.surface2),
      'claro text-muted/bg (pergunta)': (AppColors.textMuted, AppColors.bg),
      'claro text-muted/surface (placeholder/cartão)': (
        AppColors.textMuted,
        AppColors.surface,
      ),
      'claro text-muted/surface-2': (AppColors.textMuted, AppColors.surface2),
      'claro primary-text/primary (chip/botão)': (
        AppColors.primaryText,
        AppColors.primary,
      ),
      'claro error-text/error-bg': (AppColors.errorText, AppColors.errorBg),
      'claro success-text/success-bg': (
        AppColors.successText,
        AppColors.successBg,
      ),
      'escuro text/bg': (AppColorsDark.text, AppColorsDark.bg),
      'escuro text/surface': (AppColorsDark.text, AppColorsDark.surface),
      'escuro text/surface-2 (chip)': (
        AppColorsDark.text,
        AppColorsDark.surface2,
      ),
      'escuro text-muted/bg (pergunta)': (
        AppColorsDark.textMuted,
        AppColorsDark.bg,
      ),
      'escuro text-muted/surface (placeholder/cartão)': (
        AppColorsDark.textMuted,
        AppColorsDark.surface,
      ),
      'escuro text-muted/surface-2': (
        AppColorsDark.textMuted,
        AppColorsDark.surface2,
      ),
      'escuro primary-text/primary (chip/botão)': (
        AppColorsDark.primaryText,
        AppColorsDark.primary,
      ),
      'escuro error-text/error-bg': (
        AppColorsDark.errorText,
        AppColorsDark.errorBg,
      ),
      'claro text/floating-bar (Splash)': (
        AppColors.text,
        AppColors.floatingBar,
      ),
      'claro text-muted/floating-bar (Splash)': (
        AppColors.textMuted,
        AppColors.floatingBar,
      ),
      'escuro text/floating-bar (Splash)': (
        AppColorsDark.text,
        AppColorsDark.floatingBar,
      ),
      'escuro text-muted/floating-bar (Splash)': (
        AppColorsDark.textMuted,
        AppColorsDark.floatingBar,
      ),
    };

    test('escuro focus-ring/bg ≥ 3:1 (componente, campo do nome)', () {
      expect(
        _contrast(AppColorsDark.focusRing, AppColorsDark.bg),
        greaterThanOrEqualTo(3),
      );
    });

    for (final entry in pairs.entries) {
      test('${entry.key} ≥ 4,5:1', () {
        expect(
          _contrast(entry.value.$1, entry.value.$2),
          greaterThanOrEqualTo(minContrast),
        );
      });
    }
  });

  group('contraste da Compreensão (V-MR08-15, claro e escuro)', () {
    final pairs = <String, (Color, Color, double)>{
      'claro text/bg (título e rótulo)': (AppColors.text, AppColors.bg, 13.91),
      'escuro text/bg (título e rótulo)': (
        AppColorsDark.text,
        AppColorsDark.bg,
        14.73,
      ),
      'claro text-muted/bg (Sair)': (AppColors.textMuted, AppColors.bg, 7.08),
      'escuro text-muted/bg (Sair)': (
        AppColorsDark.textMuted,
        AppColorsDark.bg,
        10.68,
      ),
      'claro text/surface (resumo)': (AppColors.text, AppColors.surface, 14.63),
      'escuro text/surface (resumo)': (
        AppColorsDark.text,
        AppColorsDark.surface,
        13.23,
      ),
      'claro primary/bg (pergunta)': (AppColors.primary, AppColors.bg, 16.43),
      'escuro primary/bg (pergunta)': (
        AppColorsDark.primary,
        AppColorsDark.bg,
        14.73,
      ),
      'claro text/surface-2 (botões)': (
        AppColors.text,
        AppColors.surface2,
        11.37,
      ),
      'escuro text/surface-2 (botões)': (
        AppColorsDark.text,
        AppColorsDark.surface2,
        11.47,
      ),
    };

    for (final entry in pairs.entries) {
      test('${entry.key} ≥ 4,5:1, na referência medida', () {
        final ratio = _contrast(entry.value.$1, entry.value.$2);
        expect(ratio, greaterThanOrEqualTo(minContrast));
        expect(ratio, closeTo(entry.value.$3, 0.05));
      });
    }

    test('focus-ring/bg ≥ 3:1 nos dois modos', () {
      expect(_contrast(AppColors.focusRing, AppColors.bg), closeTo(6.45, 0.05));
      expect(
        _contrast(AppColorsDark.focusRing, AppColorsDark.bg),
        closeTo(14.73, 0.05),
      );
    });
  });

  group('contraste da Sessão e da Pausa (issue #31, páginas 9/10/12)', () {
    final pairs = <String, (Color, Color, double)>{
      'claro text/floating-bar (frases da Pausa)': (
        AppColors.text,
        AppColors.floatingBar,
        14.99,
      ),
      'claro text-muted/floating-bar (trechos do texto)': (
        AppColors.textMuted,
        AppColors.floatingBar,
        7.64,
      ),
      'claro text/gradient-end (título da Pausa)': (
        AppColors.text,
        AppColors.gradientEnd,
        10.40,
      ),
      'claro text-muted/gradient-end (sugestão da Pausa)': (
        AppColors.textMuted,
        AppColors.gradientEnd,
        5.30,
      ),
      'claro text/highlight (palavra lida)': (
        AppColors.text,
        AppColors.highlight,
        12.47,
      ),
      'escuro text-dark/highlight-dark (palavra lida)': (
        AppColorsDark.text,
        AppColorsDark.highlight,
        8.47,
      ),
      'escuro text-muted-dark/floating-bar-dark': (
        AppColorsDark.textMuted,
        AppColorsDark.floatingBar,
        9.59,
      ),
      'escuro text-muted-dark/gradient-end-dark (sugestão)': (
        AppColorsDark.textMuted,
        AppColorsDark.gradientEnd,
        8.32,
      ),
    };

    for (final entry in pairs.entries) {
      test('${entry.key} ≥ 4,5:1, na referência medida', () {
        final ratio = _contrast(entry.value.$1, entry.value.$2);
        expect(ratio, greaterThanOrEqualTo(minContrast));
        expect(ratio, closeTo(entry.value.$3, 0.05));
      });
    }

    test('barra de tempo/progresso ≥ 3:1 sobre a trilha nos dois modos', () {
      expect(
        _contrast(AppColors.accent, AppColors.surface2),
        closeTo(5.28, 0.05),
      );
      expect(
        _contrast(AppColorsDark.marigold, AppColorsDark.surface2),
        closeTo(5.78, 0.05),
      );
    });
  });
}
