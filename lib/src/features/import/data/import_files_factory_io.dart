import '../domain/import_files.dart';
import 'mobile_import_files.dart';

typedef ImportFilesBundle = ({
  ImportFiles files,
  Future<void> Function() discardInterruptedCapture,
});

ImportFilesBundle createImportFiles() {
  final files = MobileImportFiles();
  return (
    files: files,
    discardInterruptedCapture: files.discardInterruptedCapture,
  );
}
