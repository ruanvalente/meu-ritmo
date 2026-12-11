import 'text_origin.dart';

/// Item da Home/Biblioteca já pronto para exibição.
///
/// Não é a entidade persistida: o mapa de `data/` calcula [percentual],
/// [minutosRestantes] e [lido] a partir da posição salva e dos blocos.
class LibraryText {
  const LibraryText({
    required this.id,
    required this.titulo,
    required this.origem,
    required this.percentual,
    required this.minutosRestantes,
    required this.lido,
  }) : assert(
         (minutosRestantes == null) == lido,
         'minutosRestantes é nulo se e somente se o texto está lido',
       );

  final String id;
  final String titulo;
  final TextOrigin origem;
  final int percentual;
  final int? minutosRestantes;
  final bool lido;

  @override
  bool operator ==(Object other) {
    return other is LibraryText &&
        other.id == id &&
        other.titulo == titulo &&
        other.origem == origem &&
        other.percentual == percentual &&
        other.minutosRestantes == minutosRestantes &&
        other.lido == lido;
  }

  @override
  int get hashCode =>
      Object.hash(id, titulo, origem, percentual, minutosRestantes, lido);
}
