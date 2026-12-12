import 'import_draft.dart';

abstract interface class ImportRepository {
  Future<List<ImportDraft>> loadReadyTexts();

  Future<ImportedText> saveImport(ImportDraft draft, String title);
}
