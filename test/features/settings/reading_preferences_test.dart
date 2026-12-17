import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meu_ritmo/src/features/settings/data/shared_preferences_reading_preferences_store.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

void main() {
  group('ReadingPreferences', () {
    test('padrões D-10', () {
      const preferences = ReadingPreferences();
      expect(preferences.durationMinutes, 10);
      expect(preferences.font, ReadingFont.standard);
      expect(preferences.fontSize, 18);
      expect(preferences.spacing, ReadingSpacing.normal);
      expect(preferences.voiceEnabled, isTrue);
      expect(preferences.speechRate, 1.0);
      expect(preferences.focusMode, isFalse);
    });

    test('round-trip JSON', () {
      const preferences = ReadingPreferences(
        font: ReadingFont.dyslexia,
        fontSize: 22,
        spacing: ReadingSpacing.wide,
        voiceEnabled: false,
        speechRate: 1.25,
        durationMinutes: 15,
        focusMode: true,
      );
      expect(ReadingPreferences.fromJson(preferences.toJson()), preferences);
    });

    test('valor fora das opções invalida o conjunto', () {
      final valid = const ReadingPreferences().toJson();
      for (final broken in [
        {...valid, 'speechRate': 2.0},
        {...valid, 'fontSize': 17},
        {...valid, 'fontSize': 26},
        {...valid, 'font': 'outra'},
        {...valid, 'durationMinutes': 7},
        {...valid, 'voiceEnabled': 'sim'},
        {...valid, 'focusMode': 'sim'},
        {...valid, 'focusMode': 1},
        {...valid, 'focusMode': null},
        {...valid}..remove('focusMode'),
        {...valid, 'version': 2},
        'não é mapa',
        null,
      ]) {
        expect(ReadingPreferences.fromJson(broken), isNull);
      }
    });
  });

  group('SharedPreferencesReadingPreferencesStore', () {
    test('sem nada guardado devolve null', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: _noBackupExclusion,
      );
      expect(await store.read(), isNull);
    });

    test('salva e lê de volta', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: _noBackupExclusion,
      );
      const preferences = ReadingPreferences(fontSize: 20, speechRate: 0.75);
      await store.save(preferences);
      expect(await store.read(), preferences);
    });

    test('falha ao excluir do backup não grava os ajustes', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: () async => throw Exception('backup'),
      );
      await expectLater(
        store.save(const ReadingPreferences(fontSize: 20)),
        throwsA(isA<Exception>()),
      );
      expect(await store.read(), isNull);
    });

    test('JSON corrompido conta como sem preferência', () async {
      SharedPreferences.setMockInitialValues({
        'reading_preferences_v1': '{quebrado',
      });
      const store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: _noBackupExclusion,
      );
      expect(await store.read(), isNull);
    });

    test('focusMode inválido conta como sem preferência', () async {
      SharedPreferences.setMockInitialValues({
        'reading_preferences_v1':
            '{"version":1,"font":"standard","fontSize":18,'
            '"spacing":"normal","voiceEnabled":true,"speechRate":1.0,'
            '"durationMinutes":10,"focusMode":"sim"}',
      });
      const store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: _noBackupExclusion,
      );
      expect(await store.read(), isNull);
    });

    test('clear apaga os ajustes e é idempotente', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: _noBackupExclusion,
      );
      await store.save(const ReadingPreferences(fontSize: 20));
      await store.clear();
      expect(await store.read(), isNull);
      await store.clear();
      expect(await store.read(), isNull);
    });

    test('tipo errado conta como sem preferência', () async {
      SharedPreferences.setMockInitialValues({'reading_preferences_v1': 42});
      const store = SharedPreferencesReadingPreferencesStore(
        excludeFromBackup: _noBackupExclusion,
      );
      expect(await store.read(), isNull);
    });
  });
}

Future<void> _noBackupExclusion() async {}
