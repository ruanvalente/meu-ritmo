import '../../focus/domain/session_record.dart';
import 'comprehension_record.dart';

/// Registro das respostas de compreensão no aparelho (MR-08). A
/// implementação vive onde o banco vive (`features/library/data`),
/// numa abertura só; a MR-09 consome [loadAnswers].
abstract class ComprehensionRepository {
  /// Grava a apresentação/resolução de forma monotônica e
  /// idempotente pela identidade (sessão, trecho). [session] é o
  /// snapshot capturado no agendamento, só para garantir a linha
  /// da sessão (FK) sem sobrescrever estado mais novo.
  Future<void> saveAnswer(
    ComprehensionRecord record, {
    required SessionRecord session,
  });

  /// Todas as respostas registradas, da mais antiga para a mais
  /// nova. A MR-09 filtra por período e conta a partir daqui.
  Future<List<ComprehensionRecord>> loadAnswers();
}
