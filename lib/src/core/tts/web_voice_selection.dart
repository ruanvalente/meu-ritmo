/// Voz do navegador já traduzida para valores Dart, para a seleção
/// ser pura e testável fora da web (#67).
class WebVoiceInfo {
  const WebVoiceInfo({
    required this.name,
    required this.lang,
    required this.localService,
    required this.isDefault,
  });

  final String name;
  final String lang;

  /// `localService` do navegador: `true` só quando a voz roda no
  /// próprio aparelho. Voz remota enviaria o texto para fora, então
  /// nunca é selecionada — sem voz local pt-BR, a leitura segue
  /// sem voz, com aviso honesto.
  final bool localService;
  final bool isDefault;
}

/// Índice da voz local pt-BR a usar, ou `null` se não houver.
/// Prefere a voz padrão do navegador entre as locais pt-BR.
int? selectLocalPtBrWebVoiceIndex(List<WebVoiceInfo> voices) {
  int? firstLocal;
  for (var index = 0; index < voices.length; index++) {
    final voice = voices[index];
    if (!voice.localService) continue;
    if (voice.lang.replaceAll('_', '-').toLowerCase() != 'pt-br') continue;
    if (voice.name.isEmpty) continue;
    if (voice.isDefault) return index;
    firstLocal ??= index;
  }
  return firstLocal;
}

/// Fim exclusivo da palavra que começa em [charIndex], para
/// navegadores cuja fronteira não traz `charLength`. Devolve
/// [charIndex] quando não há palavra ali (fronteira inválida).
int boundaryWordEnd(String text, int charIndex) {
  if (charIndex < 0 || charIndex >= text.length) return charIndex;
  var end = charIndex;
  while (end < text.length && !_isWordSeparator(text[end])) {
    end++;
  }
  return end;
}

bool _isWordSeparator(String char) =>
    ' \t\n\r.,;:!?…()[]{}"“”‘’«»'.contains(char);
