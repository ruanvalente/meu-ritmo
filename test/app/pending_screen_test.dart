import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/pending_screen.dart';
import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';

void main() {
  testWidgets('placeholder preserva título, mr e detail, sem controles', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PendingScreen(
          title: 'Configurar Leitura',
          mr: 'MR-05',
          detail: 'A Cigarra e a Formiga',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Configurar Leitura — a implementar (MR-05).'),
      findsOneWidget,
    );
    expect(find.text('A Cigarra e a Formiga'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('voltar ≥ 48 dp e funciona; margem de 20 dp', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const PendingScreen(title: 'Apoie', mr: 'MR-10'),
              ),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Apoie — a implementar (MR-10).'), findsOneWidget);
    final back = find.byType(BackButton);
    expect(back, findsOneWidget);
    final size = tester.getSize(back);
    expect(size.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    expect(size.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    expect(
      tester.getRect(find.text('Apoie — a implementar (MR-10).')).left,
      AppSpacing.marginPhone + 1 + 16,
    );

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
  });

  testWidgets('fonte a 200% sem transbordar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const PendingScreen(
          title: 'Progresso/Relatório',
          mr: 'MR-09',
          detail: 'Um título bem comprido de texto para testar a quebra',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
