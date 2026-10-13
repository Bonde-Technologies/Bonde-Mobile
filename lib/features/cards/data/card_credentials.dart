/// Kept separate from card/list models so credentials stay out of normal
/// model logging and are held only by the card widget displaying them.
class CardCredentials {
  const CardCredentials({required this.cardNumber, this.cvv});

  final String cardNumber;
  final String? cvv;

  factory CardCredentials.fromJson(Map<String, dynamic> json) =>
      CardCredentials(
        cardNumber: json['cardNumber'] as String,
        cvv: json['cvv'] as String?,
      );

  bool get canCopyNumber => RegExp(r'^\d{12,19}$').hasMatch(cardNumber);

  String get formattedNumber {
    if (!canCopyNumber) return cardNumber;
    return RegExp(
      r'.{1,4}',
    ).allMatches(cardNumber).map((m) => m.group(0)!).join(' ');
  }
}
