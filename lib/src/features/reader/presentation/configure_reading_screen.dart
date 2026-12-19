import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/mascot.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../library/domain/reading_progress.dart';
import '../../settings/domain/reading_preferences.dart';
import '../domain/configure_phrase.dart';
import '../domain/reading_text.dart';
import '../viewmodels/configure_reading_view_model.dart';
import 'widgets/reader_widgets.dart';
import 'widgets/reading_style.dart';

const String previewSentence =
    'Esta é uma frase de exemplo no tamanho e na fonte que você escolheu.';

class ConfigureReadingScreen extends StatefulWidget {
  const ConfigureReadingScreen({
    required this.viewModel,
    required this.onStart,
    this.isWeb = kIsWeb,
    super.key,
  });

  final ConfigureReadingViewModel viewModel;

  /// Recebe a abertura e troca esta tela pela Sessão.
  final void Function(SessionOpening opening) onStart;

  /// Aviso de voz fala do navegador na web (#67).
  final bool isWeb;

  @override
  State<ConfigureReadingScreen> createState() => _ConfigureReadingScreenState();
}

class _ConfigureReadingScreenState extends State<ConfigureReadingScreen> {
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    widget.viewModel.load();
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  /// Começar é assíncrono (salva os ajustes antes de abrir a Sessão).
  /// Sem a trava, um segundo toque durante o salvamento chamaria
  /// `onStart` de novo e trocaria a Sessão recém-aberta por outra.
  Future<void> _startReading() async {
    if (_starting) return;
    setState(() => _starting = true);
    final opening = await widget.viewModel.start();
    if (!mounted) return;
    if (opening == null) {
      setState(() => _starting = false);
      return;
    }
    widget.onStart(opening);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            return switch (widget.viewModel.status) {
              ConfigureStatus.loading => _loading(context),
              ConfigureStatus.unavailable => _unavailable(context),
              ConfigureStatus.ready => _ready(context),
            };
          },
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final palette = AppPalette.of(context);
    final backButton = TextButton(
      onPressed: () => Navigator.of(context).pop(),
      style: TextButton.styleFrom(
        foregroundColor: palette.accent,
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
      child: Text(
        'Voltar',
        style: interfaceStyle(palette).copyWith(
          color: palette.accent,
          fontWeight: AppTypography.emphasisWeight,
        ),
      ),
    );
    final title = Semantics(
      header: true,
      child: Text(
        'Configurar Leitura',
        style: AppTextStyles.displayTitle.copyWith(color: palette.text),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(alignment: Alignment.centerLeft, child: backButton),
        title,
      ],
    );
  }

  Widget _loading(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: readerMargin(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(context),
          Expanded(
            child: Center(
              child: Text(
                'Preparando sua leitura…',
                style: interfaceStyle(palette),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _unavailable(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: readerMargin(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(context),
          const SizedBox(height: AppSpacing.cardPadding),
          const ErrorMessageBox(
            message:
                'Não foi possível abrir este texto. '
                'Ele continua na sua biblioteca.',
          ),
          const SizedBox(height: AppSpacing.cardPadding),
          PrimaryReaderButton(
            label: 'Voltar para a biblioteca',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _ready(BuildContext context) {
    final viewModel = widget.viewModel;
    final palette = AppPalette.of(context);
    final margin = readerMargin(context);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              margin,
              0,
              margin,
              AppSpacing.betweenSections,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topBar(context),
                const SizedBox(height: AppSpacing.cardPadding),
                _TextCard(text: viewModel.text!),
                const SizedBox(height: AppSpacing.cardPadding),
                ReaderChipGroup<int>(
                  label: 'Duração',
                  options: const [
                    ChipOption(5, '5 min'),
                    ChipOption(10, '10 min'),
                    ChipOption(15, '15 min'),
                  ],
                  selected: viewModel.preferences.durationMinutes,
                  onSelected: viewModel.selectDuration,
                ),
                const SizedBox(height: AppSpacing.cardPadding),
                ReaderChipGroup<ReadingFont>(
                  label: 'Fonte de leitura',
                  options: const [
                    ChipOption(ReadingFont.standard, 'Padrão'),
                    ChipOption(ReadingFont.dyslexia, 'Para dislexia'),
                  ],
                  selected: viewModel.preferences.font,
                  onSelected: viewModel.selectFont,
                ),
                const SizedBox(height: AppSpacing.cardPadding),
                _SizeGroup(viewModel: viewModel),
                const SizedBox(height: AppSpacing.cardPadding),
                ReaderChipGroup<ReadingSpacing>(
                  label: 'Espaçamento',
                  options: const [
                    ChipOption(ReadingSpacing.normal, 'Normal'),
                    ChipOption(ReadingSpacing.wide, 'Largo'),
                  ],
                  selected: viewModel.preferences.spacing,
                  onSelected: viewModel.selectSpacing,
                ),
                const SizedBox(height: AppSpacing.betweenSections),
                ReaderSwitchRow(
                  label: 'Ler em voz alta',
                  // Sem voz no aparelho o interruptor aparece desligado
                  // e inerte, sem apagar a escolha salva da pessoa.
                  value:
                      viewModel.voiceAvailable &&
                      viewModel.preferences.voiceEnabled,
                  onChanged: viewModel.voiceAvailable
                      ? viewModel.setVoiceEnabled
                      : null,
                ),
                if (!viewModel.voiceAvailable) ...[
                  const SizedBox(height: AppSpacing.betweenCards),
                  CalmMessageBox(
                    message: widget.isWeb
                        ? 'Neste navegador, não encontramos uma voz '
                              'local em português. Você pode ler sem voz.'
                        : 'A voz do aparelho não está disponível. '
                              'Você pode ler sem voz.',
                  ),
                ],
                const SizedBox(height: AppSpacing.cardPadding),
                ReaderChipGroup<double>(
                  label: 'Velocidade',
                  options: const [
                    ChipOption(0.75, '0,75×'),
                    ChipOption(1.0, '1×'),
                    ChipOption(1.25, '1,25×'),
                    ChipOption(1.5, '1,5×'),
                  ],
                  selected: viewModel.preferences.speechRate,
                  onSelected: viewModel.selectSpeechRate,
                  chipHeight: ReaderLayout.choiceChipHeight,
                  twoByTwo: true,
                ),
                const SizedBox(height: AppSpacing.cardPadding),
                ReaderSwitchRow(
                  label: 'Mostrar só um parágrafo por vez.',
                  value: viewModel.preferences.focusMode,
                  onChanged: viewModel.setFocusMode,
                ),
                if (viewModel.hasSavedPreferences) ...[
                  const SizedBox(height: AppSpacing.grid),
                  TextButton(
                    onPressed: () {
                      viewModel.applySavedPreferences();
                      SemanticsService.sendAnnouncement(
                        View.of(context),
                        'Seus ajustes de sempre foram aplicados.',
                        Directionality.of(context),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: palette.primary,
                      minimumSize: const Size.fromHeight(
                        AppSpacing.minTouchTarget,
                      ),
                    ),
                    child: Text(
                      'Usar meus ajustes de sempre',
                      style: interfaceStyle(palette),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          color: palette.bg,
          padding: EdgeInsets.fromLTRB(
            margin,
            AppSpacing.grid,
            margin,
            AppSpacing.cardPadding,
          ),
          child: PrimaryReaderButton(
            label: 'Começar a ler',
            onPressed: _starting ? null : _startReading,
          ),
        ),
      ],
    );
  }
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.text});

  final ReadingText text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final progress = text.progress;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: ReaderLayout.textPanelWidth,
              height: ReaderLayout.textPanelHeight,
              decoration: BoxDecoration(
                color: palette.surface2,
                borderRadius: BorderRadius.circular(AppRadius.panel),
              ),
              alignment: Alignment.center,
              child: Mascot(
                variant: Theme.of(context).brightness == Brightness.dark
                    ? MascotVariant.sobreEscuro
                    : MascotVariant.pretaCards,
                size: ReaderLayout.textPanelWidth - AppSpacing.grid,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.cardPadding),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.title,
                  style: AppTextStyles.cardTitle.copyWith(color: palette.text),
                ),
                const SizedBox(height: ReaderLayout.titleGap),
                Semantics(
                  label: configureSemanticPhrase(text),
                  child: ExcludeSemantics(
                    child: Text(
                      configurePhrase(text),
                      style: secondaryStyle(palette),
                    ),
                  ),
                ),
                if (progress.showBar) ...[
                  const SizedBox(height: AppSpacing.grid),
                  ReaderProgressBar(
                    fraction: progress.fraction,
                    height: AppSpacing.grid,
                    minimumFill: AppSpacing.betweenCards,
                    capBeforeFull:
                        progress.state == ReadingProgressState.inProgress,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeGroup extends StatelessWidget {
  const _SizeGroup({required this.viewModel});

  final ConfigureReadingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final preferences = viewModel.preferences;
    final largeText = AppTextScale.isLarge(context);
    final preview = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Semantics(
        label: 'Prévia da leitura. $previewSentence',
        child: ExcludeSemantics(
          child: Text(
            previewSentence,
            style: readingTextStyle(palette, preferences),
          ),
        ),
      ),
    );
    final decrease = _SizeButton(
      label: 'A−',
      semanticLabel:
          'Diminuir o tamanho da letra, tamanho ${preferences.fontSize}',
      enabled: preferences.canDecreaseFontSize,
      onPressed: viewModel.decreaseFontSize,
    );
    final increase = _SizeButton(
      label: 'A+',
      semanticLabel:
          'Aumentar o tamanho da letra, tamanho ${preferences.fontSize}',
      enabled: preferences.canIncreaseFontSize,
      onPressed: viewModel.increaseFontSize,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Tamanho da letra (prévia ao vivo)',
            style: secondaryStyle(palette)
                .copyWith(fontWeight: AppTypography.emphasisWeight),
          ),
        ),
        const SizedBox(height: AppSpacing.grid),
        if (largeText) ...[
          preview,
          const SizedBox(height: AppSpacing.betweenCards),
          Row(
            children: [
              Expanded(child: decrease),
              const SizedBox(width: AppSpacing.betweenCards),
              Expanded(child: increase),
            ],
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              decrease,
              const SizedBox(width: AppSpacing.betweenCards),
              Expanded(child: preview),
              const SizedBox(width: AppSpacing.betweenCards),
              increase,
            ],
          ),
      ],
    );
  }
}

class _SizeButton extends StatelessWidget {
  const _SizeButton({
    required this.label,
    required this.semanticLabel,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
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
        backgroundColor: palette.surface,
        foregroundColor: enabled ? palette.text : palette.textMuted,
        disabledBackgroundColor: palette.surface,
        disabledForegroundColor: palette.textMuted,
        elevation: 0,
        minimumSize: const Size(
          ReaderLayout.choiceChipHeight,
          ReaderLayout.choiceChipHeight,
        ),
        padding: EdgeInsets.zero,
        shape: const StadiumBorder(),
        side: BorderSide(color: palette.border),
      ),
      child: Text(label, style: AppTextStyles.button),
    );
  }
}
