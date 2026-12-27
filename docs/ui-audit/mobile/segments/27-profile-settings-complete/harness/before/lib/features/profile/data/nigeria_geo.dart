import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;

/// Country / state / LGA reference data for the address form pickers.
///
/// Bundled as a static asset so the pickers work offline. The backend treats
/// country/state/LGA as validated strings; this list only shapes the
/// selection UX. Source: https://github.com/xosasx/nigerian-local-government-areas (MIT).
class NigeriaGeo {
  NigeriaGeo(this._lgasByCountry);

  static const _assetPath = 'assets/reference/nigeria_states_lgas.json';
  static NigeriaGeo? _instance;

  /// Pre-seeds the singleton so widget tests never need the real asset bundle.
  @visibleForTesting
  static set instanceForTesting(NigeriaGeo? geo) => _instance = geo;

  /// country -> state -> LGAs
  final Map<String, Map<String, List<String>>> _lgasByCountry;

  List<String> get countries => _lgasByCountry.keys.toList(growable: false);

  List<String> states(String country) =>
      (_lgasByCountry[country]?.keys.toList(growable: false) ??
      const <String>[]);

  List<String> lgas(String country, String state) =>
      _lgasByCountry[country]?[state] ?? const <String>[];

  static Future<NigeriaGeo> load() async {
    if (_instance != null) return _instance!;
    final data =
        jsonDecode(await rootBundle.loadString(_assetPath))
            as Map<String, dynamic>;
    final states = data['states'] as Map<String, dynamic>;
    final byState = states.map(
      (state, lgas) => MapEntry(state, List<String>.from(lgas as List)),
    );
    final countries = (data['countries'] as List).cast<String>();
    return _instance = NigeriaGeo({
      for (final country in countries)
        if (country == 'Nigeria') country: byState else country: const {},
    });
  }
}
