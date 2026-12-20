import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/library_header.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

const _notice =
    'Versão web em construção: nesta etapa, sua biblioteca fica só '
    'enquanto esta página está aberta.';

Widget _home({required bool isWeb}) => MaterialApp(
  theme: AppTheme.light,
  home: LibraryScreen(
    viewModel: LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(1)),
      ),
    ),
    onNewText: () {},
    onOpenText: (_) {},
    onOpenProgress: () {},
    onOpenSupport: () {},
    isWeb: isWeb,
    clock: () => DateTime(2026, 12, 19, 9),
  ),
);

void main() {
  testWidgets('biblioteca web persiste: aviso de efêmera não aparece mais', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_home(isWeb: true));
    await tester.pumpAndSettle();
    expect(find.text(_notice), findsNothing);

    await tester.pumpWidget(_home(isWeb: false));
    await tester.pumpAndSettle();
    expect(find.text(_notice), findsNothing);
  });

  testWidgets('barra do cabeçalho tem altura mínima da faixa só na web', (
    tester,
  ) async {
    Future<double> headerHeight(double width, bool isWeb) async {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: LibraryHeader(
                  onOpenProgress: () {},
                  onOpenSupport: () {},
                  isWeb: isWeb,
                  clock: () => DateTime(2026, 12, 19, 9),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return tester.getSize(find.byType(LibraryHeader)).height;
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // A barra nativa mede menos que o mínimo da faixa; na web ela
    // cresce até 72 (desktop) ou 64 (tablet/celular).
    final desktopNative = await headerHeight(1440, false);
    final desktopWeb = await headerHeight(1440, true);
    // Barra nativa mede 54; web sobe ao mínimo da faixa
    expect(desktopWeb - desktopNative, 72 - 54);
    final tabletNative = await headerHeight(768, false);
    final tabletWeb = await headerHeight(768, true);
    expect(tabletWeb - tabletNative, 64 - 54);
    final phoneNative = await headerHeight(430, false);
    final phoneWeb = await headerHeight(430, true);
    // No celular web os atalhos moram no menu hambúrguer (#68): a
    // barra compacta de 64 fica mais baixa que o topo nativo, onde
    // marca e atalhos empilham. A altura mínima nunca encolhe a barra.
    expect(phoneWeb, lessThan(phoneNative));
    expect(find.text('Menu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
