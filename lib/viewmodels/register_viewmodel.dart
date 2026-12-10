import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';

class RegisterViewModel extends ChangeNotifier {
  RegisterViewModel(this._repository);

  final AuthRepository _repository;

  ViewState _viewState = ViewState.initial;
  String? _errorMessage;
  Map<String, String>? _fieldErrors;
  String? _successMessage;
  bool _isDisposed = false;

  ViewState get viewState => _viewState;
  String? get errorMessage => _errorMessage;
  Map<String, String>? get fieldErrors => _fieldErrors;
  String? get successMessage => _successMessage;
  bool get isLoading => _viewState == ViewState.loading;

  Future<bool> submitRegister({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (_viewState == ViewState.loading) {
      return false;
    }

    _viewState = ViewState.loading;
    _errorMessage = null;
    _fieldErrors = null;
    _successMessage = null;
    _safeNotify();

    try {
      final response = await _repository.register(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

      _successMessage = response.message.isNotEmpty
          ? response.message
          : 'Registrasi berhasil.';
      _viewState = ViewState.success;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _fieldErrors = e.fieldErrors;
      _errorMessage = e.fieldErrors?.values.first ?? e.message;
      _viewState = ViewState.error;
      _safeNotify();
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar. Coba lagi nanti.';
      _viewState = ViewState.error;
      _safeNotify();
      return false;
    }
  }

  void clearError() {
    if (_errorMessage == null &&
        _fieldErrors == null &&
        _viewState != ViewState.error) {
      return;
    }
    _errorMessage = null;
    _fieldErrors = null;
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
