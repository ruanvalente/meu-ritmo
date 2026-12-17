import 'library_snapshot.dart';

/// Fonte da Home/Biblioteca. A implementação concreta vive em `data/`.
abstract class TextRepository {
  Future<LibrarySnapshot> loadLibrary();

  /// Grava a posição de leitura sem nunca diminuir os trechos
  /// concluídos: [completedBlocks] é candidato à marca d'água e o
  /// repositório guarda o maior valor já visto. Avançar/sair de um
  /// trecho passa os concluídos novos; voltar passa o valor atual
  /// (ou menor) e só a posição muda. Reler um texto terminado não
  /// apaga o terminado. Marca a última leitura como agora.
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  });
}
