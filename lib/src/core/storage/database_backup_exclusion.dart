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
