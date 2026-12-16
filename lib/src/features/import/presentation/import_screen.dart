import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/colors.dart';
import '../../../core/design/spacing.dart';
import '../../library/domain/text_origin.dart';
import '../domain/import_draft.dart';
import '../domain/import_files.dart';
import '../viewmodels/import_view_model.dart';
import 'import_feedback.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({required this.createViewModel, super.key});

  final ImportViewModel Function() createViewModel;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  late final ImportViewModel _model;
  final _title = TextEditingController();
  final _body = TextEditingController();

  bool _paste = false;
  bool _catalog = false;
  bool _titleEdited = false;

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

  Future<void> _pasteText() async {
    final String body;
    try {
      body = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    } on PlatformException {
      if (mounted && !_model.busy) _showPaste('');
      return;
    }
    if (mounted && !_model.busy) _showPaste(body);
  }

  void _showPaste(String body) {
    FocusScope.of(context).unfocus();
    setState(() {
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

  Future<void> _readFile(Future<bool> Function() read) async {
    FocusScope.of(context).unfocus();
    final selected = await read();
    if (!mounted || !selected) return;
    setState(() {
      _paste = false;
      _catalog = false;
      _title.text = _model.draft?.title ?? '';
      _body.clear();
    });
  }

  void _openPdf() => _readFile(_model.openPdf);

  void _openCamera() => _readFile(_model.photographPage);

  void _loadCatalog() {
    setState(() {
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

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final text = await _model.save(_title.text);
    if (mounted && text != null) Navigator.of(context).pop(text);
  }

  void _back() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) => PopScope(
        canPop: !_model.saving,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Importar'),
            automaticallyImplyLeading: false,
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.marginPhone),
              children: [
                ..._content(),
                const SizedBox(height: AppSpacing.betweenSections),
                _actions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    final issue = _model.fileIssue;
    if (_model.readingFile || _model.loadingReadyTexts) {
      return [_ImportLoading(readingFile: _model.readingFile)];
    }
    return [
      if (_catalog)
        ..._catalogContent()
      else if (_paste || _model.draft != null)
        ..._draftContent()
      else if (_showSourceCards(issue))
        ..._sources(),
      if (issue != null) _fileFeedback(issue),
      if (_model.saveFailed)
        const ImportFeedback(
          message: 'Não consegui guardar esse texto. Tente de novo.',
        ),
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
    _source('Colar texto', _pasteText),
    _source('Abrir PDF', _openPdf),
    _source('Foto da página', _openCamera),
    _source('Texto pronto', _loadCatalog),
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
        _source(draft.title, () => _selectReady(draft)),
      if (catalog.isEmpty) const Text('Nenhum texto pronto disponível.'),
    ];
  }

  Widget _source(String title, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
    child: TextButton(
      style: libraryCardStyle(Theme.of(context)),
      clipBehavior: Clip.none,
      onPressed: onPressed,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  List<Widget> _draftContent() {
    final draft = _model.draft;
    return [
      TextField(
        controller: _title,
        enabled: !_model.saving,
        maxLength: maxImportTitleLength,
        decoration: const InputDecoration(labelText: 'Título', counterText: ''),
        onChanged: (_) => setState(() => _titleEdited = true),
      ),
      const SizedBox(height: AppSpacing.betweenCards),
      if (_paste)
        TextField(
          controller: _body,
          enabled: !_model.saving,
          decoration: const InputDecoration(
            labelText: 'Texto',
            hintText: 'Cole ou escreva seu texto',
            alignLabelWithHint: true,
          ),
          minLines: 3,
          maxLines: 6,
          onChanged: _changeBody,
        ),
      if (draft != null && draft.wordCount > 0) ...[
        const SizedBox(height: AppSpacing.betweenCards),
        _ImportPreview(draft: draft),
      ],
      if (draft?.origin == TextOrigin.pdf) ...[
        const SizedBox(height: AppSpacing.betweenSections),
        const Text(ImportFeedback.pdfCaution),
        ImportAction('Fotografar a página', _model.saving ? null : _openCamera),
      ],
    ];
  }

  Widget _fileFeedback(ImportFileIssue issue) => ImportFeedback(
    message: importErrorMessage(issue),
    actions: switch (issue) {
      ImportFileIssue.photoUnreadable || ImportFileIssue.cameraUnavailable => [
        ImportAction('Tentar outra foto', _openCamera),
        ImportAction('Colar texto', _pasteText),
      ],
      ImportFileIssue.pdfWithoutText => [
        ImportAction('Fotografar a página', _openCamera),
        ImportAction('Colar texto', _pasteText),
      ],
      _ => const [],
    },
  );

  Widget _actions() {
    if (_model.fileIssue == ImportFileIssue.pdfUnreadable) {
      return ImportAction('Voltar à Biblioteca', _back);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          clipBehavior: Clip.none,
          style: ElevatedButton.styleFrom(
            disabledBackgroundColor:
                Theme.of(context).brightness == Brightness.dark
                ? AppColorsDark.surface
                : AppColors.surface2,
            disabledForegroundColor:
                Theme.of(context).brightness == Brightness.dark
                ? AppColorsDark.textMuted
                : AppColors.textMuted,
          ),
          onPressed: _model.canSave(_title.text) ? _save : null,
          child: Text(_model.saving ? 'Guardando…' : 'Continuar'),
        ),
        const SizedBox(height: AppSpacing.minGapBetweenTargets),
        ImportAction('Voltar', _model.saving ? null : _back),
      ],
    );
  }
}

class _ImportPreview extends StatelessWidget {
  const _ImportPreview({required this.draft});

  static const _maxPreviewCharacters = 240;

  final ImportDraft draft;

  @override
  Widget build(BuildContext context) {
    final excerpt = draft.body.characters.take(_maxPreviewCharacters + 1);
    final preview = excerpt.length > _maxPreviewCharacters
        ? '${excerpt.take(_maxPreviewCharacters)}…'
        : excerpt.toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prévia', style: Theme.of(context).textTheme.titleMedium),
        Text(preview, maxLines: 3, overflow: TextOverflow.ellipsis),
        Text(
          importPreviewPhrase(draft),
          semanticsLabel: importPreviewSemanticPhrase(draft),
        ),
      ],
    );
  }
}

class _ImportLoading extends StatelessWidget {
  const _ImportLoading({required this.readingFile});

  final bool readingFile;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(readingFile ? 'Lendo seu arquivo…' : 'Abrindo textos prontos…'),
        const SizedBox(height: AppSpacing.betweenCards),
        ExcludeSemantics(child: LinearProgressIndicator(value: 0)),
      ],
    ),
  );
}
