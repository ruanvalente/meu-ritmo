import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../reader/presentation/widgets/reader_widgets.dart';
import '../domain/comprehension_presentation.dart';
import '../domain/comprehension_record.dart';
import '../viewmodels/comprehension_view_model.dart';

/// Tela Compreensão (MR-08): corpo trocado dentro da rota da
/// Sessão, sem rota nova. Pergunta e quatro botões ancorados no
/// rodapé; topo, rótulo e resumo rolam só quando não cabem.
class ComprehensionScreen extends StatefulWidget {
  const ComprehensionScreen({
    required this.presentation,
    required this.onResolve,
    required this.onExit,
    super.key,
  });

  final ComprehensionPresentation presentation;
  final ValueChanged<ComprehensionAnswer> onResolve;
  final VoidCallback onExit;

  @override
  State<ComprehensionScreen> createState() => _ComprehensionScreenState();
}

class _ComprehensionScreenState extends State<ComprehensionScreen> {
  /// Altura abaixo da qual a paisagem vira coluna rolável: o
  /// rodapé fixo não caberia sem espremer o resumo.
  static const _landscapeLowHeightThreshold = 560.0;

  late ComprehensionViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = _createViewModel();
  }

  // Sem didUpdateWidget: a Sessão monta esta tela com
  // ObjectKey(presentation), então apresentação nova é State novo
  // (e ViewModel novo); callbacks novos a cada rebuild da Sessão
  // não podem recriar o ViewModel nem zerar o primeiro toque.

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  ComprehensionViewModel _createViewModel() {
    return ComprehensionViewModel(
      presentation: widget.presentation,
      onResolve: widget.onResolve,
      onExit: widget.onExit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final lowHeight =
        size.width > size.height && size.height < _landscapeLowHeightThreshold;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ReaderLayout.contentMaxWidthFor(
            MediaQuery.sizeOf(context).width,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: readerMargin(context)),
          child: lowHeight ? _scrollingColumn(context) : _fixedFooter(context),
        ),
      ),
    );
  }

  Widget _fixedFooter(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: SingleChildScrollView(child: _upperZone(context))),
        _footer(context),
      ],
    );
  }

  Widget _scrollingColumn(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_upperZone(context), _footer(context)],
      ),
    );
  }

  Widget _upperZone(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.cardPadding,
        bottom: AppSpacing.betweenSections,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(context),
          const SizedBox(height: AppSpacing.betweenCards),
          Semantics(
            header: true,
            focusable: true,
            focused: true,
            label: _viewModel.semanticHeader,
            child: ExcludeSemantics(child: _labelAndSummary(context)),
          ),
        ],
      ),
    );
  }

  Widget _labelAndSummary(BuildContext context) {
    final palette = AppPalette.of(context);
    final summary = widget.presentation.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Você acabou de ler:',
          style: AppTextStyles.interfaceBody.copyWith(
            color: palette.text,
            fontWeight: AppTypography.emphasisWeight,
          ),
        ),
        if (summary != null) ...[
          const SizedBox(height: AppSpacing.grid),
          Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border.all(color: palette.border),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Text(summary, style: interfaceStyle(palette)),
          ),
        ],
      ],
    );
  }

  Widget _topBar(BuildContext context) {
    final palette = AppPalette.of(context);
    final largeText = AppTextScale.isLarge(context);
    final exitButton = TextButton(
      onPressed: _viewModel.exit,
      style: TextButton.styleFrom(
        foregroundColor: palette.textMuted,
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text('Sair', style: interfaceStyle(palette, muted: true)),
      ),
    );
    final title = ExcludeSemantics(
      child: Text(
        'Compreensão',
        textAlign: largeText ? TextAlign.start : TextAlign.center,
        style: AppTextStyles.screenTitle.copyWith(color: palette.text),
      ),
    );
    if (largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: exitButton),
          const SizedBox(height: AppSpacing.grid),
          title,
        ],
      );
    }
    return Row(
      children: [
        SizedBox(width: ReaderLayout.topBarSideWidth, child: exitButton),
        Expanded(child: title),
        const SizedBox(width: ReaderLayout.topBarSideWidth),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    final palette = AppPalette.of(context);
    final question = widget.presentation.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (question != null) ...[
          ExcludeSemantics(
            child: Text(
              question,
              textAlign: TextAlign.center,
              style: AppTextStyles.cardTitle.copyWith(color: palette.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.cardPadding),
        ],
        IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SecondaryReaderButton(
                  label: 'Entendi',
                  onPressed: () =>
                      _viewModel.answer(ComprehensionAnswer.understood),
                ),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              Expanded(
                child: SecondaryReaderButton(
                  label: 'Mais ou menos',
                  onPressed: () =>
                      _viewModel.answer(ComprehensionAnswer.partlyUnderstood),
                ),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              Expanded(
                child: SecondaryReaderButton(
                  label: 'Não entendi',
                  onPressed: () =>
                      _viewModel.answer(ComprehensionAnswer.notUnderstood),
                ),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              Expanded(
                child: SecondaryReaderButton(
                  label: 'Pular pergunta',
                  onPressed: _viewModel.skip,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.cardPadding),
      ],
    );
  }
}
