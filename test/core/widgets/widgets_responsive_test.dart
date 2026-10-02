import 'package:bonde/core/widgets/bonde_balance_card.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/core/widgets/bonde_chat_input_box.dart';
import 'package:bonde/core/widgets/bonde_talk_card.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, Size size, Widget child) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: child)),
      ),
    );
    await tester.pump();
  }

  Widget stack() => const Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      BondeBalanceCard(
        label: 'Total Balance',
        balance: r'$24,589.50',
        gain: r'+$1,280.44 today',
        tag: 'ACTIVE',
      ),
      BondeTalkCard(
        title: 'Talk to Bonde',
        subtitle: 'Ask anything about your spending.',
        inputBox: BondeChatInputBox(hintText: 'Ask Bonde anything...'),
      ),
      BondeVirtualCard(
        width: 300,
        height: 210,
        cardColor: Color(0xFF6155F5),
        cardNumber: '1253 5432 3521 3090',
        cardName: 'Netflix on-time',
        expiryDate: '09/24',
        cvv: '341',
        lockType: 'Self-Destruct',
      ),
      BondeBottomNavBar(
        currentIndex: 0,
        onDestinationSelected: _noop,
        items: [
          BondeNavItem(label: 'Home', iconAsset: 'home.png'),
          BondeNavItem(label: 'Wallet', iconAsset: 'wallet.png'),
          BondeNavItem(label: 'Card', iconAsset: 'card.png'),
          BondeNavItem(label: 'Transaction', iconAsset: 'tx.png'),
        ],
      ),
      BondeTransactionTile(
        title: 'Netflix.com',
        amount: r'$500.00',
        subtitle: 'Today, 10:12 AM',
        leadingIcon: Icons.tv_rounded,
        isPositive: true,
        status: BondeTransactionStatus.successful,
        showChevron: true,
        showDivider: true,
      ),
      EmptyState(icon: Icons.inbox_outlined, title: 'Nothing here'),
      ErrorView(message: 'Something went wrong'),
      SkeletonBox(),
    ],
  );

  testWidgets('no overflow at 320x568', (tester) async {
    await pumpAt(
      tester,
      const Size(320, 568),
      SingleChildScrollView(child: stack()),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('no overflow at 768x1024 (tablet)', (tester) async {
    await pumpAt(
      tester,
      const Size(768, 1024),
      SingleChildScrollView(child: stack()),
    );
    expect(tester.takeException(), isNull);
  });
}

void _noop(int _) {}
