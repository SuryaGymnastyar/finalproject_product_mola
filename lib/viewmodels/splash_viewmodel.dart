import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';

class SplashViewModel extends ChangeNotifier {
  SplashViewModel(this._repository);

  final AuthRepository _repository;

  ViewState _viewState = ViewState.loading;
  String? _targetRoute;
  String? _sessionMessage;
  String? _errorMessage;
  bool _isNavigationHandled = false;
  bool _isChecking = false;
  bool _isDisposed = false;

  ViewState get viewState => _viewState;
  String? get targetRoute => _targetRoute;
  String? get sessionMessage => _sessionMessage;
  String? get errorMessage => _errorMessage;
  bool get isNavigationHandled => _isNavigationHandled;

  Future<void> initialize({
    Duration minimumDisplayDuration = const Duration(milliseconds: 1200),
  }) async {
    if (_isChecking) {
      return;
    }

    _isChecking = true;
    _viewState = ViewState.loading;
    _targetRoute = null;
    _sessionMessage = null;
    _errorMessage = null;
    _isNavigationHandled = false;
    _safeNotify();

    try {
      final results = await Future.wait<dynamic>([
        _repository.checkSession(),
        if (minimumDisplayDuration > Duration.zero)
          Future<void>.delayed(minimumDisplayDuration),
      ]);

      final result = results.first as SessionCheckResult;
      switch (result.status) {
        case SessionCheckStatus.unauthenticated:
          _targetRoute = '/login';
          _viewState = ViewState.success;
        case SessionCheckStatus.sessionExpired:
          _targetRoute = '/login';
          _sessionMessage =
              result.message ?? 'Sesi Anda telah berakhir. Silakan masuk kembali.';
          _viewState = ViewState.success;
        case SessionCheckStatus.authenticatedCustomer:
          _targetRoute = '/user-home';
          _viewState = ViewState.success;
        case SessionCheckStatus.authenticatedAdmin:
          _targetRoute = '/admin-dashboard';
          _viewState = ViewState.success;
        case SessionCheckStatus.offlineError:
          _errorMessage = result.message ??
              'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
          _viewState = ViewState.error;
      }
    } finally {
      _isChecking = false;
      _safeNotify();
    }
  }

  Future<void> retry({
    Duration minimumDisplayDuration = Duration.zero,
  }) async {
    await initialize(minimumDisplayDuration: minimumDisplayDuration);
  }

  void markNavigationHandled() {
    _isNavigationHandled = true;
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
