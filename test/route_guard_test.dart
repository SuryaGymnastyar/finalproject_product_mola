import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/data/models/auth_response_model.dart';
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/models/user_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/repositories/admin_category_repository.dart';
import 'package:uts_mola/data/repositories/admin_product_repository.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';
import 'package:uts_mola/data/services/admin_category_service.dart';
import 'package:uts_mola/data/services/admin_product_service.dart';
import 'package:uts_mola/data/services/auth_service.dart';
import 'package:uts_mola/data/services/product_service.dart';
import 'package:uts_mola/main.dart';
import 'package:uts_mola/viewmodels/product_form_viewmodel.dart';
import 'package:uts_mola/views/admin/admin_category_view.dart';
import 'package:uts_mola/views/admin/admin_dashboard_view.dart';
import 'package:uts_mola/views/admin/category_form_view.dart';
import 'package:uts_mola/views/admin/product_form_view.dart';
import 'package:uts_mola/views/auth/login_view.dart';
import 'package:uts_mola/views/product/product_search_view.dart';
import 'package:uts_mola/views/user/user_dashboard_view.dart';

class _FakeAuthService implements AuthService {
  UserRole role = UserRole.customer;

  @override
  Future<UserProfileModel> getProfile() async {
    return UserProfileModel(
      user: UserModel(
        id: 1,
        name: role == UserRole.admin ? 'Admin' : 'Budi',
        email: role == UserRole.admin ? 'admin@mola.id' : 'budi@mola.id',
        role: role,
      ),
    );
  }

  @override
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<RegisterResponseModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> logout() async => 'Logout berhasil.';
}

class _FakeProductService implements ProductService {
  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    int? categoryId,
  }) async {
    return const PaginatedResult<ProductModel>(
      items: [],
      pagination: PaginationModel(
        currentPage: 1,
        perPage: 10,
        total: 0,
        lastPage: 1,
      ),
      message: 'OK',
    );
  }

  @override
  Future<List<CategoryModel>> getCategories() async => const [];

  @override
  Future<ProductModel> getProductDetail(int id) {
    throw UnimplementedError();
  }

  @override
  Future<List<ProductModel>> searchProducts(String keyword) async => const [];

  @override
  Future<String> deleteProduct(int id) {
    throw UnimplementedError();
  }
}

class _FakeAdminProductService implements AdminProductService {
  int callCount = 0;

  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    callCount++;
    return const PaginatedResult<ProductModel>(
      items: [],
      pagination: PaginationModel(
        currentPage: 1,
        perPage: 10,
        total: 0,
        lastPage: 1,
      ),
      message: 'OK',
    );
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    callCount++;
    return const [
      CategoryModel(id: 1, name: 'Elektronik', slug: 'elektronik'),
    ];
  }

  @override
  Future<ProductModel?> createProduct(
    ProductFormData data, {
    PickedImageData? image,
  }) async {
    callCount++;
    return null;
  }

  @override
  Future<ProductModel?> updateProduct(
    int id,
    ProductFormData data, {
    PickedImageData? image,
  }) async {
    callCount++;
    return null;
  }

  @override
  Future<String> deleteProduct(int id) async {
    callCount++;
    return 'Produk berhasil dihapus.';
  }
}

class _FakeAdminCategoryService implements AdminCategoryService {
  int callCount = 0;

  @override
  Future<PaginatedResult<CategoryModel>> getCategories({int page = 1}) async {
    callCount++;
    return const PaginatedResult<CategoryModel>(
      items: [
        CategoryModel(id: 1, name: 'Elektronik', slug: 'elektronik'),
      ],
      pagination: PaginationModel(
        currentPage: 1,
        perPage: 10,
        total: 1,
        lastPage: 1,
      ),
      message: 'OK',
    );
  }

  @override
  Future<CategoryModel?> createCategory(
    CategoryFormData data, {
    PickedImageData? image,
  }) async {
    callCount++;
    return null;
  }

  @override
  Future<CategoryModel?> updateCategory(
    int id,
    CategoryFormData data, {
    PickedImageData? image,
  }) async {
    callCount++;
    return null;
  }

  @override
  Future<String> deleteCategory(int id) async {
    callCount++;
    return 'Kategori berhasil dihapus.';
  }
}

void main() {
  Future<
    (
      LocalStorageService,
      _FakeAuthService,
      AuthRepository,
      ProductRepository,
      _FakeAdminProductService,
      AdminProductRepository,
      _FakeAdminCategoryService,
      AdminCategoryRepository,
    )
  > createSetup({
    Map<String, Object> initialPrefs = const {},
    UserRole role = UserRole.customer,
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final authService = _FakeAuthService()..role = role;
    final authRepo = AuthRepository(authService: authService, storage: storage);
    final productRepo = ProductRepository(
      productService: _FakeProductService(),
      storage: storage,
    );
    final adminService = _FakeAdminProductService();
    final adminRepo = AdminProductRepository(
      service: adminService,
      storage: storage,
    );
    final adminCategoryService = _FakeAdminCategoryService();
    final adminCategoryRepo = AdminCategoryRepository(
      service: adminCategoryService,
      storage: storage,
    );
    return (
      storage,
      authService,
      authRepo,
      productRepo,
      adminService,
      adminRepo,
      adminCategoryService,
      adminCategoryRepo,
    );
  }

  test('ProductFormViewModel memblokir aksi kategori dan submit untuk role customer', () async {
    final (storage, _, _, _, adminService, adminRepo, _, _) = await createSetup(
      initialPrefs: {
        'access_token': '14|tok',
        'user_role': 'customer',
      },
      role: UserRole.customer,
    );

    expect(storage.getRole(), UserRole.customer);

    final vm = ProductFormViewModel(repository: adminRepo);
    expect(vm.isAdmin, isFalse);

    await vm.loadCategories();
    final saved = await vm.submit(
      const ProductFormData(
        categoryId: 1,
        name: 'Produk Tes',
        slug: 'produk-tes',
        sku: 'SKU-1',
        description: 'Deskripsi',
        price: 10000,
        stock: 5,
        weight: 100,
        isActive: true,
      ),
    );

    expect(saved, isFalse);
    expect(vm.errorMessage, 'Akses ditolak. Fitur ini khusus Admin.');
    expect(adminService.callCount, 0);
  });

  testWidgets('Route guard memaksa pengguna tanpa sesi ke LoginView saat membuka route privat', (
    tester,
  ) async {
    final (
      _,
      _,
      authRepo,
      productRepo,
      adminService,
      adminRepo,
      adminCategoryService,
      adminCategoryRepo,
    ) = await createSetup();

    await tester.pumpWidget(
      MyApp(
        authRepository: authRepo,
        productRepository: productRepo,
        adminProductRepository: adminRepo,
        adminCategoryRepository: adminCategoryRepo,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);

    final nav = MyApp.navigatorKey.currentState!;
    for (final route in const [
      '/admin-dashboard',
      '/product-form',
      '/admin-categories',
      '/category-form',
      '/user-home',
      '/profile',
      '/product-search',
      '/product-detail',
    ]) {
      nav.pushNamed(route);
      await tester.pumpAndSettle();
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(AdminDashboardView), findsNothing);
      expect(find.byType(ProductFormView), findsNothing);
      expect(find.byType(AdminCategoryView), findsNothing);
      expect(find.byType(CategoryFormView), findsNothing);
      expect(find.byType(UserDashboardView), findsNothing);
    }

    expect(adminService.callCount, 0);
    expect(adminCategoryService.callCount, 0);
  });

  testWidgets('Route guard memblokir customer dari route admin tapi mengizinkan route user', (
    tester,
  ) async {
    final (
      _,
      _,
      authRepo,
      productRepo,
      adminService,
      adminRepo,
      adminCategoryService,
      adminCategoryRepo,
    ) = await createSetup(
      initialPrefs: {
        'access_token': '14|cust',
        'user_role': 'customer',
      },
      role: UserRole.customer,
    );

    await tester.pumpWidget(
      MyApp(
        authRepository: authRepo,
        productRepository: productRepo,
        adminProductRepository: adminRepo,
        adminCategoryRepository: adminCategoryRepo,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.byType(UserDashboardView), findsOneWidget);

    final nav = MyApp.navigatorKey.currentState!;

    // Coba buka route khusus Admin sebagai Customer
    nav.pushNamed('/admin-dashboard');
    await tester.pumpAndSettle();
    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.text('Akses Khusus Admin'), findsOneWidget);
    expect(find.byType(AdminDashboardView), findsNothing);

    nav.pushNamed('/product-form');
    await tester.pumpAndSettle();
    expect(find.text('Akses Khusus Admin'), findsOneWidget);
    expect(find.byType(ProductFormView), findsNothing);

    nav.pushNamed('/admin-categories');
    await tester.pumpAndSettle();
    expect(find.text('Akses Khusus Admin'), findsOneWidget);
    expect(find.byType(AdminCategoryView), findsNothing);

    nav.pushNamed('/category-form');
    await tester.pumpAndSettle();
    expect(find.text('Akses Khusus Admin'), findsOneWidget);
    expect(find.byType(CategoryFormView), findsNothing);
    expect(adminService.callCount, 0);
    expect(adminCategoryService.callCount, 0);

    // Kembali ke dashboard Customer melalui tombol aksi guard
    final backBtn = find.widgetWithText(ElevatedButton, 'Kembali ke Dashboard');
    await tester.ensureVisible(backBtn);
    await tester.tap(backBtn);
    await tester.pumpAndSettle();
    expect(find.byType(UserDashboardView), findsOneWidget);

    // Customer tetap bisa membuka pencarian produk
    nav.pushNamed('/product-search');
    await tester.pumpAndSettle();
    expect(find.byType(ProductSearchView), findsOneWidget);
  });

  testWidgets('Route guard mengizinkan admin membuka /admin-dashboard, /admin-categories, dan /product-form', (
    tester,
  ) async {
    final (
      _,
      _,
      authRepo,
      productRepo,
      adminService,
      adminRepo,
      adminCategoryService,
      adminCategoryRepo,
    ) = await createSetup(
      initialPrefs: {
        'access_token': '1|admin',
        'user_role': 'admin',
      },
      role: UserRole.admin,
    );

    await tester.pumpWidget(
      MyApp(
        authRepository: authRepo,
        productRepository: productRepo,
        adminProductRepository: adminRepo,
        adminCategoryRepository: adminCategoryRepo,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardView), findsOneWidget);
    expect(adminService.callCount, greaterThan(0));
    expect(find.byKey(const Key('admin_add_nav_button')), findsOneWidget);
    expect(find.text('Produk'), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminCategoryView), findsOneWidget);
    expect(adminCategoryService.callCount, greaterThan(0));

    MyApp.navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byType(AdminDashboardView), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin_add_nav_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ProductFormView), findsOneWidget);
    expect(find.text('Akses Khusus Admin'), findsNothing);
  });
}
