import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/import_draft.dart';
import '../domain/import_files.dart';
import 'pdf_text_extractor.dart';

const _maxPdfBytes = 10 * 1024 * 1024;
const _maxPhotoBytes = 12 * 1024 * 1024;
const _channel = MethodChannel('com.ruanvalente.meuRitmo/import');
const _tooLarge = ImportFileException(ImportFileIssue.fileTooLarge);
const _badPhoto = ImportFileException(ImportFileIssue.photoUnreadable);

class MobileImportFiles implements ImportFiles {
  MobileImportFiles({
    Future<String> Function(Uint8List)? readPdf,
    ImagePicker? picker,
  }) : _readPdf = readPdf ?? extractPdfText,
       _picker = picker ?? ImagePicker();

  final Future<String> Function(Uint8List) _readPdf;
  final ImagePicker _picker;

  Future<void> discardInterruptedCapture() async {
    if (!Platform.isAndroid) return;
    final LostDataResponse data;
    try {
      data = await _picker.retrieveLostData();
    } on PlatformException {
      // O cache do seletor está indisponível; o app abre sem recuperar rascunho.
      return;
    }
    final captures = data.files ?? [?data.file];
    for (final capture in captures) {
      try {
        await _removeCapture(capture);
      } on ImportFileException {
        // Se o cache estiver inacessível, a limpeza fica a cargo do sistema.
        continue;
      }
    }
  }

  @override
  Future<String?> openPdf() async {
    final Uint8List? bytes;
    try {
      bytes = await _channel.invokeMethod<Uint8List>('pickPdf');
    } on PlatformException catch (error) {
      throw _platformIssue(error, ImportFileIssue.pdfUnreadable);
    } on MissingPluginException {
      throw const ImportFileException(ImportFileIssue.pdfUnavailable);
    }
    if (bytes == null) return null;
    if (bytes.length > _maxPdfBytes) throw _tooLarge;
    if (!_startsWith(bytes, const [0x25, 0x50, 0x44, 0x46, 0x2d])) {
      throw const ImportFileException(ImportFileIssue.pdfUnreadable);
    }

    try {
      return await _readPdf(bytes);
    } on ImportFileException {
      rethrow;
    } on Exception {
      throw const ImportFileException(ImportFileIssue.pdfUnreadable);
    }
  }

  @override
  Future<String?> photographPage() async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: ImageSource.camera,
        requestFullMetadata: false,
      );
    } on PlatformException {
      throw const ImportFileException(ImportFileIssue.cameraUnavailable);
    } on MissingPluginException {
      throw const ImportFileException(ImportFileIssue.cameraUnavailable);
    }

    if (file == null) return null;
    final Uint8List photo;
    try {
      photo = await _validatedPhoto(file);
    } on FileSystemException {
      throw _badPhoto;
    } finally {
      await _removeCapture(file);
    }

    try {
      final value = await _channel.invokeMethod<String>('recognizePage', photo);
      final body = value?.trim() ?? '';
      if (body.isEmpty) throw _badPhoto;
      if (body.length > maxImportTextLength) {
        throw const ImportFileException(ImportFileIssue.textTooLong);
      }
      return body;
    } on PlatformException catch (error) {
      throw _platformIssue(error, ImportFileIssue.photoUnreadable);
    } on MissingPluginException {
      throw _badPhoto;
    }
  }
}

Future<Uint8List> _validatedPhoto(XFile file) async {
  if (await file.length() > _maxPhotoBytes) throw _tooLarge;
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in file.openRead()) {
    if (bytes.length + chunk.length > _maxPhotoBytes) throw _tooLarge;
    bytes.add(chunk);
  }

  final photo = bytes.takeBytes();
  final jpeg = _startsWith(photo, const [0xff, 0xd8, 0xff]);
  final png = _startsWith(photo, const [
    0x89,
    0x50,
    0x4e,
    0x47,
    13,
    10,
    26,
    10,
  ]);
  if (!jpeg && !png) {
    throw const ImportFileException(ImportFileIssue.unsupportedPhoto);
  }
  return photo;
}

Future<void> _removeCapture(XFile capture) async {
  final temp = File(capture.path);
  try {
    await temp.delete();
  } on FileSystemException {
    if (await temp.exists()) throw _badPhoto;
  }
}

bool _startsWith(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var index = 0; index < prefix.length; index++) {
    if (bytes[index] != prefix[index]) return false;
  }
  return true;
}

ImportFileException _platformIssue(
  PlatformException error,
  ImportFileIssue fallback,
) => ImportFileException(switch (error.code) {
  'file_too_large' => ImportFileIssue.fileTooLarge,
  'text_too_long' => ImportFileIssue.textTooLong,
  'unsupported_pdf' => ImportFileIssue.unsupportedPdf,
  'pdf_unavailable' => ImportFileIssue.pdfUnavailable,
  _ => fallback,
});
