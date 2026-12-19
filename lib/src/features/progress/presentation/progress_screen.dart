import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/progress_layout.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/responsive_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../../core/greeting/greeting_name_field.dart';
import '../../../core/platform/web_library_notice.dart';
import '../../../core/text/greeting.dart';
import '../domain/progress_summary.dart';
import '../viewmodels/progress_view_model.dart';
import 'progress_widgets.dart';

/// Tela Progresso/Relatório (MR-09, DESIGN.md §4.8): relatório
/// calmo, não placar. Ordem aprovada no gate G-MR09-05: cartões →
/// Leituras em andamento → compreensão → dias → nome → compartilhar
/// → apagar. Sem hero de mascote, sem navegação inferior, sem
/// barra da semana e sem Apoie novo nesta tela.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    required this.viewModel,
    this.isWeb = kIsWeb,
    super.key,
  });

  final ProgressViewModel viewModel;

  /// Na web, Progresso também guarda a cópia da biblioteca:
  /// aviso de limpeza, exportar e importar (issue #70). Coluna
  /// 720 e cartões lado a lado só no desktop web (#66).
  final bool isWeb;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late final TextEditingController _nameController;
  String? _nameNotice;
  bool _savingName = false;

  ProgressViewModel get _viewModel => widget.viewModel;

  bool _desktopWeb(BuildContext context) =>
      widget.isWeb &&
      ResponsiveLayout.forWidth(MediaQuery.sizeOf(context).width).band ==
          ResponsiveBand.desktop;

  /// Pares lado a lado só no desktop web e sem fonte grande; nos
  /// demais casos a tela empilha como no app.
  bool _sideBySide(BuildContext context) =>
      _desktopWeb(context) && !AppTextScale.isLarge(context);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: _viewModel.greetingName ?? '',
    );
    _nameController.addListener(_onNameChanged);
    _viewModel.load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onNameChanged() => setState(() {});

  bool get _nameChanged {
    final normalized = normalizeGreetingName(_nameController.text);
    return normalized != null && normalized != _viewModel.greetingName;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // PopScope dentro do ListenableBuilder: reconstrói com o estado
    // do ViewModel, então voltar (botão, gesto ou sistema) fica
    // bloqueado enquanto o apagar roda — sair no meio deixaria a
    // Home recarregar antes de o banco terminar e mostrar dado
    // prestes a sair. A Home recarrega sempre ao voltar (app.dart),
    // sem depender de resultado desta rota.
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => PopScope<void>(
        canPop: !_viewModel.erasing && !_viewModel.backupBusy,
        child: Scaffold(
          backgroundColor: palette.bg,
          body: SafeArea(
            // Alinhado ao topo, não centrado: no estado vazio o
            // conteúdo é curto e o título fica no mesmo lugar do
            // estado com dados, sem flutuar no meio da tela.
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  // Desktop web: a coluna da página (720), não o teto
                  // de leitura — a largura extra vira cartões lado a
                  // lado, não texto esticado (#66).
                  maxWidth: _desktopWeb(context)
                      ? ResponsiveLayout.desktopColumnMaxWidth
                      : ReaderLayout.contentMaxWidthFor(
                          MediaQuery.sizeOf(context).width,
                        ),
                ),
                child: _scrollContent(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scrollContent(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.marginPhone,
        vertical: AppSpacing.betweenSections,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(context),
          const SizedBox(height: AppSpacing.betweenSections),
          ..._dataSections(context),
          const SizedBox(height: AppSpacing.betweenSections),
          ..._nameSection(context),
          if (widget.isWeb) ...[
            const SizedBox(height: AppSpacing.betweenSections),
            ..._librarySection(context),
          ],
          const SizedBox(height: AppSpacing.betweenSections),
          ..._finalActions(context),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            // Desabilitado enquanto apaga, junto do PopScope: voltar
            // no meio do apagar não sai da tela.
            onPressed: _viewModel.erasing
                ? null
                : () => Navigator.of(context).maybePop(),
            style: TextButton.styleFrom(
              foregroundColor: palette.accent,
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              backgroundBuilder: focusRingBackgroundBuilder(
                radius: AppRadius.button,
              ),
            ),
            child: Text(
              'Voltar',
              style: AppTextStyles.interfaceBody.copyWith(
                color: palette.accent,
                fontWeight: AppTypography.emphasisWeight,
              ),
            ),
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            'Seu progresso',
            style: AppTextStyles.displayTitle.copyWith(color: palette.text),
          ),
        ),
        const SizedBox(height: AppSpacing.grid),
        Text(
          'Seu ritmo, sem cobrança.',
          style: AppTextStyles.interfaceBody.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }

  List<Widget> _dataSections(BuildContext context) {
    return switch (_viewModel.status) {
      ProgressStatus.loading => [const ProgressSkeleton()],
      ProgressStatus.error => [_errorSection(context)],
      ProgressStatus.ready => _readySections(context, _viewModel.summary!),
    };
  }

  Widget _errorSection(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Não consegui abrir seu progresso. Tente de novo.',
          style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        _PillButton(
          label: 'Tentar de novo',
          primary: false,
          onPressed: _viewModel.erasing ? null : _viewModel.load,
        ),
      ],
    );
  }

  List<Widget> _readySections(BuildContext context, ProgressSummary summary) {
    final palette = AppPalette.of(context);
    return [
      if (!summary.hasSessions)
        Text(
          'Você ainda não terminou nenhuma sessão. Quando terminar a '
          'primeira, ela aparece aqui.',
          style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
        )
      else
        ProgressSummaryCards(summary: summary),
      if (summary.inProgress.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.betweenSections),
        const ProgressSectionTitle('Leituras em andamento'),
        for (final text in summary.inProgress) ...[
          const SizedBox(height: AppSpacing.betweenCards),
          InProgressCard(text: text),
        ],
      ],
      ..._comprehensionAndDays(context, summary),
    ];
  }

  /// Compreensão e dias na ordem aprovada; no desktop web os dois
  /// cartões ficam lado a lado dentro dos 720 (#66), sem reordenar.
  List<Widget> _comprehensionAndDays(
    BuildContext context,
    ProgressSummary summary,
  ) {
    final showComprehension = summary.hasSessions && summary.hasComprehension;
    final showDays = summary.hasSessions;
    if (!showComprehension && !showDays) return const [];
    final paired = showComprehension && showDays && _sideBySide(context);
    Widget section(String title, Widget card) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProgressSectionTitle(title),
        const SizedBox(height: AppSpacing.betweenCards),
        card,
      ],
    );
    final comprehension = section(
      'Como foi a compreensão',
      ComprehensionCountsCard(summary: summary),
    );
    final days = section(
      'Dias com leitura',
      ReadingDaysCard(days: summary.days),
    );
    if (paired) {
      return [
        const SizedBox(height: AppSpacing.betweenSections),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: comprehension),
            const SizedBox(width: AppSpacing.betweenCards),
            Expanded(child: days),
          ],
        ),
      ];
    }
    return [
      if (showComprehension) ...[
        const SizedBox(height: AppSpacing.betweenSections),
        comprehension,
      ],
      if (showDays) ...[
        const SizedBox(height: AppSpacing.betweenSections),
        days,
      ],
    ];
  }

  List<Widget> _nameSection(BuildContext context) {
    final busy = _savingName || _viewModel.erasing;
    final save = _PillButton(
      label: 'Salvar nome',
      primary: true,
      onPressed: _nameChanged && !busy ? _saveName : null,
    );
    final clear = _viewModel.greetingName == null
        ? null
        : _PillButton(
            label: 'Apagar nome',
            primary: false,
            onPressed: busy ? null : _confirmClearName,
          );
    return [
      const ProgressSectionTitle('Como posso te chamar'),
      const SizedBox(height: AppSpacing.betweenCards),
      // Placeholder exato da UX §3, sem repetir o mesmo texto como
      // rótulo visível acima: a seção já se chama "Como posso te
      // chamar" e o rótulo acessível do campo continua o mesmo.
      GreetingNameField(
        controller: _nameController,
        hintText: 'Nome ou apelido (opcional)',
        showVisibleLabel: false,
      ),
      const SizedBox(height: AppSpacing.betweenCards),
      if (clear == null)
        save
      else if (AppTextScale.isLarge(context))
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            save,
            const SizedBox(height: AppSpacing.betweenCards),
            clear,
          ],
        )
      else
        Row(
          children: [
            Expanded(child: save),
            const SizedBox(width: AppSpacing.betweenCards),
            Expanded(child: clear),
          ],
        ),
      if (_nameNotice case final notice?) ...[
        const SizedBox(height: AppSpacing.betweenCards),
        Semantics(
          liveRegion: true,
          child: Text(
            notice,
            style: AppTextStyles.interfaceBody.copyWith(
              color: AppPalette.of(context).text,
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _librarySection(BuildContext context) {
    final palette = AppPalette.of(context);
    final busy = _viewModel.backupBusy || _viewModel.erasing;
    return [
      const ProgressSectionTitle('Sua biblioteca neste navegador'),
      const SizedBox(height: AppSpacing.betweenCards),
      Text(
        browserLibraryNotice,
        style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
      ),
      const SizedBox(height: AppSpacing.betweenCards),
      _PillButton(
        label: 'Exportar minha biblioteca',
        primary: false,
        icon: Icons.download_outlined,
        onPressed: busy ? null : _viewModel.exportLibrary,
      ),
      const SizedBox(height: AppSpacing.betweenCards),
      _PillButton(
        label: 'Importar biblioteca',
        primary: false,
        icon: Icons.upload_outlined,
        onPressed: busy ? null : _importLibrary,
      ),
    ];
  }

  /// Escolher valida o arquivo inteiro; o resumo com a contagem
  /// aparece antes de aplicar, e cancelar não muda nada.
  Future<void> _importLibrary() async {
    await _viewModel.pickImportLibrary();
    final pending = _viewModel.pendingImport;
    if (!mounted || pending == null) return;
    final texts = pending.texts.length;
    final inProgress = pending.inProgressCount;
    final sessions = pending.sessions.length;
    final confirmed = await _showConfirmDialog(
      context,
      title: 'Importar biblioteca?',
      body:
          'Esse arquivo tem ${texts == 1 ? '1 texto' : '$texts textos'}'
          '${inProgress > 0 ? ', ${inProgress == 1 ? '1 em andamento' : '$inProgress em andamento'}' : ''}'
          ' e ${sessions == 1 ? '1 sessão' : '$sessions sessões'}.\n'
          'Os textos que já estão aqui ficam. Se o mesmo texto '
          'estiver nos dois lados, fica o mais recente. Nada é '
          'apagado.',
      confirmLabel: 'Importar biblioteca',
    );
    if (!mounted) return;
    if (!confirmed) {
      _viewModel.cancelImportLibrary();
      return;
    }
    await _viewModel.confirmImportLibrary();
  }

  List<Widget> _finalActions(BuildContext context) {
    final summary = _viewModel.summary;
    final showShare =
        _viewModel.status == ProgressStatus.ready &&
        summary != null &&
        summary.hasSessions;
    return [
      // Aviso da última ação (falha de partilha, apagar) junto das
      // ações finais, acima delas: quem toca no fim da tela vê a
      // frase sem rolar de volta ao topo.
      if (_viewModel.notice case final notice?) ...[
        _NoticeCard(notice),
        const SizedBox(height: AppSpacing.betweenCards),
      ],
      ..._shareAndErase(context, showShare: showShare),
    ];
  }

  /// Compartilhar e apagar sempre visíveis; lado a lado só no
  /// desktop web (#66), empilhados nos demais casos.
  List<Widget> _shareAndErase(BuildContext context, {required bool showShare}) {
    final share = _PillButton(
      label: 'Compartilhar relatório simples',
      primary: true,
      icon: Icons.share_outlined,
      onPressed: _viewModel.sharing || _viewModel.erasing
          ? null
          : _viewModel.shareReport,
    );
    final erase = Semantics(
      liveRegion: _viewModel.erasing,
      child: _PillButton(
        label: _viewModel.erasing ? 'Apagando…' : 'Apagar meus dados',
        primary: false,
        onPressed: _viewModel.erasing || _viewModel.backupBusy
            ? null
            : _confirmErase,
      ),
    );
    if (showShare && _sideBySide(context)) {
      return [
        Row(
          children: [
            Expanded(child: share),
            const SizedBox(width: AppSpacing.betweenCards),
            Expanded(child: erase),
          ],
        ),
      ];
    }
    return [
      if (showShare) ...[
        share,
        const SizedBox(height: AppSpacing.betweenCards),
      ],
      erase,
    ];
  }

  Future<void> _saveName() async {
    setState(() => _savingName = true);
    final saved = await _viewModel.updateName(_nameController.text);
    if (!mounted) return;
    setState(() {
      _savingName = false;
      _nameNotice = saved
          ? 'Nome guardado.'
          : 'Não consegui guardar o nome neste aparelho. Tente de novo.';
    });
    if (saved) _nameController.text = _viewModel.greetingName ?? '';
  }

  Future<void> _confirmClearName() async {
    final confirmed = await _showConfirmDialog(
      context,
      title: 'Apagar nome?',
      body: 'Apagar o nome guardado? A saudação volta a ser só “Olá.”',
      confirmLabel: 'Apagar nome',
    );
    if (!confirmed || !mounted) return;
    final cleared = await _viewModel.clearName();
    if (!mounted) return;
    setState(() {
      _nameNotice = cleared
          ? 'Nome apagado. A saudação volta a ser só “Olá.”'
          : 'Não consegui apagar o nome. Tente de novo.';
    });
    if (cleared) _nameController.clear();
  }

  /// Confirmação em 2 passos (UX-20), mesmo peso visual e sem
  /// vermelho; cancelar em qualquer passo não apaga nada.
  Future<void> _confirmErase() async {
    final first = await _showConfirmDialog(
      context,
      title: 'Apagar meus dados?',
      body:
          'Isso apaga deste aparelho:\n'
          '• textos importados e o progresso de leitura\n'
          '• sessões e respostas de compreensão\n'
          '• seu nome e os ajustes de leitura\n'
          'Os textos prontos voltam ao começo.\n'
          'Isso não tem volta.',
      confirmLabel: 'Continuar',
    );
    if (!first || !mounted) return;
    final second = await _showConfirmDialog(
      context,
      title: 'Apagar meus dados?',
      body: 'Tem certeza? Tudo isso sai deste aparelho agora.',
      confirmLabel: 'Apagar tudo',
    );
    if (!second || !mounted) return;
    final erased = await _viewModel.eraseAll();
    if (!mounted || !erased) return;
    setState(() => _nameNotice = null);
    _nameController.clear();
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard(this.notice);

  final String notice;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.border, width: restingBorderWidth),
        ),
        child: Text(
          notice,
          style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
        ),
      ),
    );
  }
}

/// Pílula de 56 dp em largura total: primária preta/creme ou
/// secundária clara com borda, mesmo peso visual entre si.
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.primary,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final bool primary;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final base = primary
        ? onboardingAdvanceStyle(theme)
        : secondaryPillStyle(theme);
    return ElevatedButton(
      onPressed: onPressed,
      style: base.copyWith(
        minimumSize: const WidgetStatePropertyAll<Size>(
          Size.fromHeight(AppSpacing.primaryButtonMinHeight),
        ),
        // Respiro lateral menor que o da pílula do Onboarding: com
        // ícone, "Compartilhar relatório simples" cabe numa linha
        // a 360 dp sem encolher o alvo de 56 dp.
        padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
          EdgeInsets.symmetric(
            horizontal: AppSpacing.grid,
            vertical: AppSpacing.grid,
          ),
        ),
        textStyle: const WidgetStatePropertyAll<TextStyle>(
          AppTextStyles.button,
        ),
        backgroundColor: WidgetStateProperty.resolveWith<Color>(
          (states) => states.contains(WidgetState.disabled)
              ? palette.surface2
              : primary
              ? palette.primary
              : palette.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith<Color>(
          (states) => states.contains(WidgetState.disabled)
              ? palette.textMuted
              : primary
              ? palette.primaryText
              : palette.text,
        ),
        elevation: const WidgetStatePropertyAll<double>(0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon case final iconData?) ...[
            Icon(iconData, size: ProgressLayout.actionIconSize),
            const SizedBox(width: AppSpacing.grid),
          ],
          // Loose: o grupo ícone+rótulo centra junto, com o ícone
          // encostado no texto; apertado (320 dp/200%), o rótulo
          // quebra em vez de estourar.
          Flexible(
            fit: FlexFit.loose,
            child: Text(label, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

Future<bool> _showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final palette = AppPalette.of(dialogContext);
      return Dialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.betweenSections),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(color: palette.text),
                ),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              Text(
                body,
                style: AppTextStyles.interfaceBody.copyWith(
                  color: palette.text,
                ),
              ),
              const SizedBox(height: AppSpacing.betweenSections),
              _PillButton(
                label: confirmLabel,
                primary: true,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              _PillButton(
                label: 'Voltar',
                primary: false,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ],
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
