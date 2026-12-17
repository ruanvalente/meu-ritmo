import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/typography.dart';
import '../../../../core/text/greeting.dart';

/// Topo da Home/Biblioteca: marca serifada à esquerda, atalhos
/// Progresso/Apoie com ícone sobre o rótulo à direita e a saudação
/// serifada em duas linhas — "Olá, nome." (ou "Olá.") e o período do
/// dia pelo relógio local (DESIGN.md §4.2, PDF v2 página 6, G-NI-02,
/// D-06). Sem navegação inferior (G-RD-08).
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
    final brand = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.betweenCards),
      child: Text(
        'Meu Ritmo',
        style: AppTextStyles.displayBrand.copyWith(color: palette.text),
      ),
    );
    final actions = Wrap(
      spacing: AppSpacing.minGapBetweenTargets,
      children: [
        _HeaderAction(
          icon: Icons.bar_chart,
          label: 'Progresso',
          onPressed: widget.onOpenProgress,
        ),
        _HeaderAction(
          icon: Icons.volunteer_activism,
          label: 'Apoie',
          onPressed: widget.onOpenSupport,
        ),
      ],
    );
    // Marca e atalhos dividem a linha em qualquer escala: os dois
    // lados quebram por dentro, sem cortar rótulo.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(child: brand),
            const SizedBox(width: AppSpacing.minGapBetweenTargets),
            Flexible(
              child: Align(alignment: Alignment.centerRight, child: actions),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.grid),
        Semantics(
          header: true,
          label: '$firstLine $secondLine',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstLine,
                  style: AppTextStyles.displayTitle.copyWith(
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: AppSpacing.grid / 2),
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

/// Atalho do topo: ícone sobre o rótulo pt-BR, alvo ≥ 48 dp
/// (PDF v2, página 6). O rótulo é o nome acessível do botão.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: TextButton(
          style: libraryTextButtonStyle(),
          clipBehavior: Clip.none,
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: palette.text),
              const SizedBox(height: AppSpacing.grid / 4),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.text,
                  fontWeight: AppTypography.emphasisWeight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
