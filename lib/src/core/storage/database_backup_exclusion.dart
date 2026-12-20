import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _storageChannel = MethodChannel('com.ruanvalente.meuRitmo/local_storage');

/// Só o iOS nativo exclui do backup pelo canal de plataforma. Na
/// web, o Safari também se apresenta como iOS, mas o canal não
/// existe: chamar seria fail-closed e apagaria o nome a cada
/// abertura (#65).
bool shouldExcludeFromBackup({
  required bool isWeb,
  required TargetPlatform platform,
}) => !isWeb && platform == TargetPlatform.iOS;

bool get _shouldExclude =>
    shouldExcludeFromBackup(isWeb: kIsWeb, platform: defaultTargetPlatform);

Future<void> excludeDatabaseFromBackup() async {
  if (_shouldExclude) {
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
  if (_shouldExclude) {
    await _storageChannel.invokeMethod<void>(
      'excludePreferencesDirectoryFromBackup',
    );
  }
}
