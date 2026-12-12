import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _storageChannel = MethodChannel('com.ruanvalente.meuRitmo/local_storage');

Future<void> excludeDatabaseFromBackup() async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await _storageChannel.invokeMethod<void>(
      'excludeDatabaseDirectoryFromBackup',
    );
  }
}

/// No iOS, as preferências (flag do Onboarding e nome da saudação) vivem
/// em Library/Preferences e entrariam no backup da conta do dono do
/// aparelho; marcar o diretório mantém "só neste aparelho" literal
/// (A-NS-01). No Android a exclusão é declarativa no manifesto e nas
/// regras de extração de dados, sem chamada de plataforma.
Future<void> excludePreferencesFromBackup() async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await _storageChannel.invokeMethod<void>(
      'excludePreferencesDirectoryFromBackup',
    );
  }
}
