import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meu_ritmo/src/features/import/data/mobile_import_files.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';

class _PhotoPicker extends ImagePicker {
  _PhotoPicker(this.file);

  final File file;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    expect(source, ImageSource.camera);
    expect(requestFullMetadata, false);
    return XFile(file.path);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.ruanvalente.meuRitmo/import');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('não chama extrator com arquivo sem assinatura PDF', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => Uint8List.fromList([1, 2, 3]),
    );
    final files = MobileImportFiles(
      readPdf: (_) async => fail('extrator não deve rodar'),
    );

    await expectLater(
      files.openPdf(),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.pdfUnreadable,
        ),
      ),
    );
  });

  test('não chama extrator com PDF acima de 10 MiB', () async {
    final bytes = Uint8List(10 * 1024 * 1024 + 1)
      ..setAll(0, '%PDF-1.7'.codeUnits);
    messenger.setMockMethodCallHandler(channel, (_) async => bytes);
    final files = MobileImportFiles(
      readPdf: (_) async => fail('extrator não deve rodar'),
    );

    await expectLater(
      files.openPdf(),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.fileTooLarge,
        ),
      ),
    );
  });

  test('foto com tipo inválido é descartada sem passar pelo OCR', () async {
    final directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));
    final image = await File('${directory.path}/camera.jpg')
        .writeAsString('texto');
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => fail('OCR não deve rodar'),
    );
    final files = MobileImportFiles(picker: _PhotoPicker(image));

    await expectLater(
      files.photographPage(),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.unsupportedPhoto,
        ),
      ),
    );
    expect(await image.exists(), false);
  });

  test('foto temporária é apagada mesmo quando o OCR falha', () async {
    final directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));
    final image = await File('${directory.path}/camera.jpg')
        .writeAsBytes([0xff, 0xd8, 0xff]);
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'recognizePage');
      expect(await image.exists(), false);
      throw PlatformException(code: 'photo_unreadable');
    });
    final files = MobileImportFiles(picker: _PhotoPicker(image));

    await expectLater(
      files.photographPage(),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.photoUnreadable,
        ),
      ),
    );
  });
}
