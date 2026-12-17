import 'package:meu_ritmo/src/features/library/domain/library_snapshot.dart';
import 'package:meu_ritmo/src/features/library/domain/library_text.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

LibraryText libraryText({
  String id = 'texto',
  String titulo = 'Um texto',
  TextOrigin origem = TextOrigin.ready,
  int totalTrechos = 6,
  int trechosConcluidos = 0,
  int posicaoBloco = 0,
  bool aberto = false,
  int? minutosRestantes = 2,
  int minutosTotais = 5,
  DateTime? lastReadAt,
}) {
  final progress = ReadingProgress.from(
    total: totalTrechos,
    completedWatermark: trechosConcluidos,
    blockPosition: posicaoBloco,
    opened: aberto || trechosConcluidos > 0,
  );
  return LibraryText(
    id: id,
    titulo: titulo,
    origem: origem,
    progress: progress,
    minutosRestantes: progress.isFinished ? null : minutosRestantes,
    minutosTotais: minutosTotais,
    lastReadAt: lastReadAt,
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
        minutosTotais: 2,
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
        totalTrechos: 40,
        trechosConcluidos: 4,
        posicaoBloco: 4,
        minutosRestantes: 8,
        minutosTotais: 20,
      ),
  ];
}
