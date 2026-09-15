/// Standard backend pagination envelope:
/// `{ items, total, page, pageSize, totalPages }`.
///
/// Plain immutable value type (not freezed) — codegen adds nothing here since
/// item decoding is supplied by the caller.
class PaginatedResponse<T> {
  const PaginatedResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) itemDecoder,
  ) =>
      PaginatedResponse<T>(
        items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
            .map(itemDecoder)
            .toList(),
        total: json['total'] as int? ?? 0,
        page: json['page'] as int? ?? 1,
        pageSize: json['pageSize'] as int? ?? 20,
        totalPages: json['totalPages'] as int? ?? 0,
      );

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  bool get hasNextPage => page < totalPages;
  bool get isEmpty => items.isEmpty;

  PaginatedResponse<T> copyWith({
    List<T>? items,
    int? total,
    int? page,
    int? pageSize,
    int? totalPages,
  }) =>
      PaginatedResponse<T>(
        items: items ?? this.items,
        total: total ?? this.total,
        page: page ?? this.page,
        pageSize: pageSize ?? this.pageSize,
        totalPages: totalPages ?? this.totalPages,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PaginatedResponse<T> &&
        other.items == items &&
        other.total == total &&
        other.page == page &&
        other.pageSize == pageSize &&
        other.totalPages == totalPages;
  }

  @override
  int get hashCode => Object.hash(items, total, page, pageSize, totalPages);

  @override
  String toString() =>
      'PaginatedResponse(items: ${items.length}, page: $page/$totalPages)';
}