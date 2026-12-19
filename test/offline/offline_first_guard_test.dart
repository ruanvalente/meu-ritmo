import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_parser.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

/// MR-11 (issue #10): o core é offline-first por construção. Esta
/// suíte trava as garantias dos AC-01..AC-04: sem dependência de
/// rede/login/analytics, sem permissão de internet no build de
/// lançamento, sem API de rede no código do app e com o fluxo core
/// (importar → biblioteca → leitura → sessão → compreensão →
/// progresso) persistindo só no banco local, inclusive após
/// fechar e reabrir o banco (reinício do app sem rede).
void main() {
  group('dependências e código sem rede (AC-02, AC-03, AC-04)', () {
    test('dependências diretas são só as aprovadas, sem rede/login', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final direct = _directDependencies(pubspec);
      expect(direct, {
        // file_picker e sqflite_common_ffi_web: seletor/download e
        // biblioteca persistente no navegador, gate da issue #70
        // aprovado pelo Ruan em 2026-12-19 (sem rede).
        'file_picker',
        'flutter',
        // flutter_svg: mascote coruja, gate da issue #27 (sem rede).
        'flutter_svg',
        'flutter_tts',
        'image_picker',
        'material_ui',
        'pdfrx',
        // share_plus: folha de partilha do sistema, gate G-MR09-02
        // aprovado pelo Ruan (só texto, por toque explícito).
        'share_plus',
        'shared_preferences',
        'sqflite',
        'sqflite_common_ffi_web',
      });
    });

    test('nenhum pacote de rede, conta ou telemetria no lock', () {
      final lock = File('pubspec.lock').readAsStringSync();
      const forbidden = [
        'firebase_core',
        'firebase_auth',
        'cloud_firestore',
        'firebase_storage',
        'firebase_analytics',
        'firebase_crashlytics',
        'google_mobile_ads',
        'google_sign_in',
        'dio',
        'connectivity_plus',
        'sentry',
        'amplitude_flutter',
        'mixpanel_flutter',
      ];
      for (final name in forbidden) {
        expect(
          RegExp('^  $name:', multiLine: true).hasMatch(lock),
          isFalse,
          reason: '$name não pode entrar no MVP (AGENTS.md §6, T-10/T-11)',
        );
      }
    });

    test('código do app não usa API de rede nem URL remota', () {
      const forbidden = [
        'HttpClient',
        'WebSocket',
        'Socket.connect',
        'NetworkImage',
        'Image.network',
        'launchUrl',
        'package:http',
        'package:dio',
        'firebase',
        'Firebase',
        'analytics',
        'Analytics',
        'crashlytics',
        'Crashlytics',
        'http://',
        'https://',
      ];
      final offenders = <String>[];
      for (final file in _sourceFiles(['lib'])) {
        final content = file.readAsStringSync();
        for (final term in forbidden) {
          if (content.contains(term)) {
            offenders.add('${file.path}: $term');
          }
        }
      }
      expect(offenders, isEmpty);
    });

    test('código nativo não usa rede; OCR é no aparelho', () {
      const forbidden = [
        'HttpURLConnection',
        'OkHttp',
        'URLSession',
        'firebase',
        'Firebase',
        'https://',
      ];
      final offenders = <String>[];
      for (final file in _sourceFiles(
        ['android/app/src/main', 'ios/Runner'],
        extensions: {'.kt', '.swift'},
      )) {
        final content = file.readAsStringSync();
        for (final term in forbidden) {
          if (content.contains(term)) {
            offenders.add('${file.path}: $term');
          }
        }
      }
      expect(offenders, isEmpty);
    });
  });

  group('permissões de lançamento (AC-01, AC-03)', () {
    test('Android main não declara permissão alguma', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest.contains('<uses-permission'), isFalse);
      expect(manifest.contains('android.permission.INTERNET'), isFalse);
      expect(manifest.contains('RECORD_AUDIO'), isFalse);
      expect(manifest.contains('android:allowBackup="false"'), isTrue);
    });

    test('iOS pede câmera/foto só com descrição e nunca microfone', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist.contains('NSCameraUsageDescription'), isTrue);
      expect(plist.contains('NSPhotoLibraryUsageDescription'), isTrue);
      expect(plist.contains('NSMicrophoneUsageDescription'), isFalse);
    });
  });

  group('fluxo core só no banco local (AC-01)', () {
    late Directory tempDir;
    late String databasePath;

    setUpAll(sqfliteFfiInit);

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('meu_ritmo_offline');
      databasePath = '${tempDir.path}/meu_ritmo.db';
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    SqfliteTextRepository buildRepository() => SqfliteTextRepository(
      readyTextsSource: _FileReadyTextsSource(),
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );

    test('importar, ler, sessão, compreensão e progresso sobrevivem '
        'ao reinício, sem conta e sem rede', () async {
      final repository = buildRepository();
      final imported = await repository.saveImport(
        ImportDraft(
          origin: TextOrigin.pasted,
          title: 'Texto offline',
          body:
              'Primeiro trecho da leitura.\n'
              'Segundo trecho da leitura.\n'
              'Terceiro trecho da leitura.',
        ),
        'Texto offline',
      );

      final library = await repository.loadLibrary();
      expect(library.myTexts.map((text) => text.id), contains(imported.id));
      expect(library.readyTexts, hasLength(10));

      final reading = await repository.loadReadingText(imported.id);
      expect(reading.blocks, hasLength(3));

      await repository.saveReadingPosition(
        textId: imported.id,
        blockPosition: 1,
        wordPosition: 0,
        completedBlocks: 1,
      );

      final startedAt = DateTime.utc(2026, 12, 16, 12);
      final session = SessionRecord(
        id: 'sessao-offline',
        textId: imported.id,
        startedAt: startedAt,
        chosenDurationMinutes: 5,
        extensions: 0,
        readSeconds: 120,
        stopBlock: 1,
        stopWord: 0,
        outcome: SessionOutcome.time,
      );
      await repository.saveSession(session);
      await repository.saveAnswer(
        ComprehensionRecord(
          sessionId: session.id,
          textId: imported.id,
          blockOrder: 0,
          answer: ComprehensionAnswer.understood,
          presentedAt: startedAt,
          updatedAt: startedAt,
        ),
        session: session,
      );
      await repository.close();

      final reopened = buildRepository();
      final afterRestart = await reopened.loadLibrary();
      final mine = afterRestart.myTexts.singleWhere(
        (text) => text.id == imported.id,
      );
      expect(mine.progress.completed, 1);
      expect(mine.progress.total, 3);

      final resumed = await reopened.loadReadingText(imported.id);
      expect(resumed.blockPosition, 1);
      expect(await reopened.loadSessions(), [session]);
      final answers = await reopened.loadAnswers();
      expect(answers, hasLength(1));
      expect(answers.single.answer, ComprehensionAnswer.understood);
      await reopened.close();
    });
  });
}

Set<String> _directDependencies(String pubspec) {
  final names = <String>{};
  var inDependencies = false;
  for (final line in pubspec.split('\n')) {
    if (line.startsWith('dependencies:')) {
      inDependencies = true;
      continue;
    }
    if (inDependencies && line.isNotEmpty && !line.startsWith(' ')) {
      break;
    }
    if (!inDependencies) continue;
    final match = RegExp(r'^  ([a-z_0-9]+):').firstMatch(line);
    if (match != null) names.add(match.group(1)!);
  }
  return names;
}

Iterable<File> _sourceFiles(
  List<String> roots, {
  Set<String> extensions = const {'.dart'},
}) sync* {
  for (final root in roots) {
    for (final entity in Directory(root).listSync(recursive: true)) {
      if (entity is File &&
          extensions.any((extension) => entity.path.endsWith(extension))) {
        yield entity;
      }
    }
  }
}

class _FileReadyTextsSource implements ReadyTextsSource {
  @override
  Future<List<ReadyText>> load() async =>
      parseReadyTexts(File('assets/texts/prontos.json').readAsStringSync());
}
