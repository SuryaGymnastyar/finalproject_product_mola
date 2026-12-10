import 'package:uts_mola/data/models/user_model.dart';

class RegisterResponseModel {
  const RegisterResponseModel({
    required this.success,
    required this.message,
    this.user,
  });

  final bool success;
  final String message;
  final UserModel? user;

  factory RegisterResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final userRaw = data['user'];

    return RegisterResponseModel(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      user: userRaw is Map<String, dynamic> ? UserModel.fromJson(userRaw) : null,
    );
  }
}

// Respons JSON dari endpoint POST /login
class LoginResponseModel {
  const LoginResponseModel({
    required this.success,
    required this.message,
    this.user,
    required this.token,
    required this.tokenType,
  });

  final bool success;
  final String message;
  final UserModel? user;
  final String token;
  final String tokenType;

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final userRaw = data['user'];

    return LoginResponseModel(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      user: userRaw is Map<String, dynamic> ? UserModel.fromJson(userRaw) : null,
      token: data['token']?.toString() ?? '',
      tokenType: data['token_type']?.toString() ?? 'Bearer',
    );
  }
}
