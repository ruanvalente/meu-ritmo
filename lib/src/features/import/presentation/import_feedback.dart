import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/colors.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/typography.dart';
import '../domain/import_files.dart';

class ImportAction extends StatelessWidget {
  const ImportAction(this.label, this.onPressed, {super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: secondaryPillStyle(Theme.of(context)),
    clipBehavior: Clip.none,
    onPressed: onPressed,
    child: Text(label, style: AppTextStyles.button, textAlign: .center),
  );
}

class ImportFeedback extends StatelessWidget {
  const ImportFeedback({
    required this.message,
    this.actions = const [],
    super.key,
  });

  static const pdfCaution =
      'Em PDFs com duas colunas, o texto pode aparecer fora de ordem.';

  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: dark ? AppColorsDark.errorBg : AppColors.errorBg,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              message,
              style: AppTextStyles.interfaceBody.copyWith(
                color: dark ? AppColorsDark.errorText : AppColors.errorText,
              ),
            ),
            for (final action in actions) ...[
              const SizedBox(height: AppSpacing.betweenCards),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

String importErrorMessage(
  ImportFileIssue issue, {
  bool isWeb = false,
}) => switch (issue) {
  ImportFileIssue.unsupportedPdf => 'Escolha um arquivo PDF para continuar.',
  ImportFileIssue.unsupportedPhoto => 'Use uma foto em formato JPEG ou PNG.',
  ImportFileIssue.fileTooLarge =>
    'O arquivo é grande demais. Tente um arquivo menor ou cole o texto.',
  ImportFileIssue.textTooLong =>
    'O texto é longo demais. Tente importar um trecho por vez.',
  ImportFileIssue.pdfUnreadable =>
    'Não consegui abrir esse PDF. Você pode tentar outro na Biblioteca.',
  ImportFileIssue.pdfWithoutText =>
    isWeb
        ? 'Não encontrei texto nesse PDF. Você pode colar o texto ou '
              'tentar outro PDF.'
        : 'Não encontrei texto nesse PDF. Fotografe a página ou cole o texto.',
  ImportFileIssue.photoUnreadable => 'Não consegui ler essa foto. Tente com mais luz, com a página reta, ou cole o texto.',
  ImportFileIssue.cameraUnavailable =>
    'Não consegui abrir a câmera. Verifique a permissão ou cole o texto.',
  ImportFileIssue.pdfUnavailable =>
    'Não consegui selecionar um PDF. Tente de novo ou cole o texto.',
  ImportFileIssue.fileImportUnavailable => 'Isso ainda não funciona no navegador. Você pode colar o texto ou escolher um texto pronto.',
  ImportFileIssue.photoUnavailableOnWeb =>
    'Foto da página por enquanto só no aplicativo do celular. '
        'Aqui você pode abrir um PDF ou colar o texto.',
};
