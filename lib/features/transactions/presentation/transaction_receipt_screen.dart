import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_amount.dart';
import '../../../core/widgets/bonde_back_button.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_load_more_indicator.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../cards/presentation/widgets/card_png_icon.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'receipt_exporter.dart';
import 'transaction_detail_screen.dart';
import 'transaction_ownership.dart';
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

class _TransactionReceiptScreenState extends State<TransactionReceiptScreen>
    with TransactionOwnedState<TransactionReceiptScreen> {
  late final _repository = widget.repository ?? transactionsRepository();
  late final _exporter = widget.exporter ?? ReceiptExporter();
  final _receiptKey = GlobalKey();
  TransactionRecord? _transaction;
  String? _error;
  bool _loading = true, _sharing = false;
  ApprovalActionOwner? _shareOwner;
  @override
  void dispose() {
    _shareOwner?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TransactionReceiptScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transactionId != widget.transactionId) {
      _shareOwner?.dispose();
      _shareOwner = null;
      _sharing = false;
      _transaction = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (!transactionOwned) return;
    final request = beginTransactionRead();
    if (_sharing) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final transaction = await _repository.get(widget.transactionId);
      if (!transactionReadCurrent(request)) return;
      if (transaction.id != widget.transactionId) {
        throw const FormatException('Transaction identity mismatch');
      }
      if (transactionReadCurrent(request)) {
        setState(() => _transaction = transaction);
      }
    } catch (error) {
      if (transactionReadCurrent(request)) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load this receipt.',
        );
      }
    } finally {
      if (transactionReadCurrent(request)) setState(() => _loading = false);
    }
  }

  Future<void> _share(bool pdf) async {
    if (_sharing || !transactionOwned || _transaction == null) return;
    final owner = _shareOwner = ApprovalActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    final record = _transaction!;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    ui.Image? image;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted ||
          !owner.active ||
          _transaction?.id != record.id ||
          widget.transactionId != record.id) {
        return;
      }
      final boundary =
          _receiptKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Receipt image unavailable');
      if (!mounted ||
          !owner.active ||
          _transaction?.id != record.id ||
          widget.transactionId != record.id) {
        return;
      }
      await withReceiptExportOwner(
        () => owner.active && _transaction?.id == record.id,
        () => _exporter.share(
          data.buffer.asUint8List(),
          id: record.id,
          pdf: pdf,
          origin: origin,
        ),
      );
    } catch (_) {
      if (mounted && owner.active) {
        getIt<UiFeedbackService>().showSnackBar(
          'Could not share the receipt. Please try again.',
        );
      }
    } finally {
      image?.dispose();
      owner.dispose();
      if (identical(_shareOwner, owner)) {
        _shareOwner = null;
        if (transactionOwned) setState(() => _sharing = false);
      }
    }
  }

  Future<void> _help() async {
    if (_sharing || !transactionOwned || _transaction == null) return;
    final record = _transaction!;
    final owner = ApprovalActionOwner(context);
    try {
      if (!owner.active) return;
      var closed = false;
      final contact = await owner.navigate(
        () => showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (sheet) => TransactionSessionGuard(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Transaction help',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Current status: ${record.statusLabel}. Include this transaction ID when contacting support. Support can investigate;this does not change the payment status.',
                  ),
                  const SizedBox(height: 16),
                  SelectableText(record.id),
                  const SizedBox(height: 16),
                  TransactionDetailRow(
                    detail: TransactionDetail(
                      'Transaction ID',
                      record.id,
                      copy: true,
                    ),
                  ),
                  BondeButton.primary(
                    label: 'Contact support',
                    borderRadius: 28,
                    onPressed: () {
                      if (closed ||
                          !sheet.mounted ||
                          ModalRoute.of(sheet)?.isCurrent != true) {
                        return;
                      }
                      closed = true;
                      Navigator.pop(sheet, true);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (!mounted || !owner.active || contact != true) return;
      await owner.navigate(
        () => context.push<void>('${AppRoutes.profile}/support'),
      );
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => TransactionScaffold(
    title: 'Transaction Receipt',
    toolbarHeight: 56,
    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    leading: Padding(
      padding: const EdgeInsets.only(left: 12),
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: _loading
          ? const TransactionReceiptSkeleton()
          : _error != null
          ? TransactionErrorView(message: _error!, onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  key: _receiptKey,
                  child: TransactionReceiptPaper(
                    transaction: _transaction!,
                    exporting: _sharing,
                  ),
                ),
                const SizedBox(height: 28),
                Flex(
                  direction: MediaQuery.textScalerOf(context).scale(1) > 1.3
                      ? Axis.vertical
                      : Axis.horizontal,
                  children: [
                    Flexible(
                      flex: MediaQuery.textScalerOf(context).scale(1) > 1.3
                          ? 0
                          : 1,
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
                    const SizedBox(width: 12, height: 12),
                    Flexible(
                      flex: MediaQuery.textScalerOf(context).scale(1) > 1.3
                          ? 0
                          : 1,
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
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: BondeLoadMoreIndicator(),
                  ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Something not right? ',
                      style: TextStyle(
                        color: TransactionColors.muted,
                        fontSize: 11,
                      ),
                    ),
                    TextButton(
                      onPressed: _sharing ? null : _help,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                      ),
                      child: const Text(
                        'Get help',
                        style: TextStyle(
                          fontSize: 11,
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
  const TransactionReceiptPaper({
    super.key,
    required this.transaction,
    this.exporting = false,
  });
  final TransactionRecord transaction;
  final bool exporting;
  static const amountStyle = TextStyle(
    fontFamily: 'Inter',
    fontSize: 28,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: TransactionColors.background,
    child: Stack(
      children: [
        Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF202022), Color(0xFF18181A)],
            ),
            border: Border.all(color: TransactionColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .35),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Container(
                height: 11,
                decoration: BoxDecoration(
                  color: const Color(0xFF101010),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 0),
          child: ClipPath(
            clipper: const ReceiptJaggedClipper(toothWidth: 12, toothHeight: 8),
            child: Container(
              decoration: const BoxDecoration(color: TransactionColors.surface),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: VectorGraphic(
                      loader: AssetBytesLoader(
                        'assets/logo/receipt-wordmark.svg.vec',
                      ),
                      semanticsLabel: 'Bonde',
                      width: 78.79,
                      height: 24.48,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (exporting)
                    // The shared document must include the entire amount,
                    // irrespective of the on-screen horizontal scroll offset.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        transaction.formattedAmount,
                        softWrap: false,
                        textScaler: TextScaler.noScaling,
                        style: amountStyle,
                      ),
                    )
                  else
                    BondeAmount(
                      transaction.formattedAmount,
                      center: true,
                      style: amountStyle,
                    ),
                  const SizedBox(height: 8),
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
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Transaction ${transaction.statusLabel.toLowerCase()}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const TransactionDivider(),
                  const SizedBox(height: 16),
                  const Text(
                    'Transaction Details',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  for (final row in transaction.receiptDetails)
                    TransactionDetailRow(fontSize: 12, detail: row),
                  TransactionDetailRow(
                    fontSize: 12,
                    detail: TransactionDetail(
                      'Date and time',
                      transactionDate(transaction),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const TransactionDivider(),
                  const SizedBox(height: 16),
                  const Text(
                    'Payment Summary',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 8),
                  const TransactionDivider(),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: TransactionColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          transaction.statusLabel == 'Successful'
                              ? 'Securely processed by Bonde'
                              : 'Bonde transaction record',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: TransactionColors.muted,
                            fontSize: 10,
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
