/// A server-saved default shipping address. Recipient details stay on the profile.
class DeliveryAddress {
  const DeliveryAddress({
    required this.street,
    this.addressLine2 = '',
    required this.city,
    required this.region,
    required this.country,
    this.postalCode = '',
  });

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) =>
      DeliveryAddress(
        street: json['street'] as String,
        addressLine2: json['addressLine2'] as String? ?? '',
        city: json['city'] as String,
        region: json['region'] as String,
        country: json['country'] as String,
        postalCode: json['postalCode'] as String? ?? '',
      );

  final String street, addressLine2, city, region, country, postalCode;
  static const limits = {
    'street': 255,
    'addressLine2': 255,
    'city': 100,
    'region': 100,
    'country': 100,
    'postalCode': 32,
  };
  Map<String, dynamic> toJson() => {
    'street': street,
    'addressLine2': addressLine2,
    'city': city,
    'region': region,
    'country': country,
    'postalCode': postalCode,
  };
  bool get isComplete =>
      [street, city, region, country].every((s) => s.trim().isNotEmpty);
  String get formatted => [
    street,
    addressLine2,
    '$city, $region',
    postalCode,
    country,
  ].where((s) => s.isNotEmpty).join('\n');
}
