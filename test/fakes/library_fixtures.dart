import 'package:meu_ritmo/src/features/library/domain/library_snapshot.dart';
import 'package:meu_ritmo/src/features/library/domain/library_text.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

LibraryText libraryText({
  String id = 'texto',
  String titulo = 'Um texto',
  TextOrigin origem = TextOrigin.ready,
  int percentual = 0,
  int? minutosRestantes = 2,
  bool lido = false,
}) {
  return LibraryText(
    id: id,
    titulo: titulo,
    origem: origem,
    percentual: percentual,
    minutosRestantes: minutosRestantes,
    lido: lido,
  );
}

LibrarySnapshot librarySnapshot({
  List<LibraryText> myTexts = const [],
  List<LibraryText> readyTexts = const [],
  LibraryText? continueText,
}) {
  return LibrarySnapshot(
    myTexts: myTexts,
    readyTexts: readyTexts,
    continueText: continueText,
  );
}

List<LibraryText> readyFixtures(int count) {
  return [
    for (var index = 0; index < count; index++)
      libraryText(
        id: 'pronto-$index',
        titulo: 'Pronto $index',
        minutosRestantes: 2,
      ),
  ];
}

List<LibraryText> myFixtures(int count) {
  return [
    for (var index = 0; index < count; index++)
      libraryText(
        id: 'meu-$index',
        titulo: 'Meu $index',
        origem: TextOrigin.pasted,
        percentual: 10,
        minutosRestantes: 8,
      ),
  ];
}
