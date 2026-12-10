import 'package:dio/dio.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/data/models/profile_model.dart';

class ProfileMutationResponse {
  const ProfileMutationResponse({
    required this.message,
    this.userProfile,
  });

  final String message;
  final UserProfileModel? userProfile;
}

abstract interface class ProfileService {
  Future<UserProfileModel> getProfile();

  Future<ProfileMutationResponse> updateProfile(Map<String, dynamic> payload);

  Future<ProfileMutationResponse> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  });

  Future<String> deleteAvatar();
}

class ProfileApiService implements ProfileService {
  ProfileApiService(this._dioClient);

  final DioClient _dioClient;

  @override
  Future<UserProfileModel> getProfile() async {
    final response = await _dioClient.get(ApiConstants.profile);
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
  Future<ProfileMutationResponse> updateProfile(
    Map<String, dynamic> payload,
  ) async {
    final response = await _dioClient.put(
      ApiConstants.profile,
      data: payload,
    );

    return _parseMutationResponse(
      response.data,
      defaultMessage: 'Profil berhasil diperbarui.',
      invalidFormatMessage: 'Format respons pembaruan profil tidak sesuai.',
    );
  }

  @override
  Future<ProfileMutationResponse> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  }) async {
    final formData = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
      ),
    });

    final response = await _dioClient.post(
      ApiConstants.profileAvatar,
      data: formData,
    );

    return _parseMutationResponse(
      response.data,
      defaultMessage: 'Foto profil berhasil diperbarui.',
      invalidFormatMessage: 'Format respons unggah foto profil tidak sesuai.',
    );
  }

  @override
  Future<String> deleteAvatar() async {
    final response = await _dioClient.delete(ApiConstants.profileAvatar);
    final body = response.data;
    if (body is Map<String, dynamic>) {
      final message = body['message']?.toString().trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
      return 'Foto profil berhasil dihapus.';
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format respons hapus foto profil tidak sesuai.',
    );
  }

  ProfileMutationResponse _parseMutationResponse(
    dynamic body, {
    required String defaultMessage,
    required String invalidFormatMessage,
  }) {
    if (body is! Map<String, dynamic>) {
      throw ApiException(
        type: ApiExceptionType.unknown,
        message: invalidFormatMessage,
      );
    }

    final rawMessage = body['message']?.toString().trim();
    final message = (rawMessage != null && rawMessage.isNotEmpty)
        ? rawMessage
        : defaultMessage;

    final data = body['data'];
    UserProfileModel? userProfile;
    if (data is Map<String, dynamic> && data['user'] is Map<String, dynamic>) {
      userProfile = UserProfileModel.fromJson(body);
    }

    return ProfileMutationResponse(
      message: message,
      userProfile: userProfile,
    );
  }
}
