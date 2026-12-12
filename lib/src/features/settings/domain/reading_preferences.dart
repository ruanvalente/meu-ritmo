enum ReadingFont { standard, dyslexia }

enum ReadingSpacing { normal, wide }

/// Ajustes de leitura escolhidos em Configurar Leitura (MR-05).
///
/// Os padrões são os de D-10 e do protótipo validado: duração 10 min,
/// fonte Padrão, tamanho 18, espaçamento Normal, voz ligada,
/// velocidade 1× e modo foco desligado.
class ReadingPreferences {
  const ReadingPreferences({
    this.font = ReadingFont.standard,
    this.fontSize = defaultFontSize,
    this.spacing = ReadingSpacing.normal,
    this.voiceEnabled = true,
    this.speechRate = 1.0,
    this.durationMinutes = 10,
    this.focusMode = false,
  });

  static const int minFontSize = 16;
  static const int maxFontSize = 24;
  static const int defaultFontSize = 18;
  static const int fontSizeStep = 2;
  static const List<double> speechRates = [0.75, 1.0, 1.25, 1.5];
  static const List<int> durations = [5, 10, 15];

  final ReadingFont font;
  final int fontSize;
  final ReadingSpacing spacing;
  final bool voiceEnabled;
  final double speechRate;
  final int durationMinutes;
  final bool focusMode;

  bool get canDecreaseFontSize => fontSize > minFontSize;
  bool get canIncreaseFontSize => fontSize < maxFontSize;

  ReadingPreferences copyWith({
    ReadingFont? font,
    int? fontSize,
    ReadingSpacing? spacing,
    bool? voiceEnabled,
    double? speechRate,
    int? durationMinutes,
    bool? focusMode,
  }) {
    return ReadingPreferences(
      font: font ?? this.font,
      fontSize: fontSize ?? this.fontSize,
      spacing: spacing ?? this.spacing,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      speechRate: speechRate ?? this.speechRate,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      focusMode: focusMode ?? this.focusMode,
    );
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'font': font.name,
    'fontSize': fontSize,
    'spacing': spacing.name,
    'voiceEnabled': voiceEnabled,
    'speechRate': speechRate,
    'durationMinutes': durationMinutes,
    'focusMode': focusMode,
  };

  /// Leitura defensiva: qualquer valor fora das opções invalida o
  /// conjunto inteiro e devolve `null` (sem preferência salva).
  static ReadingPreferences? fromJson(Object? value) {
    if (value is! Map) return null;
    final font = ReadingFont.values
        .where((option) => option.name == value['font'])
        .firstOrNull;
    final spacing = ReadingSpacing.values
        .where((option) => option.name == value['spacing'])
        .firstOrNull;
    final fontSize = value['fontSize'];
    final voiceEnabled = value['voiceEnabled'];
    final speechRate = value['speechRate'];
    final durationMinutes = value['durationMinutes'];
    final focusMode = value['focusMode'];
    if (value['version'] != 1 ||
        font == null ||
        spacing == null ||
        fontSize is! int ||
        fontSize < minFontSize ||
        fontSize > maxFontSize ||
        (fontSize - minFontSize) % fontSizeStep != 0 ||
        voiceEnabled is! bool ||
        speechRate is! num ||
        !speechRates.contains(speechRate.toDouble()) ||
        durationMinutes is! int ||
        !durations.contains(durationMinutes) ||
        focusMode is! bool) {
      return null;
    }
    return ReadingPreferences(
      font: font,
      fontSize: fontSize,
      spacing: spacing,
      voiceEnabled: voiceEnabled,
      speechRate: speechRate.toDouble(),
      durationMinutes: durationMinutes,
      focusMode: focusMode,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ReadingPreferences &&
        other.font == font &&
        other.fontSize == fontSize &&
        other.spacing == spacing &&
        other.voiceEnabled == voiceEnabled &&
        other.speechRate == speechRate &&
        other.durationMinutes == durationMinutes &&
        other.focusMode == focusMode;
  }

  @override
  int get hashCode => Object.hash(
    font,
    fontSize,
    spacing,
    voiceEnabled,
    speechRate,
    durationMinutes,
    focusMode,
  );
}
