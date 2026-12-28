import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Minimal 1x1 transparent PNG so `Image.asset` can decode in tests.
const List<int> transparentPng = <int>[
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

/// PNG assets resolved by the default [mockImageAssets] manifest.
const List<String> defaultImageAssets = <String>[
  'assets/icons/app_icon.png',
  'assets/icons/favicon.png',
  'assets/icons/navbar/home.png',
  'assets/icons/navbar/wallet.png',
  'assets/icons/navbar/card.png',
  'assets/icons/navbar/transaction.png',
  'assets/icons/navbar/logomark.png',
  'assets/icons/chat/mic.png',
  'assets/icons/chat/send.png',
  'assets/icons/home/fund_wallet.png',
  'assets/icons/home/create_card.png',
  'assets/icons/home/approvals.png',
  'assets/icons/home/activity.png',
  'assets/icons/input/email.png',
  'assets/icons/input/padlock.png',
  'assets/icons/input/user.png',
  'assets/icons/agent_card/active_period.png',
  'assets/icons/agent_card/allowed_categories.png',
  'assets/icons/agent_card/allowed_merchants.png',
  'assets/icons/agent_card/budget_locked.png',
  'assets/icons/agent_card/category_locked.png',
  'assets/icons/agent_card/destroy_card.png',
  'assets/icons/agent_card/dining.png',
  'assets/icons/agent_card/electricity.png',
  'assets/icons/agent_card/empty_card_icon.png',
  'assets/icons/agent_card/entertainment.png',
  'assets/icons/agent_card/filter.png',
  'assets/icons/agent_card/groceries.png',
  'assets/icons/agent_card/max_limit.png',
  'assets/icons/agent_card/merchant_locked.png',
  'assets/icons/agent_card/pause_card.png',
  'assets/icons/agent_card/search.png',
  'assets/icons/agent_card/self_destruct.png',
  'assets/icons/agent_card/shopping.png',
  'assets/icons/agent_card/standard.png',
  'assets/icons/agent_card/time_locked.png',
  'assets/icons/agent_card/travel.png',
  'assets/icons/agent_card/usage_limit.png',
  'assets/icons/biometrics/security.png',
  'assets/icons/biometrics/person.png',
  'assets/icons/biometrics/scan-portrait.png',
  'assets/icons/biometrics/scan-fingerprint.png',
  'assets/icons/biometrics/fingerprint.png',
  'assets/icons/verification/email.png',
  'assets/icons/verification/phone.png',
  'assets/icons/kyc/identity.png',
  'assets/icons/passcode/scan.png',
  'assets/images/background/background-blur.png',
  'assets/images/card/card_pattern.png',
  'assets/images/onboarding/onboarding1.png',
  'assets/images/onboarding/onboarding2.png',
  'assets/images/onboarding/onboarding3.png',
  'assets/logo/logo.png',
  'assets/logo/receipt-wordmark.svg',
  'assets/logo/about-wordmark.svg',
  'assets/logo/receipt-wordmark.svg.vec',
  'assets/logo/about-wordmark.svg.vec',
];

/// Mocks the `flutter/assets` channel so `Image.asset` calls resolve: a real
/// [AssetManifest] response for `AssetManifest.bin` and a 1x1 transparent
/// PNG for every other key.
void mockImageAssets(WidgetTester tester, {List<String>? assets}) {
  final resolved = assets ?? defaultImageAssets;
  final ByteData manifest = const StandardMessageCodec().encodeMessage(
    <String, Object>{
      for (final String asset in resolved)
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
      // Keep vector parsing/rendering real; a PNG placeholder is not valid SVG.
      if (key.endsWith('.svg') || key.endsWith('.vec')) {
        return ByteData.sublistView(await File(key).readAsBytes());
      }
      return ByteData.sublistView(Uint8List.fromList(transparentPng));
    },
  );
}
