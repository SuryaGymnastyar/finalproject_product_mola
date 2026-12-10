class PaginationModel {
  const PaginationModel({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasNextPage => currentPage < lastPage;

  factory PaginationModel.fromJson(Map<String, dynamic> json) {
    return PaginationModel(
      currentPage: _parseInt(json['current_page'], fallback: 1),
      perPage: _parseInt(json['per_page'], fallback: 10),
      total: _parseInt(json['total'], fallback: 0),
      lastPage: _parseInt(json['last_page'], fallback: 1),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'current_page': currentPage,
      'per_page': perPage,
      'total': total,
      'last_page': lastPage,
    };
  }

  static int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    required this.pagination,
    required this.message,
  });

  final List<T> items;
  final PaginationModel pagination;
  final String message;

  factory PaginatedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromItemJson,
  ) {
    final rawList = json['data'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(fromItemJson)
            .toList()
        : <T>[];

    final rawPagination = json['pagination'];
    final pagination = rawPagination is Map<String, dynamic>
        ? PaginationModel.fromJson(rawPagination)
        : PaginationModel(
            currentPage: 1,
            perPage: items.isEmpty ? 10 : items.length,
            total: items.length,
            lastPage: 1,
          );

    return PaginatedResult<T>(
      items: items,
      pagination: pagination,
      message: json['message']?.toString() ?? '',
    );
  }
}
