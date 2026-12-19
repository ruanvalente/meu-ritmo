import 'package:file_picker/file_picker.dart';

/// Fora da web o seletor devolve o caminho e os bytes só são
/// lidos no readAsBytes, depois da conferência de tamanho.
WebOptions filePickerNoPreloadOptions() => const WebOptions();
