import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/text/greeting.dart';

/// Topo fixo da Home/Biblioteca: ações com ícone e rótulo visível e a
/// saudação em duas linhas — "Olá, nome." (ou "Olá.") e o período do
/// dia pelo relógio local (DESIGN.md §4.2, G-NI-02, D-06).
class LibraryHeader extends StatefulWidget {
  const LibraryHeader({
    required this.onOpenProgress,
    required this.onOpenSupport,
    this.greetingName,
    this.clock = DateTime.now,
    this.routeObserver,
    super.key,
  });

  final VoidCallback onOpenProgress;
  final VoidCallback onOpenSupport;
  final String? greetingName;

  /// Relógio local injetável para testar as fronteiras do período.
  final DateTime Function() clock;
  final RouteObserver<PageRoute<dynamic>>? routeObserver;

  @override
  State<LibraryHeader> createState() => _LibraryHeaderState();
}

class _LibraryHeaderState extends State<LibraryHeader>
    with WidgetsBindingObserver, RouteAware {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  RouteObserver<PageRoute<dynamic>>? _subscribedObserver;
  PageRoute<dynamic>? _subscribedRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final pageRoute = route is PageRoute<dynamic> ? route : null;
    if (identical(_subscribedObserver, widget.routeObserver) &&
        identical(_subscribedRoute, pageRoute)) {
      return;
    }
    _subscribedObserver?.unsubscribe(this);
    _subscribedObserver = widget.routeObserver;
    _subscribedRoute = pageRoute;
    if (pageRoute != null) {
      _subscribedObserver?.subscribe(this, pageRoute);
    }
  }

  @override
  void dispose() {
    _subscribedObserver?.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Atualização silenciosa ao retomar/mostrar a Home: sem Timer, sem
  /// som, sem animação — o período só muda na próxima exibição.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void didPopNext() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final name = widget.greetingName;
    final firstLine = name == null ? 'Olá.' : 'Olá, $name.';
    final period = dayPeriodGreeting(dayPeriodForHour(widget.clock().hour));
    final secondLine = '$period. O que você quer ler hoje?';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          spacing: AppSpacing.minGapBetweenTargets,
          overflowSpacing: AppSpacing.minGapBetweenTargets,
          children: [
            TextButton.icon(
              style: libraryTextButtonStyle(),
              clipBehavior: Clip.none,
              onPressed: widget.onOpenProgress,
              icon: const Icon(Icons.bar_chart),
              label: const Text('Progresso'),
            ),
            TextButton.icon(
              style: libraryTextButtonStyle(),
              clipBehavior: Clip.none,
              onPressed: widget.onOpenSupport,
              icon: const Icon(Icons.volunteer_activism),
              label: const Text('Apoie'),
            ),
          ],
        ),
        Semantics(
          header: true,
          label: '$firstLine $secondLine',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstLine,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: palette.text,
                  ),
                ),
                Text(
                  secondLine,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
