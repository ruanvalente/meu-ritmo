import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

void main() {
  testWidgets('headers, botões e cartões expõem semântica', (tester) async {
    final handle = tester.ensureSemantics();

    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LibraryScreen(
          viewModel: viewModel,
          onNewText: () {},
          onOpenText: (_) {},
          onOpenProgress: () {},
          onOpenSupport: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.text('Olá')),
      isSemantics(isHeader: true, label: 'Olá'),
    );
    expect(
      tester.getSemantics(find.text('Textos prontos')),
      isSemantics(isHeader: true, label: 'Textos prontos'),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Progresso')),
      isSemantics(isButton: true, label: 'Progresso'),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Apoie')),
      isSemantics(isButton: true, label: 'Apoie'),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Pronto 0')),
      isSemantics(isButton: true),
    );

    handle.dispose();
  });
}
