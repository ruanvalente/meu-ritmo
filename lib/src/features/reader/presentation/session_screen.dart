import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/reader_layout.dart';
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
    super.key,
  });

  final SessionViewModel viewModel;
  final bool autoSpeak;

  /// Volta à Home/Biblioteca depois de salvar a posição.
  final VoidCallback onExit;

  /// "Terminar sessão" no fim do tempo: abre a Pausa (MR-07).
  final ValueChanged<PauseOpening> onPause;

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
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _body(context),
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        margin,
        AppSpacing.betweenSections,
        margin,
        ReaderLayout.screenBottomPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(context),
          const SizedBox(height: AppSpacing.cardPadding),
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
                const SizedBox(height: AppSpacing.grid),
                Semantics(
                  label:
                      '${viewModel.timer.minutesRemaining} minutos restantes',
                  child: ExcludeSemantics(
                    child: Text(
                      '${viewModel.timer.minutesRemaining} min restantes',
                      style: AppTextStyles.interfaceBody.copyWith(
                        color: palette.text,
                        fontWeight: AppTypography.emphasisWeight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.cardPadding),
          Text(
            sessionPositionPhrase(
              viewModel.blockIndex,
              viewModel.text.totalBlocks,
            ),
            style: secondaryStyle(palette),
          ),
          const SizedBox(height: AppSpacing.betweenCards),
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
          const SizedBox(height: AppSpacing.betweenSections),
          if (mode == SessionMode.finished)
            _finished(context)
          else if (mode == SessionMode.timeUp)
            _timeUp(context)
          else ...[
            _controls(context),
            if (viewModel.showFinishButton) ...[
              const SizedBox(height: AppSpacing.cardPadding),
              SecondaryReaderButton(
                label: 'Terminar a leitura',
                onPressed: viewModel.finishReading,
              ),
            ],
            const SizedBox(height: AppSpacing.cardPadding),
            SecondaryReaderButton(
              label: 'Pausar sessão',
              onPressed: () => unawaited(_exit()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final palette = AppPalette.of(context);
    final largeText = AppTextScale.isLarge(context);
    final exitButton = TextButton(
      onPressed: () => unawaited(_exit()),
      style: TextButton.styleFrom(
        foregroundColor: palette.textMuted,
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      child: Text('Sair', style: interfaceStyle(palette, muted: true)),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [exitButton, minutes],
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
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ReaderLayout.contentMaxWidth,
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

  Widget _controls(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ArrowButton(
          glyph: '◀',
          semanticLabel: 'Parágrafo anterior',
          enabled: !viewModel.isFirstBlock,
          onPressed: () =>
              unawaited(_moveManually(viewModel.previousBlockAction)),
        ),
        const SizedBox(width: AppSpacing.cardPadding),
        _voiceButton(context),
        const SizedBox(width: AppSpacing.cardPadding),
        _ArrowButton(
          glyph: '▶',
          semanticLabel: 'Próximo parágrafo',
          enabled: !viewModel.isLastBlock,
          onPressed: () => unawaited(_moveManually(viewModel.nextBlockAction)),
        ),
      ],
    );
  }

  Widget _voiceButton(BuildContext context) {
    final palette = AppPalette.of(context);
    final mode = viewModel.mode;
    final hasVoice =
        viewModel.preferences.voiceEnabled &&
        viewModel.voiceAvailable &&
        mode != SessionMode.voiceFailed;
    final speaking = mode == SessionMode.speaking;
    final semanticLabel = !hasVoice
        ? (viewModel.preferences.voiceEnabled
              ? 'Ouvir, voz não disponível'
              : 'Ouvir, voz desligada')
        : speaking
        ? 'Pausar a voz'
        : 'Ouvir';
    void toggle() => unawaited(viewModel.toggleVoice());
    return SemanticReaderButton(
      semanticLabel: semanticLabel,
      enabled: hasVoice,
      onPressed: toggle,
      style: ElevatedButton.styleFrom(
        backgroundColor: hasVoice ? palette.primary : palette.surface2,
        foregroundColor: hasVoice ? palette.primaryText : palette.textMuted,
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
    required this.glyph,
    required this.semanticLabel,
    required this.enabled,
    required this.onPressed,
  });

  final String glyph;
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
      ),
      child: Text(glyph, style: AppTextStyles.button),
    );
  }
}
