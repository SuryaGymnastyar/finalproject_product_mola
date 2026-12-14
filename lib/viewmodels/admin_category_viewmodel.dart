import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/repositories/admin_category_repository.dart';

class AdminCategoryViewModel extends ChangeNotifier {
  AdminCategoryViewModel(this._repository);

  final AdminCategoryRepository _repository;

  static const String _genericError =
      'Terjadi kesalahan saat memuat kategori. Silakan coba lagi.';

  final List<CategoryModel> _categories = [];
  final Set<int> _deletingIds = {};
  PaginationModel? _pagination;

  ViewState _viewState = ViewState.initial;
  String? _errorMessage;
  bool _isLoadingMore = false;
  String? _loadMoreError;

  int _requestId = 0;
  bool _isDisposed = false;

  bool get isAdmin => _repository.isAdmin;
  List<CategoryModel> get categories => List.unmodifiable(_categories);
  ViewState get viewState => _viewState;
  String? get errorMessage => _errorMessage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;
  bool get hasNextPage => _pagination?.hasNextPage ?? false;
  int get totalCategories => _pagination?.total ?? _categories.length;
  bool isDeleting(int categoryId) => _deletingIds.contains(categoryId);

  Future<String?> loadFirstPage({bool showLoading = true}) async {
    if (!isAdmin) return null;

    final requestId = ++_requestId;
    _errorMessage = null;
    _loadMoreError = null;
    _isLoadingMore = false;
    if (showLoading || _categories.isEmpty) {
      _viewState = ViewState.loading;
    }
    _safeNotify();

    try {
      final result = await _repository.getCategories(page: 1);
      if (requestId != _requestId) return null;

      _categories
        ..clear()
        ..addAll(result.items);
      _pagination = result.pagination;
      _viewState = _categories.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      if (requestId != _requestId) return null;
      _handleFirstPageError(e.message);
    } catch (_) {
      if (requestId != _requestId) return null;
      _handleFirstPageError(_genericError);
    }

    _safeNotify();
    return _errorMessage;
  }

  Future<String?> refresh() => loadFirstPage(showLoading: false);

  Future<void> loadMore({bool isRetry = false}) async {
    if (!isAdmin ||
        _isLoadingMore ||
        !hasNextPage ||
        _viewState != ViewState.success) {
      return;
    }
    if (_loadMoreError != null && !isRetry) {
      return;
    }

    final requestId = _requestId;
    final nextPage = _pagination!.currentPage + 1;
    _isLoadingMore = true;
    _loadMoreError = null;
    _safeNotify();

    try {
      final result = await _repository.getCategories(page: nextPage);
      if (requestId != _requestId) return;

      final existingIds = _categories.map((c) => c.id).toSet();
      _categories.addAll(
        result.items.where((c) => !existingIds.contains(c.id)),
      );
      _pagination = result.pagination;
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      _loadMoreError = e.message;
    } catch (_) {
      if (requestId != _requestId) return;
      _loadMoreError = _genericError;
    }

    _isLoadingMore = false;
    _safeNotify();
  }

  Future<({bool success, String message})> deleteCategory(
    CategoryModel category,
  ) async {
    if (!isAdmin) {
      return (success: false, message: 'Akses ditolak. Fitur ini khusus Admin.');
    }
    if (_deletingIds.contains(category.id)) {
      return (success: false, message: 'Kategori sedang dihapus.');
    }

    _deletingIds.add(category.id);
    _safeNotify();

    try {
      final message = await _repository.deleteCategory(category.id);
      removeLocal(category.id);
      return (success: true, message: message);
    } on ApiException catch (e) {
      return (success: false, message: e.message);
    } catch (_) {
      return (success: false, message: 'Gagal menghapus kategori.');
    } finally {
      _deletingIds.remove(category.id);
      _safeNotify();
    }
  }

  void removeLocal(int categoryId) {
    final before = _categories.length;
    _categories.removeWhere((c) => c.id == categoryId);
    if (_categories.length == before) return;

    _adjustTotal(-1);
    if (_categories.isEmpty && !hasNextPage) {
      _viewState = ViewState.empty;
    }
    _safeNotify();
  }

  void upsertCategory(CategoryModel category) {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index >= 0) {
      _categories[index] = category;
    } else {
      _categories.insert(0, category);
      _adjustTotal(1);
      _viewState = ViewState.success;
    }
    _safeNotify();
  }

  void _adjustTotal(int delta) {
    final current = _pagination;
    if (current == null) return;
    final newTotal = current.total + delta;
    _pagination = PaginationModel(
      currentPage: current.currentPage,
      perPage: current.perPage,
      total: newTotal < 0 ? 0 : newTotal,
      lastPage: current.lastPage,
    );
  }

  void _handleFirstPageError(String message) {
    _errorMessage = message;
    if (_categories.isEmpty) {
      _viewState = ViewState.error;
    }
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
