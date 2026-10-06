import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_app_bar.dart';
import 'package:bonde/core/widgets/bonde_approval_card_button.dart';
import 'package:bonde/core/widgets/bonde_balance_card.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/core/widgets/bonde_chat_input_box.dart';
import 'package:bonde/core/widgets/bonde_dropdown_field.dart';
import 'package:bonde/core/widgets/bonde_filter_bar.dart';
import 'package:bonde/core/widgets/bonde_filter_pill.dart';
import 'package:bonde/core/widgets/bonde_insight_header.dart';
import 'package:bonde/core/widgets/bonde_loading_indicator.dart';
import 'package:bonde/core/widgets/bonde_otp_fields.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:bonde/core/widgets/empty_state.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/loading_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/viewport.dart';

/// Responsive sweep across the shared widget set.
///
/// Every widget is pumped with deliberately hostile content — the longest copy
/// this app could realistically produce — at the design size, at each
/// constrained viewport, and at each platform text scale.
///
/// Flutter reports a `RenderFlex` overflow as a caught test-framework error,
/// so a green run is the assertion: none of these widgets may clip at any
/// supported size. A widget added later that is not in this list has no such
/// guarantee, which is why the list is explicit rather than reflective.
const String _long =
    'A deliberately long label that will not fit a narrow container at any '
    'reasonable font size';

/// Identifies the widget under test so its painted size can be measured.
const Key _probe = Key('responsive-sweep-probe');

void main() {
  late List<TextEditingController> controllers;
  late List<FocusNode> focusNodes;

  setUp(() {
    controllers = List<TextEditingController>.generate(
      4,
      (_) => TextEditingController(),
    );
    focusNodes = List<FocusNode>.generate(4, (_) => FocusNode());
  });

  tearDown(() {
    for (final TextEditingController c in controllers) {
      c.dispose();
    }
    for (final FocusNode f in focusNodes) {
      f.dispose();
    }
  });

  /// Asserts the widget's painted box stays within the viewport width.
  ///
  /// A `RenderFlex` overflow raises a test error on its own, but a widget with
  /// a fixed intrinsic size does not: it just paints past the edge, silently.
  /// `BondeVirtualCard` was exactly this — 360px wide on a 320px screen — and
  /// the overflow sweep could not see it. Measuring closes that hole.
  void expectWithinViewport(WidgetTester tester) {
    final Size viewport = tester.view.physicalSize;
    final Size rendered = tester.getSize(find.byKey(_probe));
    expect(
      rendered.width,
      lessThanOrEqualTo(viewport.width + 0.01),
      reason: 'widget is wider than the viewport and will be clipped',
    );
  }

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = BondeMetrics.designSize,
    double textScale = 1.0,
  }) async {
    setViewport(tester, size);
    setTextScale(tester, textScale);
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: KeyedSubtree(key: _probe, child: child),
          ),
        ),
      ),
    );
    await tester.pump();
    expectWithinViewport(tester);
  }

  /// Every widget under test, keyed by name. Content is intentionally longer
  /// than anything the design calls for, so wrapping and truncation are both
  /// exercised.
  final Map<String, Widget Function()> widgets = <String, Widget Function()>{
    'BondeAppBar': () => const BondeAppBar(title: _long),
    'BondeBottomNavBar': () => const BondeBottomNavBar(
      currentIndex: 0,
      onDestinationSelected: _onIndex,
    ),
    'BondeFilterPill': () =>
        const BondeFilterPill(label: _long, isSelected: true, onTap: _noop),
    'BondeTransactionTile': () => const BondeTransactionTile(
      title: _long,
      amount: r'₦1,280,440.55',
      subtitle: _long,
      status: BondeTransactionStatus.pending,
    ),
    'BondeInsightHeader': () =>
        const BondeInsightHeader(title: _long, body: _long),
    'EmptyState': () => const EmptyState(
      icon: Icons.inbox_outlined,
      title: _long,
      subtitle: _long,
      actionLabel: _long,
      onAction: _noop,
    ),
    'ErrorView': () => const ErrorView(message: _long, onRetry: _noop),
    'LoadingView': () => const LoadingView(),
    'BondeBalanceCard': () => const BondeBalanceCard(
      label: _long,
      balance: r'₦1,280,440.55',
      gain: _long,
      tag: 'ACTIVE',
    ),
    'BondeVirtualCard': () => const BondeVirtualCard(
      cardNumber: '5399 8834 3021 7745',
      cardName: _long,
      expiryDate: '09/28',
      cvv: '•••',
      lockType: 'contactless',
    ),
    'BondeOtpFields': () =>
        BondeOtpFields(controllers: controllers, focusNodes: focusNodes),
    'BondeTextField': () => BondeTextField(
      controller: TextEditingController(),
      label: _long,
      hint: _long,
      errorText: _long,
    ),
    'BondeDropdownField': () => const BondeDropdownField<String>(
      items: <DropdownMenuItem<String>>[
        DropdownMenuItem<String>(value: 'a', child: Text(_long)),
      ],
      hint: _long,
      label: _long,
    ),
    'BondeFilterBar': () => const BondeFilterBar(
      options: <BondeFilterOption>[BondeFilterOption(_long, count: 999)],
      selectedIndex: 0,
      onChanged: _onIndex,
    ),
    'BondeApprovalCardButton': () =>
        const BondeApprovalCardButton.solid(label: _long),
    'BondeLoadingIndicator': () => const BondeLoadingIndicator(label: _long),
    'BondeChatInputBox': () => const BondeChatInputBox(hintText: _long),
    'SkeletonListRow': () => const SkeletonListRow(),
    'BondeSnackBar': () => const BondeSnackBar(
      message: _long,
      type: FeedbackType.error,
      actionLabel: _long,
      onAction: _noop,
    ),
  };

  for (final entry in widgets.entries) {
    group(entry.key, () {
      testWidgets('lays out at the design size', (tester) async {
        await pump(tester, entry.value());
      });

      for (final viewport in kConstrainedViewports) {
        testWidgets('lays out on a ${viewport.label}', (tester) async {
          await pump(tester, entry.value(), size: viewport.size);
        });
      }

      for (final scale in kTextScales) {
        testWidgets('lays out at ${scale.label} text scale', (tester) async {
          await pump(tester, entry.value(), textScale: scale.scale);
        });
      }

      testWidgets('lays out small and at accessibility text together', (
        tester,
      ) async {
        await pump(
          tester,
          entry.value(),
          size: const Size(320, 568),
          textScale: 2.0,
        );
      });
    });
  }
}

void _noop() {}

void _onIndex(int _) {}
