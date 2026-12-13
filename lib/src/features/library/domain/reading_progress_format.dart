import 'reading_progress.dart';

/// Número pt-BR sem zero à esquerda e com milhar ("1.200").
String formatPtBrNumber(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

String _trechos(int count) => count == 1 ? 'trecho' : 'trechos';

String _completedPhrase(ReadingProgress progress) {
  final completed = formatPtBrNumber(progress.completed);
  final total = formatPtBrNumber(progress.total);
  final noun = progress.completed == 1 ? 'trecho' : 'trechos';
  final read = progress.completed == 1 ? 'lido' : 'lidos';
  return '$completed de $total $noun $read';
}

String _finishedPhrase(ReadingProgress progress) {
  final total = formatPtBrNumber(progress.total);
  return '$total de $total ${_trechos(progress.total)}';
}

String _openedPhrase(ReadingProgress progress) {
  return 'Você parou no trecho ${formatPtBrNumber(progress.position)} '
      'de ${formatPtBrNumber(progress.total)}';
}

/// Tamanho do texto: "6 trechos" / "1 trecho".
String progressSizePhrase(ReadingProgress progress) {
  return '${formatPtBrNumber(progress.total)} ${_trechos(progress.total)}';
}

/// Frase visual dos lugares largos, absoluto antes da porcentagem.
String progressPhrase(ReadingProgress progress) {
  return switch (progress.state) {
    ReadingProgressState.inProgress =>
      '${_completedPhrase(progress)} · ${progress.percent}%',
    ReadingProgressState.openedWithoutCompleted => _openedPhrase(progress),
    ReadingProgressState.notStarted =>
      'Ainda não começou · ${progressSizePhrase(progress)}',
    ReadingProgressState.finished =>
      'Leitura terminada · ${_finishedPhrase(progress)}',
  };
}

/// Bloco desenhado de 2 linhas do cartão vertical (G-PA-08).
List<String> progressShelfLines(ReadingProgress progress) {
  return switch (progress.state) {
    ReadingProgressState.inProgress => [
      '${formatPtBrNumber(progress.completed)} de '
          '${formatPtBrNumber(progress.total)} ${_trechos(progress.total)}',
      '${progress.completed == 1 ? 'lido' : 'lidos'} · ${progress.percent}%',
    ],
    ReadingProgressState.openedWithoutCompleted => [
      'Você parou no',
      'trecho ${formatPtBrNumber(progress.position)} '
          'de ${formatPtBrNumber(progress.total)}',
    ],
    ReadingProgressState.notStarted => [
      'Não começou',
      progressSizePhrase(progress),
    ],
    ReadingProgressState.finished => [
      'Leitura terminada',
      _finishedPhrase(progress),
    ],
  };
}

/// Frase completa para leitor de tela, sem o título nem o tempo.
String progressSemanticPhrase(ReadingProgress progress) {
  return switch (progress.state) {
    ReadingProgressState.inProgress =>
      '${_completedPhrase(progress)}, ${progress.percent} por cento.',
    ReadingProgressState.openedWithoutCompleted =>
      '${_openedPhrase(progress)}.',
    ReadingProgressState.notStarted =>
      'Ainda não começou. ${progressSizePhrase(progress)}.',
    ReadingProgressState.finished =>
      'Leitura terminada. ${_finishedPhrase(progress)}.',
  };
}

/// Tamanho + tempo do texto pronto não iniciado: "6 trechos · ~5 min".
String readySizeTimePhrase(ReadingProgress progress, int minutes) {
  return '${progressSizePhrase(progress)} · ~$minutes min';
}

String readySizeTimeSemanticPhrase(ReadingProgress progress, int minutes) {
  final unit = minutes == 1 ? 'minuto' : 'minutos';
  return '${progressSizePhrase(progress)}, cerca de $minutes $unit.';
}
