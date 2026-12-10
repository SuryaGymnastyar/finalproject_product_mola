import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/services/admin_product_service.dart';

class AdminProductRepository {
  AdminProductRepository({
    required this.service,
    required this.storage,
  });

  final AdminProductService service;
  final LocalStorageService storage;

  bool get isAdmin => storage.getRole() == UserRole.admin;

  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) {
    return service.getProducts(
      page: page,
      search: search,
      categoryId: categoryId,
    );
  }

  Future<List<CategoryModel>> getCategories() => service.getCategories();

  Future<ProductModel?> createProduct(
    ProductFormData data, {
    PickedImageData? image,
  }) {
    return service.createProduct(data, image: image);
  }

  Future<ProductModel?> updateProduct(
    int id,
    ProductFormData data, {
    PickedImageData? image,
  }) {
    return service.updateProduct(id, data, image: image);
  }

  Future<String> deleteProduct(int id) => service.deleteProduct(id);
}