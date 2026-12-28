import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../data/ai_credit_usage.dart';
import 'ai_checkout_widgets.dart';

class AiCreditPanel extends StatelessWidget {
  const AiCreditPanel({
    super.key,
    required this.usage,
    required this.onBuy,
    required this.onPlan,
    required this.onRefresh,
  });
  final AiCreditUsage? usage;
  final VoidCallback onBuy, onPlan, onRefresh;
  @override
  Widget build(BuildContext context) {
    final u = usage;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(value),
        ],
      ),
    );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Brand.onSurfaceVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              u == null
                  ? 'AI credits unavailable'
                  : u.premium
                  ? 'Your plan AI credits'
                  : 'Welcome AI credits',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            if (u != null) ...[
              Text(
                '${u.available} remaining',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (u.progress != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${u.used} of ${u.allowance} used · ${(u.progress! * 100).round()}% used',
                  style: const TextStyle(
                    color: Brand.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: u.progress,
                    minHeight: 7,
                    color: Brand.primary,
                    backgroundColor: Brand.outline,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              row('Welcome credits', '${u.value('welcome')}'),
              row('Plan credits', '${u.value('plan')}'),
              row('Purchased credits', '${u.value('purchased')}'),
              row('Total available', '${u.available}'),
              const Text(
                'One credit per paid AI reply. Purchased credits do not expire. Wallet funds are separate.',
                style: TextStyle(color: Brand.onSurfaceVariant, fontSize: 12),
              ),
            ] else
              TextButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry credit check'),
              ),
            const SizedBox(height: 20),
            FilledButton(
              style: aiPrimaryStyle(),
              onPressed: onPlan,
              child: Text(
                u?.premium == true ? 'Manage plan' : 'Explore Premium',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: onBuy, child: const Text('Buy credits')),
          ],
        ),
      ),
    );
  }
}
