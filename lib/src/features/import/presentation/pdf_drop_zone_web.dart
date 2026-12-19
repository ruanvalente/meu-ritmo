import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/design/import_layout.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/radius.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/typography.dart';
import '../domain/import_files.dart';

/// Arrastar e soltar um PDF na janela do navegador (issue #70),
/// com eventos DOM atrás deste adaptador — sem pacote extra. É um
/// bônus de desktop: o seletor continua sendo o caminho completo,
/// inclusive por teclado.
class PdfDropZone extends StatefulWidget {
  const PdfDropZone({
    required this.enabled,
    required this.onPdfBytes,
    required this.onPdfTooLarge,
    required this.child,
    super.key,
  });

  final bool enabled;
  final void Function(Uint8List bytes) onPdfBytes;

  /// Arquivo acima do limite, recusado pelo tamanho antes de ler
  /// qualquer byte: a tela mostra a mesma mensagem calma do
  /// seletor.
  final void Function() onPdfTooLarge;
  final Widget child;

  @override
  State<PdfDropZone> createState() => _PdfDropZoneState();
}

class _PdfDropZoneState extends State<PdfDropZone> {
  final Map<String, JSFunction> _listeners = {};
  var _dragDepth = 0;
  var _dragging = false;

  JSObject get _window => globalContext.getProperty<JSObject>('window'.toJS);

  @override
  void initState() {
    super.initState();
    _listen('dragenter', _onDragEnter);
    _listen('dragover', _onDragOver);
    _listen('dragleave', _onDragLeave);
    _listen('drop', _onDrop);
  }

  @override
  void dispose() {
    for (final entry in _listeners.entries) {
      _window.callMethod<JSAny?>(
        'removeEventListener'.toJS,
        entry.key.toJS,
        entry.value,
      );
    }
    _listeners.clear();
    super.dispose();
  }

  void _listen(String type, void Function(JSObject event) handler) {
    final callback = handler.toJS;
    _listeners[type] = callback;
    _window.callMethod<JSAny?>('addEventListener'.toJS, type.toJS, callback);
  }

  bool _carriesFiles(JSObject event) {
    final transfer = event.getProperty<JSObject?>('dataTransfer'.toJS);
    final types = transfer?.getProperty<JSArray<JSString>?>('types'.toJS);
    if (types == null) return false;
    return types.toDart.any((type) => type.toDart == 'Files');
  }

  void _prevent(JSObject event) {
    event.callMethod<JSAny?>('preventDefault'.toJS);
  }

  void _onDragEnter(JSObject event) {
    if (!_carriesFiles(event)) return;
    _prevent(event);
    _dragDepth++;
    _setDragging(true);
  }

  void _onDragOver(JSObject event) {
    if (!_carriesFiles(event)) return;
    _prevent(event);
    _setDragging(true);
  }

  void _onDragLeave(JSObject event) {
    if (!_carriesFiles(event)) return;
    _dragDepth--;
    if (_dragDepth <= 0) {
      _dragDepth = 0;
      _setDragging(false);
    }
  }

  Future<void> _onDrop(JSObject event) async {
    if (!_carriesFiles(event)) return;
    _prevent(event);
    _dragDepth = 0;
    _setDragging(false);
    if (!widget.enabled) return;
    final transfer = event.getProperty<JSObject?>('dataTransfer'.toJS);
    final files = transfer?.getProperty<JSObject?>('files'.toJS);
    final length = files?.getProperty<JSNumber?>('length'.toJS)?.toDartInt;
    if (files == null || length == null || length == 0) return;
    final file = files.callMethod<JSObject?>('item'.toJS, 0.toJS);
    if (file == null) return;
    // Tamanho conferido antes de ler qualquer byte do arquivo.
    final size = file.getProperty<JSNumber?>('size'.toJS)?.toDartInt;
    if (size != null && size > maxPdfBytes) {
      if (mounted && widget.enabled) widget.onPdfTooLarge();
      return;
    }
    final buffer = file.callMethod<JSPromise<JSArrayBuffer>?>(
      'arrayBuffer'.toJS,
    );
    if (buffer == null) return;
    final bytes = (await buffer.toDart).toDart.asUint8List();
    if (mounted && widget.enabled) widget.onPdfBytes(bytes);
  }

  void _setDragging(bool value) {
    final next = value && widget.enabled;
    if (_dragging == next || !mounted) return;
    setState(() => _dragging = next);
  }

  @override
  Widget build(BuildContext context) {
    if (!_dragging) return widget.child;
    final palette = AppPalette.of(context);
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              margin: const EdgeInsets.all(AppSpacing.grid),
              decoration: BoxDecoration(
                color: palette.surface2.withValues(
                  alpha: ImportLayout.dropOverlayAlpha,
                ),
                border: Border.all(
                  color: palette.accent,
                  width: ImportLayout.dropOverlayBorderWidth,
                ),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Center(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    'Solte para importar',
                    style: AppTextStyles.cardTitle.copyWith(
                      color: palette.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
