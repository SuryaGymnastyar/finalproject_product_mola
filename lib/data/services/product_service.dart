import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/data/models/product_model.dart';

abstract interface class ProductService {
  Future<ProductModel> getProductDetail(int id);

  Future<List<ProductModel>> searchProducts(String keyword);

  Future<String> deleteProduct(int id);
}

class ProductApiService implements ProductService {
  ProductApiService(this._dioClient);

  final DioClient _dioClient;

  @override
  Future<ProductModel> getProductDetail(int id) async {
    final response = await _dioClient.get('${ApiConstants.products}/$id');
    final body = response.data;

    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        return ProductModel.fromJson(data);
      }
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format detail produk dari server tidak sesuai.',
    );
  }

  @override
  Future<List<ProductModel>> searchProducts(String keyword) async {
    final response = await _dioClient.get(
      ApiConstants.productsSearch,
      queryParameters: {'keyword': keyword},
    );
    final body = response.data;

    if (body is Map<String, dynamic>) {
      final rawData = body['data'];
      final List<dynamic>? list = rawData is List<dynamic>
          ? rawData
          : (rawData is Map<String, dynamic> && rawData['data'] is List<dynamic>)
              ? rawData['data'] as List<dynamic>
              : null;

      if (list != null) {
        return [
          for (final item in list)
            if (item is Map<String, dynamic>) ProductModel.fromJson(item),
        ];
      }
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format hasil pencarian produk tidak sesuai.',
    );
  }

  @override
  Future<String> deleteProduct(int id) async {
    final response = await _dioClient.delete('${ApiConstants.products}/$id');
    final body = response.data;

    if (body is Map<String, dynamic>) {
      final message = body['message']?.toString().trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
      return 'Produk berhasil dihapus.';
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format respons hapus produk tidak sesuai.',
    );
  }
}