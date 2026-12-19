import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/mascot.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/responsive_layout.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/typography.dart';
import '../../../../core/text/greeting.dart';
import 'library_header_menu.dart';

/// Topo da Home/Biblioteca: marca serifada à esquerda, atalhos
/// Progresso/Apoie com ícone sobre o rótulo à direita e a saudação
/// serifada em duas linhas — "Olá, nome." (ou "Olá.") e o período do
/// dia pelo relógio local (DESIGN.md §4.2, PDF v2 página 6, G-NI-02,
/// D-06). Sem navegação inferior (G-RD-08). No celular web (<600 px,
/// issue #68) os atalhos moram no menu hambúrguer, como na landing:
/// coruja + marca tocável à esquerda e botão Menu/Fechar à direita;
/// tablet, desktop e nativo ficam como estão.
class LibraryHeader extends StatefulWidget {
  const LibraryHeader({
    required this.onOpenProgress,
    required this.onOpenSupport,
    this.onNewText,
    this.onGoHome,
    this.onOpenAppearance,
    this.greetingName,
    this.isWeb = kIsWeb,
    this.clock = DateTime.now,
    this.routeObserver,
    super.key,
  });

  final VoidCallback onOpenProgress;
  final VoidCallback onOpenSupport;

  /// "+ Novo texto" do menu do celular web (#68); sem ele, o item
  /// só fecha o menu.
  final VoidCallback? onNewText;

  /// Tocar na marca (e no Início do menu) volta para a Home (#68).
  final VoidCallback? onGoHome;

  /// Entrada "Aparência" da web (#69); `null` fora dela. No celular
  /// web ela vive no menu hambúrguer (#68); em tablet/desktop, na
  /// barra superior.
  final VoidCallback? onOpenAppearance;
  final String? greetingName;

  /// Na web, a linha marca/atalhos é a barra superior da faixa
  /// (72 desktop, 64 tablet/celular); no nativo, altura atual.
  final bool isWeb;

  /// Relógio local injetável para testar as fronteiras do período.
  final DateTime Function() clock;
  final RouteObserver<PageRoute<dynamic>>? routeObserver;

  @override
  State<LibraryHeader> createState() => _LibraryHeaderState();
}

class _LibraryHeaderState extends State<LibraryHeader>
    with WidgetsBindingObserver, RouteAware {
  final _menuButtonKey = GlobalKey();
  final _menuFocusNode = FocusNode(debugLabel: 'library-menu-button');
  OverlayEntry? _menuEntry;

  bool get _menuOpen => _menuEntry != null;

  void _toggleMenu() => _menuOpen ? _closeMenu() : _openMenu();

  void _openMenu() {
    if (_menuOpen) return;
    final box = _menuButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final anchorRect = box.localToGlobal(Offset.zero) & box.size;
    final entry = OverlayEntry(
      builder: (context) => LibraryMenuOverlay(
        anchorRect: anchorRect,
        onAction: _closeMenu,
        onDismiss: () => _closeMenu(),
        showAppearance: widget.onOpenAppearance != null,
      ),
    );
    _menuEntry = entry;
    Overlay.of(context).insert(entry);
    HardwareKeyboard.instance.addHandler(_onMenuKey);
    setState(() {});
  }

  /// Fecha o menu; sem destino (Esc, toque fora, botão Fechar,
  /// redimensionar) o foco volta ao botão, como na landing.
  void _closeMenu([LibraryMenuAction? action]) {
    final entry = _menuEntry;
    if (entry == null) return;
    _menuEntry = null;
    entry.remove();
    HardwareKeyboard.instance.removeHandler(_onMenuKey);
    if (mounted) setState(() {});
    switch (action) {
      case LibraryMenuAction.home:
        widget.onGoHome?.call();
      case LibraryMenuAction.progress:
        widget.onOpenProgress();
      case LibraryMenuAction.support:
        widget.onOpenSupport();
      case LibraryMenuAction.newText:
        widget.onNewText?.call();
      case LibraryMenuAction.appearance:
        widget.onOpenAppearance?.call();
      case null:
        if (_menuFocusNode.context != null) _menuFocusNode.requestFocus();
    }
  }

  bool _onMenuKey(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _closeMenu();
      return true;
    }
    return false;
  }

  /// A partir de 600 px os itens voltam para a barra: o menu aberto
  /// fecha ao redimensionar, como na landing.
  void _closeMenuIfNotPhone(bool isPhoneWeb) {
    if (!_menuOpen || isPhoneWeb) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _closeMenu();
    });
  }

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
    _menuEntry?.remove();
    _menuEntry = null;
    HardwareKeyboard.instance.removeHandler(_onMenuKey);
    _menuFocusNode.dispose();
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
    final ambientStyle = DefaultTextStyle.of(context).style;
    final brandStyle = ambientStyle.merge(
      AppTextStyles.displayBrand.copyWith(color: palette.text),
    );
    final labelStyle = ambientStyle.merge(
      theme.textTheme.bodySmall?.copyWith(
        color: palette.text,
        fontWeight: AppTypography.emphasisWeight,
      ),
    );
    final width = MediaQuery.sizeOf(context).width;
    final isPhoneWeb =
        widget.isWeb &&
        ResponsiveLayout.forWidth(width).band == ResponsiveBand.phone;
    _closeMenuIfNotPhone(isPhoneWeb);
    final brand = isPhoneWeb
        ? _phoneBrand(brandStyle)
        : Padding(
            key: const ValueKey('library-header-brand'),
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.betweenCards,
            ),
            child: Text('Meu Ritmo', style: brandStyle),
          );
    // Wrap, não Row: com "Aparência" (#69) o grupo de três pode
    // passar da largura com fonte a 200%; os atalhos quebram para
    // a linha de baixo sem cortar rótulo nem alvo.
    final actions = Wrap(
      key: const ValueKey('library-header-actions'),
      spacing: AppSpacing.minGapBetweenTargets,
      runSpacing: AppSpacing.minGapBetweenTargets,
      alignment: WrapAlignment.end,
      children: [
        _HeaderAction(
          icon: Icons.bar_chart,
          label: 'Progresso',
          labelStyle: labelStyle,
          onPressed: widget.onOpenProgress,
        ),
        _HeaderAction(
          icon: Icons.volunteer_activism,
          label: 'Apoie',
          labelStyle: labelStyle,
          onPressed: widget.onOpenSupport,
        ),
        if (widget.onOpenAppearance case final onOpenAppearance?)
          _HeaderAction(
            icon: Icons.contrast,
            label: 'Aparência',
            labelStyle: labelStyle,
            onPressed: onOpenAppearance,
          ),
      ],
    );
    final menuButton = KeyedSubtree(
      key: _menuButtonKey,
      child: LibraryMenuButton(
        expanded: _menuOpen,
        onPressed: _toggleMenu,
        focusNode: _menuFocusNode,
      ),
    );
    // Fonte grande no celular estreito: marca e Menu empilham, como
    // o modo 3 do topo nativo (#55) — nada é cortado a 200%.
    final stackPhoneBar =
        isPhoneWeb &&
        MediaQuery.textScalerOf(context).scale(1) >=
            LibraryLayout.largeTextScaleThreshold;
    final topBar = stackPhoneBar
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              brand,
              const SizedBox(height: AppSpacing.minGapBetweenTargets),
              Align(alignment: Alignment.centerRight, child: menuButton),
            ],
          )
        : isPhoneWeb
        ? Row(
            children: [
              Expanded(child: brand),
              const SizedBox(width: AppSpacing.minGapBetweenTargets),
              menuButton,
            ],
          )
        : _topBar(
            brand: brand,
            actions: actions,
            brandStyle: brandStyle,
            labelStyle: labelStyle,
            hasAppearance: widget.onOpenAppearance != null,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.isWeb)
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: ResponsiveLayout.forWidth(
                MediaQuery.sizeOf(context).width,
              ).topBarHeight,
            ),
            child: Align(alignment: Alignment.centerLeft, child: topBar),
          )
        else
          topBar,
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

  /// Marca do celular web (#68): coruja + "Meu Ritmo", alvo ≥ 48,
  /// tocar volta para a Home. A coruja é decorativa; quem anuncia
  /// é o rótulo do botão.
  Widget _phoneBrand(TextStyle brandStyle) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: 'Meu Ritmo, início',
        onTap: () => widget.onGoHome?.call(),
        child: ExcludeSemantics(
          child: TextButton(
            key: const ValueKey('library-header-brand'),
            clipBehavior: Clip.none,
            style: libraryTextButtonStyle().copyWith(
              alignment: Alignment.centerLeft,
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(vertical: AppSpacing.grid / 2),
              ),
            ),
            onPressed: () => widget.onGoHome?.call(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Mascot(size: LibraryLayout.menuBrandMascotSize),
                const SizedBox(width: AppSpacing.grid),
                Flexible(child: Text('Meu Ritmo', style: brandStyle)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _topBar({
  required Widget brand,
  required Widget actions,
  required TextStyle brandStyle,
  required TextStyle labelStyle,
  required bool hasAppearance,
}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final measure = _HeaderMeasure.of(
        context,
        brandStyle: brandStyle,
        labelStyle: labelStyle,
        hasAppearance: hasAppearance,
      );
      final gap = AppSpacing.minGapBetweenTargets;
      if (measure.brandWidth + gap + measure.actionsWidth <=
          constraints.maxWidth) {
        return Row(children: [brand, const Spacer(), actions]);
      }
      if (measure.brandWordWidth + gap + measure.actionsWidth <=
          constraints.maxWidth) {
        return Row(
          children: [
            Expanded(child: brand),
            const SizedBox(width: AppSpacing.minGapBetweenTargets),
            actions,
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          brand,
          const SizedBox(height: AppSpacing.minGapBetweenTargets),
          Align(alignment: Alignment.centerRight, child: actions),
        ],
      );
    },
  );
}

/// Atalho do topo: ícone sobre o rótulo pt-BR, alvo ≥ 48 dp
/// (PDF v2, página 6). O rótulo é o nome acessível do botão.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.labelStyle,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final TextStyle labelStyle;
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
          style: libraryTextButtonStyle().copyWith(
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(
                horizontal: LibraryLayout.headerActionHorizontalPadding,
                vertical: AppSpacing.betweenCards / 2,
              ),
            ),
          ),
          clipBehavior: Clip.none,
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: palette.text),
              const SizedBox(height: AppSpacing.grid / 4),
              Text(label, style: labelStyle, softWrap: false, maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}

/// Larguras reais da marca e do grupo de atalhos no estilo, escala e
/// direção atuais (DESIGN.md §4.2). Quem cede primeiro é a marca,
/// quebrando no espaço; depois o grupo desce inteiro e, se ainda
/// não couber (três atalhos a 200%), os atalhos quebram em linhas.
class _HeaderMeasure {
  const _HeaderMeasure({
    required this.brandWidth,
    required this.brandWordWidth,
    required this.actionsWidth,
  });

  factory _HeaderMeasure.of(
    BuildContext context, {
    required TextStyle brandStyle,
    required TextStyle labelStyle,
    required bool hasAppearance,
  }) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final bold = MediaQuery.boldTextOf(context);

    double textWidth(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: bold ? style.copyWith(fontWeight: FontWeight.bold) : style,
        ),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        maxLines: 1,
      )..layout();
      final width = painter.width.ceilToDouble();
      painter.dispose();
      return width;
    }

    double actionWidth(String label) {
      final content = math.max(
        textWidth(label, labelStyle),
        IconTheme.of(context).size ?? 24,
      );
      return math.max(
        AppSpacing.minTouchTarget,
        content + LibraryLayout.headerActionHorizontalPadding * 2,
      );
    }

    return _HeaderMeasure(
      brandWidth: textWidth('Meu Ritmo', brandStyle),
      brandWordWidth: math.max(
        textWidth('Meu', brandStyle),
        textWidth('Ritmo', brandStyle),
      ),
      actionsWidth:
          actionWidth('Progresso') +
          AppSpacing.minGapBetweenTargets +
          actionWidth('Apoie') +
          (hasAppearance
              ? AppSpacing.minGapBetweenTargets + actionWidth('Aparência')
              : 0),
    );
  }

  final double brandWidth;
  final double brandWordWidth;
  final double actionsWidth;
}
