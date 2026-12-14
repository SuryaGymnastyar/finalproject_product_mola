import 'package:dio/dio.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';

abstract interface class AdminProductService {
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  });

  Future<List<CategoryModel>> getCategories();

  Future<ProductModel?> createProduct(
    ProductFormData data, {
    PickedImageData? image,
  });

  Future<ProductModel?> updateProduct(
    int id,
    ProductFormData data, {
    PickedImageData? image,
  });

  Future<String> deleteProduct(int id);
}

class AdminProductApiService implements AdminProductService {
  AdminProductApiService(this._dioClient);

  final DioClient _dioClient;

  // Batas aman agar loop kategori tidak berjalan tanpa henti
  static const int _maxCategoryPages = 10;

  // GET /products?page=&search=&category_id=
  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    final keyword = search?.trim() ?? '';
    final response = await _dioClient.get(
      ApiConstants.products,
      queryParameters: {
        'page': page,
        if (keyword.isNotEmpty) 'search': keyword,
        if (categoryId != null) 'category_id': categoryId,
      },
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      return PaginatedResult<ProductModel>.fromJson(body, ProductModel.fromJson);
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format daftar produk dari server tidak sesuai.',
    );
  }

  // GET /categories (dimuat semua halaman untuk dropdown & filter)
  @override
  Future<List<CategoryModel>> getCategories() async {
    final categories = <CategoryModel>[];
    var page = 1;
    var hasNext = true;

    while (hasNext && page <= _maxCategoryPages) {
      final response = await _dioClient.get(
        ApiConstants.categories,
        queryParameters: {'page': page},
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        break;
      }
      final result = PaginatedResult<CategoryModel>.fromJson(
        body,
        CategoryModel.fromJson,
      );
      categories.addAll(result.items);
      hasNext = result.pagination.hasNextPage;
      page++;
    }

    return categories;
  }

  // POST /products (JSON, atau multipart jika ada gambar)
  @override
  Future<ProductModel?> createProduct(
    ProductFormData data, {
    PickedImageData? image,
  }) async {
    final Object payload =
        image == null ? data.toJson() : _buildFormData(data, image);

    final response = await _dioClient.post(ApiConstants.products, data: payload);
    return _parseProduct(response.data);
  }

  // PUT /products/{id} (JSON) atau POST /products/{id} + _method=PUT (ganti gambar)
  @override
  Future<ProductModel?> updateProduct(
    int id,
    ProductFormData data, {
    PickedImageData? image,
  }) async {
    final path = '${ApiConstants.products}/$id';

    final response = image == null
        ? await _dioClient.put(path, data: data.toJson())
        : await _dioClient.post(
            path,
            data: _buildFormData(data, image, spoofPut: true),
          );

    return _parseProduct(response.data);
  }

  // DELETE /products/{id}
  @override
  Future<String> deleteProduct(int id) async {
    final response = await _dioClient.delete('${ApiConstants.products}/$id');
    final body = response.data;

    if (body is Map<String, dynamic>) {
      final message = body['message']?.toString().trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
    }
    return 'Produk berhasil dihapus.';
  }

  FormData _buildFormData(
    ProductFormData data,
    PickedImageData image, {
    bool spoofPut = false,
  }) {
    return FormData.fromMap({
      ...data.toFormFields(),
      if (spoofPut) '_method': 'PUT',
      'image': MultipartFile.fromBytes(image.bytes, filename: image.fileName),
    });
  }

  // Server mengembalikan produk di data; jika tidak ada, kembalikan null
  ProductModel? _parseProduct(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        final product = data['product'];
        if (product is Map<String, dynamic>) {
          return ProductModel.fromJson(product);
        }
        return ProductModel.fromJson(data);
      }
    }
    return null;
  }
}