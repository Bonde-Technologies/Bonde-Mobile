import 'capture_common.dart';
import 'package:bonde/features/profile/presentation/support_screens.dart';
import 'package:bonde/features/transactions/presentation/transaction_receipt_screen.dart';

void main() => captures(
  'after',
  () => const AboutScreen(),
  (repo, id) => TransactionReceiptScreen(transactionId: id, repository: repo),
);
