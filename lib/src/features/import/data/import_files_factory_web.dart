import '../domain/import_files.dart';
import 'web_import_files.dart';

typedef ImportFilesBundle = ({
  ImportFiles files,
  Future<void> Function() discardInterruptedCapture,
});

ImportFilesBundle createImportFiles() => (
  files: const WebImportFiles(),
  discardInterruptedCapture: _nothingToDiscard,
);

Future<void> _nothingToDiscard() async {}
