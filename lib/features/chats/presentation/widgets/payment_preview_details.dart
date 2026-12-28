import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../data/chat_models.dart';
import '../../data/payment_preview.dart';

class PaymentPreviewDetails extends StatelessWidget {
  const PaymentPreviewDetails({super.key, required this.product});
  final ChatProduct product;

  @override
  Widget build(BuildContext context) {
    final preview = product.preview;
    if (preview == null && product.specifications.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF171719),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: switch (preview?.mode) {
          null => [
            const _Heading('Product specifications'),
            for (final entry in product.specifications.entries)
              PaymentDetailRow(entry.key, entry.value),
          ],
          PaymentPreviewMode.retail => [
            const _Heading('Your selection'),
            if (preview!.selection.isNotEmpty) ...[
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final entry in preview.selection.entries)
                    _Caption('${entry.key}: ${entry.value}'),
                ],
              ),
              const Divider(color: Brand.outline, height: 20),
            ],
            for (final entry in product.specifications.entries)
              PaymentDetailRow(entry.key, entry.value),
            if (preview.delivery != null) ...[
              const SizedBox(height: 8),
              const _Heading('Delivery & returns'),
              _Caption(preview.delivery!),
            ],
          ],
          PaymentPreviewMode.flight => [
            PaymentDetailRow(
              [preview!.flightNumber, preview.stops].nonNulls.join(' • '),
              preview.duration ?? '',
              total: true,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (preview.departure != null)
                  Expanded(child: _Airport(preview.departure!, arrival: false)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Image.asset(
                    'assets/icons/chat/flight.png',
                    width: 24,
                    height: 24,
                    color: Brand.primary,
                  ),
                ),
                if (preview.arrival != null)
                  Expanded(child: _Airport(preview.arrival!, arrival: true)),
              ],
            ),
            if (preview.travellers != null || preview.baggage != null)
              const Divider(color: Brand.outline, height: 20),
            if (preview.travellers != null) _Heading(preview.travellers!),
            if (preview.baggage != null) _Caption(preview.baggage!),
          ],
          PaymentPreviewMode.subscription || PaymentPreviewMode.software => [
            if (preview!.plan != null)
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _Heading(preview.plan!)),
                    if (preview.seats != null) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * .3,
                        ),
                        child: _Caption(preview.seats!, align: TextAlign.end),
                      ),
                    ],
                  ],
                ),
              ),
            if (preview.attributes.isNotEmpty) ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      constraints.maxWidth < 260 ||
                      MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;
                  final width = stacked
                      ? constraints.maxWidth
                      : (constraints.maxWidth - 20) / 2;
                  return Wrap(
                    spacing: 20,
                    runSpacing: 12,
                    children: [
                      for (final entry in preview.attributes.entries)
                        SizedBox(
                          width: width,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.value,
                                style: const TextStyle(
                                  color: Brand.onSurface,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Caption(entry.key),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
              const Divider(color: Brand.outline, height: 20),
            ],
            if (preview.billing != null)
              PaymentDetailRow('Billing', preview.billing!),
            if (preview.period != null) _Caption(preview.period!),
            if (preview.features.isNotEmpty) ...[
              const Divider(color: Brand.outline, height: 20),
              for (final feature in preview.features)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check, color: Brand.success, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: _Caption(feature)),
                    ],
                  ),
                ),
            ],
            if (preview.renewalDate != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Brand.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/icons/chat/schedule.png',
                      width: 20,
                      height: 20,
                      color: Brand.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Next renewal • ${preview.renewalDate}',
                            style: const TextStyle(
                              fontFamilyFallback: ['Inter'],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (preview.recurringAmount != null)
                            _Caption(_recurringPrice(product, preview)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        },
      ),
    );
  }
}

String recurringPrice(ChatProduct product) =>
    _recurringPrice(product, product.preview!);

String _recurringPrice(ChatProduct product, PaymentPreview preview) {
  final interval = switch (preview.billing?.toLowerCase()) {
    'monthly' => 'month',
    'yearly' || 'annually' => 'year',
    'weekly' => 'week',
    final value => value,
  };
  return '${chatMoney(preview.recurringAmount!, product.currency)}'
      '${interval == null ? '' : ' / $interval'}';
}

class _Airport extends StatelessWidget {
  const _Airport(this.endpoint, {required this.arrival});
  final FlightEndpoint endpoint;
  final bool arrival;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: arrival
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      _Caption(
        [arrival ? 'Arrival' : 'Departure', endpoint.note].nonNulls.join(' • '),
        align: arrival ? TextAlign.end : TextAlign.start,
      ),
      const SizedBox(height: 2),
      Text(
        endpoint.code,
        style: const TextStyle(
          fontFamilyFallback: ['Inter'],
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      _Caption(
        endpoint.airport,
        align: arrival ? TextAlign.end : TextAlign.start,
      ),
      _Caption(endpoint.date, align: arrival ? TextAlign.end : TextAlign.start),
      Text(
        endpoint.time,
        textAlign: arrival ? TextAlign.end : TextAlign.start,
        style: const TextStyle(
          fontFamilyFallback: ['Inter'],
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontFamilyFallback: ['Inter'],
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text, {this.align = TextAlign.start});
  final String text;
  final TextAlign align;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: const TextStyle(
      fontFamilyFallback: ['Inter'],
      color: Brand.onSurfaceVariant,
      fontSize: 11,
      height: 1.4,
    ),
  );
}

class PaymentDetailRow extends StatelessWidget {
  const PaymentDetailRow(
    this.label,
    this.value, {
    super.key,
    this.total = false,
  });
  final String label, value;
  final bool total;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamilyFallback: const ['Inter'],
              color: total ? Colors.white : Brand.onSurfaceVariant,
              fontSize: total ? 14 : 12,
              fontWeight: total ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamilyFallback: const ['Inter'],
              color: Colors.white,
              fontSize: total ? 16 : 12,
              fontWeight: total ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}
