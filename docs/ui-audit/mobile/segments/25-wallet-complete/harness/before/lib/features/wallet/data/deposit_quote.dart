class DepositQuote {
  DepositQuote.fromJson(Map<String, dynamic> json)
    : walletCredit = json['walletCredit'] as String,
      bondeFee = json['bondeFee'] as String,
      flutterwaveFee = json['flutterwaveFee'] as String,
      vat = json['vat'] as String,
      totalToSend = json['totalToSend'] as String {
    int minor(String value) {
      if (!RegExp(r'^\d+\.\d{2}$').hasMatch(value)) {
        throw const FormatException('Invalid deposit fee quote');
      }
      return int.parse(value.replaceAll('.', ''));
    }

    if (json['currency'] != 'NGN' ||
        json['feeBearer'] != 'customer' ||
        minor(walletCredit) <= 0 ||
        minor(totalToSend) !=
            minor(walletCredit) +
                minor(bondeFee) +
                minor(flutterwaveFee) +
                minor(vat)) {
      throw const FormatException('Invalid deposit fee quote');
    }
  }
  final String walletCredit;
  final String bondeFee;
  final String flutterwaveFee;
  final String vat;
  final String totalToSend;
}
