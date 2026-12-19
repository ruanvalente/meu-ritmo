import 'package:flutter/foundation.dart';

import '../../library/domain/text_origin.dart';
import '../domain/import_draft.dart';
import '../domain/import_files.dart';
import '../domain/import_repository.dart';

class ImportViewModel extends ChangeNotifier {
  ImportViewModel(this._repository, this._files);

  final ImportRepository _repository;
  final ImportFiles _files;

  ImportDraft? draft;
  List<ImportDraft>? readyTexts;
  ImportFileIssue? fileIssue;
  bool readingFile = false;
  bool loadingReadyTexts = false;
  bool catalogFailed = false;
  bool saving = false;
  bool saveFailed = false;
  bool _disposed = false;

  static final _heading = RegExp(r'^#{1,6}[^\S\n]+([^\n]+)(?:\n|$)');
  static final _headingLine = RegExp(
    r'^#{1,6}[^\S\n]+[^\n]*(?:\n|$)',
    multiLine: true,
  );

  bool get busy => readingFile || loadingReadyTexts || saving;

  void setPastedText(String body) {
    _setDraft(TextOrigin.pasted, body, title: 'Texto colado');
    _notify();
  }

  Future<bool> openPdf() => _readFile(TextOrigin.pdf, _files.openPdf);

  /// PDF arrastado para a janela na web: mesma prévia do seletor.
  Future<bool> importDroppedPdf(Uint8List bytes) =>
      _readFile(TextOrigin.pdf, () => _files.readPdfBytes(bytes));

  /// PDF arrastado acima do limite, recusado pelo tamanho antes
  /// de qualquer byte ser lido: mesma mensagem calma do seletor.
  void reportDroppedPdfTooLarge() {
    if (busy) return;
    _clearDraft();
    fileIssue = ImportFileIssue.fileTooLarge;
    _notify();
  }

  Future<bool> photographPage() =>
      _readFile(TextOrigin.photo, _files.photographPage);

  Future<bool> _readFile(
    TextOrigin origin,
    Future<String?> Function() read,
  ) async {
    if (busy) return false;
    readingFile = true;
    _notify();
    try {
      final body = await read();
      if (body == null || _disposed) return false;
      _setDraft(
        origin,
        body,
        title: origin == TextOrigin.pdf ? 'Texto do PDF' : 'Texto da foto',
      );
      return true;
    } on ImportFileException catch (error) {
      _clearDraft();
      fileIssue = error.issue;
      return true;
    } finally {
      readingFile = false;
      _notify();
    }
  }

  Future<void> chooseReadyText() async {
    if (busy) return;
    _clearDraft();
    catalogFailed = false;
    if (readyTexts != null) {
      _notify();
      return;
    }
    loadingReadyTexts = true;
    _notify();
    try {
      readyTexts = await _repository.loadReadyTexts();
    } on Exception {
      catalogFailed = true;
    } finally {
      loadingReadyTexts = false;
      _notify();
    }
  }

  void selectReadyText(ImportDraft selected) {
    _clearDraft();
    draft = selected;
    _notify();
  }

  bool canSave(String title) {
    final words = draft?.wordCount ?? 0;
    final length = title.trim().length;
    return !busy && words > 0 && length > 0 && length <= maxImportTitleLength;
  }

  Future<ImportedText?> save(String title) async {
    if (!canSave(title)) return null;
    saving = true;
    saveFailed = false;
    _notify();
    try {
      return await _repository.saveImport(draft!, title.trim());
    } on Exception {
      saveFailed = true;
      return null;
    } finally {
      saving = false;
      _notify();
    }
  }

  void _setDraft(TextOrigin origin, String body, {required String title}) {
    _clearDraft();
    if (body.length > maxImportTextLength) {
      fileIssue = ImportFileIssue.textTooLong;
      return;
    }
    final normalized = _normalize(body);
    final heading = _heading.firstMatch(normalized);
    final proposedTitle = heading?.group(1)?.trim();
    draft = ImportDraft(
      origin: origin,
      title:
          proposedTitle != null && proposedTitle.length <= maxImportTitleLength
          ? proposedTitle
          : title,
      body: (heading == null ? normalized : normalized.substring(heading.end))
          .replaceAll(_headingLine, '')
          .trim(),
    );
  }

  void _clearDraft() {
    draft = null;
    fileIssue = null;
    saveFailed = false;
  }

  static String _normalize(String body) =>
      body.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
