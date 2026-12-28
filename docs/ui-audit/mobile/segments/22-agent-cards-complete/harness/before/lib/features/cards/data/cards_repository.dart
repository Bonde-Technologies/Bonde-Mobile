import 'package:injectable/injectable.dart';

import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'card_access.dart';
import 'card_models.dart';
import 'create_card_models.dart';

/// Read + lifecycle access to the user's virtual cards.
///
/// All methods are scoped to the authenticated user by the server; the auth +
/// refresh interceptors already attach the bearer token. Money fields stay
/// strings end to end — pass them straight to `MoneyFormatter`.
///
/// Notes on shapes:
///  * `GET /api/cards` and `/cards/:id/transactions` return the pagination
///    envelope; the nested reads (locks / merchants / categories / history)
///    return plain bounded arrays.
///  * `GET /api/cards/:id` returns a `CardDto` with no PAN/CVV and no lock
///    information, so the per-card variant is derived from a separate locks
///    call in the cubits.
///  * Local and provider-issued cards can be destroyed (`POST /cards/:id/cancel`);
///    [cancel] returns the updated (CANCELLED) card.
@LazySingleton()
class CardsRepository {
  CardsRepository(this._api);

  final ApiClient _api;

  Future<CardCreationAccess> creationAccess() async {
    final response = await _api.get<Map<String, dynamic>>(
      '${Endpoints.cards}/creation-access',
    );
    return CardCreationAccess.fromJson(response.data!);
  }

  Future<CardAvailability> availability(String id) async {
    final response = await _api.get<Map<String, dynamic>>(
      '${Endpoints.card(id)}/availability',
    );
    return CardAvailability.fromJson(response.data!);
  }

  Future<PaginatedResponse<CardDto>> list({
    int page = 1,
    int pageSize = 20,
    String? q,
    String? filter,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.cards,
      queryParameters: <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        'filter': filter,
      },
    );
    return PaginatedResponse.fromJson(
      response.data!,
      (json) => CardDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<CardDto> get(String id) async {
    final response = await _api.get<Map<String, dynamic>>(Endpoints.card(id));
    return CardDto.fromJson(response.data!);
  }

  FinanceRepository get finance {
    final repo = FinanceRepository(_api);
    final scope = activeFinanceHandoff;
    if (scope != null) repo.bindHandoff(scope);
    return repo;
  }

  Future<Map<String, dynamic>> command(
    String kind,
    String passcode, {
    String currency = 'NGN',
    String amount = '0.00',
    String? cardId,
    String? nickname,
    String? brand,
    String? quotedFee,
    String? cancellationReason,
    Map<String, dynamic>? rules,
    int? rulesVersion,
    String? merchantLabel,
    String? enrollmentId,
    String? candidateId,
  }) async {
    if (kind == 'ISSUE' &&
        (currency != 'NGN' || (brand != null && brand != 'Verve'))) {
      throw const ApiFailure(
        kind: FailureKind.business,
        message: 'Only NGN Verve cards are available for creation.',
      );
    }
    final overview = await finance.overview();
    final capabilities = overview['capabilities'] as Map<String, dynamic>;
    final currencies = capabilities['currencies'] as Map<String, dynamic>;
    final programmes =
        (currencies[currency] as Map<String, dynamic>)['programmes']
            as List<dynamic>?;
    final programme = brand == null
        ? null
        : programmes
              ?.cast<Map<String, dynamic>>()
              .where((p) => p['brand'] == brand)
              .firstOrNull;
    if (kind == 'ISSUE' && brand != null && programme == null) {
      throw const ApiFailure(
        kind: FailureKind.business,
        message: 'This card network is no longer available.',
      );
    }
    final fee = kind == 'ISSUE'
        ? (programme?['issueFee'] ??
                  (currencies[currency] as Map<String, dynamic>)['issueFee'])
              as String
        : '0.00';
    if (quotedFee != null && quotedFee != fee) {
      throw const ApiFailure(
        kind: FailureKind.business,
        message:
            'The issuance fee has changed. Refresh and review the new fee.',
      );
    }
    final command = <String, dynamic>{
      'kind': kind,
      'currency': currency,
      'amount': amount,
      'fee': fee,
      'cardId': ?cardId,
      'nickname': ?nickname,
      'brand': ?brand,
      'cancellationReason': ?cancellationReason,
      'rules': ?rules,
      'rulesVersion': ?rulesVersion,
      'merchantLabel': ?merchantLabel,
      'enrollmentId': ?enrollmentId,
      'candidateId': ?candidateId,
    };
    await finance.quote(command);
    final result = await finance.execute(command, passcode);
    if (['FAILED', 'REVERSED', 'SUPERSEDED'].contains(result['status'])) {
      throw const ApiFailure(
        kind: FailureKind.business,
        message:
            'The action could not be completed. Your balance has been restored.',
      );
    }
    return result;
  }

  Future<Map<String, dynamic>> _rules(Map<String, dynamic> changes) async {
    final configuration =
        changes['configuration'] as Map<String, dynamic>? ?? {};
    final lock = changes['lock'] as Map<String, dynamic>? ?? {};
    final config =
        (configuration['config'] ?? lock['config']) as Map<String, dynamic>? ??
        {};
    final merchants = changes['merchants'] ?? configuration['merchants'];
    final rules = <String, dynamic>{
      if (changes['ruleType'] != null) 'type': changes['ruleType'],
      if (changes['maxSpendLimit'] != null)
        'maxSpendLimit': changes['maxSpendLimit'],
      if (changes['monthlyLimit'] != null)
        'monthlyLimit': changes['monthlyLimit'],
      if (changes['allowTopUp'] != null) 'allowTopUp': changes['allowTopUp'],
      for (final key in [
        'notifyHalfSpent',
        'notifyLowBalance',
        'notifyBudgetReached',
      ])
        if (changes[key] != null) key: changes[key],
      ...config,
      if (changes['categories'] != null || configuration['categories'] != null)
        'categories': changes['categories'] ?? configuration['categories'],
    };
    if (merchants is List) rules['merchantSelections'] = merchants;
    if (configuration['pendingMerchantLabel'] != null) {
      rules['pendingMerchantLabel'] = configuration['pendingMerchantLabel'];
    }
    if (changes['pendingMerchantLabel'] != null) {
      rules['pendingMerchantLabel'] = changes['pendingMerchantLabel'];
    }
    return rules;
  }

  Future<CardDto> updateRules(
    String id,
    Map<String, dynamic> changes, {
    required String passcode,
    required int rulesVersion,
  }) async {
    final card = await get(id);
    await command(
      'RULES',
      passcode,
      cardId: id,
      currency: card.currency,
      nickname: changes['nickname'] as String?,
      rules: await _rules(changes),
      rulesVersion: rulesVersion,
    );
    return get(id);
  }

  Future<CardDto> createCard(
    CreateCardRequest request, {
    required String passcode,
    String? quotedFee,
  }) async {
    final result = await command(
      'ISSUE',
      passcode,
      quotedFee: quotedFee,
      nickname: request.nickname,
      brand: request.brand,
      rules: await _rules(request.toJson()),
    );
    activeFinanceHandoff?.check();
    if (result['status'] != 'SUCCEEDED') {
      throw const ApiFailure(
        kind: FailureKind.business,
        message:
            'Your card is still being created. Open Banking & activity to check its status.',
      );
    }
    return get(result['cardId'] as String);
  }

  Future<Map<String, dynamic>> merchantChoices({
    String q = '',
    String? cursor,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      '/finance/merchants',
      queryParameters: {'q': q, 'cursor': ?cursor},
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> enrollment(String id) async =>
      (await _api.get<Map<String, dynamic>>(
        '/finance/cards/$id/merchant-enrollment',
      )).data!;
  Future<CardDto> retire(String id, {required String passcode}) =>
      _lifecycle('RETIRE', id, passcode);

  Future<CardDto> pause(String id, {required String passcode}) =>
      _lifecycle('PAUSE', id, passcode);
  Future<CardDto> resume(String id, {required String passcode}) =>
      _lifecycle('RESUME', id, passcode);
  Future<CardDto> cancel(
    String id, {
    required String passcode,
    required String cancellationReason,
  }) async {
    final card = await get(id);
    await command(
      'CANCEL',
      passcode,
      cardId: id,
      currency: card.currency,
      cancellationReason: cancellationReason,
    );
    return get(id);
  }

  Future<CardDto> _lifecycle(String kind, String id, String passcode) async {
    final card = await get(id);
    await command(kind, passcode, cardId: id, currency: card.currency);
    return get(id);
  }

  Future<List<CardLockDto>> locks(String id) async {
    final response = await _api.get<List<dynamic>>(Endpoints.cardLocks(id));
    return (response.data ?? const <dynamic>[])
        .map((e) => CardLockDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CardMerchantDto>> merchants(String id) async {
    final response = await _api.get<List<dynamic>>(Endpoints.cardMerchants(id));
    return (response.data ?? const <dynamic>[])
        .map((e) => CardMerchantDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CardCategoryDto>> categories(String id) async {
    final response = await _api.get<List<dynamic>>(
      Endpoints.cardCategories(id),
    );
    return (response.data ?? const <dynamic>[])
        .map((e) => CardCategoryDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CardHistoryDto>> history(String id) async {
    final response = await _api.get<List<dynamic>>(Endpoints.cardHistory(id));
    return (response.data ?? const <dynamic>[])
        .map((e) => CardHistoryDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PaginatedResponse<CardTransaction>> transactions(
    String id, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.cardTransactions(id),
      queryParameters: <String, dynamic>{'page': page, 'pageSize': pageSize},
    );
    return PaginatedResponse.fromJson(
      response.data!,
      (json) => CardTransaction.fromJson(json as Map<String, dynamic>),
    );
  }
}
