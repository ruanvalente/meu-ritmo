/// Falha confirmada ao guardar/apagar o nome da saudação (escrita
/// recusada pela plataforma ou exclusão de backup não confirmada).
/// É [Exception], nunca [Error]: quem chama trata na fronteira com
/// recuperação definida (entrar sem nome), sem prender a pessoa no
/// Onboarding nem fingir que o nome ficou guardado.
class GreetingNameStorageException implements Exception {
  const GreetingNameStorageException(this.message);

  final String message;

  @override
  String toString() => 'GreetingNameStorageException: $message';
}

/// Guarda só o nome/apelido opcional da saudação da Home (D-06).
/// Ausência de valor = sem nome; pular nunca grava vazio nem sentinela.
/// Só local: sem conta, sem envio, fora de relatório e de sincronização.
abstract class GreetingNameStore {
  /// Nome guardado já normalizado, ou `null` sem nome. Valor corrompido
  /// (tipo errado, só invisíveis) conta como sem nome, nunca lança
  /// [Error] de cast.
  Future<String?> readGreetingName();

  /// Grava e confirma a exclusão do backup do sistema. Qualquer falha
  /// confirmada lança [GreetingNameStorageException] e o nome não fica
  /// guardado sem exclusão confirmada — se nem remover/esvaziar
  /// confirmar, a exceção diz isso em vez de fingir sucesso.
  Future<void> saveGreetingName(String name);

  /// Remove o nome guardado; se remover falhar, tenta esvaziar o
  /// conteúdo. Retorna `true` só quando o conteúdo confirmado sumiu
  /// (chave removida ou valor vazio confirmado).
  Future<bool> clearGreetingName();
}

/// Leitura do bootstrap, fail-closed (A-NS-01): o nome só é exibido
/// nesta sessão se a exclusão do backup do sistema for confirmada.
/// Se não confirmar, o nome não aparece e tenta-se remover o conteúdo
/// guardado; se a remoção também não confirmar, o conteúdo pode
/// permanecer guardado sem exclusão confirmada — não é exibido, não se
/// finge que apagou, e o próximo arranque tenta de novo. Falha de
/// leitura = sem nome. Nunca bloqueia a abertura nem mostra erro.
Future<String?> loadGreetingNameForSession({
  required GreetingNameStore store,
  required Future<void> Function() excludeFromBackup,
}) async {
  final String? name;
  try {
    name = await store.readGreetingName();
  } on Exception {
    return null;
  }
  if (name == null) return null;
  try {
    await excludeFromBackup();
  } on Exception {
    try {
      await store.clearGreetingName();
    } on Exception {
      // Sessão sem nome de qualquer forma; o próximo arranque retenta.
    }
    return null;
  }
  return name;
}
