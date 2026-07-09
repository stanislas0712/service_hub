/// Enveloppe générique pour les réponses paginées de Django REST Framework
/// (`{count, next, previous, results}`), avec repli sur une simple liste
/// si la pagination n'est pas activée côté API.
class PaginatedResponse<T> {
  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  PaginatedResponse({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  factory PaginatedResponse.fromJson(
    dynamic data,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    if (data is List) {
      final elements = data
          .map((e) => fromJsonT(e as Map<String, dynamic>))
          .toList();
      return PaginatedResponse(
        count: elements.length,
        next: null,
        previous: null,
        results: elements,
      );
    }

    final map = data as Map<String, dynamic>;
    final resultats = (map['results'] as List)
        .map((e) => fromJsonT(e as Map<String, dynamic>))
        .toList();
    return PaginatedResponse(
      count: map['count'] as int? ?? resultats.length,
      next: map['next'] as String?,
      previous: map['previous'] as String?,
      results: resultats,
    );
  }
}
