import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/data/models/user_model.dart';

class ProfileModel {
  const ProfileModel({
    this.fullName,
    this.gender,
    this.birthDate,
    this.avatar,
    this.avatarUrl,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  final String? fullName;
  final String? gender;
  final String? birthDate;
  final String? avatar;
  final String? avatarUrl;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  String? get resolvedAvatarUrl {
    final raw = (avatarUrl != null && avatarUrl!.trim().isNotEmpty)
        ? avatarUrl!.trim()
        : avatar?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    final cleanPath = raw.startsWith('/') ? raw.substring(1) : raw;
    if (cleanPath.startsWith('storage/')) {
      return 'https://mola.forloop.my.id/$cleanPath';
    }
    return '${ApiConstants.storageBaseUrl}/$cleanPath';
  }

  String? get birthDateOnly {
    final raw = birthDate?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final tIndex = raw.indexOf('T');
    return tIndex > 0 ? raw.substring(0, tIndex) : raw;
  }

  ProfileModel copyWith({
    String? fullName,
    String? gender,
    String? birthDate,
    String? avatar,
    String? avatarUrl,
    bool clearAvatar = false,
    String? address,
    String? city,
    String? province,
    String? postalCode,
  }) {
    return ProfileModel(
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      avatar: clearAvatar ? null : (avatar ?? this.avatar),
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
    );
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      fullName: json['full_name']?.toString(),
      gender: json['gender']?.toString(),
      birthDate: json['birth_date']?.toString(),
      avatar: json['avatar']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      province: json['province']?.toString(),
      postalCode: json['postal_code']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'gender': gender,
      'birth_date': birthDate,
      'avatar': avatar,
      'avatar_url': avatarUrl,
      'address': address,
      'city': city,
      'province': province,
      'postal_code': postalCode,
    };
  }
}

class UserProfileModel {
  const UserProfileModel({
    required this.user,
    this.profile,
  });

  final UserModel user;
  final ProfileModel? profile;

  UserProfileModel copyWith({
    UserModel? user,
    ProfileModel? profile,
  }) {
    return UserProfileModel(
      user: user ?? this.user,
      profile: profile ?? this.profile,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final userRaw = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final profileRaw = data['profile'];

    return UserProfileModel(
      user: UserModel.fromJson(userRaw),
      profile: profileRaw is Map<String, dynamic>
          ? ProfileModel.fromJson(profileRaw)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': user.toJson(),
      'profile': profile?.toJson(),
    };
  }
}
