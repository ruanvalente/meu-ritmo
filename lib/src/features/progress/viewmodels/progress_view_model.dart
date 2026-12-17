import 'package:flutter/foundation.dart';

import '../../../core/greeting/greeting_name_view_model.dart';
import '../../../core/platform/report_sharer.dart';
import '../../comprehension/domain/comprehension_repository.dart';
import '../../focus/domain/session_repository.dart';
import '../../library/domain/text_repository.dart';
import '../../settings/domain/reading_preferences_store.dart';
import '../domain/progress_data_eraser.dart';
import '../domain/progress_summary.dart';
import '../domain/report_text.dart';

enum ProgressStatus { loading, ready, error }

/// Estado do Progresso/Relatório (MR-09). Sem `BuildContext`, sem
/// rota; falha de leitura vira estado de erro com "Tentar de novo",
/// nunca exceção para a View. Nome e apagar continuam acessíveis
/// no erro: quem coordena é este ViewModel, não a agregação.
class ProgressViewModel extends ChangeNotifier {
  ProgressViewModel({
    required this._textRepository,
    required this._sessionRepository,
    required this._comprehensionRepository,
    required this._dataEraser,
    required this._reportSharer,
    required this._greetingNameViewModel,
    required this._preferencesStore,
    this._clock = DateTime.now,
  });

  final TextRepository _textRepository;
  final SessionRepository _sessionRepository;
  final ComprehensionRepository _comprehensionRepository;
  final ProgressDataEraser _dataEraser;
  final ReportSharer _reportSharer;
  final GreetingNameViewModel _greetingNameViewModel;
  final ReadingPreferencesStore _preferencesStore;
  final DateTime Function() _clock;

  ProgressStatus _status = ProgressStatus.loading;
  ProgressSummary? _summary;
  String? _notice;
  bool _sharing = false;
  bool _erasing = false;
  bool _disposed = false;
  int _loadGeneration = 0;

  ProgressStatus get status => _status;
  ProgressSummary? get summary => _summary;

  /// Frase calma da última ação (partilha/apagar), em região viva.
  String? get notice => _notice;
  bool get sharing => _sharing;
  bool get erasing => _erasing;
  String? get greetingName => _greetingNameViewModel.name;

  Future<void> load() async {
    final generation = ++_loadGeneration;
    _status = ProgressStatus.loading;
    _notify();
    try {
      final summary = await _summarize();
      if (generation != _loadGeneration) return;
      _summary = summary;
      _status = ProgressStatus.ready;
    } on Exception {
      if (generation != _loadGeneration) return;
      _summary = null;
      _status = ProgressStatus.error;
    }
    _notify();
  }

  Future<ProgressSummary> _summarize() async {
    // Sequencial de propósito: mesma conexão local, e o erro chega
    // como Exception tratável (o `.wait` de records lançaria
    // ParallelWaitError, fora da fronteira de recuperação).
    final library = await _textRepository.loadLibrary();
    final sessions = await _sessionRepository.loadSessions();
    final answers = await _comprehensionRepository.loadAnswers();
    return summarizeProgress(
      sessions: sessions,
      answers: answers,
      library: library,
      now: _clock(),
    );
  }

  /// Só por toque explícito; cancelar é silêncio e falhar é a
  /// frase do DESIGN.md §4.8.
  Future<void> shareReport() async {
    final summary = _summary;
    if (summary == null || !summary.hasSessions || _sharing) return;
    _sharing = true;
    _notify();
    final outcome = await _share(buildReportText(summary.figures));
    _sharing = false;
    _notice = outcome == ShareOutcome.failed
        ? 'Não consegui abrir o compartilhamento. Tente de novo.'
        : null;
    _notify();
  }

  Future<ShareOutcome> _share(String text) async {
    try {
      return await _reportSharer.shareText(text);
    } on Exception {
      return ShareOutcome.failed;
    }
  }

  Future<bool> updateName(String rawName) =>
      _greetingNameViewModel.updateName(rawName);

  Future<bool> clearName() => _greetingNameViewModel.clearName();

  /// Apaga tudo o aprovado no gate G-MR09-04, nesta ordem: banco
  /// (transação), nome e preferências de leitura. O Onboarding não
  /// reaparece: a flag dele não é tocada. Se uma etapa posterior
  /// falhar, a frase diz que não apagou tudo e tentar de novo é
  /// idempotente — nunca sucesso fingido (D-MR09-06).
  Future<bool> eraseAll() async {
    if (_erasing) return false;
    _loadGeneration++;
    _erasing = true;
    _notice = null;
    _notify();
    final erased = await _eraseSteps();
    _erasing = false;
    if (erased) {
      await _reloadAfterErase();
      _notice = 'Seus dados foram apagados deste aparelho.';
    } else {
      await _reloadQuietly();
      _notice = 'Não consegui apagar tudo. Tente de novo.';
    }
    _notify();
    return erased;
  }

  Future<bool> _eraseSteps() async {
    try {
      await _dataEraser.eraseProgressData();
      if (!await _greetingNameViewModel.clearName()) return false;
      await _preferencesStore.clear();
      return true;
    } on Exception {
      return false;
    }
  }

  /// Depois de apagar, a tela mostra o estado vazio com os prontos
  /// resetados. Se a releitura falhar, o erro aparece com "Tentar
  /// de novo" — os dados já saíram e a frase de sucesso fica.
  Future<void> _reloadAfterErase() async {
    try {
      _summary = await _summarize();
      _status = ProgressStatus.ready;
    } on Exception {
      _summary = null;
      _status = ProgressStatus.error;
    }
  }

  /// Falha no meio do apagar: relê para a tela mostrar o que
  /// realmente restou, sem prender a pessoa se a leitura falhar.
  Future<void> _reloadQuietly() async {
    try {
      _summary = await _summarize();
      _status = ProgressStatus.ready;
    } on Exception {
      // Mantém o estado anterior; a frase de falha já diz o resto.
    }
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
