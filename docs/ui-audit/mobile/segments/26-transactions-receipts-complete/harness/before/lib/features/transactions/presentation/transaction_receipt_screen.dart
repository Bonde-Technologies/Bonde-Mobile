import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_detail_row.dart';
import 'package:bonde/core/widgets/bonde_load_more_indicator.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/cards/presentation/widgets/card_png_icon.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'receipt_exporter.dart';
import 'transaction_detail_screen.dart';
import 'transaction_skeletons.dart';
import 'transaction_style.dart';

class TransactionReceiptScreen extends StatefulWidget {
  const TransactionReceiptScreen({
    super.key,
    required this.transactionId,
    this.repository,
    this.exporter,
  });
  final String transactionId;
  final TransactionsRepository? repository;
  final ReceiptExporter? exporter;
  @override
  State<TransactionReceiptScreen> createState() =>
      _TransactionReceiptScreenState();
}

class _TransactionReceiptScreenState extends State<TransactionReceiptScreen> {
  late final _repository = widget.repository ?? transactionsRepository();
  late final _exporter = widget.exporter ?? ReceiptExporter();
  final _receiptKey = GlobalKey();
  TransactionRecord? _transaction;
  String? _error;
  bool _loading = true, _sharing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_sharing) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final transaction = await _repository.get(widget.transactionId);
      if (mounted) setState(() => _transaction = transaction);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load this receipt.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _share(bool pdf) async {
    if (_sharing) return;
    final record = _transaction!;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    ui.Image? image;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          _receiptKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Receipt image unavailable');
      if (!mounted) return;
      await _exporter.share(
        data.buffer.asUint8List(),
        id: record.id,
        pdf: pdf,
        origin: origin,
      );
    } catch (_) {
      if (mounted) {
        getIt<UiFeedbackService>().showSnackBar(
          'Could not share the receipt. Please try again.',
        );
      }
    } finally {
      image?.dispose();
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _help() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .8,
      maxWidth: BondeMetrics.maxContentWidth,
    ),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.dsW(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Transaction help',
              style: TextStyle(
                fontSize: context.dsSp(20),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.dsH(12)),
            Text(
              'Current status: ${_transaction!.statusLabel}.\nWhen contacting Bonde support, include this transaction ID and receipt so your payment can be traced.',
            ),
            SizedBox(height: context.dsH(16)),
            SelectableText(_transaction!.id),
            SizedBox(height: context.dsH(16)),
            BondeButton.outlined(
              onPressed: () => copyBondeValue(_transaction!.id),
              label: 'Copy transaction ID',
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Transaction Receipt',
    toolbarHeight: context.dsH(76),
    titleStyle: TextStyle(
      fontSize: context.dsSp(16),
      fontWeight: FontWeight.w600,
    ),
    leading: Padding(
      padding: EdgeInsets.only(left: context.dsW(12)),
      child: Center(
        child: BondeBackButton(
          size: 36,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(
                  AppRoutes.transactionDetail.withArg(widget.transactionId),
                ),
        ),
      ),
    ),
    background: const BondeSolidBackground(color: TransactionColors.background),
    body: BondeRefreshable(
      onRefresh: _load,
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(20),
        vertical: context.dsH(24),
      ),
      child: _loading
          ? const TransactionReceiptSkeleton()
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  key: _receiptKey,
                  child: TransactionReceiptPaper(transaction: _transaction!),
                ),
                SizedBox(height: context.dsH(28)),
                Row(
                  children: [
                    Expanded(
                      child: BondeButton.outlined(
                        onPressed: _sharing ? null : () => _share(false),
                        label: 'Share image',
                        labelFontSize: 13,
                        leading: const CardPngIcon(
                          'assets/icons/transaction/picture.png',
                          color: Brand.primary,
                          size: 18,
                        ),
                        backgroundColor: TransactionColors.surface,
                        borderColor: TransactionColors.border,
                        borderRadius: 16,
                      ),
                    ),
                    SizedBox(width: context.dsW(12)),
                    Expanded(
                      child: BondeButton.outlined(
                        onPressed: _sharing ? null : () => _share(true),
                        label: 'Share PDF',
                        labelFontSize: 13,
                        leading: const CardPngIcon(
                          'assets/icons/transaction/file.png',
                          color: Brand.primary,
                          size: 18,
                        ),
                        backgroundColor: TransactionColors.surface,
                        borderColor: TransactionColors.border,
                        borderRadius: 16,
                      ),
                    ),
                  ],
                ),
                if (_sharing)
                  Padding(
                    padding: EdgeInsets.all(context.dsW(12)),
                    child: const BondeLoadMoreIndicator(),
                  ),
                SizedBox(height: context.dsH(20)),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Something not right? ',
                      style: TextStyle(
                        color: TransactionColors.muted,
                        fontSize: context.dsSp(11),
                      ),
                    ),
                    TextButton(
                      onPressed: _help,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: context.dsW(2),
                        ),
                      ),
                      child: Text(
                        'Get help',
                        style: TextStyle(
                          fontSize: context.dsSp(11),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    ),
  );
}

/// Printer slot and paper are captured together for image/PDF sharing.
class TransactionReceiptPaper extends StatelessWidget {
  const TransactionReceiptPaper({super.key, required this.transaction});
  final TransactionRecord transaction;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: TransactionColors.background,
    child: Stack(
      children: [
        Container(
          height: context.dsH(48),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(context.dsR(12)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF202022), Color(0xFF18181A)],
            ),
            border: Border.all(color: TransactionColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .35),
                blurRadius: context.dsR(16),
                offset: Offset(0, context.dsH(8)),
              ),
            ],
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.all(context.dsW(9)),
              child: Container(
                height: context.dsH(11),
                decoration: BoxDecoration(
                  color: const Color(0xFF101010),
                  borderRadius: BorderRadius.circular(context.dsR(8)),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.dsW(12),
            context.dsH(18),
            context.dsW(12),
            0,
          ),
          child: ClipPath(
            clipper: ReceiptJaggedClipper(
              toothWidth: context.dsW(12),
              toothHeight: context.dsH(8),
            ),
            child: Container(
              decoration: const BoxDecoration(color: TransactionColors.surface),
              padding: EdgeInsets.fromLTRB(
                context.dsW(20),
                context.dsH(22),
                context.dsW(20),
                context.dsH(32),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/logo/logo.png',
                      width: context.dsW(82),
                      height: context.dsH(27),
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(height: context.dsH(30)),
                  Text(
                    transaction.formattedAmount,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: context.dsSp(28),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        switch (transaction.statusLabel) {
                          'Successful' => Icons.check_circle,
                          'Pending' => Icons.schedule,
                          _ => Icons.cancel,
                        },
                        color: transactionColor(transaction),
                        size: context.dsW(14),
                      ),
                      SizedBox(width: context.dsW(6)),
                      Flexible(
                        child: Text(
                          'Transaction ${transaction.statusLabel.toLowerCase()}',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: context.dsSp(12)),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: context.dsH(30)),
                  const TransactionDivider(),
                  SizedBox(height: context.dsH(16)),
                  Text(
                    'Transaction Details',
                    style: TextStyle(
                      fontSize: context.dsSp(13),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  for (final row in transaction.receiptDetails)
                    TransactionDetailRow(fontSize: 12, detail: row),
                  TransactionDetailRow(
                    fontSize: 12,
                    detail: TransactionDetail(
                      'Date and time',
                      transactionDate(transaction),
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  const TransactionDivider(),
                  SizedBox(height: context.dsH(16)),
                  Text(
                    'Payment Summary',
                    style: TextStyle(
                      fontSize: context.dsSp(13),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  TransactionDetailRow(
                    fontSize: 12,
                    detail: TransactionDetail(
                      transaction.statusLabel == 'Successful'
                          ? (transaction.isCredit
                                ? 'Total credited'
                                : 'Total debited')
                          : 'Transaction amount',
                      transaction.formattedAmount,
                    ),
                  ),
                  TransactionDetailRow(
                    fontSize: 12,
                    detail: TransactionDetail(
                      'Transaction ID',
                      transaction.reference,
                      copy: true,
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  const TransactionDivider(),
                  SizedBox(height: context.dsH(20)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: context.dsW(14),
                        color: TransactionColors.muted,
                      ),
                      SizedBox(width: context.dsW(8)),
                      Flexible(
                        child: Text(
                          transaction.statusLabel == 'Successful'
                              ? 'Securely processed by Bonde'
                              : 'Bonde transaction record',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: TransactionColors.muted,
                            fontSize: context.dsSp(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class ReceiptJaggedClipper extends CustomClipper<Path> {
  const ReceiptJaggedClipper({this.toothWidth = 12, this.toothHeight = 8});
  final double toothWidth, toothHeight;
  @override
  Path getClip(Size size) {
    final path = Path()..lineTo(0, size.height - toothHeight);
    final teeth = (size.width / toothWidth).ceil();
    final width = size.width / teeth;
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo((i + .5) * width, size.height)
        ..lineTo((i + 1) * width, size.height - toothHeight);
    }
    return path
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant ReceiptJaggedClipper oldClipper) =>
      toothWidth != oldClipper.toothWidth ||
      toothHeight != oldClipper.toothHeight;
}
