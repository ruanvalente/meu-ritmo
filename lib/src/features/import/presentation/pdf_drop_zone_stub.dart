import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Fora da web não há arrastar e soltar: o seletor é o caminho.
class PdfDropZone extends StatelessWidget {
  const PdfDropZone({
    required this.enabled,
    required this.onPdfBytes,
    required this.onPdfTooLarge,
    required this.child,
    super.key,
  });

  final bool enabled;
  final void Function(Uint8List bytes) onPdfBytes;
  final void Function() onPdfTooLarge;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
