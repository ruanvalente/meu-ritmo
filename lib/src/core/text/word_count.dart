/// Conta palavras separadas por espaços em branco.
///
/// Vazio ou só espaços em branco conta 0. Primitivo partilhado para a
/// divisão em blocos (D-11) e para a estimativa de tempo de leitura.
int countWords(String text) {
  return text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
}
