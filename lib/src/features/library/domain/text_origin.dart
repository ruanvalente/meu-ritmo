/// Origem de um texto da biblioteca.
///
/// O `dbValue` é o valor persistido em `textos.origem` (schema v1,
/// ADR-0007). A ordem do `enum` não é contrato de persistência.
enum TextOrigin {
  ready('pronto'),
  pasted('colado'),
  pdf('pdf'),
  photo('foto');

  const TextOrigin(this.dbValue);

  final String dbValue;

  static TextOrigin fromDb(String value) {
    for (final origin in TextOrigin.values) {
      if (origin.dbValue == value) {
        return origin;
      }
    }
    throw FormatException('Origem de texto desconhecida: $value');
  }
}
