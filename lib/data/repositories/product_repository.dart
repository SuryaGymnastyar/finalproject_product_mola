import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/services/product_service.dart';

class ProductRepository {
  ProductRepository({
    required this.productService,
    required this.storage,
  });

  final ProductService productService;
  final LocalStorageService storage;

  UserRole get currentUserRole => storage.getRole() ?? UserRole.customer;

  bool get isAdmin => currentUserRole == UserRole.admin;

  Future<ProductModel> getProductDetail(int id) {
    return productService.getProductDetail(id);
  }

  Future<List<ProductModel>> searchProducts(String keyword) {
    return productService.searchProducts(keyword);
  }

  Future<String> deleteProduct(int id) {
    return productService.deleteProduct(id);
  }
}