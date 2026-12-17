import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';
import 'package:meu_ritmo/src/features/import/domain/import_repository.dart';

class FakeImportFiles implements ImportFiles {
  FakeImportFiles({this.pdf, this.photo});

  Future<String?> Function()? pdf;
  Future<String?> Function()? photo;

  @override
  Future<String?> openPdf() async => pdf?.call();

  @override
  Future<String?> photographPage() async => photo?.call();
}

class FakeImportRepository implements ImportRepository {
  FakeImportRepository({this.catalog = const [], this.write});

  final List<ImportDraft> catalog;
  Future<ImportedText> Function(ImportDraft, String)? write;
  int saves = 0;
  ImportDraft? savedDraft;

  @override
  Future<List<ImportDraft>> loadReadyTexts() async => catalog;

  @override
  Future<ImportedText> saveImport(ImportDraft draft, String title) async {
    saves++;
    savedDraft = draft;
    if (write case final write?) return write(draft, title);
    return (id: draft.readyId ?? 'novo-texto', title: title);
  }
}
