import '../../comprehension/domain/comprehension_record.dart';
import '../../focus/domain/session_record.dart';
import '../../library/domain/library_snapshot.dart';
import '../../library/domain/library_text.dart';
import '../../library/domain/reading_progress.dart';
import '../../library/domain/reading_progress_format.dart';

/// Um dia da janela móvel de 7 dias (RF-MR09-01/06): preenchido só
/// quando houve sessão iniciada naquele dia local com leitura.
class ProgressDay {
  const ProgressDay({
    required this.date,
    required this.read,
    required this.isToday,
  });

  /// Data local (ano/mês/dia), do mais antigo para hoje.
  final DateTime date;
  final bool read;
  final bool isToday;

  @override
  bool operator ==(Object other) {
    return other is ProgressDay &&
        other.date == date &&
        other.read == read &&
        other.isToday == isToday;
  }

  @override
  int get hashCode => Object.hash(date, read, isToday);
}

/// Números do relatório partilhável, sem nome, título nem conteúdo
/// por construção: é só isto que o texto do relatório recebe
/// (RF-MR09-09, minimização US-04/C-04).
class ReportFigures {
  const ReportFigures({
    required this.weekReadSeconds,
    required this.finishedTexts,
    required this.daysReadInWeek,
    required this.comprehension,
  });

  final int weekReadSeconds;
  final int finishedTexts;
  final int daysReadInWeek;
  final ComprehensionAnswerCounts comprehension;

  bool get hasComprehension => comprehensionTotal(comprehension) > 0;
}

int comprehensionTotal(ComprehensionAnswerCounts counts) {
  return counts.understood +
      counts.partlyUnderstood +
      counts.notUnderstood +
      counts.unanswered;
}

/// Frase visual dos minutos da semana (RF-MR09-02): piso da soma,
/// nunca arredondado para cima; ler um pouco nunca aparece como
/// zero.
String weekMinutesLabel(int weekReadSeconds) {
  if (weekReadSeconds > 0 && weekReadSeconds < 60) {
    return 'menos de 1 min';
  }
  return '${formatPtBrNumber(weekReadSeconds ~/ 60)} min';
}

/// A mesma informação em frase completa para leitor de tela.
String weekMinutesSemanticLabel(int weekReadSeconds) {
  if (weekReadSeconds > 0 && weekReadSeconds < 60) {
    return 'menos de 1 minuto lido';
  }
  final minutes = weekReadSeconds ~/ 60;
  if (minutes == 0) return 'nenhum minuto lido';
  if (minutes == 1) return '1 minuto lido';
  return '${formatPtBrNumber(minutes)} minutos lidos';
}

/// Modelo de exibição do Progresso/Relatório (MR-09), já agregado:
/// a tela só desenha, nenhuma regra mora nela.
class ProgressSummary {
  const ProgressSummary({
    required this.hasSessions,
    required this.figures,
    required this.inProgress,
    required this.days,
  });

  /// Sem nenhuma sessão registrada, a tela mostra o estado vazio
  /// calmo no lugar dos cartões (RF-MR09-07).
  final bool hasSessions;
  final ReportFigures figures;

  /// Textos em andamento por recência da última leitura, sem
  /// ranking e sem agregado semanal de trechos (RF-MR09-04).
  final List<LibraryText> inProgress;

  /// Os 7 dias da janela móvel, do mais antigo para hoje.
  final List<ProgressDay> days;

  int get weekReadSeconds => figures.weekReadSeconds;
  int get finishedTexts => figures.finishedTexts;
  ComprehensionAnswerCounts get comprehension => figures.comprehension;
  bool get hasComprehension => figures.hasComprehension;
}

/// Agregação pura do Progresso (D-MR09-02): [now] injetado, janela
/// móvel dos últimos 7 dias corridos incluindo hoje, calculada por
/// datas locais (ano/mês/dia) — virada de fuso não desloca o dia e
/// segunda-feira não zera a semana. A sessão conta no dia local em
/// que começou, mesmo cruzando a meia-noite (RF-MR09-02).
ProgressSummary summarizeProgress({
  required List<SessionRecord> sessions,
  required List<ComprehensionRecord> answers,
  required LibrarySnapshot library,
  required DateTime now,
}) {
  final today = _localDate(now);
  final windowStart = DateTime(today.year, today.month, today.day - 6);
  final readDays = <DateTime>{};
  var weekReadSeconds = 0;
  for (final session in sessions) {
    final day = _localDate(session.startedAt);
    if (day.isBefore(windowStart) || day.isAfter(today)) continue;
    weekReadSeconds += session.readSeconds;
    if (session.readSeconds > 0) readDays.add(day);
  }
  final days = [
    for (var offset = 0; offset < 7; offset++)
      _progressDay(windowStart, offset, today, readDays),
  ];
  final texts = _distinctTexts(library);
  return ProgressSummary(
    hasSessions: sessions.isNotEmpty,
    figures: ReportFigures(
      weekReadSeconds: weekReadSeconds,
      finishedTexts: texts.where((text) => text.progress.isFinished).length,
      daysReadInWeek: days.where((day) => day.read).length,
      comprehension: countComprehensionAnswers(answers),
    ),
    inProgress: _inProgressByRecency(texts),
    days: days,
  );
}

ProgressDay _progressDay(
  DateTime windowStart,
  int offset,
  DateTime today,
  Set<DateTime> readDays,
) {
  final date = DateTime(
    windowStart.year,
    windowStart.month,
    windowStart.day + offset,
  );
  return ProgressDay(
    date: date,
    read: readDays.contains(date),
    isToday: date == today,
  );
}

DateTime _localDate(DateTime instant) {
  final local = instant.toLocal();
  return DateTime(local.year, local.month, local.day);
}

List<LibraryText> _distinctTexts(LibrarySnapshot library) {
  final byId = <String, LibraryText>{};
  for (final text in [...library.myTexts, ...library.readyTexts]) {
    byId.putIfAbsent(text.id, () => text);
  }
  return byId.values.toList();
}

List<LibraryText> _inProgressByRecency(List<LibraryText> texts) {
  final inProgress = [
    for (final text in texts)
      if (text.progress.state == ReadingProgressState.inProgress) text,
  ];
  inProgress.sort(_byRecency);
  return inProgress;
}

int _byRecency(LibraryText a, LibraryText b) {
  final aRead = a.lastReadAt;
  final bRead = b.lastReadAt;
  if (aRead != null && bRead != null) {
    final byDate = bRead.compareTo(aRead);
    if (byDate != 0) return byDate;
  } else if (aRead != null) {
    return -1;
  } else if (bRead != null) {
    return 1;
  }
  return a.id.compareTo(b.id);
}
