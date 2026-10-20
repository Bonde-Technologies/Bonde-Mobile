import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/error_view.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'receipt_exporter.dart';
import 'transaction_detail_screen.dart';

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
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Transaction help',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Current status: ${_transaction!.statusLabel}.\nWhen contacting Bonde support, include this transaction ID and receipt so your payment can be traced.',
            ),
            const SizedBox(height: 16),
            SelectableText(_transaction!.id),
            const SizedBox(height: 16),
            BondeButton.outlined(
              onPressed: () => copyTransactionValue(_transaction!.id),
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
    body: BondeRefreshable(
      onRefresh: _load,
      padding: const EdgeInsets.all(20),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  key: _receiptKey,
                  child: ColoredBox(
                    color: Brand.background,
                    child: ClipPath(
                      clipper: const ReceiptJaggedClipper(),
                      child: Container(
                        color: Brand.surfaceContainer,
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Bonde',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Brand.primary,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _transaction!.formattedAmount,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Transaction ${_transaction!.statusLabel.toLowerCase()}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: transactionColor(_transaction!),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 16),
                            const Text(
                              'Transaction Details',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            for (final row in _transaction!.details)
                              TransactionDetailRow(detail: row),
                            TransactionDetailRow(
                              detail: TransactionDetail(
                                'Date and time',
                                transactionDate(_transaction!),
                              ),
                            ),
                            const Divider(),
                            const SizedBox(height: 16),
                            const Text(
                              'Payment Summary',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            TransactionDetailRow(
                              detail: TransactionDetail(
                                _transaction!.statusLabel == 'Successful'
                                    ? (_transaction!.isCredit
                                          ? 'Total credited'
                                          : 'Total debited')
                                    : 'Transaction amount',
                                _transaction!.formattedAmount,
                              ),
                            ),
                            TransactionDetailRow(
                              detail: TransactionDetail(
                                'Currency',
                                _transaction!.currency,
                              ),
                            ),
                            TransactionDetailRow(
                              detail: TransactionDetail(
                                'Transaction ID',
                                _transaction!.id,
                                copy: true,
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Bonde transaction record',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Brand.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    BondeButton.outlined(
                      onPressed: _sharing ? null : () => _share(false),
                      expanded: false,
                      icon: Icons.image_outlined,
                      label: 'Share image',
                      labelFontSize: 13,
                    ),
                    BondeButton.outlined(
                      onPressed: _sharing ? null : () => _share(true),
                      expanded: false,
                      icon: Icons.picture_as_pdf_outlined,
                      label: 'Share PDF',
                      labelFontSize: 13,
                    ),
                  ],
                ),
                if (_sharing)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                const SizedBox(height: 8),
                BondeButton.text(
                  onPressed: _help,
                  label: 'Something not right? Get help',
                  labelFontSize: 12,
                ),
              ],
            ),
    ),
  );
}

class ReceiptJaggedClipper extends CustomClipper<Path> {
  const ReceiptJaggedClipper();
  @override
  Path getClip(Size size) {
    final path = Path()..lineTo(0, size.height - 8);
    final teeth = (size.width / 12).ceil();
    final width = size.width / teeth;
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo((i + .5) * width, size.height)
        ..lineTo((i + 1) * width, size.height - 8);
    }
    return path
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant ReceiptJaggedClipper oldClipper) => false;
}
