import 'package:uts_mola/core/constants/api_constants.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    this.imageUrl,
    this.isActive = true,
    this.productsCount,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final String? imageUrl;
  final bool isActive;
  final int? productsCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String? get resolvedImageUrl {
    final full = imageUrl?.trim() ?? '';
    if (full.isNotEmpty) {
      return full;
    }
    final relative = image?.trim() ?? '';
    if (relative.isEmpty) {
      return null;
    }
    if (relative.startsWith('http://') || relative.startsWith('https://')) {
      return relative;
    }
    var cleanPath = relative.startsWith('/') ? relative.substring(1) : relative;
    if (cleanPath.startsWith('storage/')) {
      cleanPath = cleanPath.substring('storage/'.length);
    }
    return '${ApiConstants.storageBaseUrl}/$cleanPath';
  }

  bool get isSvgImage {
    final url = resolvedImageUrl;
    if (url == null) return false;
    final path = Uri.tryParse(url)?.path ?? url;
    return path.toLowerCase().endsWith('.svg');
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: _parseInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString(),
      image: json['image']?.toString(),
      imageUrl: json['image_url']?.toString(),
      isActive: _parseBool(json['is_active'], fallback: true),
      productsCount: _parseInt(json['products_count']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'description': description,
      'image': image,
      'image_url': ?imageUrl,
      'is_active': isActive,
      'products_count': ?productsCount,
      'created_at': ?createdAt?.toIso8601String(),
      'updated_at': ?updatedAt?.toIso8601String(),
    };
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static bool _parseBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return fallback;
  }
}
