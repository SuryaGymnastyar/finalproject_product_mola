import 'package:dio/dio.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/data/models/auth_response_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';

abstract interface class AuthService {
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  });

  Future<RegisterResponseModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  });

  Future<UserProfileModel> getProfile();

  Future<String> logout();
}

class AuthApiService implements AuthService {
  AuthApiService(this._dioClient);

  final DioClient _dioClient;

  @override
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _dioClient.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
      },
      options: Options(extra: {ApiConstants.skipAuthRedirectKey: true}),
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      return LoginResponseModel.fromJson(body);
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format respons login dari server tidak sesuai.',
    );
  }

  @override
  Future<RegisterResponseModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _dioClient.post(
      ApiConstants.register,
      data: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      options: Options(extra: {ApiConstants.skipAuthRedirectKey: true}),
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      return RegisterResponseModel.fromJson(body);
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format respons registrasi dari server tidak sesuai.',
    );
  }

  @override
  Future<UserProfileModel> getProfile() async {
    final response = await _dioClient.get(
      ApiConstants.profile,
      options: Options(extra: {ApiConstants.skipAuthRedirectKey: true}),
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      return UserProfileModel.fromJson(body);
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format data profil dari server tidak sesuai.',
    );
  }

  @override
  Future<String> logout() async {
    final response = await _dioClient.post(
      ApiConstants.logout,
      options: Options(extra: {ApiConstants.skipAuthRedirectKey: true}),
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      final message = body['message']?.toString().trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
    }

    return 'Logout berhasil.';
  }
}
