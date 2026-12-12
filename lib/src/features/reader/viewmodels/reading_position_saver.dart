import '../../library/domain/text_repository.dart';

/// Serializa o salvamento da posição de leitura: uma gravação por
/// vez, sempre a posição mais recente, e uma nova tentativa na saída
/// quando a última falhou.
class ReadingPositionSaver {
  ReadingPositionSaver({required this.repository, required this.textId});

  final TextRepository repository;
  final String textId;

  ({int block, int word, int completed})? _pending;
  ({int block, int word, int completed})? _lastAttempt;
  Future<void>? _saving;
  bool _lastFailed = false;

  bool get lastFailed => _lastFailed;

  void schedule({
    required int block,
    required int word,
    required int completed,
  }) {
    final save = (block: block, word: word, completed: completed);
    _pending = save;
    _lastAttempt = save;
    _saving ??= _drain();
  }

  Future<void> flush() async {
    await _saving;
    final retry = _lastAttempt;
    if (!_lastFailed || retry == null) return;
    _pending = retry;
    _saving ??= _drain();
    await _saving;
  }

  Future<void> _drain() async {
    while (_pending != null) {
      final save = _pending!;
      _pending = null;
      try {
        await repository.saveReadingPosition(
          textId: textId,
          blockPosition: save.block,
          wordPosition: save.word,
          completedBlocks: save.completed,
        );
        _lastFailed = false;
      } on Exception {
        _lastFailed = true;
      }
    }
    _saving = null;
  }
}
