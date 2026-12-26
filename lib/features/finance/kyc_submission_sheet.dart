import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';

enum KycReceiptAction { dismissed, home, consent, refresh }

enum KycReceiptStage { processing, review, ready }

/// Coarse server-confirmed banking state, not an invented provider checklist.
class KycReceiptData {
  const KycReceiptData({
    required this.stage,
    this.requiresConsent = false,
    this.warning,
  });
  final KycReceiptStage stage;
  final bool requiresConsent;
  final String? warning;
  String get title => switch (stage) {
    KycReceiptStage.processing => 'Details submitted',
    KycReceiptStage.review => 'Verification needs review',
    KycReceiptStage.ready => 'Banking verified',
  };
  String get message => switch (stage) {
    KycReceiptStage.processing =>
      requiresConsent
          ? 'Your banking request has been recorded. Complete Flutterwave consent, then return to check your verification.'
          : 'Your banking request has been recorded. We are waiting for a provider update. Refresh status to check your next step.',
    KycReceiptStage.review =>
      'Your banking setup needs support review. Refresh status for updates. You do not need to submit your details again.',
    KycReceiptStage.ready =>
      'Your bank account is verified. Card setup is a separate step in Banking & activity.',
  };
}

class KycSubmissionSheet extends StatefulWidget {
  const KycSubmissionSheet({
    super.key,
    required this.data,
    this.homeLabel = 'Back to home',
    required this.isOwnerActive,
    required this.ownerChanges,
  });
  final String homeLabel;
  final KycReceiptData data;
  final bool Function() isOwnerActive;
  final Stream<Object?> ownerChanges;

  /// An abandoned receipt returns null. Every exit waits for route removal.
  static Future<KycReceiptAction?> show(
    BuildContext context, {
    required KycReceiptData data,
    String homeLabel = 'Back to home',
    required bool Function() isOwnerActive,
    required Stream<Object?> ownerChanges,
  }) async {
    final owner = ModalRoute.of(context);
    final key = GlobalKey<_KycSubmissionSheetState>();
    TransitionRoute<KycReceiptAction>? route;
    final result = await showModalBottomSheet<KycReceiptAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xBF141313),
      constraints: const BoxConstraints(maxWidth: 600),
      routeSettings: const RouteSettings(name: 'kyc-submission-receipt'),
      builder: (sheetContext) {
        route =
            ModalRoute.of(sheetContext) as TransitionRoute<KycReceiptAction>?;
        return KycSubmissionSheet(
          key: key,
          data: data,
          homeLabel: homeLabel,
          isOwnerActive: isOwnerActive,
          ownerChanges: ownerChanges,
        );
      },
    );
    final state = key.currentState;
    await route?.completed;
    if (!context.mounted ||
        (state?._abandoned ?? true) ||
        !(owner?.isCurrent ?? true) ||
        !isOwnerActive()) {
      return null;
    }
    return result ?? KycReceiptAction.dismissed;
  }

  @override
  State<KycSubmissionSheet> createState() => _KycSubmissionSheetState();
}

class _KycSubmissionSheetState extends State<KycSubmissionSheet>
    with WidgetsBindingObserver {
  bool _settled = false, _abandoned = false;
  StreamSubscription<Object?>? _subscription;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = widget.ownerChanges.listen((_) {
      if (!widget.isOwnerActive()) _abandon();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!_settled && route != null && route.isActive && !route.isCurrent) {
      // Do not pop the covering route. Only a neutral Close remains on return.
      _abandoned = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ([
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ].contains(state)) {
      _abandon();
    }
  }

  void _abandon() {
    if (!mounted) return;
    setState(() => _abandoned = true);
    if (!_settled && (ModalRoute.of(context)?.isCurrent ?? false)) {
      _settled = true;
      Navigator.of(context).pop(KycReceiptAction.dismissed);
    }
  }

  void _settle(KycReceiptAction action) {
    if (!mounted || _settled || !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    final foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (!widget.isOwnerActive() || !foreground) {
      _abandon();
      return;
    }
    setState(() => _settled = true);
    Navigator.of(context).pop(_abandoned ? KycReceiptAction.dismissed : action);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final bottom =
        16.0 +
        math.max(
          MediaQuery.viewPaddingOf(context).bottom,
          MediaQuery.paddingOf(context).bottom,
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        key: const ValueKey('kyc-receipt-surface'),
        decoration: const BoxDecoration(
          color: Color(0xFF1B1B1D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: Color(0xFF1F1F24))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    key: const ValueKey('kyc-receipt-close'),
                    tooltip: 'Close submission receipt',
                    padding: EdgeInsets.zero,
                    onPressed: _settled
                        ? null
                        : () => _settle(KycReceiptAction.dismissed),
                    icon: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x14FFFFFF),
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                key: const ValueKey('kyc-receipt-scroll'),
                padding: EdgeInsets.fromLTRB(16, 14, 16, bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_abandoned) ...[
                      const Text(
                        'Refresh your verification',
                        textAlign: TextAlign.center,
                        style: _heading,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Close this receipt and check status from your current account.',
                        textAlign: TextAlign.center,
                        style: _body,
                      ),
                    ] else ...[
                      Center(
                        child: SizedBox(
                          width: 88,
                          height: 88,
                          child: Center(
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Brand.primary,
                                border: Border.all(
                                  color: const Color(0xFFB93C0C),
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x1FFF5000),
                                    spreadRadius: 8,
                                  ),
                                  BoxShadow(
                                    color: Color(0x14FF5000),
                                    spreadRadius: 16,
                                  ),
                                ],
                              ),
                              child: Icon(
                                data.stage == KycReceiptStage.review
                                    ? Icons.info_outline
                                    : Icons.check_rounded,
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          data.title,
                          textAlign: TextAlign.center,
                          style: _heading,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        data.message,
                        textAlign: TextAlign.center,
                        style: _body,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        key: const ValueKey('kyc-receipt-timeline'),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF171617),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF262429)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _TimelineItem(
                              title: 'Banking request',
                              status: 'Recorded',
                              complete: true,
                              last: false,
                            ),
                            _TimelineItem(
                              title: 'Provider confirmation',
                              status: data.stage == KycReceiptStage.ready
                                  ? 'Confirmed'
                                  : data.stage == KycReceiptStage.review
                                  ? 'Needs review'
                                  : data.requiresConsent
                                  ? 'Consent required'
                                  : 'Awaiting update',
                              complete: data.stage == KycReceiptStage.ready,
                              last: false,
                            ),
                            _TimelineItem(
                              title: 'Banking setup',
                              status: data.stage == KycReceiptStage.ready
                                  ? 'Verified'
                                  : data.stage == KycReceiptStage.review
                                  ? 'Needs review'
                                  : 'In progress',
                              complete: data.stage == KycReceiptStage.ready,
                              last: true,
                            ),
                          ],
                        ),
                      ),
                      if (data.warning != null) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            data.warning!,
                            textAlign: TextAlign.center,
                            style: _body.copyWith(
                              color: const Color(0xFFFFB49D),
                            ),
                          ),
                        ),
                      ],
                      if (data.requiresConsent) ...[
                        const SizedBox(height: 16),
                        TextButton(
                          key: const ValueKey('kyc-receipt-consent'),
                          onPressed: _settled
                              ? null
                              : () => _settle(KycReceiptAction.consent),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            textStyle: _action,
                          ),
                          child: const Text(
                            'Continue consent',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                      TextButton(
                        key: const ValueKey('kyc-receipt-refresh'),
                        onPressed: _settled
                            ? null
                            : () => _settle(KycReceiptAction.refresh),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          textStyle: _action,
                        ),
                        child: const Text(
                          'Refresh status',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const ValueKey('kyc-receipt-home'),
                        onPressed: _settled
                            ? null
                            : () => _settle(KycReceiptAction.home),
                        style: FilledButton.styleFrom(
                          backgroundColor: Brand.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: _action,
                        ),
                        child: Text(
                          widget.homeLabel,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _heading = TextStyle(
    fontFamily: 'Geist',
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const _body = TextStyle(
    fontFamily: 'Geist',
    fontSize: 15,
    height: 20 / 15,
    color: Color(0xFFC8C8C9),
  );
  static const _action = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
  );
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.title,
    required this.status,
    required this.complete,
    required this.last,
  });
  final String title, status;
  final bool complete, last;
  @override
  Widget build(BuildContext context) {
    final color = complete ? const Color(0xFF4CAF50) : Brand.primary;
    return Semantics(
      label: '$title: $status',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 16,
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: complete ? color : Colors.transparent,
                      border: Border.all(color: color),
                    ),
                  ),
                  if (!last) Expanded(child: Container(width: 2, color: color)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 14,
                        height: 20 / 14,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status,
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 13,
                        height: 18 / 13,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
