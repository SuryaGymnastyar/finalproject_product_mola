import 'dart:typed_data';

// Data input form Tambah/Edit Produk yang dikirim ke API
class ProductFormData {
  const ProductFormData({
    required this.categoryId,
    required this.name,
    required this.slug,
    required this.sku,
    required this.description,
    required this.price,
    required this.stock,
    required this.weight,
    required this.isActive,
  });

  final int categoryId;
  final String name;
  final String slug;
  final String sku;
  final String description;
  final double price;
  final int stock;
  final double weight;
  final bool isActive;

  // Body JSON untuk POST /products dan PUT /products/{id}
  Map<String, dynamic> toJson() {
    return {
      'category_id': categoryId,
      'name': name,
      'slug': slug,
      'sku': sku,
      'description': description,
      'price': price,
      'stock': stock,
      'weight': weight,
      'is_active': isActive,
    };
  }

  // Field multipart wajib berupa String; boolean dikirim '1'/'0' agar lolos validasi Laravel
  Map<String, String> toFormFields() {
    return {
      'category_id': '$categoryId',
      'name': name,
      'slug': slug,
      'sku': sku,
      'description': description,
      'price': '$price',
      'stock': '$stock',
      'weight': '$weight',
      'is_active': isActive ? '1' : '0',
    };
  }
}

// File gambar yang dipilih dari galeri/kamera
class PickedImageData {
  const PickedImageData({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}