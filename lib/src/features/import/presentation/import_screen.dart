import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/colors.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/responsive_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../../core/platform/web_library_notice.dart';
import '../../library/domain/text_origin.dart';
import '../domain/import_draft.dart';
import '../domain/import_files.dart';
import '../viewmodels/import_view_model.dart';
import 'import_feedback.dart';
import 'pdf_drop_zone.dart';

enum _ImportSource { paste, pdf, photo, ready }

class ImportScreen extends StatefulWidget {
  const ImportScreen({
    required this.createViewModel,
    this.isWeb = kIsWeb,
    super.key,
  });

  final ImportViewModel Function() createViewModel;

  /// Na web: PDF por seletor e arrastar e soltar, foto fora da v1
  /// com frase honesta e aviso de onde a biblioteca fica (#70).
  final bool isWeb;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  late final ImportViewModel _model;
  final _title = TextEditingController();
  final _body = TextEditingController();

  _ImportSource? _selected;
  bool _paste = false;
  bool _catalog = false;
  bool _titleEdited = false;
  int _clipboardRequestId = 0;

  @override
  void initState() {
    super.initState();
    _model = widget.createViewModel();
  }

  @override
  void dispose() {
    _model.dispose();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _selectSource(_ImportSource source) {
    _clipboardRequestId++;
    setState(() => _selected = source);
  }

  Future<void> _pasteText() async {
    final requestId = ++_clipboardRequestId;
    String body;
    try {
      body = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    } on PlatformException {
      body = '';
    }
    if (mounted && requestId == _clipboardRequestId && !_model.busy) {
      _showPaste(body);
    }
  }

  void _showPaste(String body) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = _ImportSource.paste;
      _paste = true;
      _catalog = false;
      _titleEdited = false;
      _body.text = body.length <= maxImportTextLength ? body : '';
      _changeBody(body);
    });
  }

  void _changeBody(String body) {
    _model.setPastedText(body);
    if (!_titleEdited) _title.text = _model.draft?.title ?? 'Texto colado';
  }

  Future<void> _readFile(
    _ImportSource source,
    Future<bool> Function() read,
  ) async {
    if (_model.busy) return;
    FocusScope.of(context).unfocus();
    _selectSource(source);
    final selected = await read();
    if (!mounted || !selected) return;
    setState(() {
      _paste = false;
      _catalog = false;
      _title.text = _model.draft?.title ?? '';
      _body.clear();
    });
  }

  void _openPdf() => _readFile(_ImportSource.pdf, _model.openPdf);

  void _droppedPdf(Uint8List bytes) =>
      _readFile(_ImportSource.pdf, () => _model.importDroppedPdf(bytes));

  void _droppedPdfTooLarge() {
    if (_model.busy) return;
    _clipboardRequestId++;
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = _ImportSource.pdf;
      _paste = false;
      _catalog = false;
    });
    _model.reportDroppedPdfTooLarge();
  }

  void _openCamera() => _readFile(_ImportSource.photo, _model.photographPage);

  void _loadCatalog() {
    setState(() {
      _selected = _ImportSource.ready;
      _paste = false;
      _catalog = true;
      _title.clear();
      _body.clear();
    });
    _model.chooseReadyText();
  }

  void _selectReady(ImportDraft draft) {
    setState(() {
      _catalog = false;
      _title.text = draft.title;
      _model.selectReadyText(draft);
    });
  }

  void _continueFromSource() {
    switch (_selected) {
      case _ImportSource.paste:
        _pasteText();
      case _ImportSource.pdf:
        _openPdf();
      case _ImportSource.photo:
        _openCamera();
      case _ImportSource.ready:
        _loadCatalog();
      case null:
        break;
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final text = await _model.save(_title.text);
    if (mounted && text != null) Navigator.of(context).pop(text);
  }

  void _back() => Navigator.of(context).pop();

  bool get _loading => _model.readingFile || _model.loadingReadyTexts;

  bool get _preview =>
      !_loading && !_catalog && (_paste || _model.draft != null);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) => PopScope(
        canPop: !_model.saving,
        child: Scaffold(
          backgroundColor: palette.bg,
          body: PdfDropZone(
            enabled: widget.isWeb && !_model.busy,
            onPdfBytes: _droppedPdf,
            onPdfTooLarge: _droppedPdfTooLarge,
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.marginPhone,
                        0,
                        AppSpacing.marginPhone,
                        AppSpacing.betweenSections,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [_header(), ..._content()],
                      ),
                    ),
                  ),
                  _bottomBar(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final palette = AppPalette.of(context);
    final title = _preview ? 'Confira o texto' : 'Importar';
    final subtitle = switch ((_preview, _catalog)) {
      (true, _) => null,
      (_, true) => 'Escolha um texto pronto.',
      _ => 'De onde vem o texto?',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _model.saving ? null : _back,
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
                alignment: Alignment.centerLeft,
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
            title,
            style: AppTextStyles.displayTitle.copyWith(color: palette.text),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.grid),
          Text(
            subtitle,
            style: AppTextStyles.interfaceBody.copyWith(
              color: palette.textMuted,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.betweenSections),
      ],
    );
  }

  List<Widget> _content() {
    final issue = _model.fileIssue;
    if (_loading) {
      return [
        _ImportLoading(readingFile: _model.readingFile, isWeb: widget.isWeb),
      ];
    }
    return [
      if (_catalog)
        ..._catalogContent()
      else if (_preview)
        ..._draftContent()
      else if (_showSourceCards(issue))
        ..._sources(),
      if (issue != null) ...[
        const SizedBox(height: AppSpacing.betweenCards),
        _fileFeedback(issue),
      ],
      if (_model.saveFailed) ...[
        const SizedBox(height: AppSpacing.betweenCards),
        const ImportFeedback(
          message: 'Não consegui guardar esse texto. Tente de novo.',
        ),
      ],
    ];
  }

  bool _showSourceCards(ImportFileIssue? issue) => switch (issue) {
    ImportFileIssue.pdfUnreadable ||
    ImportFileIssue.pdfWithoutText ||
    ImportFileIssue.photoUnreadable ||
    ImportFileIssue.cameraUnavailable => false,
    _ => true,
  };

  Iterable<Widget> _sources() => [
    _SourceCard(
      icon: Icons.content_paste_outlined,
      title: 'Colar texto',
      subtitle: 'Colar um texto copiado',
      selected: _selected == _ImportSource.paste,
      onPressed: () => _selectSource(_ImportSource.paste),
    ),
    _SourceCard(
      icon: Icons.description_outlined,
      title: widget.isWeb ? 'Escolher um PDF' : 'Abrir PDF',
      subtitle: widget.isWeb
          ? 'Um arquivo do computador'
          : 'Um arquivo do aparelho',
      selected: _selected == _ImportSource.pdf,
      onPressed: () => _selectSource(_ImportSource.pdf),
    ),
    if (widget.isWeb &&
        MediaQuery.sizeOf(context).width >= ResponsiveLayout.desktopBreakpoint)
      const _DropHint(),
    _SourceCard(
      icon: Icons.photo_camera_outlined,
      title: 'Foto da página',
      subtitle: widget.isWeb
          ? 'Foto da página por enquanto só no aplicativo do celular.'
          : 'Fotografar uma página',
      selected: _selected == _ImportSource.photo,
      onPressed: widget.isWeb ? null : () => _selectSource(_ImportSource.photo),
    ),
    _SourceCard(
      icon: Icons.menu_book_outlined,
      title: 'Texto pronto',
      subtitle: 'Um dos textos do app',
      selected: _selected == _ImportSource.ready,
      onPressed: () => _selectSource(_ImportSource.ready),
    ),
    Padding(
      padding: const EdgeInsets.only(top: AppSpacing.grid),
      child: Text(
        widget.isWeb
            ? 'PDF de 2 colunas: a ordem de leitura não é garantida.'
            : 'PDF de 2 colunas: a ordem de leitura não é garantida. '
                  'Fotografar a página costuma funcionar melhor.',
        style: AppTextStyles.secondary.copyWith(
          color: AppPalette.of(context).textMuted,
        ),
      ),
    ),
    if (widget.isWeb)
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.betweenCards),
        child: Text(
          browserLibraryNotice,
          style: AppTextStyles.secondary.copyWith(
            color: AppPalette.of(context).textMuted,
          ),
        ),
      ),
  ];

  Iterable<Widget> _catalogContent() {
    if (_model.catalogFailed) {
      return [
        ImportFeedback(
          message: 'Não consegui abrir os textos prontos.',
          actions: [ImportAction('Tentar de novo', _loadCatalog)],
        ),
      ];
    }
    final catalog = _model.readyTexts ?? const <ImportDraft>[];
    return [
      for (final draft in catalog)
        _SourceCard(
          icon: Icons.menu_book_outlined,
          title: draft.title,
          subtitle: importPreviewPhrase(draft),
          selected: false,
          onPressed: () => _selectReady(draft),
        ),
      if (catalog.isEmpty)
        Text(
          'Nenhum texto pronto disponível.',
          style: AppTextStyles.interfaceBody.copyWith(
            color: AppPalette.of(context).text,
          ),
        ),
    ];
  }

  List<Widget> _draftContent() {
    final draft = _model.draft;
    return [
      _FieldLabel('Título'),
      const SizedBox(height: AppSpacing.grid),
      _field(
        controller: _title,
        label: 'Título',
        maxLength: maxImportTitleLength,
        onChanged: (_) => setState(() => _titleEdited = true),
      ),
      if (_paste) ...[
        const SizedBox(height: AppSpacing.cardPadding),
        _FieldLabel('Texto'),
        const SizedBox(height: AppSpacing.grid),
        _field(
          controller: _body,
          label: 'Texto',
          hintText: 'Cole ou escreva seu texto',
          minLines: 3,
          maxLines: 6,
          onChanged: _changeBody,
        ),
      ],
      if (draft != null && draft.wordCount > 0) ...[
        const SizedBox(height: AppSpacing.betweenSections),
        _ImportPreview(draft: draft),
      ],
      if (draft?.origin == TextOrigin.pdf) ...[
        const SizedBox(height: AppSpacing.betweenSections),
        Text(
          ImportFeedback.pdfCaution,
          style: AppTextStyles.secondary.copyWith(
            color: AppPalette.of(context).textMuted,
          ),
        ),
        if (!widget.isWeb) ...[
          const SizedBox(height: AppSpacing.betweenCards),
          ImportAction(
            'Fotografar a página',
            _model.saving ? null : _openCamera,
          ),
        ],
      ],
    ];
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hintText,
    int? maxLength,
    int? minLines,
    int? maxLines,
    required ValueChanged<String> onChanged,
  }) {
    final palette = AppPalette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: palette.border),
    );
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        enabled: !_model.saving,
        maxLength: maxLength,
        minLines: minLines,
        maxLines: maxLines,
        style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.interfaceBody.copyWith(
            color: palette.textMuted,
          ),
          counterText: '',
          filled: true,
          fillColor: palette.surface,
          contentPadding: const EdgeInsets.all(AppSpacing.cardPadding),
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.field),
            borderSide: BorderSide(
              color: palette.accent,
              width: focusedFieldBorderWidth,
            ),
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }

  Widget _fileFeedback(ImportFileIssue issue) => ImportFeedback(
    message: importErrorMessage(issue, isWeb: widget.isWeb),
    actions: switch (issue) {
      ImportFileIssue.photoUnreadable || ImportFileIssue.cameraUnavailable => [
        ImportAction('Tentar outra foto', _openCamera),
        ImportAction('Colar texto', _pasteText),
      ],
      ImportFileIssue.pdfWithoutText => [
        if (!widget.isWeb) ImportAction('Fotografar a página', _openCamera),
        ImportAction('Colar texto', _pasteText),
      ],
      _ => const [],
    },
  );

  Widget _bottomBar() {
    final palette = AppPalette.of(context);
    return Container(
      color: palette.bg,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.marginPhone,
        AppSpacing.grid,
        AppSpacing.marginPhone,
        AppSpacing.cardPadding,
      ),
      child: _actions(),
    );
  }

  Widget _actions() {
    if (_model.fileIssue == ImportFileIssue.pdfUnreadable && !_preview) {
      return _PrimaryPill(label: 'Voltar à Biblioteca', onPressed: _back);
    }
    if (_preview) {
      final back = _SecondaryPill(
        label: 'Voltar',
        onPressed: _model.saving ? null : _back,
      );
      final next = _PrimaryPill(
        label: _model.saving ? 'Guardando…' : 'Continuar',
        onPressed: _model.canSave(_title.text) ? _save : null,
      );
      if (AppTextScale.isLarge(context)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            next,
            const SizedBox(height: AppSpacing.minGapBetweenTargets),
            back,
          ],
        );
      }
      return Row(
        children: [
          Expanded(flex: 4, child: back),
          const SizedBox(width: AppSpacing.betweenCards),
          Expanded(flex: 5, child: next),
        ],
      );
    }
    return _PrimaryPill(
      label: 'Continuar',
      onPressed:
          _selected != null &&
              !_loading &&
              !_catalog &&
              _showSourceCards(_model.fileIssue)
          ? _continueFromSource
          : null,
    );
  }
}

class _DropHint extends StatelessWidget {
  const _DropHint();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Icon(
            Icons.file_upload_outlined,
            size: AppSpacing.cardIconSize,
            color: palette.textMuted,
          ),
          const SizedBox(width: AppSpacing.cardPadding),
          Expanded(
            child: Text(
              'Arraste um PDF para cá',
              style: AppTextStyles.interfaceBody.copyWith(
                color: palette.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Text(
        text,
        style: AppTextStyles.secondary.copyWith(
          color: AppPalette.of(context).textMuted,
          fontWeight: AppTypography.emphasisWeight,
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onPressed != null;
    final foreground = selected
        ? palette.primaryText
        : enabled
        ? palette.text
        : palette.textMuted;
    final muted = selected ? palette.primaryText : palette.textMuted;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
      child: Semantics(
        button: enabled,
        selected: selected,
        label: selected ? '$title. $subtitle. Escolhido' : '$title. $subtitle',
        onTap: onPressed,
        child: ExcludeSemantics(
          child: TextButton(
            clipBehavior: Clip.none,
            onPressed: onPressed,
            style: ButtonStyle(
              backgroundColor: WidgetStatePropertyAll(
                selected ? palette.primary : palette.surface,
              ),
              foregroundColor: WidgetStatePropertyAll(foreground),
              alignment: Alignment.centerLeft,
              minimumSize: const WidgetStatePropertyAll(
                Size(0, AppSpacing.primaryButtonMinHeight),
              ),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.all(AppSpacing.cardPadding),
              ),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
              ),
              side: WidgetStatePropertyAll(
                BorderSide(color: selected ? palette.primary : palette.border),
              ),
              backgroundBuilder: focusRingBackgroundBuilder(
                radius: AppRadius.card,
                alignment: Alignment.centerLeft,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: AppSpacing.cardIconSize, color: foreground),
                const SizedBox(width: AppSpacing.cardPadding),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.grid,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.cardTitle.copyWith(
                              color: foreground,
                            ),
                          ),
                          if (selected)
                            Text(
                              'Escolhido',
                              style: AppTextStyles.secondary.copyWith(
                                color: foreground,
                                fontWeight: AppTypography.emphasisWeight,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.grid / 2),
                      Text(
                        subtitle,
                        style: AppTextStyles.secondary.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryPill extends StatelessWidget {
  const _PrimaryPill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ElevatedButton(
      clipBehavior: Clip.none,
      style: ElevatedButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: palette.primaryText,
        disabledBackgroundColor: dark
            ? AppColorsDark.surface
            : AppColors.surface2,
        disabledForegroundColor: dark
            ? AppColorsDark.textMuted
            : AppColors.textMuted,
        minimumSize: const Size.fromHeight(AppSpacing.primaryButtonMinHeight),
        shape: const StadiumBorder(),
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.pill),
      ),
      onPressed: onPressed,
      child: Text(label, style: AppTextStyles.button, textAlign: .center),
    );
  }
}

class _SecondaryPill extends StatelessWidget {
  const _SecondaryPill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      clipBehavior: Clip.none,
      style: secondaryPillStyle(Theme.of(context)),
      onPressed: onPressed,
      child: Text(label, style: AppTextStyles.button, textAlign: .center),
    );
  }
}

class _ImportPreview extends StatelessWidget {
  const _ImportPreview({required this.draft});

  static const _maxPreviewCharacters = 240;

  final ImportDraft draft;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final excerpt = draft.body.characters.take(_maxPreviewCharacters + 1);
    final preview = excerpt.length > _maxPreviewCharacters
        ? '${excerpt.take(_maxPreviewCharacters)}…'
        : excerpt.toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('Prévia'),
        const SizedBox(height: AppSpacing.grid),
        Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(color: palette.border),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Text(
            preview,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
          ),
        ),
        const SizedBox(height: AppSpacing.cardPadding),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  MediaQuery.sizeOf(context).width - AppSpacing.marginPhone * 2,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.cardPadding,
                vertical: AppSpacing.grid,
              ),
              decoration: BoxDecoration(
                color: palette.primary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                importPreviewPhrase(draft),
                semanticsLabel: importPreviewSemanticPhrase(draft),
                style: AppTextStyles.button.copyWith(
                  color: palette.primaryText,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.cardPadding),
        Text(
          'O texto é dividido em trechos curtos. Você lê um de cada vez, '
          'no seu ritmo.',
          style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
        ),
      ],
    );
  }
}

class _ImportLoading extends StatelessWidget {
  const _ImportLoading({required this.readingFile, required this.isWeb});

  final bool readingFile;
  final bool isWeb;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            readingFile
                ? (isWeb ? 'Preparando seu texto…' : 'Lendo seu arquivo…')
                : 'Abrindo textos prontos…',
            style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
          ),
          const SizedBox(height: AppSpacing.betweenCards),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: 0,
              color: palette.accent,
              backgroundColor: palette.surface2,
            ),
          ),
        ],
      ),
    );
  }
}
