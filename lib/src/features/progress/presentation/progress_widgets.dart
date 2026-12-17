import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/colors.dart';
import '../../../core/design/library_layout.dart';
import '../../../core/design/mascot.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/progress_layout.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../library/domain/library_text.dart';
import '../../library/domain/reading_progress_format.dart';
import '../domain/progress_summary.dart';

class ProgressSectionTitle extends StatelessWidget {
  const ProgressSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: AppTextStyles.cardTitle.copyWith(
          color: AppPalette.of(context).text,
        ),
      ),
    );
  }
}

/// Cartões de resumo: um número por cartão, sempre com rótulo em
/// texto, sem meta e sem barra da semana (G-MR09-05).
class ProgressSummaryCards extends StatelessWidget {
  const ProgressSummaryCards({required this.summary, super.key});

  final ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final week = _SummaryCard(
      label: 'Esta semana',
      value: weekMinutesLabel(summary.weekReadSeconds),
      semanticLabel:
          'Esta semana: ${weekMinutesSemanticLabel(summary.weekReadSeconds)}',
    );
    final finished = _SummaryCard(
      label: 'Textos terminados',
      value: formatPtBrNumber(summary.finishedTexts),
      semanticLabel:
          'Textos terminados: ${formatPtBrNumber(summary.finishedTexts)}',
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            AppTextScale.isLarge(context) ||
            constraints.maxWidth < ProgressLayout.summaryStackBelowWidth;
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              week,
              const SizedBox(height: AppSpacing.betweenCards),
              finished,
            ],
          );
        }
        // IntrinsicHeight: mesma altura nos dois cartões mesmo
        // quando um rótulo quebra, dentro da coluna rolável.
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: week),
              const SizedBox(width: AppSpacing.betweenCards),
              Expanded(child: finished),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.semanticLabel,
  });

  final String label;
  final String value;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: _cardDecoration(palette),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.secondary.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.grid),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: ProgressLayout.summaryValueSize,
                  height:
                      ProgressLayout.summaryValueLineHeight /
                      ProgressLayout.summaryValueSize,
                  fontWeight: AppTypography.emphasisWeight,
                ).copyWith(color: palette.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card de leitura em andamento no padrão da Home (coruja preta
/// pequena sobre painel calmo). Não é botão nesta MR: sem chevron,
/// sem ripple, fora da ordem de foco como ação (RF-MR09-04).
class InProgressCard extends StatelessWidget {
  const InProgressCard({required this.text, super.key});

  final LibraryText text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final large = AppTextScale.isLarge(context);
    final content = _InProgressContent(text: text);
    return Semantics(
      label: '${text.titulo}. ${progressSemanticPhrase(text.progress)}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: _cardDecoration(palette),
          child: large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _OwlPanel(width: double.infinity),
                    const SizedBox(height: AppSpacing.betweenCards),
                    content,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _OwlPanel(width: ProgressLayout.owlPanelWidth),
                    const SizedBox(width: AppSpacing.betweenCards),
                    Expanded(child: content),
                  ],
                ),
        ),
      ),
    );
  }
}

class _InProgressContent extends StatelessWidget {
  const _InProgressContent({required this.text});

  final LibraryText text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.cardTitle.copyWith(color: palette.text),
        ),
        const SizedBox(height: AppSpacing.grid / 2),
        Text(
          progressPhrase(text.progress),
          style: AppTextStyles.secondary.copyWith(color: palette.textMuted),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        _TrechosBar(fraction: text.progress.fraction),
      ],
    );
  }
}

class _OwlPanel extends StatelessWidget {
  const _OwlPanel({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: ProgressLayout.owlPanelHeight,
      decoration: BoxDecoration(
        color: AppColors.presentation,
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
      child: const Center(
        child: Mascot(
          variant: MascotVariant.pretaCards,
          size: ProgressLayout.owlPanelHeight - AppSpacing.grid * 2,
        ),
      ),
    );
  }
}

/// Barra de trechos: a linha em texto acima é a fonte; a barra é
/// decorativa para o leitor de tela.
class _TrechosBar extends StatelessWidget {
  const _TrechosBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.timeBar),
      child: SizedBox(
        height: AppRadius.timeBarHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final exact = constraints.maxWidth * fraction.clamp(0, 1);
            final fill = fraction <= 0
                ? 0.0
                : math.min(
                    constraints.maxWidth,
                    math.max(LibraryLayout.progressBarMinFillWidth, exact),
                  );
            return Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: palette.surface2)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: fill,
                    height: AppRadius.timeBarHeight,
                    child: ColoredBox(color: palette.progressFill),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Contagens da compreensão desde sempre: mesma cor e tamanho para
/// todas, sem % de acerto e sem ícone de certo/errado.
class ComprehensionCountsCard extends StatelessWidget {
  const ComprehensionCountsCard({required this.summary, super.key});

  final ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final counts = summary.comprehension;
    final rows = [
      'Entendi: ${formatPtBrNumber(counts.understood)}',
      'Mais ou menos: ${formatPtBrNumber(counts.partlyUnderstood)}',
      'Não entendi: ${formatPtBrNumber(counts.notUnderstood)}',
      'Sem resposta: ${formatPtBrNumber(counts.unanswered)}',
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: _cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < rows.length; index++) ...[
            if (index > 0) const SizedBox(height: AppSpacing.grid),
            Text(
              rows[index],
              style: AppTextStyles.interfaceBody.copyWith(color: palette.text),
            ),
          ],
        ],
      ),
    );
  }
}

const List<String> _weekdayNames = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

const List<String> _weekdayInitials = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

/// Os 7 círculos da janela móvel: preenchido é dia com leitura,
/// vazio é neutro — sem vermelho, sem "falhou", sem sequência. O
/// leitor de tela ouve a lista em texto, nunca só a cor.
class ReadingDaysCard extends StatelessWidget {
  const ReadingDaysCard({required this.days, super.key});

  final List<ProgressDay> days;

  String get _semanticLabel {
    return days
        .map((day) {
          final name = _weekdayNames[day.date.weekday - 1];
          final prefix = day.isToday ? 'hoje, $name' : name;
          return '$prefix: ${day.read ? 'leu' : 'não leu'}';
        })
        .join('; ');
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: _semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: _cardDecoration(palette),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final diameter = math.min(
                ProgressLayout.dayCircleDiameter,
                constraints.maxWidth / days.length,
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final day in days)
                    Expanded(
                      child: _DayColumn(day: day, diameter: diameter),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({required this.day, required this.diameter});

  final ProgressDay day;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      children: [
        Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: day.read ? palette.primary : palette.surface,
            border: Border.all(
              color: day.read ? palette.primary : palette.textMuted,
              width: ProgressLayout.dayCircleBorderWidth,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.grid),
        Text(
          _weekdayInitials[day.date.weekday - 1],
          style: AppTextStyles.secondary.copyWith(color: palette.textMuted),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.textScalerOf(context)
                .scale(AppTypography.secondaryLineHeight),
          ),
          child: day.isToday
              ? Text(
                  'hoje',
                  style: AppTextStyles.secondary.copyWith(
                    color: palette.accent,
                    fontWeight: AppTypography.emphasisWeight,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

/// Skeleton estático dos cartões, sem pulsar.
class ProgressSkeleton extends StatelessWidget {
  const ProgressSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: 'Carregando seu progresso',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < 2; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.betweenCards),
              Container(
                height: ProgressLayout.skeletonCardHeight,
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration(AppPalette palette) {
  return BoxDecoration(
    color: palette.surface,
    borderRadius: BorderRadius.circular(AppRadius.card),
    border: Border.all(color: palette.border, width: restingBorderWidth),
  );
}
