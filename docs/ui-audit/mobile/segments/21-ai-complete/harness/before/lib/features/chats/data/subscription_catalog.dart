class SubscriptionService {
  const SubscriptionService(
    this.name,
    this.signupUrl,
    this.accountUrl, {
    this.handoffNote = '',
  });
  final String name, signupUrl, accountUrl, handoffNote;
}

/// Exact official destinations. Stored chat data cannot provide arbitrary links.
const subscriptionServices = <String, SubscriptionService>{
  'netflix': SubscriptionService(
    'Netflix',
    'https://www.netflix.com/signup',
    'https://www.netflix.com/YourAccount',
  ),
  'spotify': SubscriptionService(
    'Spotify Premium',
    'https://www.spotify.com/premium/',
    'https://www.spotify.com/account/',
  ),
  'youtube-premium': SubscriptionService(
    'YouTube Premium',
    'https://www.youtube.com/premium',
    'https://www.youtube.com/paid_memberships',
    handoffNote:
        'Google sign-in may be unavailable in an embedded browser. Memberships billed through Apple or Google Play may need to be managed with the original billing provider.',
  ),
  'apple-music': SubscriptionService(
    'Apple Music',
    'https://music.apple.com/',
    'https://music.apple.com/',
    handoffNote:
        'On Apple Music, sign in and open Account → Settings → Subscriptions. Some account changes require the original billing provider or device settings.',
  ),
  'prime-video': SubscriptionService(
    'Prime Video',
    'https://www.primevideo.com/',
    'https://www.primevideo.com/settings',
    handoffNote:
        'Review Account & Settings for an existing subscription. Amazon Prime bundles and third-party billing may need to be managed with the original billing provider.',
  ),
  'google-one': SubscriptionService(
    'Google One',
    'https://one.google.com/about/plans',
    'https://one.google.com/settings',
    handoffNote:
        'Google sign-in may be unavailable in an embedded browser. Existing App Store subscriptions may need to be managed with the original billing provider.',
  ),
  'microsoft-365': SubscriptionService(
    'Microsoft 365',
    'https://www.microsoft.com/microsoft-365',
    'https://account.microsoft.com/services',
    handoffNote:
        'Sign in with the Microsoft account that owns the subscription. Business, school and third-party subscriptions may need to be managed by the original billing provider or organization administrator.',
  ),
  'canva-pro': SubscriptionService(
    'Canva Pro',
    'https://www.canva.com/pricing/',
    'https://www.canva.com/',
    handoffNote:
        'For an existing account, sign in to Canva and open Settings → Billing. Team or third-party subscriptions may need to be managed by the team owner or original billing provider.',
  ),
  'adobe-creative-cloud': SubscriptionService(
    'Adobe Creative Cloud',
    'https://www.adobe.com/creativecloud/plans.html',
    'https://account.adobe.com/plans',
    handoffNote:
        'Review the plan commitment, billing frequency and cancellation terms before confirming. Team and third-party subscriptions may need to be managed by the original billing provider or organization administrator.',
  ),
};
