import 'dart:convert';

import 'package:bonde/app.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'helpers/fake_push_service.dart';

/// In-memory [TokenStorage] so the smoke test never touches the platform
/// plugins (secure storage / shared prefs).
class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {}

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<void> clearAll() async {}
}

/// Minimal 1x1 transparent PNG so `Image.asset` can decode in tests.
const List<int> _transparentPng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
];

const List<String> _navbarAssets = <String>[
  'assets/icons/navbar/home.png',
  'assets/icons/navbar/wallet.png',
  'assets/icons/navbar/card.png',
  'assets/icons/navbar/transaction.png',
  'assets/icons/navbar/logomark.png',
];

void _mockImageAssets(WidgetTester tester) {
  final ByteData manifest = const StandardMessageCodec().encodeMessage(
    <String, Object>{
      for (final String asset in _navbarAssets)
        asset: <Object?>[
          <String, Object?>{'asset': asset, 'dpr': null},
        ],
    },
  )!;

  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'flutter/assets',
    (message) async {
      if (message == null) return null;
      final String key = utf8.decode(
        message.buffer.asUint8List(
          message.offsetInBytes,
          message.lengthInBytes,
        ),
      );
      if (key == 'AssetManifest.bin') return manifest;
      return ByteData.sublistView(Uint8List.fromList(_transparentPng));
    },
  );
}

void main() {
  setUpAll(() async {
    await dotenv.load();
    configureDependencies();
    final di = GetIt.instance;
    di.allowReassignment = true;
    di.registerLazySingleton<TokenStorage>(_FakeTokenStorage.new);
    di.registerLazySingleton<PushService>(FakePushService.new);
  });

  testWidgets('Bonde renders', (tester) async {
    _mockImageAssets(tester);
    await tester.pumpWidget(const BondeApp());
    await tester.pump();

    expect(find.byType(BondeApp), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
  });
}
