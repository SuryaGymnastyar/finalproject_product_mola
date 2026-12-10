import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/data/models/auth_response_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/models/user_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/services/auth_service.dart';

enum SessionCheckStatus {
  unauthenticated,
  authenticatedCustomer,
  authenticatedAdmin,
  sessionExpired,
  offlineError,
}

class SessionCheckResult {
  const SessionCheckResult({
    required this.status,
    this.userProfile,
    this.message,
  });

  final SessionCheckStatus status;
  final UserProfileModel? userProfile;
  final String? message;
}

class LoginResult {
  const LoginResult({
    required this.user,
    required this.role,
    required this.message,
  });

  final UserModel user;
  final UserRole role;
  final String message;
}

class AuthRepository {
  AuthRepository({
    required this.authService,
    required this.storage,
  });

  final AuthService authService;
  final LocalStorageService storage;

  Future<SessionCheckResult> checkSession() async {
    final token = storage.getToken();
    if (token == null || token.trim().isEmpty) {
      return const SessionCheckResult(
        status: SessionCheckStatus.unauthenticated,
      );
    }

    try {
      final userProfile = await authService.getProfile();
      await storage.saveRole(userProfile.user.role);
      await storage.saveUser(userProfile.user);

      final status = userProfile.user.role == UserRole.admin
          ? SessionCheckStatus.authenticatedAdmin
          : SessionCheckStatus.authenticatedCustomer;

      return SessionCheckResult(status: status, userProfile: userProfile);
    } on ApiException catch (e) {
      if (e.type == ApiExceptionType.unauthorized) {
        await storage.clearSession();
        return SessionCheckResult(
          status: SessionCheckStatus.sessionExpired,
          message: e.message,
        );
      }

      return SessionCheckResult(
        status: SessionCheckStatus.offlineError,
        message: e.message,
      );
    } catch (_) {
      return const SessionCheckResult(
        status: SessionCheckStatus.offlineError,
        message: 'Gagal memeriksa sesi. Periksa koneksi internet Anda.',
      );
    }
  }

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final loginRes = await authService.login(email: email, password: password);
    if (loginRes.token.trim().isEmpty) {
      throw const ApiException(
        type: ApiExceptionType.unknown,
        message: 'Token login tidak diterima dari server.',
      );
    }

    await storage.saveToken(loginRes.token);

    try {
      final userProfile = await authService.getProfile();
      await storage.saveRole(userProfile.user.role);
      await storage.saveUser(userProfile.user);
      return LoginResult(
        user: userProfile.user,
        role: userProfile.user.role,
        message: loginRes.message.isNotEmpty
            ? loginRes.message
            : 'Login berhasil.',
      );
    } catch (_) {
      await storage.clearSession();
      rethrow;
    }
  }

  Future<RegisterResponseModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) {
    return authService.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }

  // Sesi lokal wajib dibersihkan meski request logout ke server gagal
  Future<String> logout() async {
    String message = 'Logout berhasil.';
    try {
      final serverMessage = await authService.logout();
      if (serverMessage.trim().isNotEmpty) {
        message = serverMessage.trim();
      }
    } catch (_) {
      // Abaikan error server agar pengguna tetap bisa keluar
    } finally {
      await storage.clearSession();
    }
    return message;
  }
}
