import 'dart:convert';
import 'dart:io';

import 'package:dort_harf/controllers/training_game_controller.dart';
import 'package:dort_harf/models/cloud_models.dart';
import 'package:dort_harf/models/game_result.dart';
import 'package:dort_harf/models/joker_type.dart';
import 'package:dort_harf/models/rank_tier.dart';
import 'package:dort_harf/screens/home_screen.dart';
import 'package:dort_harf/screens/training_game_screen.dart';
import 'package:dort_harf/services/cloud_service.dart';
import 'package:dort_harf/services/dictionary_service.dart';
import 'package:dort_harf/services/monetization_service.dart';
import 'package:dort_harf/services/sound_service.dart';
import 'package:dort_harf/services/storage_service.dart';
import 'package:dort_harf/services/turkish_utils.dart';
import 'package:dort_harf/theme/wood_theme.dart';
import 'package:dort_harf/widgets/rank_up_dialog.dart';
import 'package:dort_harf/widgets/turkish_keyboard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late DictionaryService dictionary;

  setUpAll(() {
    final rawJson = File('assets/data/tdk_4harf.json').readAsStringSync();
    dictionary = DictionaryService.fromJsonString(rawJson);
  });

  group('TurkishUtils & TDK Dictionary', () {
    test('handles Turkish dotted/dotless I and special characters', () {
      expect(TurkishUtils.toUpperTr('ivme'), 'İVME');
      expect(TurkishUtils.toUpperTr('çatı'), 'ÇATI');
      expect(TurkishUtils.toUpperTr('hâlâ'), 'HALA');
      expect(TurkishUtils.toUpperTr('şiir'), 'ŞİİR');
      expect(TurkishUtils.diffCount('HAVA', 'HALA'), 1);
      expect(TurkishUtils.diffCount('HAVA', 'KASA'), 2);
    });

    test('bundled TDK 4-letter dictionary has words, meanings, and starters', () {
      expect(dictionary.totalWordCount, greaterThan(1500));
      expect(dictionary.starterCount, greaterThan(150));
      expect(dictionary.isValidWord('HAVA'), isTrue);
      expect(dictionary.isValidWord('HALA'), isTrue);
      expect(dictionary.isValidWord('HATA'), isTrue);
      expect(dictionary.isValidWord('GÖZL'), isFalse);
      expect(dictionary.meaningsOf('HAVA'), isNotEmpty);

      // Daily starter is deterministic for the same calendar date
      final d1 = dictionary.pickDailyStarter(DateTime(2026, 12, 11));
      final d2 = dictionary.pickDailyStarter(DateTime(2026, 12, 11));
      expect(d1, equals(d2));
    });
  });

  group('TrainingGameController', () {
    test('validates HAVA -> HALA -> HATA, blocks repeats and invalid words', () async {
      final storage = StorageService.inMemory();
      final sound = SoundService.silent(storage);
      final controller = TrainingGameController(
        dictionary: dictionary,
        storage: storage,
        sound: sound,
        variant: TrainingModeVariant.free,
        customStarterWord: 'HAVA',
      );

      // Move 1: HAVA -> HALA (change index 2 to L)
      controller.selectTile(2);
      await controller.inputLetter('L');
      expect(controller.currentWord, 'HALA');
      expect(controller.wordsProduced, 1);

      // Move 2: HALA -> HATA (change index 2 to T)
      controller.selectTile(2);
      await controller.inputLetter('T');
      expect(controller.currentWord, 'HATA');
      expect(controller.wordsProduced, 2);

      // Repeat forbidden: HATA -> HAVA should fail
      final shakeBefore = controller.errorShakeTick;
      controller.selectTile(2);
      await controller.inputLetter('V');
      expect(controller.currentWord, 'HATA');
      expect(controller.errorShakeTick, shakeBefore + 1);

      // Invalid TDK word: HATA -> HATZ should fail
      controller.selectTile(3);
      await controller.inputLetter('Z');
      expect(controller.currentWord, 'HATA');
      expect(controller.errorShakeTick, shakeBefore + 2);

      controller.dispose();
      sound.dispose();
    });

    test('supports +5s, Hint, and auto-validating Double Letter jokers (max 1 per match)', () async {
      final storage = StorageService.inMemory();
      final sound = SoundService.silent(storage);
      final controller = TrainingGameController(
        dictionary: dictionary,
        storage: storage,
        sound: sound,
        variant: TrainingModeVariant.free,
        customStarterWord: 'HAVA',
      );

      // +5s joker
      controller.tick(5.0); // 10s left
      final beforeTime = controller.remainingSeconds;
      await controller.activateJoker(JokerType.extraTime);
      expect(controller.remainingSeconds, closeTo(beforeTime + 5.0, 0.01));
      expect(storage.jokerCount(JokerType.extraTime), 2);
      expect(controller.isJokerUsedInMatch(JokerType.extraTime), isTrue);

      // Trying +5s again in same match should NOT consume or add time
      final afterFirst = controller.remainingSeconds;
      await controller.activateJoker(JokerType.extraTime);
      expect(controller.remainingSeconds, closeTo(afterFirst, 0.01));
      expect(storage.jokerCount(JokerType.extraTime), 2);

      // Hint joker highlights a valid changeable index
      await controller.activateJoker(JokerType.hint);
      expect(controller.hintedIndex, isNotNull);
      expect(controller.hintedIndex, inInclusiveRange(0, 3));
      expect(storage.jokerCount(JokerType.hint), 2);

      // Double Letter joker: HAVA -> KASA (change index 0 to K, index 2 to S)
      await controller.activateJoker(JokerType.doubleLetter);
      expect(controller.isDoubleLetterMode, isTrue);
      controller.selectTile(0);
      await controller.inputLetter('K');
      expect(controller.currentWord, 'HAVA'); // Not committed yet
      expect(controller.displayLetters.join(), 'KAVA');
      controller.selectTile(2);
      await controller.inputLetter('S');
      expect(controller.currentWord, 'KASA'); // Auto-committed!
      expect(controller.isDoubleLetterMode, isFalse);
      expect(controller.isJokerUsedInMatch(JokerType.doubleLetter), isTrue);
      expect(storage.jokerCount(JokerType.doubleLetter), 2);

      // Timer running out finishes the game and records personal best
      controller.tick(30.0);
      await Future<void>.delayed(Duration.zero);
      expect(controller.isGameOver, isTrue);
      expect(controller.result, isNotNull);
      expect(controller.result!.wordsProduced, 1);
      expect(controller.result!.isNewRecord, isTrue);
      expect(storage.bestFreeChain, 1);

      controller.dispose();
      sound.dispose();
    });
  });

  group('TrainingGameScreen Widget Smoke Test', () {
    testWidgets('renders warm wood gameplay screen with 4 tiles and Turkish keyboard',
        (tester) async {
      final storage = StorageService.inMemory();
      await storage.setSoundEnabled(false);
      await storage.setHapticsEnabled(false);
      final sound = SoundService.silent(storage);

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: TrainingGameScreen(
            dictionary: dictionary,
            storage: storage,
            sound: sound,
            variant: TrainingModeVariant.free,
          ),
        ),
      );
      await tester.pump();

      // Verify all 4 letter tiles and Turkish special keys on the custom keyboard
      expect(find.byKey(const ValueKey('tile_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile_3')), findsOneWidget);
      final kb = find.byType(TurkishKeyboard);
      expect(find.descendant(of: kb, matching: find.text('Ğ')), findsOneWidget);
      expect(find.descendant(of: kb, matching: find.text('Ş')), findsOneWidget);
      expect(find.descendant(of: kb, matching: find.text('İ')), findsOneWidget);
      expect(find.descendant(of: kb, matching: find.text('Ö')), findsOneWidget);
      expect(find.descendant(of: kb, matching: find.text('Ç')), findsOneWidget);

      // Verify 3 solo joker coin buttons are present
      expect(find.byKey(const ValueKey('joker_extra_time')), findsOneWidget);
      expect(find.byKey(const ValueKey('joker_double_letter')), findsOneWidget);
      expect(find.byKey(const ValueKey('joker_hint')), findsOneWidget);

      sound.dispose();
    });

    testWidgets('submitting a valid word animates +4s bonus without ParentData error',
        (tester) async {
      final storage = StorageService.inMemory();
      await storage.setSoundEnabled(false);
      await storage.setHapticsEnabled(false);
      final sound = SoundService.silent(storage);

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: TrainingGameScreen(
            dictionary: dictionary,
            storage: storage,
            sound: sound,
            variant: TrainingModeVariant.free,
            customStarterWord: 'HAVA',
          ),
        ),
      );
      await tester.pump();

      // Tap 3rd tile ('V') and press 'L' on keyboard -> HAVA -> HALA
      await tester.tap(find.byKey(const ValueKey('tile_2')));
      await tester.pump();
      final kb = find.byType(TurkishKeyboard);
      await tester.tap(find.descendant(of: kb, matching: find.text('L')));

      // Pump through the entire 850ms +4s bonus animation to ensure 0 errors
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('+4s'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.takeException(), isNull);

      sound.dispose();
    });
  });

  group('Phase 3 Leaderboard, Mağaza (Akçe) & Profil', () {
    testWidgets(
      'renders 4 tabs, clean Home hero, Top-3 Podium, 4 Akçe packs & individual joker buy',
      (tester) async {
        final storage = StorageService.inMemory();
        await storage.setUsername('TestOyuncu');
        await storage.setSoundEnabled(false);
        await storage.setHapticsEnabled(false);
        final sound = SoundService.silent(storage);

        final mockHttp = MockClient((req) async {
          if (req.url.path == '/api/leaderboards') {
            return http.Response(
              jsonEncode({
                'kind': req.url.queryParameters['type'] ?? 'global',
                'periodKey': 'all',
                'source': 'local',
                'entries': [
                  {
                    'rank': 1,
                    'userId': 'seed_elif',
                    'username': 'ElifSu',
                    'avatarId': 'trophy',
                    'rankName': 'Söz Üstadı',
                    'score': 1480,
                    'trophies': 1480,
                    'wins': 84,
                    'matches': 102,
                  },
                  {
                    'rank': 2,
                    'userId': 'seed_kerem',
                    'username': 'Kerem_34',
                    'avatarId': 'quill',
                    'rankName': 'Kelam Ustası',
                    'score': 1120,
                    'trophies': 1120,
                    'wins': 63,
                    'matches': 85,
                  },
                  {
                    'rank': 3,
                    'userId': 'seed_zeynep',
                    'username': 'ZeynepK',
                    'avatarId': 'book',
                    'rankName': 'Kelam Ustası',
                    'score': 940,
                    'trophies': 940,
                    'wins': 52,
                    'matches': 71,
                  },
                  {
                    'rank': 4,
                    'userId': 'seed_mert',
                    'username': 'MertHan',
                    'avatarId': 'compass',
                    'rankName': 'Dilbaz',
                    'score': 690,
                    'trophies': 690,
                    'wins': 39,
                    'matches': 58,
                  },
                ],
                'myEntry': {
                  'rank': 9,
                  'userId': storage.playerId,
                  'username': 'TestOyuncu',
                  'avatarId': 'quill',
                  'rankName': 'Acemi',
                  'score': 0,
                  'trophies': 0,
                  'wins': 0,
                  'matches': 0,
                },
              }),
              200,
              headers: const {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (req.url.path == '/api/store/dev-purchase') {
            return http.Response(
              jsonEncode({
                'ok': true,
                'akceGranted': 100,
                'akceBalance': 200,
              }),
              200,
              headers: const {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (req.url.path == '/api/store/buy-joker') {
            return http.Response(
              jsonEncode({
                'ok': true,
                'jokerId': 'pass',
                'quantity': 1,
                'cost': 40,
                'akceBalance': 160,
                'inventory': {
                  'pass': 4,
                  'extra_time': 3,
                  'double_letter': 3,
                  'hint': 3,
                  'pressure': 3,
                },
              }),
              200,
              headers: const {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(jsonEncode({'ok': true}), 200);
        });

        final cloud = CloudService(storage: storage, httpClient: mockHttp);
        final monetization = MonetizationService(
          storage: storage,
          cloud: cloud,
          httpClient: mockHttp,
        );

        tester.view.physicalSize = const Size(420, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: WoodTheme.materialTheme,
            home: HomeScreen(
              dictionary: dictionary,
              storage: storage,
              sound: sound,
              cloud: cloud,
              monetization: monetization,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Clean HomeScreen without bot mention and with Rewarded Ad card
        expect(find.textContaining('akıllı bot'), findsNothing);
        expect(find.textContaining('15→10 sn hızlanan tempo'), findsOneWidget);
        expect(find.text('Online Hızlı Maç'), findsOneWidget);
        expect(find.text('Arkadaşla Oyna'), findsOneWidget);
        expect(find.text('Antreman Modu'), findsOneWidget);
        expect(find.text('Günün Kelimesi'), findsOneWidget);
        expect(find.text('Ödüllü Reklam İzle'), findsOneWidget);
        expect(find.text('Oyna'), findsOneWidget);
        expect(find.text('Sıralama'), findsOneWidget);
        expect(find.text('Mağaza'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);

        // Switch to Sıralama tab -> verify Top-3 Podium & remaining leaderboard rows
        await tester.tap(find.text('Sıralama'));
        await tester.pumpAndSettle();
        expect(find.text('#1'), findsOneWidget);
        expect(find.text('#2'), findsOneWidget);
        expect(find.text('#3'), findsOneWidget);
        expect(find.text('ElifSu'), findsOneWidget);
        expect(find.text('MertHan'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch to Mağaza tab -> verify 4 Akçe packs & individual joker purchase
        await tester.tap(find.text('Mağaza'));
        await tester.pumpAndSettle();
        expect(find.text('Joker Tezgahı'), findsOneWidget);
        expect(find.text('Oyun Akçesi Paketleri'), findsOneWidget);
        expect(find.text('Avuç Akçe'), findsOneWidget);
        expect(find.text('Akçe Kesesi'), findsOneWidget);
        expect(find.text('Tüccar Sandığı'), findsOneWidget);
        expect(find.text('Hazine Sandığı'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Buy 100 Akçe pack -> 100 -> 200 Akçe
        await tester.ensureVisible(find.text('Avuç Akçe'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Avuç Akçe'));
        await tester.pumpAndSettle();
        expect(storage.akce, 200);

        // Buy individual PAS joker (40 Akçe) -> 200 -> 160 Akçe, pass: 3 -> 4
        await tester.ensureVisible(find.byKey(const ValueKey('buy_joker_pass')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('buy_joker_pass')));
        await tester.pumpAndSettle();
        expect(storage.akce, 160);
        expect(storage.jokerCount(JokerType.pass), 4);
        expect(tester.takeException(), isNull);

        // Switch to Profil tab -> verify clean permanent profile (no link buttons, server URL, or edit pencil)
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Google Bağla'), findsNothing);
        expect(find.text('Apple Bağla'), findsNothing);
        expect(find.text('Online Sunucu Adresi'), findsNothing);
        expect(find.byTooltip('Adı Düzenle'), findsNothing);
        expect(find.text('Ses Efektleri'), findsOneWidget);
        expect(find.text('Titreşim (Haptic)'), findsOneWidget);
        expect(find.text('Gizlilik Politikası'), findsOneWidget);
        expect(tester.takeException(), isNull);

        monetization.dispose();
        cloud.dispose();
        sound.dispose();
      },
    );
  });

  group('Phase 4 Sound Polish, Rank-Up Dialog, Legal & Account Deletion', () {
    test('plays last-3-seconds stopwatch tick exactly once per second (3, 2, 1)', () {
      final storage = StorageService.inMemory();
      final sound = SoundService.silent(storage);
      final controller = TrainingGameController(
        dictionary: dictionary,
        storage: storage,
        sound: sound,
        variant: TrainingModeVariant.free,
        customStarterWord: 'HAVA',
      );

      // Tick down from 15.0s to 3.5s -> 0 ticks
      for (var i = 0; i < 115; i++) {
        controller.tick(0.1);
      }
      expect(sound.tickPlayCount, 0);

      // Tick through 3s, 2s, 1s (3.5s -> 0.5s) -> exactly 3 ticks
      for (var i = 0; i < 30; i++) {
        controller.tick(0.1);
      }
      expect(sound.tickPlayCount, 3);

      controller.dispose();
      sound.dispose();
    });

    testWidgets('shows RankUpDialog celebration and plays rank-up fanfare',
        (tester) async {
      final storage = StorageService.inMemory();
      final sound = SoundService.silent(storage);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => RankUpDialog.show(
                  context,
                  fromRank: RankTier.all[0],
                  toRank: RankTier.all[1],
                  trophies: 110,
                  sound: sound,
                ),
                child: const Text('Open RankUp'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open RankUp'));
      await tester.pumpAndSettle();

      expect(find.text('YENİ RÜTBE KAZANILDI!'), findsOneWidget);
      expect(find.text('Hece Çırağı'), findsWidgets);
      expect(sound.rankUpPlayCount, 1);

      await tester.tap(find.text('Harika, Devam Et!'));
      await tester.pumpAndSettle();
      expect(find.text('YENİ RÜTBE KAZANILDI!'), findsNothing);
      expect(tester.takeException(), isNull);

      sound.dispose();
    });

    testWidgets('opens Legal sheets and deletes account data cleanly from Profil tab',
        (tester) async {
      final storage = StorageService.inMemory();
      await storage.setUsername('SilinecekAd');
      await storage.addAkce(250);
      await storage.setSoundEnabled(false);
      await storage.setHapticsEnabled(false);
      final sound = SoundService.silent(storage);

      var deleteCalled = false;
      final mockHttp = MockClient((req) async {
        if (req.method == 'DELETE' &&
            req.url.path.startsWith('/api/profile/')) {
          deleteCalled = true;
          return http.Response(
            jsonEncode({'ok': true, 'deletedLocal': true}),
            200,
          );
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final cloud = CloudService(storage: storage, httpClient: mockHttp);
      final monetization = MonetizationService(
        storage: storage,
        cloud: cloud,
        httpClient: mockHttp,
      );

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: HomeScreen(
            dictionary: dictionary,
            storage: storage,
            sound: sound,
            cloud: cloud,
            monetization: monetization,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      // Open Privacy Policy sheet
      await tester.ensureVisible(find.text('Gizlilik Politikası'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gizlilik Politikası'));
      await tester.pumpAndSettle();
      expect(find.textContaining('6698 sayılı'), findsOneWidget);
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();

      // Trigger Account & Data Deletion
      await tester.ensureVisible(find.text('Hesabı ve Verileri Sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hesabı ve Verileri Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Hesabı ve Verileri Sil?'), findsOneWidget);

      await tester.tap(find.text('Kalıcı Olarak Sil'));
      await tester.pumpAndSettle();

      expect(deleteCalled, isTrue);
      expect(storage.hasUsername, isFalse);
      expect(storage.akce, 100);
      expect(tester.takeException(), isNull);

      monetization.dispose();
      cloud.dispose();
      sound.dispose();
    });
  });

  group('v1.0.1 Polish: 15 Ranks, 12 Avatars, Interstitial Cadence & Onboarding', () {
    test('has 15 ordered ranks up to Efsane Lügat', () {
      expect(RankTier.all.length, 15);
      expect(RankTier.fromTrophies(0).name, 'Acemi');
      expect(RankTier.fromTrophies(60).name, 'Hece Çırağı');
      expect(RankTier.fromTrophies(3500).name, 'Efsane Lügat');
    });

    test('has 12 avatars and all new image assets exist on disk', () {
      expect(AvatarOption.all.length, 12);
      expect(File('assets/images/home_showcase_banner.jpg').existsSync(), isTrue);
      for (final opt in AvatarOption.all) {
        expect(
          File('assets/images/avatar_${opt.id}.jpg').existsSync(),
          isTrue,
          reason: 'Missing avatar asset for ${opt.id}',
        );
      }
    });

    test('interstitial cadence shows every 3 games (3, 6, 9, 12)', () async {
      expect(MonetizationService.shouldShowInterstitialForGame(0), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(1), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(2), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(3), isTrue);
      expect(MonetizationService.shouldShowInterstitialForGame(4), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(5), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(6), isTrue);
      expect(MonetizationService.shouldShowInterstitialForGame(7), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(8), isFalse);
      expect(MonetizationService.shouldShowInterstitialForGame(9), isTrue);
      expect(MonetizationService.shouldShowInterstitialForGame(12), isTrue);

      final storage = StorageService.inMemory();
      expect(await storage.incrementCompletedGamesForAd(), 1);
      expect(await storage.incrementCompletedGamesForAd(), 2);
      await storage.resetAllUserData();
      expect(storage.completedGamesForAd, 0);
    });

    testWidgets('onboarding dialog lets new user pick from 12 avatars and saves permanent name',
        (tester) async {
      final storage = StorageService.inMemory();
      await storage.setSoundEnabled(false);
      await storage.setHapticsEnabled(false);
      final sound = SoundService.silent(storage);
      final mockHttp = MockClient((_) async => http.Response(jsonEncode({'ok': true}), 200));
      final cloud = CloudService(storage: storage, httpClient: mockHttp);
      final monetization = MonetizationService(
        storage: storage,
        cloud: cloud,
        httpClient: mockHttp,
      );

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: HomeScreen(
            dictionary: dictionary,
            storage: storage,
            sound: sound,
            cloud: cloud,
            monetization: monetization,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dört Harf\'e Hoş Geldin!'), findsOneWidget);
      expect(find.text('Profil Simgeni Seç (12 Seçenek)'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'TestUsta');
      await tester.ensureVisible(find.byKey(const ValueKey('onboarding_avatar_owl')));
      await tester.tap(find.byKey(const ValueKey('onboarding_avatar_owl')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Oyuna Başla'));
      await tester.pumpAndSettle();

      expect(storage.username, 'TestUsta');
      expect(storage.avatarId, 'owl');
      expect(tester.takeException(), isNull);

      monetization.dispose();
      cloud.dispose();
      sound.dispose();
    });

    testWidgets('interactive 3-step HowToPlay tutorial completes demo and closes cleanly',
        (tester) async {
      final storage = StorageService.inMemory();
      await storage.setUsername('EgitimTest');
      await storage.setSoundEnabled(false);
      await storage.setHapticsEnabled(false);
      final sound = SoundService.silent(storage);
      final mockHttp = MockClient((_) async => http.Response(jsonEncode({'ok': true}), 200));
      final cloud = CloudService(storage: storage, httpClient: mockHttp);
      final monetization = MonetizationService(
        storage: storage,
        cloud: cloud,
        httpClient: mockHttp,
      );

      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: HomeScreen(
            dictionary: dictionary,
            storage: storage,
            sound: sound,
            cloud: cloud,
            monetization: monetization,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open via '?' button on Oyna hero plaque
      await tester.tap(find.byKey(const ValueKey('how_to_play_btn')));
      await tester.pumpAndSettle();
      expect(find.text('NASIL OYNANIR?'), findsOneWidget);

      // Step 1: hands-on demo HAVA -> HALA
      await tester.tap(find.byKey(const ValueKey('tutorial_tile_2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tutorial_key_L')));
      await tester.pumpAndSettle();
      expect(find.textContaining('HAVA → HALA'), findsOneWidget);

      // Step 2: Chain rules
      await tester.tap(find.byKey(const ValueKey('tutorial_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('2. Kelime Zincirini Uzat!'), findsOneWidget);

      // Step 3: 5 Jokers
      await tester.tap(find.byKey(const ValueKey('tutorial_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('3. 5 Stratejik Joker'), findsOneWidget);

      // Finish and close
      await tester.tap(find.byKey(const ValueKey('tutorial_finish_btn')));
      await tester.pumpAndSettle();
      expect(find.text('NASIL OYNANIR?'), findsNothing);
      expect(tester.takeException(), isNull);

      monetization.dispose();
      cloud.dispose();
      sound.dispose();
    });

    testWidgets('auto-shows HowToPlay tutorial once when hasSeenTutorial is false',
        (tester) async {
      final storage = StorageService.inMemory();
      await storage.setUsername('YeniGuncelleyen');
      await storage.setTutorialSeen(false);
      await storage.setSoundEnabled(false);
      await storage.setHapticsEnabled(false);
      final sound = SoundService.silent(storage);
      final mockHttp = MockClient((_) async => http.Response(jsonEncode({'ok': true}), 200));
      final cloud = CloudService(storage: storage, httpClient: mockHttp);
      final monetization = MonetizationService(
        storage: storage,
        cloud: cloud,
        httpClient: mockHttp,
      );

      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: WoodTheme.materialTheme,
          home: HomeScreen(
            dictionary: dictionary,
            storage: storage,
            sound: sound,
            cloud: cloud,
            monetization: monetization,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('NASIL OYNANIR?'), findsOneWidget);
      await tester.tap(find.text('Atla'));
      await tester.pumpAndSettle();

      expect(find.text('NASIL OYNANIR?'), findsNothing);
      expect(storage.hasSeenTutorial, isTrue);
      expect(tester.takeException(), isNull);

      monetization.dispose();
      cloud.dispose();
      sound.dispose();
    });
  });
}
