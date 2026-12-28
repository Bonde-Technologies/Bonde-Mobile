/// Initial public-link contract. Keep in sync with Bonde-Web's contract and
/// native exact-path declarations. Private/action routes are deliberately absent.
abstract final class PublicAppLinks {
  static const host = 'www.usebonde.com';
  static const paths = <String>{
    '/app/home',
    '/app/wallet',
    '/app/cards',
    '/app/transactions',
    '/app/notifications',
    '/app/approvals',
    '/app/profile',
    '/app/settings',
  };

  /// Only the canonical HTTPS origin may enter through a public URL. Return a
  /// relative read destination so existing restoration/ownership gates apply.
  /// Queries/fragments never prefill actions or survive the handoff.
  static String? destination(Uri uri) {
    if (uri.scheme != 'https' ||
        uri.host != host ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443) ||
        !paths.contains(uri.path)) {
      return null;
    }
    return uri.path;
  }
}
