import 'library_text.dart';

/// Estado completo da Home/Biblioteca em uma leitura.
class LibrarySnapshot {
  const LibrarySnapshot({
    required this.myTexts,
    required this.readyTexts,
    required this.continueText,
  });

  final List<LibraryText> myTexts;
  final List<LibraryText> readyTexts;
  final LibraryText? continueText;

  bool get myTextsIsEmpty => myTexts.isEmpty;
}
