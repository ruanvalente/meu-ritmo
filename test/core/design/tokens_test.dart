import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/design/button_styles.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/design/library_layout.dart';
import 'package:meu_ritmo/src/core/design/onboarding_layout.dart';
import 'package:meu_ritmo/src/core/design/radius.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/core/design/typography.dart';

/// Os tokens existem e são a única fonte de valores no código
/// (AGENTS.md §5). Este teste verifica invariantes sem repetir nenhum
/// valor hex fora de core/design/: nenhuma cor é transparente, a grade é
/// de 8 px e os tamanhos respeitam os mínimos de DESIGN.md §3.
void main() {
  group('cores (DESIGN.md §3.1–§3.2)', () {
    test('todas as cores do modo claro são opacas', () {
      for (final color in <Color>[
        AppColors.bg,
        AppColors.surface,
        AppColors.surface2,
        AppColors.text,
        AppColors.textMuted,
        AppColors.primary,
        AppColors.primaryText,
        AppColors.highlight,
        AppColors.focusRing,
        AppColors.successBg,
        AppColors.successText,
        AppColors.errorBg,
        AppColors.errorText,
        AppColors.warningBg,
        AppColors.warningText,
        AppColors.border,
        AppColors.accent,
        AppColors.marigold,
        AppColors.presentation,
        AppColors.floatingBar,
      ]) {
        expect(color.a, 1.0);
      }
    });

    test('todas as cores do modo escuro são opacas', () {
      for (final color in <Color>[
        AppColorsDark.bg,
        AppColorsDark.surface,
        AppColorsDark.surface2,
        AppColorsDark.border,
        AppColorsDark.text,
        AppColorsDark.textMuted,
        AppColorsDark.primary,
        AppColorsDark.primaryText,
        AppColorsDark.highlight,
        AppColorsDark.errorText,
        AppColorsDark.errorBg,
      ]) {
        expect(color.a, 1.0);
      }
    });

    test('escuro quente sem preto/branco puros (DESIGN.md §3.2, #69)', () {
      expect(AppColorsDark.bg, isNot(const Color(0xFF000000)));
      expect(AppColorsDark.text, isNot(const Color(0xFFFFFFFF)));
      expect(AppColorsDark.border, isNot(AppColorsDark.surface2));
      expect(AppColorsDark.surface2, isNot(AppColorsDark.bg));
      expect(AppColorsDark.surface2, isNot(AppColorsDark.surface));
    });

    test('modo claro e escuro usam fundos diferentes', () {
      expect(AppColors.bg, isNot(AppColorsDark.bg));
      expect(AppColors.text, isNot(AppColorsDark.text));
    });
  });

  group('tipografia (DESIGN.md §3.3)', () {
    test('corpo de leitura padrão está entre 18 e 20 sp', () {
      expect(AppTypography.readingBodySize, greaterThanOrEqualTo(18));
      expect(AppTypography.readingBodySize, lessThanOrEqualTo(20));
    });

    test('tamanho máximo de leitura é 24 sp', () {
      expect(AppTypography.readingBodyMaxSize, 24);
    });

    test('nenhum texto de interface é menor que 15 sp', () {
      expect(AppTypography.secondarySize, greaterThanOrEqualTo(15));
      expect(AppTypography.interfaceBodySize, greaterThanOrEqualTo(15));
      expect(AppTypography.buttonSize, greaterThanOrEqualTo(15));
    });

    test('altura de linha da leitura está entre 1,6 e 1,8', () {
      expect(AppTypography.readingLineHeight, greaterThanOrEqualTo(1.6));
      expect(AppTypography.readingLineHeight, lessThanOrEqualTo(1.8));
    });
  });

  group('espaçamento e raio (DESIGN.md §3.4–§3.5)', () {
    test('grade é de 8 px', () {
      expect(AppSpacing.grid, 8);
    });

    test('alvo mínimo de toque é 48 dp', () {
      expect(AppSpacing.minTouchTarget, 48);
      expect(AppTypography.minTouchTarget, 48);
    });

    test('botão primário tem altura mínima de 56 dp', () {
      expect(AppSpacing.primaryButtonMinHeight, 56);
      expect(AppTypography.buttonMinHeight, 56);
    });

    test('bordas de repouso e de campo focado', () {
      expect(restingBorderWidth, 1);
      expect(focusedFieldBorderWidth, 2);
    });

    test('raios são positivos', () {
      expect(AppRadius.card, greaterThan(0));
      expect(AppRadius.button, greaterThan(0));
      expect(AppRadius.field, greaterThan(0));
      expect(AppRadius.wordHighlight, greaterThan(0));
      expect(AppRadius.timeBar, greaterThan(0));
      expect(AppRadius.panel, 20);
      expect(AppRadius.card, 20);
      expect(AppRadius.pill, greaterThan(AppRadius.card));
    });
  });

  group('layout do Onboarding (DESIGN.md §4.1)', () {
    test('dimensões aprovadas da bolha, do subtítulo e dos indicadores', () {
      expect(OnboardingLayout.subtitleMaxWidth, 280);
      expect(OnboardingLayout.bubbleMaxWidth, 280);
      expect(OnboardingLayout.bubbleHeight, 190);
      expect(OnboardingLayout.nameStepBubbleMaxWidth, 200);
      expect(OnboardingLayout.nameStepBubbleHeight, 150);
      expect(OnboardingLayout.bubbleWidthFraction, 0.8);
      expect(OnboardingLayout.stepIndicatorDotSize, 8);
      expect(OnboardingLayout.stepIndicatorCurrentWidth, 20);
      expect(
        OnboardingLayout.stepTransitionDuration,
        const Duration(milliseconds: 200),
      );
      expect(OnboardingLayout.controlsStackedMaxWidth, 420);
      expect(OnboardingLayout.largeTextScaleThreshold, 1.3);
    });

    test('altura reservada da frase do limite é a linha secundária', () {
      expect(AppTypography.secondaryLineHeight, 22);
    });
  });

  group('layout da Biblioteca (DESIGN.md §4.2)', () {
    test('chip e skeleton com as dimensões aprovadas', () {
      expect(LibraryLayout.chipScaledHeight, 40);
      expect(LibraryLayout.skeletonHeaderShortWidthFraction, 0.6);
    });

    test('cartão vertical de trechos: painel 72 e altura ~232 (C2)', () {
      expect(LibraryLayout.shelfPanelHeight, 72);
      expect(LibraryLayout.shelfCardHeight(1), 232);
      expect(LibraryLayout.shelfProgressBarHeight, 8);
      expect(LibraryLayout.wideProgressBarHeight, 12);
      expect(LibraryLayout.progressBarMinFillWidth, 4);
      expect(LibraryLayout.largeTextScaleThreshold, 1.5);
      expect(LibraryLayout.continueTimeLimitMinutes, 60);
    });
  });
}
