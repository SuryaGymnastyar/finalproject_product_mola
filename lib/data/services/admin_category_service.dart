import 'package:dio/dio.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';

abstract interface class AdminCategoryService {
  Future<PaginatedResult<CategoryModel>> getCategories({int page = 1});

  Future<CategoryModel?> createCategory(
    CategoryFormData data, {
    PickedImageData? image,
  });

  Future<CategoryModel?> updateCategory(
    int id,
    CategoryFormData data, {
    PickedImageData? image,
  });

  Future<String> deleteCategory(int id);
}

class AdminCategoryApiService implements AdminCategoryService {
  AdminCategoryApiService(this._dioClient);

  final DioClient _dioClient;

  @override
  Future<PaginatedResult<CategoryModel>> getCategories({int page = 1}) async {
    final response = await _dioClient.get(
      ApiConstants.categories,
      queryParameters: {'page': page},
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      return PaginatedResult<CategoryModel>.fromJson(
        body,
        CategoryModel.fromJson,
      );
    }

    throw const ApiException(
      type: ApiExceptionType.unknown,
      message: 'Format daftar kategori dari server tidak sesuai.',
    );
  }

  @override
  Future<CategoryModel?> createCategory(
    CategoryFormData data, {
    PickedImageData? image,
  }) async {
    final Object payload =
        image == null ? data.toJson() : _buildFormData(data, image);

    final response = await _dioClient.post(
      ApiConstants.categories,
      data: payload,
    );
    return _parseCategory(response.data);
  }

  @override
  Future<CategoryModel?> updateCategory(
    int id,
    CategoryFormData data, {
    PickedImageData? image,
  }) async {
    final path = '${ApiConstants.categories}/$id';

    final response = image == null
        ? await _dioClient.put(path, data: data.toJson())
        : await _dioClient.post(
            path,
            data: _buildFormData(data, image, spoofPut: true),
          );

    return _parseCategory(response.data);
  }

  @override
  Future<String> deleteCategory(int id) async {
    final response = await _dioClient.delete('${ApiConstants.categories}/$id');
    final body = response.data;

    if (body is Map<String, dynamic>) {
      final message = body['message']?.toString().trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
    }
    return 'Kategori berhasil dihapus.';
  }

  FormData _buildFormData(
    CategoryFormData data,
    PickedImageData image, {
    bool spoofPut = false,
  }) {
    return FormData.fromMap({
      ...data.toFormFields(),
      if (spoofPut) '_method': 'PUT',
      'image': MultipartFile.fromBytes(image.bytes, filename: image.fileName),
    });
  }

  CategoryModel? _parseCategory(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        final category = data['category'];
        if (category is Map<String, dynamic>) {
          return CategoryModel.fromJson(category);
        }
        return CategoryModel.fromJson(data);
      }
    }
    return null;
  }
}
