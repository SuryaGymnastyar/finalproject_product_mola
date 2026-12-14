import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/services/admin_category_service.dart';

class AdminCategoryRepository {
  AdminCategoryRepository({
    required this.service,
    required this.storage,
  });

  final AdminCategoryService service;
  final LocalStorageService storage;

  bool get isAdmin => storage.getRole() == UserRole.admin;

  Future<PaginatedResult<CategoryModel>> getCategories({int page = 1}) {
    return service.getCategories(page: page);
  }

  Future<CategoryModel?> createCategory(
    CategoryFormData data, {
    PickedImageData? image,
  }) {
    return service.createCategory(data, image: image);
  }

  Future<CategoryModel?> updateCategory(
    int id,
    CategoryFormData data, {
    PickedImageData? image,
  }) {
    return service.updateCategory(id, data, image: image);
  }

  Future<String> deleteCategory(int id) => service.deleteCategory(id);
}
