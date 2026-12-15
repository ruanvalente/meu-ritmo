import 'session_record.dart';

/// Registro das sessões de foco no aparelho (MR-07). A
/// implementação vive onde o banco vive (`features/library/data`),
/// numa abertura só; a MR-09 consome [loadSessions].
abstract class SessionRepository {
  /// Grava ou atualiza o registro da sessão: checkpoint e
  /// fechamento são a mesma escrita, idempotente pelo id.
  Future<void> saveSession(SessionRecord record);

  /// Todas as sessões registradas, da mais antiga para a mais
  /// nova. A MR-09 agrega minutos por período a partir daqui.
  Future<List<SessionRecord>> loadSessions();
}
