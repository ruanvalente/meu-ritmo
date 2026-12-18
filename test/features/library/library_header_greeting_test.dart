import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/library_header.dart';

import '../../fakes/app_fonts.dart';

Widget _app({
  String? name,
  required DateTime now,
  double textScale = 1,
  RouteObserver<PageRoute<dynamic>>? routeObserver,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    navigatorObservers: [?routeObserver],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: LibraryHeader(
          onOpenProgress: () {},
          onOpenSupport: () {},
          greetingName: name,
          clock: () => now,
          routeObserver: routeObserver,
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);
  group('saudação da Home (DESIGN.md §4.2)', () {
    final periods = <(int, int, String)>[
      (4, 59, 'Boa noite'),
      (5, 0, 'Bom dia'),
      (11, 59, 'Bom dia'),
      (12, 0, 'Boa tarde'),
      (17, 59, 'Boa tarde'),
      (18, 0, 'Boa noite'),
    ];
    for (final (hour, minute, period) in periods) {
      testWidgets('com nome às ${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')} é $period', (tester) async {
        await tester.pumpWidget(
          _app(name: 'Maria', now: DateTime(2026, 12, 12, hour, minute)),
        );

        expect(find.text('Olá, Maria.'), findsOneWidget);
        expect(find.text('$period. O que você quer ler hoje?'), findsOneWidget);
      });
    }

    testWidgets('sem nome é "Olá." sem substituto genérico', (tester) async {
      await tester.pumpWidget(_app(now: DateTime(2026, 12, 12, 9)));

      expect(find.text('Olá.'), findsOneWidget);
      expect(find.text('Bom dia. O que você quer ler hoje?'), findsOneWidget);
      expect(find.textContaining('leitor'), findsNothing);
      expect(find.textContaining('visitante'), findsNothing);
    });

    testWidgets('nome longo inteiro, sem truncar, a 200%', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        _app(
          name: 'Maria Clara de Souza',
          now: DateTime(2026, 12, 12, 15),
          textScale: 2,
        ),
      );
      await tester.pumpAndSettle();

      final greeting = tester.widget<Text>(
        find.text('Olá, Maria Clara de Souza.'),
      );
      expect(greeting.maxLines, isNull);
      expect(greeting.overflow, isNull);
      expect(find.textContaining('…'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('período atualiza ao retomar o app, sem Timer', (tester) async {
      var now = DateTime(2026, 12, 12, 17, 59);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: LibraryHeader(
              onOpenProgress: () {},
              onOpenSupport: () {},
              greetingName: 'Maria',
              clock: () => now,
            ),
          ),
        ),
      );
      expect(find.text('Boa tarde. O que você quer ler hoje?'), findsOneWidget);

      now = DateTime(2026, 12, 12, 18);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(find.text('Boa noite. O que você quer ler hoje?'), findsOneWidget);
    });

    testWidgets('período atualiza ao voltar para a Home', (tester) async {
      var now = DateTime(2026, 12, 12, 11, 59);
      final observer = RouteObserver<PageRoute<dynamic>>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          navigatorObservers: [observer],
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  LibraryHeader(
                    onOpenProgress: () {},
                    onOpenSupport: () {},
                    greetingName: 'Maria',
                    clock: () => now,
                    routeObserver: observer,
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('Outra')),
                      ),
                    ),
                    child: const Text('Abrir'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Bom dia. O que você quer ler hoje?'), findsOneWidget);

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      now = DateTime(2026, 12, 12, 12);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      expect(find.text('Boa tarde. O que você quer ler hoje?'), findsOneWidget);
    });
  });
}
