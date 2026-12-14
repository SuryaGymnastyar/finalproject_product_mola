import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';

class UserDashboardViewModel extends ChangeNotifier {
  UserDashboardViewModel({
    required this.productRepository,
    required this.authRepository,
  });

  final ProductRepository productRepository;
  final AuthRepository authRepository;

  static const String _genericError =
      'Terjadi kesalahan saat memuat katalog produk. Silakan coba lagi.';

  final List<ProductModel> _products = [];
  List<CategoryModel> _categories = const [];
  PaginationModel? _pagination;

  ViewState _viewState = ViewState.initial;
  String? _errorMessage;
  bool _isLoadingMore = false;
  String? _loadMoreError;
  int? _selectedCategoryId;
  bool _isLoggingOut = false;

  // Penanda urutan request agar respons lama yang terlambat datang diabaikan
  int _requestId = 0;
  bool _isDisposed = false;

  ViewState get viewState => _viewState;
  List<ProductModel> get products => List.unmodifiable(_products);
  List<CategoryModel> get categories => _categories;
  int? get selectedCategoryId => _selectedCategoryId;
  String? get errorMessage => _errorMessage;
  String? get loadMoreError => _loadMoreError;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoggingOut => _isLoggingOut;
  bool get hasNextPage => _pagination?.hasNextPage ?? false;
  int get currentPage => _pagination?.currentPage ?? 1;
  int get totalProducts => _pagination?.total ?? _products.length;
  String get displayName {
    final name = productRepository.currentUser?.name.trim() ?? '';
    return name.isNotEmpty ? name : 'Pelanggan';
  }

  Future<void> initialize() async {
    await Future.wait([loadCategories(), loadFirstPage()]);
  }

  // Kegagalan muat kategori tidak boleh memblokir daftar produk utama
  Future<void> loadCategories() async {
    try {
      _categories = await productRepository.getCategories();
      _safeNotify();
    } catch (_) {
      _categories = const [];
    }
  }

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
      final result = await productRepository.getProducts(
        page: 1,
        categoryId: _selectedCategoryId,
      );
      if (_isDisposed || requestId != _requestId) return null;

      _products
        ..clear()
        ..addAll(result.items);
      _pagination = result.pagination;
      _viewState = _products.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      if (_isDisposed || requestId != _requestId) return null;
      _handleFirstPageError(e.fieldErrors?.values.first ?? e.message);
    } catch (_) {
      if (_isDisposed || requestId != _requestId) return null;
      _handleFirstPageError(_genericError);
    }

    _safeNotify();
    return _errorMessage;
  }

  Future<String?> refresh() => loadFirstPage(showLoading: false);

  // Muat 10 produk halaman berikutnya saat scroll mendekati bawah
  Future<void> loadMore({bool isRetry = false}) async {
    if (_isLoadingMore || !hasNextPage || _viewState != ViewState.success) {
      return;
    }
    if (_loadMoreError != null && !isRetry) {
      return;
    }

    final requestId = _requestId;
    final nextPage = (_pagination?.currentPage ?? 1) + 1;
    _isLoadingMore = true;
    _loadMoreError = null;
    _safeNotify();

    try {
      final result = await productRepository.getProducts(
        page: nextPage,
        categoryId: _selectedCategoryId,
      );
      if (_isDisposed || requestId != _requestId) return;

      final existingIds = _products.map((p) => p.id).toSet();
      _products.addAll(result.items.where((p) => !existingIds.contains(p.id)));
      _pagination = result.pagination;
    } on ApiException catch (e) {
      if (_isDisposed || requestId != _requestId) return;
      _loadMoreError = e.fieldErrors?.values.first ?? e.message;
    } catch (_) {
      if (_isDisposed || requestId != _requestId) return;
      _loadMoreError = _genericError;
    }

    _isLoadingMore = false;
    _safeNotify();
  }

  void selectCategory(int? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    _selectedCategoryId = categoryId;
    loadFirstPage();
  }

  Future<String> logout() async {
    if (_isLoggingOut) {
      return 'Logout berhasil.';
    }

    _isLoggingOut = true;
    _safeNotify();

    try {
      return await authRepository.logout();
    } finally {
      _isLoggingOut = false;
      _safeNotify();
    }
  }

  void _handleFirstPageError(String message) {
    _errorMessage = message;
    if (_products.isEmpty) {
      _viewState = ViewState.error;
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
