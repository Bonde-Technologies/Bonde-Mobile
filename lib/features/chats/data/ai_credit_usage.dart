/// Each usage percentage has the same cohort as its denominator.
class AiCreditUsage {
  const AiCreditUsage(this.data);
  final Map<String, dynamic> data;
  int value(String key) => (data[key] as num? ?? 0).toInt();
  String get plan => switch (data['accountPlan']) {
    'FREE' => 'Free',
    'PREMIUM' => 'Premium',
    _ => 'AI Assistant',
  };
  int get available =>
      data['spendable'] is num ? value('spendable') : value('total');
  bool get premium => data['accountPlan'] == 'PREMIUM';
  int get allowance => value(premium ? 'granted' : 'welcomeAllowance');
  int get used => premium
      ? value('used')
      : (allowance - value('welcome')).clamp(0, allowance);
  double? get progress => allowance > 0 ? (used / allowance).clamp(0, 1) : null;
}
