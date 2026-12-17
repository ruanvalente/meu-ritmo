import 'reading_progress.dart';
import 'text_origin.dart';

/// Item da Home/Biblioteca já pronto para exibição.
///
/// Não é a entidade persistida: o mapa de `data/` calcula [progress]
/// (trechos concluídos/total, estado e %), [minutosRestantes] e
/// [minutosTotais] a partir da marca d'água, da posição e dos blocos.
class LibraryText {
  LibraryText({
    required this.id,
    required this.titulo,
    required this.origem,
    required this.progress,
    required this.minutosRestantes,
    required this.minutosTotais,
    this.lastReadAt,
  }) : assert(
         (minutosRestantes == null) ==
             (progress.state == ReadingProgressState.finished),
         'minutosRestantes é nulo se e somente se a leitura terminou',
       );

  final String id;
  final String titulo;
  final TextOrigin origem;
  final ReadingProgress progress;
  final int? minutosRestantes;
  final int minutosTotais;

  /// Última leitura registrada, para ordenar "Leituras em
  /// andamento" por recência (MR-09); `null` sem registro.
  final DateTime? lastReadAt;

  @override
  bool operator ==(Object other) {
    return other is LibraryText &&
        other.id == id &&
        other.titulo == titulo &&
        other.origem == origem &&
        other.progress == progress &&
        other.minutosRestantes == minutosRestantes &&
        other.minutosTotais == minutosTotais &&
        other.lastReadAt == lastReadAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    titulo,
    origem,
    progress,
    minutosRestantes,
    minutosTotais,
    lastReadAt,
  );
}
