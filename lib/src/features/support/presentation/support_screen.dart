import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/support_layout.dart';
import '../../../core/design/typography.dart';

/// Tela Apoie (MR-10, DESIGN.md §4.9): deixar apoiar quem quer, sem
/// interromper quem não quer. Tela burra — os destinos chegam por
/// callback de quem monta a rota; sem destino definido pelo Ruan, o
/// botão fica inativo e a tela diz isso com honestidade, sem inventar
/// link, chave Pix ou canal. Nenhuma lógica de pagamento no app.
class SupportScreen extends StatelessWidget {
  const SupportScreen({
    this.onSupportWithPix,
    this.onSupportOnApoiaSe,
    super.key,
  });

  final VoidCallback? onSupportWithPix;
  final VoidCallback? onSupportOnApoiaSe;

  String? get _pendingNote {
    if (onSupportWithPix == null && onSupportOnApoiaSe == null) {
      return 'As formas de apoiar ainda estão sendo preparadas.';
    }
    if (onSupportWithPix == null || onSupportOnApoiaSe == null) {
      return 'Uma das formas de apoiar ainda está sendo preparada.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: const Text('Apoie'),
        backgroundColor: palette.bg,
        foregroundColor: palette.text,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ReaderLayout.contentMaxWidthFor(
                MediaQuery.sizeOf(context).width,
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.marginPhone,
                vertical: AppSpacing.betweenSections,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SupportVisual(),
                  const SizedBox(height: AppSpacing.betweenSections),
                  Semantics(
                    header: true,
                    child: Text(
                      'Apoie o projeto',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.screenTitle.copyWith(
                        color: palette.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.betweenCards),
                  Text(
                    'O Meu Ritmo é grátis. Se ele te ajuda, você pode '
                    'apoiar com qualquer valor, uma única vez. Sua '
                    'contribuição ajuda a manter o app grátis para '
                    'outras pessoas.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.interfaceBody.copyWith(
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.betweenCards),
                  Text(
                    'Apoiar é opcional. Nada muda no app se você não '
                    'apoiar.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.interfaceBody.copyWith(
                      color: palette.text,
                      fontWeight: AppTypography.emphasisWeight,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.betweenSections),
                  _SupportButton(
                    label: 'Apoiar com Pix',
                    primary: true,
                    onPressed: onSupportWithPix,
                  ),
                  const SizedBox(height: AppSpacing.betweenCards),
                  _SupportButton(
                    label: 'Apoiar no Apoia.se',
                    primary: false,
                    onPressed: onSupportOnApoiaSe,
                  ),
                  if (_pendingNote case final note?) ...[
                    const SizedBox(height: AppSpacing.betweenCards),
                    Text(
                      note,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.secondary.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SupportButton extends StatelessWidget {
  const _SupportButton({
    required this.label,
    required this.primary,
    required this.onPressed,
  });

  final String label;
  final bool primary;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: primary ? palette.primary : palette.surface2,
        foregroundColor: primary ? palette.primaryText : palette.text,
        disabledBackgroundColor: palette.surface2,
        disabledForegroundColor: palette.textMuted,
        elevation: 0,
        minimumSize: const Size.fromHeight(AppSpacing.primaryButtonMinHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
      child: Text(label, style: AppTextStyles.button, textAlign: .center),
    );
  }
}

/// Coração em traço sobre bolha clara (protótipo validado, DESIGN.md
/// §4.9): único destaque visual da tela, decorativo para leitor de tela.
class _SupportVisual extends StatelessWidget {
  const _SupportVisual();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SupportLayout.visualMaxWidth,
          ),
          child: SizedBox(
            height: SupportLayout.visualHeight,
            width: double.infinity,
            child: CustomPaint(
              painter: _HeartPainter(palette: AppPalette.of(context)),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter({required this.palette});

  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(Offset.zero & size, Paint()..color = palette.surface2);
    final heartWidth = size.width * 0.34;
    final heartHeight = size.height * 0.52;
    final left = (size.width - heartWidth) / 2;
    final top = (size.height - heartHeight) / 2;
    final heart = Path()
      ..moveTo(left + heartWidth / 2, top + heartHeight)
      ..cubicTo(
        left - heartWidth * 0.18,
        top + heartHeight * 0.55,
        left + heartWidth * 0.08,
        top - heartHeight * 0.08,
        left + heartWidth / 2,
        top + heartHeight * 0.28,
      )
      ..cubicTo(
        left + heartWidth * 0.92,
        top - heartHeight * 0.08,
        left + heartWidth * 1.18,
        top + heartHeight * 0.55,
        left + heartWidth / 2,
        top + heartHeight,
      )
      ..close();
    canvas.drawPath(heart, Paint()..color = palette.surface);
    canvas.drawPath(
      heart,
      Paint()
        ..color = palette.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = SupportLayout.heartStrokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_HeartPainter oldDelegate) =>
      oldDelegate.palette.surface2 != palette.surface2 ||
      oldDelegate.palette.surface != palette.surface ||
      oldDelegate.palette.primary != palette.primary;
}
