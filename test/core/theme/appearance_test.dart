import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meu_ritmo/src/core/theme/appearance_preference.dart';
import 'package:meu_ritmo/src/core/theme/appearance_store.dart';
import 'package:meu_ritmo/src/core/theme/appearance_view_model.dart';
import 'package:meu_ritmo/src/core/theme/shared_preferences_appearance_store.dart';

class _FakeAppearanceStore implements AppearanceStore {
  AppearancePreference stored = AppearancePreference.system;
  bool failSave = false;
  int saves = 0;

  @override
  Future<AppearancePreference> read() async => stored;

  @override
  Future<void> save(AppearancePreference preference) async {
    saves++;
    if (failSave) {
      throw const AppearanceStorageException('recusado');
    }
    stored = preference;
  }
}

void main() {
  group('AppearancePreference (#69)', () {
    test('Sistema é o padrão e cada escolha mapeia o ThemeMode', () {
      expect(
        AppearancePreference.fromStoredValue(null),
        AppearancePreference.system,
      );
      expect(AppearancePreference.system.themeMode, ThemeMode.system);
      expect(AppearancePreference.light.themeMode, ThemeMode.light);
      expect(AppearancePreference.dark.themeMode, ThemeMode.dark);
      expect(
        AppearancePreference.values.map((preference) => preference.label),
        ['Sistema', 'Claro', 'Escuro'],
      );
    });

    test('valor gravado desconhecido ou corrompido conta como Sistema', () {
      for (final value in ['sepia', '', 42, true]) {
        expect(
          AppearancePreference.fromStoredValue(value),
          AppearancePreference.system,
        );
      }
      for (final preference in AppearancePreference.values) {
        expect(
          AppearancePreference.fromStoredValue(preference.storedValue),
          preference,
        );
      }
    });
  });

  group('SharedPreferencesAppearanceStore (#69)', () {
    test('primeira visita lê Sistema; Claro/Escuro persistem', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesAppearanceStore();

      expect(await store.read(), AppearancePreference.system);

      await store.save(AppearancePreference.dark);
      expect(await store.read(), AppearancePreference.dark);

      await store.save(AppearancePreference.light);
      expect(await store.read(), AppearancePreference.light);

      await store.save(AppearancePreference.system);
      expect(await store.read(), AppearancePreference.system);
    });

    test('valor corrompido guardado conta como Sistema', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesAppearanceStore.storageKey: 42,
      });
      const store = SharedPreferencesAppearanceStore();

      expect(await store.read(), AppearancePreference.system);
    });
  });

  group('AppearanceViewModel (#69)', () {
    test('seleção aplica já, persiste e sincroniza a casca', () async {
      final store = _FakeAppearanceStore();
      final synced = <AppearancePreference>[];
      final viewModel = AppearanceViewModel(store, syncShell: synced.add);
      addTearDown(viewModel.dispose);

      expect(viewModel.preference, AppearancePreference.system);
      expect(synced, [AppearancePreference.system]);

      await viewModel.select(AppearancePreference.dark);

      expect(viewModel.preference, AppearancePreference.dark);
      expect(store.stored, AppearancePreference.dark);
      expect(viewModel.errorMessage, isNull);
      expect(synced, [AppearancePreference.system, AppearancePreference.dark]);
    });

    test('selecionar a escolha atual não grava de novo', () async {
      final store = _FakeAppearanceStore();
      final viewModel = AppearanceViewModel(store, syncShell: (_) {});
      addTearDown(viewModel.dispose);

      await viewModel.select(AppearancePreference.system);

      expect(store.saves, 0);
    });

    test('toque rápido em outra opção: vale a última escolha', () async {
      final gate = Completer<void>();
      final store = _SlowAppearanceStore(gate.future);
      final viewModel = AppearanceViewModel(store, syncShell: (_) {});
      addTearDown(viewModel.dispose);

      final first = viewModel.select(AppearancePreference.dark);
      await viewModel.select(AppearancePreference.light);
      gate.complete();
      await first;

      expect(viewModel.preference, AppearancePreference.light);
      expect(store.stored, AppearancePreference.light);
    });

    test('voltar à opção em gravação cancela a intermediária: '
        'vale o último toque', () async {
      final gate = Completer<void>();
      final store = _SlowAppearanceStore(gate.future);
      final viewModel = AppearanceViewModel(store, syncShell: (_) {});
      addTearDown(viewModel.dispose);

      final first = viewModel.select(AppearancePreference.dark);
      await viewModel.select(AppearancePreference.light);
      await viewModel.select(AppearancePreference.dark);
      gate.complete();
      await first;

      expect(viewModel.preference, AppearancePreference.dark);
      expect(store.stored, AppearancePreference.dark);
    });

    test('falha ao guardar reverte e diz com calma, sem fingir', () async {
      final store = _FakeAppearanceStore()..failSave = true;
      final synced = <AppearancePreference>[];
      final viewModel = AppearanceViewModel(
        store,
        initial: AppearancePreference.light,
        syncShell: synced.add,
      );
      addTearDown(viewModel.dispose);

      await viewModel.select(AppearancePreference.dark);

      expect(viewModel.preference, AppearancePreference.light);
      expect(store.stored, AppearancePreference.system);
      expect(viewModel.errorMessage, contains('Não consegui guardar'));
      expect(synced, [
        AppearancePreference.light,
        AppearancePreference.dark,
        AppearancePreference.light,
      ]);
    });
  });
}

class _SlowAppearanceStore implements AppearanceStore {
  _SlowAppearanceStore(this._gate);

  final Future<void> _gate;
  AppearancePreference stored = AppearancePreference.system;

  @override
  Future<AppearancePreference> read() async => stored;

  @override
  Future<void> save(AppearancePreference preference) async {
    await _gate;
    stored = preference;
  }
}
