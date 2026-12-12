/// Guarda só o nome/apelido opcional da saudação da Home (D-06).
/// Ausência de valor = sem nome; pular nunca grava vazio nem sentinela.
/// Só local: sem conta, sem envio, fora de relatório e de sincronização.
abstract class GreetingNameStore {
  Future<String?> readGreetingName();

  Future<void> saveGreetingName(String name);
}
