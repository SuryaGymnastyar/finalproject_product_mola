import 'package:uts_mola/data/models/category_model.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    this.category,
    required this.name,
    required this.slug,
    required this.sku,
    required this.description,
    required this.price,
    required this.stock,
    required this.weight,
    this.image,
    this.imageUrl,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final CategoryModel? category;
  final String name;
  final String slug;
  final String sku;
  final String description;
  final double price;
  final int stock;
  final double weight;
  final String? image;
  final String? imageUrl;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isSvgImage => (imageUrl ?? image ?? '').toLowerCase().endsWith('.svg');

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final categoryRaw = json['category'];

    return ProductModel(
      id: _parseInt(json['id']),
      category: categoryRaw is Map<String, dynamic>
          ? CategoryModel.fromJson(categoryRaw)
          : null,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      sku: json['sku']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: _parseDouble(json['price']),
      stock: _parseInt(json['stock']),
      weight: _parseDouble(json['weight']),
      image: json['image']?.toString(),
      imageUrl: json['image_url']?.toString(),
      isActive: _parseBool(json['is_active'], fallback: true),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category?.toJson(),
      'name': name,
      'slug': slug,
      'sku': sku,
      'description': description,
      'price': price.toStringAsFixed(2),
      'stock': stock,
      'weight': weight.toStringAsFixed(2),
      'image': image,
      'image_url': imageUrl,
      'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _parseDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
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
