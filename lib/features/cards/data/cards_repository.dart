import 'package:injectable/injectable.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paginated_response.dart';
import 'card_access.dart';
import 'card_credentials.dart';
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

  Future<CardDto> updateRules(String id, Map<String, dynamic> changes) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.cardRules(id),
      data: changes,
    );
    return CardDto.fromJson(response.data!);
  }

  Future<CardCredentials> credentials(String id) async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.cardCredentials(id),
    );
    return CardCredentials.fromJson(response.data!);
  }

  /// `POST /cards` — create a new virtual card (no provider; PAN never
  /// returned, so the UI immediately sees an ACTIVE card).
  Future<CardDto> createCard(CreateCardRequest request) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.cards,
      data: request.toJson(),
    );
    return CardDto.fromJson(response.data!);
  }

  /// `POST /cards/:id/locks` — attach one lock (one per type per card).
  Future<CardLockDto> addLock(String id, AddLockRequest request) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.cardLocks(id),
      data: request.toJson(),
    );
    return CardLockDto.fromJson(response.data!);
  }

  /// `POST /cards/:id/merchants` — add a merchant to the card's allowlist.
  Future<CardMerchantDto> addMerchant(
    String id,
    AddMerchantRequest request,
  ) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.cardMerchants(id),
      data: request.toJson(),
    );
    return CardMerchantDto.fromJson(response.data!);
  }

  /// `POST /cards/:id/categories` — configure a restricted category (allowlist
  /// entry; the API defaults to deny so we always send `isAllowed: true`).
  Future<CardCategoryDto> addCategory(
    String id,
    AddCategoryRequest request,
  ) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.cardCategories(id),
      data: request.toJson(),
    );
    return CardCategoryDto.fromJson(response.data!);
  }

  /// `PATCH /cards/:id/pause` — returns the refreshed card.
  Future<CardDto> pause(String id) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.cardPause(id),
    );
    return CardDto.fromJson(response.data!);
  }

  /// `PATCH /cards/:id/resume` — returns the refreshed card.
  Future<CardDto> resume(String id) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.cardResume(id),
    );
    return CardDto.fromJson(response.data!);
  }

  /// `POST /cards/:id/cancel` — permanently destroys a card.
  Future<CardDto> cancel(String id) async {
    final response = await _api.post<Map<String, dynamic>>(
      Endpoints.cardCancel(id),
    );
    return CardDto.fromJson(response.data!);
  }

  Future<void> delete(String id) async {
    await _api.delete<Map<String, dynamic>>(Endpoints.card(id));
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
