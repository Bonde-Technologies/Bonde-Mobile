import 'capture_common.dart';
import 'before/lib/features/profile/presentation/support_screens.dart';
import 'before/lib/features/transactions/presentation/transaction_receipt_screen.dart';

void main() => captures(
  'before',
  () => const AboutScreen(),
  (repo, id) => TransactionReceiptScreen(transactionId: id, repository: repo),
);
