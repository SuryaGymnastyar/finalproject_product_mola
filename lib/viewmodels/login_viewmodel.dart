import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';

class LoginViewModel extends ChangeNotifier {
  LoginViewModel(this._repository);

  final AuthRepository _repository;

  ViewState _viewState = ViewState.initial;
  String? _errorMessage;
  String? _successMessage;
  String? _targetRoute;
  bool _isDisposed = false;

  ViewState get viewState => _viewState;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String? get targetRoute => _targetRoute;
  bool get isLoading => _viewState == ViewState.loading;

  Future<bool> submitLogin({
    required String email,
    required String password,
  }) async {
    if (_viewState == ViewState.loading) {
      return false;
    }

    _viewState = ViewState.loading;
    _errorMessage = null;
    _successMessage = null;
    _targetRoute = null;
    _safeNotify();

    try {
      final result = await _repository.login(
        email: email.trim(),
        password: password,
      );

      _targetRoute = result.role == UserRole.admin
          ? '/admin-dashboard'
          : '/user-home';
      _successMessage = result.message;
      _viewState = ViewState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.fieldErrors?.values.first ?? e.message;
      _viewState = ViewState.error;
      _safeNotify();
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk. Coba lagi nanti.';
      _viewState = ViewState.error;
      _safeNotify();
      return false;
    }
  }

  void clearError() {
    if (_errorMessage == null && _viewState != ViewState.error) {
      return;
    }
    _errorMessage = null;
    _viewState = ViewState.initial;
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
