import 'package:bonde/features/chats/data/chat_models.dart';

final previewSamples = <String, Map<String, dynamic>>{
  'RETAIL': {
    'mode': 'RETAIL',
    'subtitle': 'One-time purchase',
    'selection': {'Color': 'Cream', 'Size': 'M', 'Quantity': '1'},
    'delivery': 'Standard delivery • arrives 20–22 Oct 2026',
    'breakdown': r'Item $79.00 + delivery $5.00 + tax $6.32',
  },
  'FLIGHT': {
    'mode': 'FLIGHT',
    'subtitle': 'One-way flight',
    'flightNumber': 'BA 178',
    'stops': 'Nonstop',
    'duration': '7h 00m',
    'departure': {
      'code': 'JFK',
      'airport': 'John F. Kennedy',
      'date': '20 Oct 2026',
      'time': '21:30 EDT',
    },
    'arrival': {
      'code': 'LHR',
      'airport': 'London Heathrow',
      'date': '21 Oct 2026',
      'time': '09:30 BST',
      'note': 'next day',
    },
    'travellers': '1 adult • Economy Standard',
    'baggage': 'Baggage: 1 cabin bag + personal item; 1 checked bag included.',
    'breakdown': r'Fare $540.00 + taxes & fees $80.00',
  },
  'SUBSCRIPTION': {
    'mode': 'SUBSCRIPTION',
    'subtitle': 'Recurring subscription',
    'plan': 'Premium plan',
    'attributes': {
      'Streaming resolution': '4K + HDR',
      'Simultaneous streams': '4 screens',
    },
    'billing': 'Monthly',
    'period': 'First month: 20 Oct–19 Nov 2026 • ad-free',
    'recurringAmount': '22.00',
    'renewalDate': '20 Nov 2026',
    'autoRenew': true,
    'renewalTerms':
        'Renews automatically. Cancel before renewal in billing settings.',
    'breakdown': r'First month $22.00 • tax included',
  },
  'SOFTWARE': {
    'mode': 'SOFTWARE',
    'subtitle': 'Recurring software license',
    'plan': 'Pro • individual plan',
    'seats': '1 seat',
    'billing': 'Monthly',
    'period': '20 Oct–19 Nov 2026',
    'features': [
      'Premium templates & stock assets',
      'Brand Kit & background remover',
      '1 TB cloud storage',
    ],
    'recurringAmount': '15.00',
    'breakdown': r'First month $15.00 • tax included',
  },
};

ChatProduct previewProduct(String mode) => ChatProduct.fromJson({
  'id': 'item-$mode',
  'title': switch (mode) {
    'RETAIL' => 'Relaxed cotton shirt',
    'FLIGHT' => 'New York to London',
    'SUBSCRIPTION' => 'Premium subscription',
    _ => 'Canva Pro',
  },
  'merchant': switch (mode) {
    'RETAIL' => 'Cosmos',
    'FLIGHT' => 'British Airways',
    'SUBSCRIPTION' => 'Netflix',
    _ => 'Canva',
  },
  'amount': switch (mode) {
    'RETAIL' => '90.32',
    'FLIGHT' => '620.00',
    'SUBSCRIPTION' => '22.00',
    _ => '15.00',
  },
  'currency': 'USD',
  'authorizedLimit': '650.00',
  'approvalId': 'approval-$mode',
  'specifications': mode == 'RETAIL'
      ? {'Material': '100% cotton', 'Fit': 'Relaxed'}
      : <String, String>{},
  'preview': previewSamples[mode],
});
