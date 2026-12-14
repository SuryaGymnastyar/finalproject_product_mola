import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/repositories/admin_product_repository.dart';

class AdminDashboardViewModel extends ChangeNotifier {
  AdminDashboardViewModel(this._repository);

  final AdminProductRepository _repository;

  static const Duration searchDebounce = Duration(milliseconds: 500);
  static const int minSearchLength = 2;
  static const String _genericError =
      'Terjadi kesalahan saat memuat produk. Silakan coba lagi.';

  final List<ProductModel> _products = [];
  final Set<int> _deletingIds = {};
  List<CategoryModel> _categories = const [];
  PaginationModel? _pagination;

  ViewState _viewState = ViewState.initial;
  String? _errorMessage;
  bool _isLoadingMore = false;
  String? _loadMoreError;
  int? _selectedCategoryId;
  String _searchKeyword = '';

  Timer? _debounce;
  // Penanda request terbaru, respons lama yang datang belakangan diabaikan
  int _requestId = 0;
  bool _isDisposed = false;

  bool get isAdmin => _repository.isAdmin;
  List<ProductModel> get products => List.unmodifiable(_products);
  List<CategoryModel> get categories => _categories;
  ViewState get viewState => _viewState;
  String? get errorMessage => _errorMessage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;
  int? get selectedCategoryId => _selectedCategoryId;
  String get searchKeyword => _searchKeyword;
  bool get hasNextPage => _pagination?.hasNextPage ?? false;
  int get totalProducts => _pagination?.total ?? _products.length;
  bool isDeleting(int productId) => _deletingIds.contains(productId);

  Future<void> initialize() async {
    await Future.wait([loadCategories(), loadFirstPage()]);
  }

  // Kategori hanya untuk filter chips, kegagalan tidak memblokir daftar produk
  Future<void> loadCategories() async {
    try {
      _categories = await _repository.getCategories();
      if (_categories.isNotEmpty &&
          _selectedCategoryId != null &&
          !_categories.any((c) => c.id == _selectedCategoryId)) {
        _selectedCategoryId = null;
        await loadFirstPage(showLoading: false);
        return;
      }
      _safeNotify();
    } catch (_) {
      _categories = const [];
    }
  }

  // Memuat halaman 1. Mengembalikan pesan error (null jika sukses).
  Future<String?> loadFirstPage({bool showLoading = true}) async {
    final requestId = ++_requestId;
    _errorMessage = null;
    _loadMoreError = null;
    _isLoadingMore = false;
    if (showLoading || _products.isEmpty) {
      _viewState = ViewState.loading;
    }
    _safeNotify();

    try {
      final result = await _repository.getProducts(
        page: 1,
        search: _searchKeyword,
        categoryId: _selectedCategoryId,
      );
      if (requestId != _requestId) return null;

      _products
        ..clear()
        ..addAll(result.items);
      _pagination = result.pagination;
      _viewState = _products.isEmpty ? ViewState.empty : ViewState.success;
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

  // Pull-to-refresh: data lama tetap tampil jika refresh gagal
  Future<String?> refresh() => loadFirstPage(showLoading: false);

  // Infinite scroll: muat halaman berikutnya dan gabungkan ke bawah daftar
  Future<void> loadMore({bool isRetry = false}) async {
    if (_isLoadingMore || !hasNextPage || _viewState != ViewState.success) {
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
      final result = await _repository.getProducts(
        page: nextPage,
        search: _searchKeyword,
        categoryId: _selectedCategoryId,
      );
      if (requestId != _requestId) return;

      final existingIds = _products.map((p) => p.id).toSet();
      _products.addAll(result.items.where((p) => !existingIds.contains(p.id)));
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

  // Pencarian dengan debounce, kurang dari 2 karakter dianggap kosong
  void onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () {
      final keyword = value.trim();
      final effective = keyword.length >= minSearchLength ? keyword : '';
      if (effective == _searchKeyword) return;
      _searchKeyword = effective;
      loadFirstPage();
    });
  }

  void selectCategory(int? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    _selectedCategoryId = categoryId;
    loadFirstPage();
  }

  Future<({bool success, String message})> deleteProduct(
    ProductModel product,
  ) async {
    if (_deletingIds.contains(product.id)) {
      return (success: false, message: 'Produk sedang dihapus.');
    }

    _deletingIds.add(product.id);
    _safeNotify();

    try {
      final message = await _repository.deleteProduct(product.id);
      removeLocal(product.id);
      return (success: true, message: message);
    } on ApiException catch (e) {
      return (success: false, message: e.message);
    } catch (_) {
      return (success: false, message: 'Gagal menghapus produk.');
    } finally {
      _deletingIds.remove(product.id);
      _safeNotify();
    }
  }

  // Sinkronisasi state lokal tanpa reload, posisi scroll tidak melompat
  void removeLocal(int productId) {
    final before = _products.length;
    _products.removeWhere((p) => p.id == productId);
    if (_products.length == before) return;

    _adjustTotal(-1);
    if (_products.isEmpty && !hasNextPage) {
      _viewState = ViewState.empty;
    }
    _safeNotify();
  }

  void upsertProduct(ProductModel product) {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _products[index] = product;
    } else {
      _products.insert(0, product);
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
    if (_products.isEmpty) {
      _viewState = ViewState.error;
    }
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}