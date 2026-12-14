import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';

class ProductDetailViewModel extends ChangeNotifier {
  ProductDetailViewModel({
    required this.productRepository,
    ProductModel? initialProduct,
  }) : _product = initialProduct {
    if (initialProduct != null) {
      _viewState = ViewState.success;
    }
  }

  final ProductRepository productRepository;

  ViewState _viewState = ViewState.initial;
  ProductModel? _product;
  String? _errorMessage;
  String? _actionErrorMessage;
  String? _successMessage;
  bool _isRefreshing = false;
  bool _isDeleting = false;
  bool _isDisposed = false;

  ViewState get viewState => _viewState;
  ProductModel? get product => _product;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  String? get successMessage => _successMessage;

  bool get isAdmin => productRepository.isAdmin;
  bool get isInitialLoading =>
      (_viewState == ViewState.initial || _viewState == ViewState.loading) &&
      _product == null;
  bool get isRefreshing => _isRefreshing;
  bool get isDeleting => _isDeleting;
  bool get isBusy => _isDeleting;

  Future<bool> loadProductDetail(int productId, {bool isRefresh = false}) async {
    if (_viewState == ViewState.loading || _isRefreshing) {
      return false;
    }

    _actionErrorMessage = null;
    if (isRefresh && _product != null) {
      _isRefreshing = true;
    } else if (_product == null) {
      _viewState = ViewState.loading;
      _errorMessage = null;
    } else {
      _isRefreshing = true;
    }
    _safeNotify();

    try {
      final result = await productRepository.getProductDetail(productId);
      _product = result;
      _viewState = ViewState.success;
      _errorMessage = null;
      _isRefreshing = false;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      final msg = e.fieldErrors?.values.first ?? e.message;
      _handleLoadFailure(msg);
      return false;
    } catch (_) {
      _handleLoadFailure(
        'Gagal memuat detail produk. Periksa koneksi internet Anda.',
      );
      return false;
    }
  }

  Future<bool> deleteProduct() async {
    final current = _product;
    if (current == null || !isAdmin || isBusy) {
      return false;
    }

    _isDeleting = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      final message = await productRepository.deleteProduct(current.id);
      _successMessage = message;
      _isDeleting = false;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _actionErrorMessage = e.fieldErrors?.values.first ?? e.message;
      _isDeleting = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menghapus produk. Silakan coba lagi.';
      _isDeleting = false;
      _safeNotify();
      return false;
    }
  }

  void clearActionError() {
    if (_actionErrorMessage == null) {
      return;
    }
    _actionErrorMessage = null;
    _safeNotify();
  }

  void updateProductLocal(ProductModel updated) {
    _product = updated;
    _viewState = ViewState.success;
    _errorMessage = null;
    _actionErrorMessage = null;
    _safeNotify();
  }

  void _handleLoadFailure(String message) {
    _isRefreshing = false;
    if (_product != null) {
      _actionErrorMessage = message;
    } else {
      _errorMessage = message;
      _viewState = ViewState.error;
    }
    _safeNotify();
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