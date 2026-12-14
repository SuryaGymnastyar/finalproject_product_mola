import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';

class ProductSearchViewModel extends ChangeNotifier {
  ProductSearchViewModel({
    required this.productRepository,
    this.debounceDuration = const Duration(milliseconds: 450),
  });

  final ProductRepository productRepository;
  final Duration debounceDuration;

  Timer? _debounceTimer;
  int _requestSequence = 0;
  bool _isDisposed = false;

  ViewState _viewState = ViewState.initial;
  String _query = '';
  List<ProductModel> _results = const [];
  String? _errorMessage;

  ViewState get viewState => _viewState;
  String get query => _query;
  String get trimmedQuery => _query.trim();
  List<ProductModel> get results => _results;
  String? get errorMessage => _errorMessage;
  bool get hasMinimumChars => trimmedQuery.length >= 2;

  void onQueryChanged(String value) {
    _query = value;
    _debounceTimer?.cancel();

    final keyword = trimmedQuery;
    if (keyword.length < 2) {
      _requestSequence++;
      _results = const [];
      _errorMessage = null;
      _viewState = ViewState.initial;
      _safeNotify();
      return;
    }

    _debounceTimer = Timer(debounceDuration, () {
      _executeSearch(keyword);
    });
    _safeNotify();
  }

  Future<void> searchNow() async {
    _debounceTimer?.cancel();
    final keyword = trimmedQuery;
    if (keyword.length < 2) {
      _requestSequence++;
      _results = const [];
      _errorMessage = null;
      _viewState = ViewState.initial;
      _safeNotify();
      return;
    }
    await _executeSearch(keyword);
  }

  void clearSearch() {
    _debounceTimer?.cancel();
    _requestSequence++;
    _query = '';
    _results = const [];
    _errorMessage = null;
    _viewState = ViewState.initial;
    _safeNotify();
  }

  void removeProductById(int productId) {
    final updated = _results.where((item) => item.id != productId).toList();
    if (updated.length == _results.length) {
      return;
    }
    _results = updated;
    if (_results.isEmpty && hasMinimumChars) {
      _viewState = ViewState.empty;
    }
    _safeNotify();
  }

  void updateProductLocal(ProductModel updated) {
    final index = _results.indexWhere((item) => item.id == updated.id);
    if (index < 0) {
      return;
    }
    final next = List<ProductModel>.from(_results);
    next[index] = updated;
    _results = next;
    _safeNotify();
  }

  Future<void> _executeSearch(String keyword) async {
    final requestId = ++_requestSequence;
    _viewState = ViewState.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final items = await productRepository.searchProducts(keyword);
      if (_isDisposed || requestId != _requestSequence) {
        return;
      }

      _results = items;
      _viewState = items.isEmpty ? ViewState.empty : ViewState.success;
      _errorMessage = null;
      _safeNotify();
    } on ApiException catch (e) {
      if (_isDisposed || requestId != _requestSequence) {
        return;
      }
      _errorMessage = e.fieldErrors?.values.first ?? e.message;
      _viewState = ViewState.error;
      _safeNotify();
    } catch (_) {
      if (_isDisposed || requestId != _requestSequence) {
        return;
      }
      _errorMessage =
          'Gagal mencari produk. Periksa koneksi internet Anda lalu coba lagi.';
      _viewState = ViewState.error;
      _safeNotify();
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
    _debounceTimer?.cancel();
    super.dispose();
  }
}