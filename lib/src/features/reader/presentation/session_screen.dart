import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/responsive_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../comprehension/domain/comprehension_record.dart';
import '../../comprehension/presentation/comprehension_screen.dart';
import '../domain/configure_phrase.dart';
import '../domain/reading_text.dart';
import '../viewmodels/session_view_model.dart';
import 'widgets/reader_widgets.dart';
import 'widgets/reading_style.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({
    required this.viewModel,
    required this.autoSpeak,
    required this.onExit,
    required this.onPause,
    this.isWeb = kIsWeb,
    super.key,
  });

  final SessionViewModel viewModel;
  final bool autoSpeak;

  /// Volta à Home/Biblioteca depois de salvar a posição.
  final VoidCallback onExit;

  /// "Terminar sessão" no fim do tempo: abre a Pausa (MR-07).
  final ValueChanged<PauseOpening> onPause;

  /// Barra marca+"Sair da sessão", rótulos de trecho e dica de
  /// teclado são da web (#67); fora dela, a tela é a de hoje.
  final bool isWeb;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen>
    with WidgetsBindingObserver {
  bool _exiting = false;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _currentBlockKey = GlobalKey();
  int _lastBlockIndex = 0;
  int _manualMoveEpoch = 0;
  final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'session-keyboard',
  );

  SessionViewModel get viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastBlockIndex = viewModel.blockIndex;
    viewModel.addListener(_handleBlockChange);
    viewModel.start(autoSpeak: widget.autoSpeak);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _revealCurrentBlock(animate: false),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    viewModel.removeListener(_handleBlockChange);
    _keyboardFocusNode.dispose();
    _scrollController.dispose();
    viewModel.dispose();
    super.dispose();
  }

  /// Troca de trecho (manual ou pela voz) recoloca o viewport no trecho
  /// atual: com o trecho anterior mais alto que a área de leitura, o
  /// atual ficaria inteiro fora da vista. Os vizinhos continuam acima
  /// e abaixo, acessíveis por rolagem.
  void _handleBlockChange() {
    final blockIndex = viewModel.blockIndex;
    if (blockIndex == _lastBlockIndex) return;
    _lastBlockIndex = blockIndex;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _revealCurrentBlock(animate: true),
    );
  }

  void _revealCurrentBlock({required bool animate}) {
    final blockContext = _currentBlockKey.currentContext;
    if (blockContext == null) return;
    final media = MediaQuery.of(blockContext);
    final reduceMotion = media.disableAnimations || media.accessibleNavigation;
    unawaited(
      Scrollable.ensureVisible(
        blockContext,
        alignment: 0,
        duration: animate && !reduceMotion
            ? const Duration(milliseconds: 200)
            : Duration.zero,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        unawaited(viewModel.onAppBackgrounded());
      case AppLifecycleState.resumed:
        viewModel.onAppResumed();
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Avanço manual anuncia a nova posição uma vez ao leitor de tela;
  /// a troca automática pela voz não anuncia (UX-MR06-04). Toques
  /// seguidos anunciam só a posição final.
  Future<void> _moveManually(Future<void> Function() move) async {
    final epoch = ++_manualMoveEpoch;
    final before = viewModel.blockIndex;
    await move();
    if (!mounted || epoch != _manualMoveEpoch) return;
    if (viewModel.blockIndex == before) return;
    // Avanço que abriu a Compreensão não anuncia posição: o
    // cabeçalho da pergunta é o anúncio, e a volta anuncia uma vez.
    if (viewModel.mode == SessionMode.comprehension) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        sessionPositionPhrase(viewModel.blockIndex, viewModel.text.totalBlocks),
        Directionality.of(context),
      ),
    );
  }

  /// Responder/pular volta à Sessão: anúncio de posição uma vez
  /// só quando a voz não retoma falando, e o trecho revelado
  /// pós-frame (o índice já mudou durante a pergunta).
  void _resolveComprehension(ComprehensionAnswer answer) {
    final resolution = viewModel.resolveComprehension(answer);
    if (resolution == ComprehensionResolution.ignored) return;
    if (resolution == ComprehensionResolution.nextBlockSilent) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          '${sessionPositionPhrase(viewModel.blockIndex, viewModel.text.totalBlocks)}.',
          Directionality.of(context),
        ),
      );
    }
    if (resolution == ComprehensionResolution.nextBlockSilent ||
        resolution == ComprehensionResolution.nextBlockSpeaking) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _revealCurrentBlock(animate: false),
      );
    }
  }

  void _exitComprehension() => unawaited(_exit());

  Future<void> _exit() async {
    if (_exiting) return;
    _exiting = true;
    await viewModel.exit();
    if (mounted) widget.onExit();
  }

  Future<void> _goToPause() async {
    if (_exiting) return;
    _exiting = true;
    final opening = await viewModel.finishByTime();
    if (mounted && opening != null) widget.onPause(opening);
  }

  /// Teclado como atalho, nunca obrigação (#67): setas trocam de
  /// trecho e Espaço alterna a voz. Espaço só age quando o foco é
  /// o da própria Sessão — com um botão focado, Espaço/Enter
  /// continuam ativando o botão, como em qualquer tela. Sem
  /// repetição ao segurar a tecla.
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final mode = viewModel.mode;
    final reading =
        mode == SessionMode.visual ||
        mode == SessionMode.paused ||
        mode == SessionMode.speaking ||
        mode == SessionMode.voiceFailed;
    if (!reading) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        if (viewModel.isFirstBlock) return KeyEventResult.ignored;
        unawaited(_moveManually(viewModel.previousBlockAction));
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowRight:
        if (viewModel.isLastBlock) return KeyEventResult.ignored;
        unawaited(_moveManually(viewModel.nextBlockAction));
        return KeyEventResult.handled;
      case LogicalKeyboardKey.space:
        if (!_keyboardFocusNode.hasPrimaryFocus || !_hasVoice) {
          return KeyEventResult.ignored;
        }
        unawaited(viewModel.toggleVoice());
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_exit());
      },
      child: Scaffold(
        backgroundColor: palette.bg,
        body: SafeArea(
          child: Focus(
            focusNode: _keyboardFocusNode,
            autofocus: true,
            onKeyEvent: _handleKeyEvent,
            child: Semantics(
              explicitChildNodes: true,
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) => _body(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    // Compreensão é troca de corpo dentro desta rota: a pilha
    // continua [Home, Sessão], voltar do sistema sai para a Home
    // e nenhuma pergunta ressuscita pelo voltar.
    final presentation = viewModel.pendingPresentation;
    if (viewModel.mode == SessionMode.comprehension && presentation != null) {
      return ComprehensionScreen(
        key: ObjectKey(presentation),
        presentation: presentation,
        onResolve: _resolveComprehension,
        onExit: _exitComprehension,
      );
    }
    final palette = AppPalette.of(context);
    final margin = readerMargin(context);
    final mode = viewModel.mode;
    // Fonte grande: respiros menores e corpo rolável (ver
    // _bodyColumn) para nada cortar a 200% em tela compacta.
    final largeText = AppTextScale.isLarge(context);
    final sectionGap = largeText
        ? AppSpacing.betweenCards
        : AppSpacing.betweenSections;
    final cardGap = largeText ? AppSpacing.grid : AppSpacing.cardPadding;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        margin,
        largeText ? AppSpacing.betweenCards : AppSpacing.betweenSections,
        margin,
        largeText ? AppSpacing.cardPadding : ReaderLayout.screenBottomPadding,
      ),
      child: _bodyColumn(
        context,
        largeText: largeText,
        children: [
          _topBar(context),
          if (widget.isWeb) ...[
            SizedBox(height: cardGap),
            _webTitleRow(context),
          ],
          SizedBox(height: cardGap),
          // Ouvinte estreito do timer: a barra só redesenha quando o
          // minuto exibido muda, nunca a cada palavra destacada.
          ListenableBuilder(
            listenable: viewModel.timer,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReaderProgressBar(
                  fraction: viewModel.timer.fraction,
                  height: AppRadius.timeBarHeight,
                ),
                // Na web os minutos já estão na linha do título.
                if (!widget.isWeb) ...[
                  const SizedBox(height: AppSpacing.grid),
                  Semantics(
                    label:
                        '${viewModel.timer.minutesRemaining} minutos restantes',
                    child: ExcludeSemantics(
                      child: Text(
                        '${viewModel.timer.minutesRemaining} min restantes',
                        style: AppTextStyles.cardTitle.copyWith(
                          color: palette.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: cardGap),
          Text(
            sessionPositionPhrase(
              viewModel.blockIndex,
              viewModel.text.totalBlocks,
            ),
            style: secondaryStyle(palette),
          ),
          const SizedBox(height: AppSpacing.betweenCards),
          if (largeText)
            SizedBox(
              height:
                  (MediaQuery.sizeOf(context).height *
                          ReaderLayout.largeTextCardHeightFraction)
                      .clamp(
                        ReaderLayout.largeTextCardMinHeight,
                        ReaderLayout.largeTextCardMaxHeight,
                      ),
              child: _readingCard(context),
            )
          else
            Expanded(child: _readingCard(context)),
          if (mode == SessionMode.voiceFailed) ...[
            const SizedBox(height: AppSpacing.cardPadding),
            CalmMessageBox(
              message: 'A voz parou. Você pode continuar lendo sem voz.',
              action: SecondaryReaderButton(
                label: 'Tentar a voz de novo',
                minHeight: AppSpacing.minTouchTarget,
                onPressed: () => unawaited(viewModel.retryVoice()),
              ),
            ),
          ],
          SizedBox(height: sectionGap),
          if (mode == SessionMode.finished)
            _finished(context)
          else if (mode == SessionMode.timeUp)
            _timeUp(context)
          else ...[
            _controls(context),
            if (widget.isWeb &&
                MediaQuery.sizeOf(context).width >=
                    ResponsiveLayout.tabletBreakpoint) ...[
              const SizedBox(height: AppSpacing.betweenCards),
              ExcludeSemantics(
                child: Text(
                  'Teclado: Espaço pausa a voz · setas trocam de trecho',
                  textAlign: TextAlign.center,
                  style: secondaryStyle(palette),
                ),
              ),
            ],
            if (viewModel.showFinishButton) ...[
              const SizedBox(height: AppSpacing.cardPadding),
              SecondaryReaderButton(
                label: 'Terminar a leitura',
                onPressed: viewModel.finishReading,
              ),
            ],
            SizedBox(height: cardGap),
            SecondaryReaderButton(
              label: 'Pausar sessão',
              onPressed: () => unawaited(_exit()),
            ),
          ],
        ],
      ),
    );
  }

  /// Fonte grande: o corpo rola como um todo, com o cartão em
  /// altura proporcional à tela, para título em duas linhas,
  /// controles empilhados e "Terminar a leitura" nunca cortarem
  /// em tela compacta a 200%.
  Widget _bodyColumn(
    BuildContext context, {
    required bool largeText,
    required List<Widget> children,
  }) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (!largeText) return column;
    return SingleChildScrollView(child: column);
  }

  /// Na web a navegação some (#67, protótipo p. 4): barra só com a
  /// marca e "Sair da sessão" — sem mascote, sem hambúrguer. O
  /// título e os minutos descem para [_webTitleRow].
  Widget _webTopBar(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: ExcludeSemantics(
            child: Text(
              'Meu Ritmo',
              style: AppTextStyles.displayBrand.copyWith(color: palette.text),
            ),
          ),
        ),
        TextButton(
          onPressed: () => unawaited(_exit()),
          style: TextButton.styleFrom(
            foregroundColor: palette.text,
            minimumSize: const Size(
              AppSpacing.minTouchTarget,
              AppSpacing.minTouchTarget,
            ),
            backgroundBuilder: focusRingBackgroundBuilder(
              radius: AppRadius.button,
            ),
          ),
          child: Text(
            'Sair da sessão',
            style: AppTextStyles.interfaceBody.copyWith(
              color: palette.text,
              fontWeight: AppTypography.emphasisWeight,
            ),
          ),
        ),
      ],
    );
  }

  Widget _webTitleRow(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            label: viewModel.text.title,
            child: ExcludeSemantics(
              child: Text(
                viewModel.text.title,
                style: AppTextStyles.cardTitle.copyWith(color: palette.text),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.grid),
        ListenableBuilder(
          listenable: viewModel.timer,
          builder: (context, _) => Semantics(
            label: '${viewModel.timer.minutesRemaining} minutos restantes',
            child: ExcludeSemantics(
              child: Text(
                '${viewModel.timer.minutesRemaining} min restantes',
                style: secondaryStyle(palette),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _topBar(BuildContext context) {
    if (widget.isWeb) return _webTopBar(context);
    final palette = AppPalette.of(context);
    final largeText = AppTextScale.isLarge(context);
    final exitButton = TextButton(
      onPressed: () => unawaited(_exit()),
      style: TextButton.styleFrom(
        foregroundColor: palette.text,
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
      child: Text(
        'Sair',
        style: AppTextStyles.interfaceBody.copyWith(
          color: palette.text,
          fontWeight: AppTypography.emphasisWeight,
        ),
      ),
    );
    final minutes = ListenableBuilder(
      listenable: viewModel.timer,
      builder: (context, _) => ExcludeSemantics(
        child: Text(
          '${viewModel.timer.minutesRemaining} min',
          style: AppTextStyles.interfaceBody.copyWith(
            color: palette.text,
            fontWeight: AppTypography.emphasisWeight,
          ),
        ),
      ),
    );
    final title = Semantics(
      label: viewModel.text.title,
      child: ExcludeSemantics(
        child: Text(
          viewModel.text.title,
          maxLines: largeText ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          textAlign: largeText ? TextAlign.start : TextAlign.center,
          style: AppTextStyles.interfaceBody.copyWith(
            color: palette.text,
            fontWeight: AppTypography.emphasisWeight,
          ),
        ),
      ),
    );
    if (largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: exitButton,
                ),
              ),
              const SizedBox(width: AppSpacing.grid),
              Flexible(
                child: Align(alignment: Alignment.centerRight, child: minutes),
              ),
            ],
          ),
          title,
        ],
      );
    }
    return Row(
      children: [
        SizedBox(width: ReaderLayout.topBarSideWidth, child: exitButton),
        Expanded(child: title),
        SizedBox(
          width: ReaderLayout.topBarSideWidth,
          child: Align(alignment: Alignment.centerRight, child: minutes),
        ),
      ],
    );
  }

  Widget _readingCard(BuildContext context) {
    final palette = AppPalette.of(context);
    final focus = viewModel.preferences.focusMode;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ReaderLayout.contentMaxWidthFor(
            MediaQuery.sizeOf(context).width,
          ),
        ),
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(ReaderLayout.readingCardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (viewModel.previousBlock != null) ...[
                _neighborText(context, viewModel.previousBlock!, focus),
                const SizedBox(height: AppSpacing.cardPadding),
              ],
              SizedBox(key: _currentBlockKey, child: _currentText(context)),
              if (viewModel.nextBlock != null) ...[
                const SizedBox(height: AppSpacing.cardPadding),
                _neighborText(context, viewModel.nextBlock!, focus),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _neighborText(
    BuildContext context,
    ReadingBlock block,
    bool focusMode,
  ) {
    final palette = AppPalette.of(context);
    return Text(
      block.content,
      style: readingTextStyle(palette, viewModel.preferences, muted: focusMode),
    );
  }

  Widget _currentText(BuildContext context) {
    // Ouvinte estreito do destaque: trocar de palavra redesenha só
    // este trecho, sem rebuild da tela toda.
    return ValueListenableBuilder<int?>(
      valueListenable: viewModel.highlightedTokenListenable,
      builder: (context, highlighted, _) =>
          _currentTextWithHighlight(context, highlighted),
    );
  }

  Widget _currentTextWithHighlight(BuildContext context, int? highlighted) {
    final palette = AppPalette.of(context);
    final style = readingTextStyle(palette, viewModel.preferences);
    final content = viewModel.currentBlock.content;
    if (highlighted == null) {
      return Text(content, style: style);
    }
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final token in viewModel.currentTokens) {
      if (token.start > cursor) {
        spans.add(TextSpan(text: content.substring(cursor, token.start)));
      }
      spans.add(
        TextSpan(
          text: content.substring(token.start, token.end),
          style: token.index == highlighted
              ? TextStyle(backgroundColor: palette.highlight)
              : null,
        ),
      );
      cursor = token.end;
    }
    if (cursor < content.length) {
      spans.add(TextSpan(text: content.substring(cursor)));
    }
    return Semantics(
      label: content,
      child: ExcludeSemantics(
        child: Text.rich(TextSpan(style: style, children: spans)),
      ),
    );
  }

  /// Anterior / voz / Próximo com ícone e rótulo pt-BR visível
  /// (página 9). A fonte grande empilha pílulas largas em vez de
  /// cortar o rótulo.
  Widget _controls(BuildContext context) {
    final speaking = viewModel.mode == SessionMode.speaking;
    final voiceLabel = speaking
        ? (widget.isWeb ? 'Pausar a voz' : 'Pausar voz')
        : 'Ouvir';
    final previousLabel = widget.isWeb ? 'Trecho anterior' : 'Anterior';
    final nextLabel = widget.isWeb ? 'Próximo trecho' : 'Próximo';
    final previousSemantic = widget.isWeb
        ? 'Trecho anterior'
        : 'Parágrafo anterior';
    final nextSemantic = widget.isWeb ? 'Próximo trecho' : 'Próximo parágrafo';
    if (AppTextScale.isLarge(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ControlPill(
            icon: Icons.chevron_left,
            label: previousLabel,
            semanticLabel: previousSemantic,
            enabled: !viewModel.isFirstBlock,
            primary: false,
            onPressed: () =>
                unawaited(_moveManually(viewModel.previousBlockAction)),
          ),
          const SizedBox(height: AppSpacing.grid),
          _ControlPill(
            icon: speaking ? Icons.pause : Icons.play_arrow,
            label: voiceLabel,
            semanticLabel: _voiceSemanticLabel,
            enabled: _hasVoice,
            primary: true,
            onPressed: () => unawaited(viewModel.toggleVoice()),
          ),
          const SizedBox(height: AppSpacing.grid),
          _ControlPill(
            icon: Icons.chevron_right,
            label: nextLabel,
            semanticLabel: nextSemantic,
            enabled: !viewModel.isLastBlock,
            primary: false,
            onPressed: () =>
                unawaited(_moveManually(viewModel.nextBlockAction)),
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _LabeledControl(
            label: previousLabel,
            enabled: !viewModel.isFirstBlock,
            button: _ArrowButton(
              icon: Icons.chevron_left,
              semanticLabel: previousSemantic,
              enabled: !viewModel.isFirstBlock,
              onPressed: () =>
                  unawaited(_moveManually(viewModel.previousBlockAction)),
            ),
          ),
        ),
        Expanded(
          child: _LabeledControl(
            label: voiceLabel,
            enabled: _hasVoice,
            button: _voiceButton(context),
          ),
        ),
        Expanded(
          child: _LabeledControl(
            label: nextLabel,
            enabled: !viewModel.isLastBlock,
            button: _ArrowButton(
              icon: Icons.chevron_right,
              semanticLabel: nextSemantic,
              enabled: !viewModel.isLastBlock,
              onPressed: () =>
                  unawaited(_moveManually(viewModel.nextBlockAction)),
            ),
          ),
        ),
      ],
    );
  }

  bool get _hasVoice =>
      viewModel.preferences.voiceEnabled &&
      viewModel.voiceAvailable &&
      viewModel.mode != SessionMode.voiceFailed;

  String get _voiceSemanticLabel {
    if (!_hasVoice) {
      return viewModel.preferences.voiceEnabled
          ? 'Ouvir, voz não disponível'
          : 'Ouvir, voz desligada';
    }
    return viewModel.mode == SessionMode.speaking ? 'Pausar a voz' : 'Ouvir';
  }

  Widget _voiceButton(BuildContext context) {
    final palette = AppPalette.of(context);
    final speaking = viewModel.mode == SessionMode.speaking;
    return SemanticReaderButton(
      semanticLabel: _voiceSemanticLabel,
      enabled: _hasVoice,
      onPressed: () => unawaited(viewModel.toggleVoice()),
      style: ElevatedButton.styleFrom(
        backgroundColor: _hasVoice ? palette.primary : palette.surface2,
        foregroundColor: _hasVoice ? palette.primaryText : palette.textMuted,
        disabledBackgroundColor: palette.surface2,
        disabledForegroundColor: palette.textMuted,
        elevation: 0,
        fixedSize: const Size(
          ReaderLayout.voiceButtonSize,
          ReaderLayout.voiceButtonSize,
        ),
        minimumSize: const Size(
          ReaderLayout.voiceButtonSize,
          ReaderLayout.voiceButtonSize,
        ),
        padding: EdgeInsets.zero,
        shape: const CircleBorder(),
        backgroundBuilder: focusRingBackgroundBuilder(
          radius: ReaderLayout.voiceButtonSize / 2,
        ),
      ),
      child: Icon(
        speaking ? Icons.pause : Icons.play_arrow,
        size: ReaderLayout.voiceIconSize,
      ),
    );
  }

  Widget _finished(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(color: palette.border),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Semantics(
            liveRegion: true,
            label: finishedSemanticPhrase(viewModel.text.totalBlocks),
            child: ExcludeSemantics(
              child: Text(
                finishedPhrase(viewModel.text.totalBlocks),
                style: AppTextStyles.cardTitle.copyWith(color: palette.text),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        PrimaryReaderButton(
          label: 'Voltar para a biblioteca',
          onPressed: () => unawaited(_exit()),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        SecondaryReaderButton(
          label: 'Ler de novo',
          onPressed: viewModel.readAgain,
        ),
      ],
    );
  }

  Widget _timeUp(BuildContext context) {
    final largeText = AppTextScale.isLarge(context);
    final continueButton = PrimaryReaderButton(
      label: 'Continuar mais 5 min',
      onPressed: () => unawaited(viewModel.continueFiveMore()),
    );
    final endButton = SecondaryReaderButton(
      label: 'Terminar sessão',
      onPressed: () => unawaited(_goToPause()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CalmMessageBox(
          message:
              'Tempo da sessão terminado. '
              'Você pode continuar ou parar por aqui.',
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        if (largeText) ...[
          continueButton,
          const SizedBox(height: AppSpacing.betweenCards),
          endButton,
        ] else
          Row(
            children: [
              Expanded(child: continueButton),
              const SizedBox(width: AppSpacing.betweenCards),
              Expanded(child: endButton),
            ],
          ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.semanticLabel,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SemanticReaderButton(
      semanticLabel: semanticLabel,
      enabled: enabled,
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: enabled ? palette.surface : palette.surface2,
        foregroundColor: enabled ? palette.text : palette.textMuted,
        disabledBackgroundColor: palette.surface2,
        disabledForegroundColor: palette.textMuted,
        elevation: 0,
        fixedSize: const Size(
          AppSpacing.primaryButtonMinHeight,
          AppSpacing.primaryButtonMinHeight,
        ),
        minimumSize: const Size(
          AppSpacing.primaryButtonMinHeight,
          AppSpacing.primaryButtonMinHeight,
        ),
        padding: EdgeInsets.zero,
        shape: CircleBorder(side: BorderSide(color: palette.border)),
        backgroundBuilder: focusRingBackgroundBuilder(
          radius: AppSpacing.primaryButtonMinHeight / 2,
        ),
      ),
      child: Icon(icon, size: ReaderLayout.controlIconSize),
    );
  }
}

/// Botão circular centrado na altura do botão de voz, com o rótulo
/// visível abaixo; o rótulo é visual, a semântica vive no botão.
class _LabeledControl extends StatelessWidget {
  const _LabeledControl({
    required this.label,
    required this.enabled,
    required this.button,
  });

  final String label;
  final bool enabled;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      children: [
        SizedBox(
          height: ReaderLayout.voiceButtonSize,
          child: Center(child: button),
        ),
        const SizedBox(height: ReaderLayout.controlLabelGap),
        ExcludeSemantics(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.secondary.copyWith(
              color: enabled ? palette.text : palette.textMuted,
              fontWeight: AppTypography.emphasisWeight,
            ),
          ),
        ),
      ],
    );
  }
}

/// Controle em pílula larga para fonte grande: ícone e rótulo
/// dentro do alvo, sem corte.
class _ControlPill extends StatelessWidget {
  const _ControlPill({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.enabled,
    required this.primary,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final bool enabled;
  final bool primary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final background = !enabled
        ? palette.surface2
        : primary
        ? palette.primary
        : palette.surface;
    final foreground = !enabled
        ? palette.textMuted
        : primary
        ? palette.primaryText
        : palette.text;
    return SemanticReaderButton(
      semanticLabel: semanticLabel,
      enabled: enabled,
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: palette.surface2,
        disabledForegroundColor: palette.textMuted,
        elevation: 0,
        minimumSize: const Size.fromHeight(AppSpacing.primaryButtonMinHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          side: BorderSide(color: primary ? background : palette.border),
        ),
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: ReaderLayout.controlIconSize),
          const SizedBox(width: AppSpacing.grid),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.button,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
