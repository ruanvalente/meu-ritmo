import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/storage/database_backup_exclusion.dart';

void main() {
  test('só iOS nativo exclui do backup; web nunca chama o canal', () {
    expect(
      shouldExcludeFromBackup(isWeb: false, platform: TargetPlatform.iOS),
      isTrue,
    );
    expect(
      shouldExcludeFromBackup(isWeb: true, platform: TargetPlatform.iOS),
      isFalse,
    );
    expect(
      shouldExcludeFromBackup(isWeb: false, platform: TargetPlatform.android),
      isFalse,
    );
    expect(
      shouldExcludeFromBackup(isWeb: true, platform: TargetPlatform.android),
      isFalse,
    );
    expect(
      shouldExcludeFromBackup(isWeb: false, platform: TargetPlatform.macOS),
      isFalse,
    );
  });
}
