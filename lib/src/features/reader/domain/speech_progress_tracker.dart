import 'word_tokens.dart';

enum _BoundaryMode { unknown, word, block }

/// Acompanha a fronteira reportada pelo motor de voz: decide se o
/// destaque palavra a palavra é confiável e quando o trecho degrada
/// para avanço por parágrafo (T-01).
class SpeechProgressTracker {
  static const int _invalidBoundaryLimit = 2;
  static const int _saveEveryWords = 10;

  _BoundaryMode _mode = _BoundaryMode.unknown;
  bool _degraded = false;
  int _lastBoundaryStart = -1;
  int _invalidBoundaries = 0;
  bool _sawBoundaryInBlock = false;
  int _tokensSinceSave = 0;

  bool get wordHighlightUsable => _mode == _BoundaryMode.word && !_degraded;

  /// Reavaliar por trecho permite que o destaque volte se a fronteira
  /// reaparecer depois de um trecho sem fronteira.
  void resetForBlock() {
    _mode = _BoundaryMode.unknown;
    _degraded = false;
    _lastBoundaryStart = -1;
    _invalidBoundaries = 0;
    _sawBoundaryInBlock = false;
    _tokensSinceSave = 0;
  }

  void resetForSpeech() {
    _lastBoundaryStart = -1;
    _invalidBoundaries = 0;
    _sawBoundaryInBlock = false;
  }

  /// Devolve o índice da palavra a destacar, ou `null` quando a
  /// fronteira não é confiável.
  int? onBoundary({
    required int start,
    required int end,
    required int blockLength,
    required List<WordToken> tokens,
  }) {
    if (_mode == _BoundaryMode.block || _degraded) return null;
    final index = tokenIndexAtOffset(tokens, start);
    final valid =
        index != null &&
        start >= _lastBoundaryStart &&
        end > start &&
        end <= blockLength;
    if (!valid) {
      _invalidBoundaries++;
      if (_invalidBoundaries >= _invalidBoundaryLimit) _degraded = true;
      return null;
    }
    _lastBoundaryStart = start;
    _sawBoundaryInBlock = true;
    _mode = _BoundaryMode.word;
    return index;
  }

  void onCompleted() {
    if (!_sawBoundaryInBlock && _mode == _BoundaryMode.unknown) {
      _mode = _BoundaryMode.block;
    }
  }

  /// Conta mais uma palavra avançada e diz se já é hora de salvar.
  bool noteTokenAdvanced() {
    _tokensSinceSave++;
    if (_tokensSinceSave < _saveEveryWords) return false;
    _tokensSinceSave = 0;
    return true;
  }
}
