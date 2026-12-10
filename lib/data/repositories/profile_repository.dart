import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/services/profile_service.dart';

class ProfileActionResult {
  const ProfileActionResult({
    required this.userProfile,
    required this.message,
  });

  final UserProfileModel userProfile;
  final String message;
}

class ProfileRepository {
  ProfileRepository({
    required this.profileService,
    required this.storage,
  });

  static const int maxAvatarSizeBytes = 2 * 1024 * 1024;
  static const Set<String> allowedAvatarExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  final ProfileService profileService;
  final LocalStorageService storage;

  Future<UserProfileModel> getProfile() async {
    final userProfile = await profileService.getProfile();
    await _syncStorage(userProfile);
    return userProfile;
  }

  Future<ProfileActionResult> updateProfile({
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
    final payload = <String, dynamic>{
      'name': name.trim(),
    };
    _putOptionalField(payload, 'phone', phone);
    _putOptionalField(payload, 'full_name', fullName);
    _putOptionalField(payload, 'gender', gender);
    _putOptionalField(payload, 'birth_date', birthDate);
    _putOptionalField(payload, 'address', address);
    _putOptionalField(payload, 'city', city);
    _putOptionalField(payload, 'province', province);
    _putOptionalField(payload, 'postal_code', postalCode);

    final response = await profileService.updateProfile(payload);
    final updated = await _resolveUpdatedProfile(response.userProfile);

    return ProfileActionResult(
      userProfile: updated,
      message: response.message,
    );
  }

  Future<ProfileActionResult> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  }) async {
    _validateAvatarFile(bytes: bytes, fileName: fileName);

    final response = await profileService.uploadAvatar(
      bytes: bytes,
      fileName: fileName,
    );
    final updated = await _resolveUpdatedProfile(response.userProfile);

    return ProfileActionResult(
      userProfile: updated,
      message: response.message,
    );
  }

  Future<ProfileActionResult> deleteAvatar() async {
    final message = await profileService.deleteAvatar();
    final updated = await getProfile();
    return ProfileActionResult(
      userProfile: updated,
      message: message,
    );
  }

  Future<UserProfileModel> _resolveUpdatedProfile(
    UserProfileModel? candidate,
  ) async {
    if (candidate != null) {
      await _syncStorage(candidate);
      return candidate;
    }
    return getProfile();
  }

  Future<void> _syncStorage(UserProfileModel userProfile) async {
    await storage.saveRole(userProfile.user.role);
    await storage.saveUser(userProfile.user);
  }

  void _putOptionalField(
    Map<String, dynamic> payload,
    String key,
    String? value,
  ) {
    if (value == null) {
      return;
    }
    final trimmed = value.trim();
    payload[key] = trimmed.isEmpty ? null : trimmed;
  }

  void _validateAvatarFile({
    required List<int> bytes,
    required String fileName,
  }) {
    if (bytes.isEmpty) {
      throw const ApiException(
        type: ApiExceptionType.validation,
        message: 'File gambar tidak valid atau kosong.',
      );
    }

    final dotIndex = fileName.lastIndexOf('.');
    final extension = dotIndex >= 0
        ? fileName.substring(dotIndex + 1).trim().toLowerCase()
        : '';

    if (!allowedAvatarExtensions.contains(extension)) {
      throw const ApiException(
        type: ApiExceptionType.validation,
        message: 'Format foto harus JPG, JPEG, PNG, atau WEBP.',
      );
    }

    if (bytes.length > maxAvatarSizeBytes) {
      throw const ApiException(
        type: ApiExceptionType.validation,
        message: 'Ukuran foto maksimal 2 MB.',
      );
    }
  }
}
