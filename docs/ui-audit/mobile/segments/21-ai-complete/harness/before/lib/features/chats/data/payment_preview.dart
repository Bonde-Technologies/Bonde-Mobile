enum PaymentPreviewMode { retail, flight, subscription, software }

/// Display metadata supplied by the backend. The product amount remains the
/// payable total; a recurring rate or price breakdown never replaces it.
class PaymentPreview {
  const PaymentPreview({
    required this.mode,
    this.subtitle,
    this.breakdown,
    this.selection = const {},
    this.delivery,
    this.flightNumber,
    this.stops,
    this.duration,
    this.departure,
    this.arrival,
    this.travellers,
    this.baggage,
    this.plan,
    this.seats,
    this.billing,
    this.period,
    this.attributes = const {},
    this.features = const [],
    this.recurringAmount,
    this.renewalDate,
    this.renewalTerms,
    this.autoRenew = false,
  });

  factory PaymentPreview.fromJson(Map<String, dynamic> json) => PaymentPreview(
    mode: switch (json['mode']) {
      'RETAIL' => PaymentPreviewMode.retail,
      'FLIGHT' => PaymentPreviewMode.flight,
      'SUBSCRIPTION' => PaymentPreviewMode.subscription,
      'SOFTWARE' => PaymentPreviewMode.software,
      _ => throw const FormatException('Unknown payment preview mode'),
    },
    subtitle: json['subtitle'] as String?,
    breakdown: json['breakdown'] as String?,
    selection: Map<String, String>.from(json['selection'] as Map? ?? const {}),
    delivery: json['delivery'] as String?,
    flightNumber: json['flightNumber'] as String?,
    stops: json['stops'] as String?,
    duration: json['duration'] as String?,
    departure: json['departure'] == null
        ? null
        : FlightEndpoint.fromJson(json['departure'] as Map<String, dynamic>),
    arrival: json['arrival'] == null
        ? null
        : FlightEndpoint.fromJson(json['arrival'] as Map<String, dynamic>),
    travellers: json['travellers'] as String?,
    baggage: json['baggage'] as String?,
    plan: json['plan'] as String?,
    seats: json['seats'] as String?,
    billing: json['billing'] as String?,
    period: json['period'] as String?,
    attributes: Map<String, String>.from(
      json['attributes'] as Map? ?? const {},
    ),
    features: List<String>.from(json['features'] as List? ?? const []),
    recurringAmount: json['recurringAmount'] as String?,
    renewalDate: json['renewalDate'] as String?,
    renewalTerms: json['renewalTerms'] as String?,
    autoRenew: json['autoRenew'] as bool? ?? false,
  );

  final PaymentPreviewMode mode;
  final String? subtitle, breakdown, delivery;
  final Map<String, String> selection, attributes;
  final String? flightNumber, stops, duration, travellers, baggage;
  final FlightEndpoint? departure, arrival;
  final String? plan, seats, billing, period;
  final List<String> features;
  final String? recurringAmount, renewalDate, renewalTerms;
  final bool autoRenew;
  bool get recurring =>
      mode == PaymentPreviewMode.subscription ||
      mode == PaymentPreviewMode.software;
}

class FlightEndpoint {
  const FlightEndpoint({
    required this.code,
    required this.airport,
    required this.date,
    required this.time,
    this.note,
  });
  factory FlightEndpoint.fromJson(Map<String, dynamic> json) => FlightEndpoint(
    code: json['code'] as String,
    airport: json['airport'] as String,
    date: json['date'] as String,
    time: json['time'] as String,
    note: json['note'] as String?,
  );
  // Display strings preserve the airport's local date, time and zone.
  final String code, airport, date, time;
  final String? note;
}
