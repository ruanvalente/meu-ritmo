import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/core/design/typography.dart';
import 'package:meu_ritmo/src/core/theme/appearance_preference.dart';
import 'package:meu_ritmo/src/core/theme/shared_preferences_appearance_store.dart';

/// A casca web não importa Dart, então os valores dela são gerados
/// por `tool/generate_web_shell.py` a partir dos tokens de
/// `core/design/` (AGENTS.md §5: nenhuma cor, tamanho ou espaçamento
/// repetido fora daquela pasta). Este teste deriva cada valor esperado
/// dos próprios tokens — sem repetir literal nenhum — e falha se
/// `web/index.html` ou `web/manifest.json` divergirem. Ao falhar,
/// rode `python3 tool/generate_web_shell.py` e confira o diff.
void main() {
  final index = File('web/index.html').readAsStringSync();
  final manifestSource = File('web/manifest.json').readAsStringSync();

  String hex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  String cssVar(String name) {
    final match = RegExp('--$name:\\s*([^;]+);').firstMatch(index);
    expect(
      match,
      isNotNull,
      reason:
          'variável --$name ausente em web/index.html; '
          'rode python3 tool/generate_web_shell.py',
    );
    return match!.group(1)!.trim();
  }

  double cssPx(String name) {
    final value = cssVar(name);
    expect(value, endsWith('px'), reason: '--$name deveria ser px: $value');
    return double.parse(value.substring(0, value.length - 2));
  }

  String quotedFamily(List<String> names) {
    return names
        .map((name) => name.contains(' ') ? '"$name"' : name)
        .join(', ');
  }

  group('cores da casca web (AppColors)', () {
    test('variáveis de cor são os tokens', () {
      expect(cssVar('mr-bg'), hex(AppColors.bg));
      expect(cssVar('mr-primary'), hex(AppColors.primary));
      expect(cssVar('mr-text-muted'), hex(AppColors.textMuted));
    });

    test('variáveis escuras são os tokens do escuro quente (#69)', () {
      expect(cssVar('mr-bg-dark'), hex(AppColorsDark.bg));
      expect(cssVar('mr-text-dark'), hex(AppColorsDark.text));
      expect(cssVar('mr-text-muted-dark'), hex(AppColorsDark.textMuted));
    });

    test('theme-color é o fundo', () {
      final match = RegExp(
        r'<meta name="theme-color" content="(#[0-9A-Fa-f]{6})">',
      ).firstMatch(index);
      expect(match, isNotNull);
      expect(match!.group(1), hex(AppColors.bg));
    });

    test('nenhum hex fora dos tokens no index', () {
      final found = RegExp(r'#[0-9A-Fa-f]{6}\b')
          .allMatches(index)
          .map((match) => match.group(0)!.toUpperCase())
          .toSet();
      expect(found, {
        hex(AppColors.bg),
        hex(AppColors.primary),
        hex(AppColors.textMuted),
        hex(AppColorsDark.bg),
        hex(AppColorsDark.text),
        hex(AppColorsDark.textMuted),
      });
    });

    test('manifest usa o fundo nos dois campos de cor', () {
      final manifest = jsonDecode(manifestSource) as Map<String, dynamic>;
      expect(manifest['background_color'], hex(AppColors.bg));
      expect(manifest['theme_color'], hex(AppColors.bg));
    });
  });

  group('espaçamento da espera (AppSpacing)', () {
    test('gap e padding são os tokens', () {
      expect(cssPx('espera-gap'), AppSpacing.betweenCards);
      expect(cssPx('espera-padding'), AppSpacing.marginTablet);
    });
  });

  group('tipografia da espera (AppTypography/AppTextStyles)', () {
    test('marca segue o displayTitle', () {
      expect(
        cssVar('marca-font-family'),
        quotedFamily([
          AppTypography.displayFontFamily,
          ...AppTypography.displayFontFallback,
        ]),
      );
      expect(cssPx('marca-font-size'), AppTextStyles.displayTitle.fontSize);
      expect(
        double.parse(cssVar('marca-line-height')),
        closeTo(AppTextStyles.displayTitle.height!, 0.0001),
      );
      expect(
        int.parse(cssVar('marca-font-weight')),
        AppTypography.emphasisWeight.value,
      );
    });

    test('frase segue o corpo de interface', () {
      expect(
        cssVar('frase-font-family'),
        startsWith('${quotedFamily([AppTypography.fontFamily])}, '),
      );
      expect(cssPx('frase-font-size'), AppTypography.interfaceBodySize);
      expect(
        double.parse(cssVar('frase-line-height')),
        AppTypography.interfaceLineHeight,
      );
      expect(
        int.parse(cssVar('frase-font-weight')),
        AppTypography.bodyWeight.value,
      );
    });
  });

  group('anti-flash da aparência (#69)', () {
    test('script lê a mesma chave e valores que o Dart grava', () {
      expect(
        index,
        contains("'flutter.${SharedPreferencesAppearanceStore.storageKey}'"),
      );
      for (final preference in AppearancePreference.values) {
        expect(index, contains("'${preference.storedValue}'"));
      }
    });

    test('Sistema segue prefers-color-scheme antes da pintura', () {
      expect(index, contains("(prefers-color-scheme: dark)"));
      expect(index, contains('data-theme="dark"'));
      expect(index, contains('color-scheme: dark'));
      expect(index, contains('--mr-bg: var(--mr-bg-dark);'));
      // O script roda no <head>, antes do bootstrap do Flutter:
      // é isso que impede o flash claro ao abrir no escuro.
      expect(
        index.indexOf('flutter.appearance_preference_v1'),
        lessThan(index.indexOf('flutter_bootstrap.js')),
      );
      expect(
        index.indexOf('flutter.appearance_preference_v1'),
        lessThan(index.indexOf('</head>')),
      );
    });
  });

  test('as regras da espera consomem as variáveis geradas', () {
    for (final declaration in [
      'background: var(--mr-bg);',
      'color: var(--mr-primary);',
      'gap: var(--espera-gap);',
      'padding: var(--espera-padding);',
      'font-family: var(--marca-font-family);',
      'font-size: var(--marca-font-size);',
      'font-weight: var(--marca-font-weight);',
      'line-height: var(--marca-line-height);',
      'font-family: var(--frase-font-family);',
      'font-size: var(--frase-font-size);',
      'font-weight: var(--frase-font-weight);',
      'line-height: var(--frase-line-height);',
      'color: var(--mr-text-muted);',
    ]) {
      expect(index, contains(declaration), reason: 'falta: $declaration');
    }
  });
}
