import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/profile_repository.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required this.profileRepository,
    required this.authRepository,
  });

  final ProfileRepository profileRepository;
  final AuthRepository authRepository;

  ViewState _viewState = ViewState.initial;
  UserProfileModel? _userProfile;
  String? _errorMessage;
  String? _actionErrorMessage;
  String? _successMessage;
  bool _isRefreshing = false;
  bool _isSaving = false;
  bool _isUpdatingAvatar = false;
  bool _isLoggingOut = false;
  bool _isDisposed = false;

  ViewState get viewState => _viewState;
  UserProfileModel? get userProfile => _userProfile;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  String? get successMessage => _successMessage;
  bool get isInitialLoading =>
      (_viewState == ViewState.initial || _viewState == ViewState.loading) &&
      _userProfile == null;
  bool get isRefreshing => _isRefreshing;
  bool get isSaving => _isSaving;
  bool get isUpdatingAvatar => _isUpdatingAvatar;
  bool get isLoggingOut => _isLoggingOut;
  bool get isBusy => _isSaving || _isUpdatingAvatar || _isLoggingOut;
  bool get hasAvatar => _userProfile?.profile?.resolvedAvatarUrl != null;

  Future<bool> loadProfile({bool isRefresh = false}) async {
    if (_viewState == ViewState.loading || _isRefreshing) {
      return false;
    }

    _actionErrorMessage = null;
    if (isRefresh && _userProfile != null) {
      _isRefreshing = true;
    } else {
      _viewState = ViewState.loading;
      _errorMessage = null;
    }
    _safeNotify();

    try {
      final result = await profileRepository.getProfile();
      _userProfile = result;
      _viewState = ViewState.success;
      _errorMessage = null;
      _isRefreshing = false;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      final msg = e.fieldErrors?.values.first ?? e.message;
      _handleLoadFailure(msg, isRefresh: isRefresh);
      return false;
    } catch (_) {
      _handleLoadFailure(
        'Gagal memuat profil. Periksa koneksi internet Anda.',
        isRefresh: isRefresh,
      );
      return false;
    }
  }

  Future<bool> updateProfile({
    required String name,
    String? phone,
    String? fullName,
    String? gender,
    String? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) async {
    if (isBusy) {
      return false;
    }

    _isSaving = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();

    final currentUser = _userProfile?.user;
    final currentProfile = _userProfile?.profile;

    try {
      final result = await profileRepository.updateProfile(
        name: name,
        phone: _normalizeOptionalUpdate(phone, currentUser?.phone),
        fullName: _normalizeOptionalUpdate(fullName, currentProfile?.fullName),
        gender: _normalizeOptionalUpdate(gender, currentProfile?.gender),
        birthDate: _normalizeOptionalUpdate(
          birthDate,
          currentProfile?.birthDateOnly,
        ),
        address: _normalizeOptionalUpdate(address, currentProfile?.address),
        city: _normalizeOptionalUpdate(city, currentProfile?.city),
        province: _normalizeOptionalUpdate(province, currentProfile?.province),
        postalCode: _normalizeOptionalUpdate(
          postalCode,
          currentProfile?.postalCode,
        ),
      );

      _userProfile = result.userProfile;
      _successMessage = result.message;
      _viewState = ViewState.success;
      _isSaving = false;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _actionErrorMessage = e.fieldErrors?.values.first ?? e.message;
      _isSaving = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menyimpan perubahan profil. Coba lagi nanti.';
      _isSaving = false;
      _safeNotify();
      return false;
    }
  }

  Future<bool> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  }) async {
    if (isBusy) {
      return false;
    }

    _isUpdatingAvatar = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      final result = await profileRepository.uploadAvatar(
        bytes: bytes,
        fileName: fileName,
      );
      _userProfile = result.userProfile;
      _successMessage = result.message;
      _viewState = ViewState.success;
      _isUpdatingAvatar = false;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _actionErrorMessage = e.fieldErrors?.values.first ?? e.message;
      _isUpdatingAvatar = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal mengunggah foto profil. Coba lagi nanti.';
      _isUpdatingAvatar = false;
      _safeNotify();
      return false;
    }
  }

  Future<bool> deleteAvatar() async {
    if (isBusy) {
      return false;
    }

    _isUpdatingAvatar = true;
    _actionErrorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      final result = await profileRepository.deleteAvatar();
      _userProfile = result.userProfile;
      _successMessage = result.message;
      _viewState = ViewState.success;
      _isUpdatingAvatar = false;
      _safeNotify();
      return true;
    } on ApiException catch (e) {
      _actionErrorMessage = e.fieldErrors?.values.first ?? e.message;
      _isUpdatingAvatar = false;
      _safeNotify();
      return false;
    } catch (_) {
      _actionErrorMessage = 'Gagal menghapus foto profil. Coba lagi nanti.';
      _isUpdatingAvatar = false;
      _safeNotify();
      return false;
    }
  }

  Future<String> logout() async {
    if (_isLoggingOut) {
      return 'Logout berhasil.';
    }

    _isLoggingOut = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      return await authRepository.logout();
    } finally {
      _isLoggingOut = false;
      _safeNotify();
    }
  }

  void clearActionError() {
    if (_actionErrorMessage == null) {
      return;
    }
    _actionErrorMessage = null;
    _safeNotify();
  }

  void _handleLoadFailure(String message, {required bool isRefresh}) {
    _isRefreshing = false;
    if (isRefresh && _userProfile != null) {
      _actionErrorMessage = message;
    } else {
      _errorMessage = message;
      _viewState = ViewState.error;
    }
    _safeNotify();
  }

  String? _normalizeOptionalUpdate(String? input, String? previous) {
    final next = input?.trim() ?? '';
    final prev = previous?.trim() ?? '';
    if (next.isEmpty && prev.isEmpty) {
      return null;
    }
    if (next.isEmpty && prev.isNotEmpty) {
      return '';
    }
    return next;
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
