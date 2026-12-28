/// One saved delivery address. Each address carries its own recipient contact so
/// different destinations can be delivered for different people.
class DeliveryAddress {
  const DeliveryAddress({
    this.id,
    this.recipientName = '',
    this.recipientPhone = '',
    required this.street,
    this.addressLine2 = '',
    required this.city,
    required this.region,
    this.lga = '',
    required this.country,
    this.postalCode = '',
    this.isDefault = false,
  });

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) =>
      DeliveryAddress(
        id: json['id'] as String?,
        recipientName: json['recipientName'] as String? ?? '',
        recipientPhone: json['recipientPhone'] as String? ?? '',
        street: json['street'] as String? ?? '',
        addressLine2: json['addressLine2'] as String? ?? '',
        city: json['city'] as String? ?? '',
        region: json['region'] as String? ?? '',
        lga: json['lga'] as String? ?? '',
        country: json['country'] as String? ?? '',
        postalCode: json['postalCode'] as String? ?? '',
        isDefault: json['isDefault'] as bool? ?? false,
      );

  final String? id;
  final String recipientName,
      recipientPhone,
      street,
      addressLine2,
      city,
      region,
      lga,
      country,
      postalCode;
  final bool isDefault;

  static const limits = {
    'recipientName': 100,
    'recipientPhone': 20,
    'street': 255,
    'addressLine2': 255,
    'city': 100,
    'region': 100,
    'lga': 100,
    'country': 100,
    'postalCode': 32,
  };

  Map<String, dynamic> toJson() => {
    'recipientName': recipientName,
    'recipientPhone': recipientPhone,
    'street': street,
    'addressLine2': addressLine2,
    'city': city,
    'region': region,
    'lga': lga,
    'country': country,
    'postalCode': postalCode,
  };

  /// Geographic completeness. Recipient contact is validated by the form and
  /// carried separately through the payment payload.
  bool get isComplete =>
      [street, city, region, country].every((s) => s.trim().isNotEmpty);

  /// City is derived from the LGA for Nigerian addresses, so the locality part
  /// must collapse duplicates; legacy rows may only have `city`.
  String get locality => [
    if (city.trim().isNotEmpty) city.trim(),
    if (lga.trim().isNotEmpty && lga.trim() != city.trim()) lga.trim(),
  ].join(', ');

  /// Single-line summary shown on saved-address cards, e.g.
  /// `12 Example street, Ikeja, Lagos`.
  String get preview =>
      [street, locality, region].where((s) => s.trim().isNotEmpty).join(', ');

  String get formatted => [
    street,
    addressLine2,
    locality,
    region,
    postalCode,
    country,
  ].where((s) => s.trim().isNotEmpty).join('\n');

  DeliveryAddress copyWith({
    String? id,
    String? recipientName,
    String? recipientPhone,
    String? street,
    String? addressLine2,
    String? city,
    String? region,
    String? lga,
    String? country,
    String? postalCode,
    bool? isDefault,
  }) => DeliveryAddress(
    id: id ?? this.id,
    recipientName: recipientName ?? this.recipientName,
    recipientPhone: recipientPhone ?? this.recipientPhone,
    street: street ?? this.street,
    addressLine2: addressLine2 ?? this.addressLine2,
    city: city ?? this.city,
    region: region ?? this.region,
    lga: lga ?? this.lga,
    country: country ?? this.country,
    postalCode: postalCode ?? this.postalCode,
    isDefault: isDefault ?? this.isDefault,
  );
}
