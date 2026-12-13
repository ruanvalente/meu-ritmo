import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_reader.dart';

ConfigureReadingViewModel _viewModel({
  FakeReadingTextRepository? reader,
  FakeReadingPreferencesStore? store,
  FakeSpeechEngine? speech,
}) {
  return ConfigureReadingViewModel(
    textId: 'texto',
    readerRepository: reader ?? FakeReadingTextRepository(),
    preferencesStore: store ?? FakeReadingPreferencesStore(),
    speechEngine: speech ?? FakeSpeechEngine(),
  );
}

void main() {
  group('ConfigureReadingViewModel', () {
    test('abre nos padrões, sem link de ajustes salvos', () async {
      final viewModel = _viewModel();
      await viewModel.load();
      expect(viewModel.status, ConfigureStatus.ready);
      expect(viewModel.preferences, const ReadingPreferences());
      expect(viewModel.hasSavedPreferences, isFalse);
      expect(viewModel.voiceAvailable, isTrue);
    });

    test('texto indisponível vira estado calmo', () async {
      final viewModel = _viewModel(
        reader: FakeReadingTextRepository(fail: true),
      );
      await viewModel.load();
      expect(viewModel.status, ConfigureStatus.unavailable);
      expect(await viewModel.start(), isNull);
    });

    test(
      'sem voz: inerte, mas a escolha da pessoa é preservada (F2)',
      () async {
        final store = FakeReadingPreferencesStore(
          saved: const ReadingPreferences(voiceEnabled: true),
        );
        final viewModel = _viewModel(
          store: store,
          speech: FakeSpeechEngine(available: false),
        );
        await viewModel.load();
        expect(viewModel.voiceAvailable, isFalse);
        // Disponibilidade não é escolha: o padrão "voz ligada" não vira
        // "desligada" só porque este aparelho não tem voz.
        expect(viewModel.preferences.voiceEnabled, isTrue);
        viewModel.setVoiceEnabled(false);
        expect(viewModel.preferences.voiceEnabled, isTrue);
        viewModel.applySavedPreferences();
        expect(viewModel.preferences.voiceEnabled, isTrue);
        final opening = await viewModel.start();
        expect(opening, isNotNull);
        expect(opening!.autoSpeak, isFalse);
        expect(store.saved?.voiceEnabled, isTrue);
      },
    );

    test('A-/A+ percorrem 16-24 de 2 em 2 e param nos limites', () async {
      final viewModel = _viewModel();
      await viewModel.load();
      viewModel.decreaseFontSize();
      expect(viewModel.preferences.fontSize, 16);
      viewModel.decreaseFontSize();
      expect(viewModel.preferences.fontSize, 16);
      for (var i = 0; i < 6; i++) {
        viewModel.increaseFontSize();
      }
      expect(viewModel.preferences.fontSize, 24);
    });

    test('ajustes de sempre aplicam tudo de uma vez', () async {
      const saved = ReadingPreferences(
        font: ReadingFont.dyslexia,
        fontSize: 22,
        spacing: ReadingSpacing.wide,
        voiceEnabled: false,
        speechRate: 1.5,
        durationMinutes: 5,
        focusMode: true,
      );
      final viewModel = _viewModel(
        store: FakeReadingPreferencesStore(saved: saved),
      );
      await viewModel.load();
      expect(viewModel.hasSavedPreferences, isTrue);
      expect(viewModel.preferences, const ReadingPreferences());
      viewModel.applySavedPreferences();
      expect(viewModel.preferences, saved);
    });

    test('começar salva os ajustes e entrega a abertura', () async {
      final store = FakeReadingPreferencesStore();
      final viewModel = _viewModel(store: store);
      await viewModel.load();
      viewModel.selectFont(ReadingFont.dyslexia);
      viewModel.selectSpeechRate(1.25);
      final opening = await viewModel.start();
      expect(store.saved?.font, ReadingFont.dyslexia);
      expect(opening?.preferences.speechRate, 1.25);
      expect(opening?.autoSpeak, isTrue);
      expect(opening?.preferencesSaveFailed, isFalse);
    });

    test('alternar o foco sem começar não grava preferência', () async {
      final store = FakeReadingPreferencesStore(
        saved: const ReadingPreferences(focusMode: true),
      );
      final viewModel = _viewModel(store: store);
      await viewModel.load();
      viewModel.setFocusMode(true);
      viewModel.setFocusMode(false);
      expect(store.saves, 0);
      expect(store.saved!.focusMode, isTrue);
    });

    test(
      'começar com foco ligado grava ligado; desligar grava desligado',
      () async {
        final store = FakeReadingPreferencesStore();
        final viewModel = _viewModel(store: store);
        await viewModel.load();
        viewModel.setFocusMode(true);
        final opening = await viewModel.start();
        expect(opening!.preferences.focusMode, isTrue);
        expect(store.saved!.focusMode, isTrue);

        final reopened = _viewModel(store: store);
        await reopened.load();
        reopened.applySavedPreferences();
        expect(reopened.preferences.focusMode, isTrue);
        reopened.setFocusMode(false);
        final secondOpening = await reopened.start();
        expect(secondOpening!.preferences.focusMode, isFalse);
        expect(store.saved!.focusMode, isFalse);
      },
    );

    test('falha ao salvar mantém o foco ligado na abertura', () async {
      final viewModel = _viewModel(
        store: FakeReadingPreferencesStore(failSave: true),
      );
      await viewModel.load();
      viewModel.setFocusMode(true);
      final opening = await viewModel.start();
      expect(opening!.preferences.focusMode, isTrue);
      expect(opening.preferencesSaveFailed, isTrue);
    });

    test('falha ao salvar ajustes não bloqueia começar', () async {
      final viewModel = _viewModel(
        store: FakeReadingPreferencesStore(failSave: true),
      );
      await viewModel.load();
      final opening = await viewModel.start();
      expect(opening, isNotNull);
      expect(opening!.preferencesSaveFailed, isTrue);
    });
  });
}
