import 'reading_text.dart';

/// Carrega o conteúdo de um texto para o leitor. A implementação vive
/// onde o banco vive (`features/library/data`); o contrato da
/// biblioteca não muda.
abstract class ReadingTextRepository {
  Future<ReadingText> loadReadingText(String textId);
}
