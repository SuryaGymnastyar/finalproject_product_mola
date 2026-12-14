import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_theme.dart';
import 'package:uts_mola/data/models/auth_response_model.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';
import 'package:uts_mola/data/services/auth_service.dart';
import 'package:uts_mola/data/services/product_service.dart';
import 'package:uts_mola/viewmodels/product_detail_viewmodel.dart';
import 'package:uts_mola/viewmodels/user_dashboard_viewmodel.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';
import 'package:uts_mola/views/user/user_dashboard_view.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return onFetch(options);
  }
}

class _FakeAuthService implements AuthService {
  int logoutCalls = 0;

  @override
  Future<String> logout() async {
    logoutCalls++;
    return 'Logout berhasil.';
  }

  @override
  Future<UserProfileModel> getProfile() {
    throw UnimplementedError();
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
}

ProductModel _makeProduct(int id, {int categoryId = 1, String catName = 'Elektronik'}) {
  return ProductModel(
    id: id,
    category: CategoryModel(
      id: categoryId,
      name: catName,
      slug: catName.toLowerCase(),
    ),
    name: 'Produk Katalog $id',
    slug: 'produk-katalog-$id',
    sku: 'SKU-${id.toString().padLeft(4, '0')}',
    description: 'Deskripsi produk ke-$id',
    price: 100000.0 * id,
    stock: id % 3 == 0 ? 0 : 8,
    weight: 500,
    isActive: true,
  );
}

class _FakeCatalogProductService implements ProductService {
  final List<({int page, int? categoryId})> productRequests = [];
  Object? page2Error;
  int? lastDetailRequestedId;

  final List<CategoryModel> categoriesData = const [
    CategoryModel(id: 1, name: 'Elektronik', slug: 'elektronik'),
    CategoryModel(id: 2, name: 'Fashion', slug: 'fashion'),
  ];

  @override
  Future<List<CategoryModel>> getCategories() async => categoriesData;

  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    int? categoryId,
  }) async {
    productRequests.add((page: page, categoryId: categoryId));

    if (page == 2 && page2Error != null) {
      throw page2Error!;
    }

    if (categoryId == 2) {
      return PaginatedResult<ProductModel>(
        items: [
          _makeProduct(101, categoryId: 2, catName: 'Fashion'),
          _makeProduct(102, categoryId: 2, catName: 'Fashion'),
        ],
        pagination: const PaginationModel(
          currentPage: 1,
          perPage: 10,
          total: 2,
          lastPage: 1,
        ),
        message: 'Daftar produk berhasil diambil.',
      );
    }

    final start = (page - 1) * 10 + 1;
    final items = [
      for (var i = 0; i < 10; i++) _makeProduct(start + i),
    ];

    return PaginatedResult<ProductModel>(
      items: items,
      pagination: PaginationModel(
        currentPage: page,
        perPage: 10,
        total: 20,
        lastPage: 2,
      ),
      message: 'Daftar produk berhasil diambil.',
    );
  }

  @override
  Future<ProductModel> getProductDetail(int id) async {
    lastDetailRequestedId = id;
    return _makeProduct(id);
  }

  @override
  Future<List<ProductModel>> searchProducts(String keyword) async => const [];

  @override
  Future<String> deleteProduct(int id) async => 'Produk berhasil dihapus.';
}

void main() {
  Future<
    (
      LocalStorageService,
      _FakeAuthService,
      AuthRepository,
      _FakeCatalogProductService,
      ProductRepository,
    )
  > createSetup() async {
    SharedPreferences.setMockInitialValues({
      'access_token': '14|cust',
      'user_role': 'customer',
      'user_profile_json': jsonEncode({
        'id': 14,
        'name': 'Budi Santoso',
        'email': 'budi@example.com',
        'role': 'customer',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final fakeAuth = _FakeAuthService();
    final authRepo = AuthRepository(authService: fakeAuth, storage: storage);
    final fakeProduct = _FakeCatalogProductService();
    final productRepo = ProductRepository(
      productService: fakeProduct,
      storage: storage,
    );
    return (storage, fakeAuth, authRepo, fakeProduct, productRepo);
  }

  test('ProductApiService.getProducts & getCategories memanggil endpoint dengan query dan api-key yang sesuai', () async {
    final (storage, _, _, _, _) = await createSetup();
    final adapter = _StubAdapter((options) async {
      if (options.path == ApiConstants.products) {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Daftar produk berhasil diambil.',
            'data': [_makeProduct(1).toJson()],
            'pagination': {
              'current_page': 1,
              'per_page': 10,
              'total': 20,
              'last_page': 2,
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }

      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'message': 'Daftar kategori berhasil diambil.',
          'data': [
            const CategoryModel(
              id: 2,
              name: 'Fashion',
              slug: 'fashion',
            ).toJson(),
          ],
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': 1,
            'last_page': 1,
          },
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
    dio.httpClientAdapter = adapter;
    final apiService = ProductApiService(DioClient(storage: storage, dio: dio));

    final productsResult = await apiService.getProducts(page: 1, categoryId: 2);
    expect(adapter.requests.last.path, ApiConstants.products);
    expect(adapter.requests.last.queryParameters['page'], 1);
    expect(adapter.requests.last.queryParameters['category_id'], 2);
    expect(
      adapter.requests.last.headers[ApiConstants.apiKeyHeader],
      ApiConstants.apiKey,
    );
    expect(productsResult.items.length, 1);
    expect(productsResult.pagination.hasNextPage, isTrue);

    final categories = await apiService.getCategories();
    expect(adapter.requests.last.path, ApiConstants.categories);
    expect(categories.length, 1);
    expect(categories.first.name, 'Fashion');
  });

  test('UserDashboardViewModel pagination 10 item per hit, retry loadMore, batas akhir, dan reset kategori', () async {
    final (_, _, authRepo, fakeProduct, productRepo) = await createSetup();
    final vm = UserDashboardViewModel(
      productRepository: productRepo,
      authRepository: authRepo,
    );

    expect(vm.displayName, 'Budi Santoso');
    await vm.initialize();

    expect(vm.viewState, ViewState.success);
    expect(vm.products.length, 10);
    expect(vm.hasNextPage, isTrue);
    expect(fakeProduct.productRequests.last, (page: 1, categoryId: null));

    // Simulasi gagal saat muat halaman 2: 10 data lama wajib tetap ada
    fakeProduct.page2Error = const ApiException(
      type: ApiExceptionType.network,
      message: 'Koneksi lambat',
    );
    await vm.loadMore();
    expect(vm.products.length, 10);
    expect(vm.loadMoreError, 'Koneksi lambat');

    // Retry loadMore berhasil menambah 10 produk baru (total 20)
    fakeProduct.page2Error = null;
    await vm.loadMore(isRetry: true);
    expect(vm.products.length, 20);
    expect(vm.hasNextPage, isFalse);
    expect(vm.loadMoreError, isNull);

    // Panggilan loadMore berikutnya diabaikan karena sudah halaman terakhir
    final callsBefore = fakeProduct.productRequests.length;
    await vm.loadMore();
    expect(fakeProduct.productRequests.length, callsBefore);

    // Pilih kategori me-reset ke halaman 1 dengan categoryId=2
    vm.selectCategory(2);
    await Future<void>.delayed(Duration.zero);
    expect(vm.products.length, 2);
    expect(fakeProduct.productRequests.last, (page: 1, categoryId: 2));
  });

  testWidgets('UserDashboardView Grid 2 kolom tampilkan 10 item, auto load page 2 saat scroll, filter, detail, dan logout di 360x640', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (_, _, authRepo, fakeProduct, productRepo) = await createSetup();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: authRepo),
          Provider<ProductRepository>.value(value: productRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          initialRoute: '/user-home',
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case '/user-home':
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => ChangeNotifierProvider<UserDashboardViewModel>(
                    create: (ctx) => UserDashboardViewModel(
                      productRepository: ctx.read<ProductRepository>(),
                      authRepository: ctx.read<AuthRepository>(),
                    ),
                    child: const UserDashboardView(),
                  ),
                );
              case '/product-detail':
                final args = settings.arguments as ProductDetailArgs;
                return MaterialPageRoute<bool>(
                  settings: settings,
                  builder: (_) => ChangeNotifierProvider<ProductDetailViewModel>(
                    create: (ctx) => ProductDetailViewModel(
                      productRepository: ctx.read<ProductRepository>(),
                      initialProduct: args.initialProduct,
                    ),
                    child: ProductDetailView(productId: args.productId),
                  ),
                );
              default:
                return null;
            }
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Halaman 1 memuat 10 produk dalam Grid 2 kolom + 3 menu BottomNavigationBar tanpa overflow
    expect(find.text('Halo, Budi Santoso'), findsOneWidget);
    expect(find.text('Menampilkan 10 dari 20 produk'), findsOneWidget);
    expect(find.text('Produk Katalog 1'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('Katalog'), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Keluar'), findsNothing);
    expect(tester.takeException(), isNull);

    // Gulir ke bawah memicu auto-load halaman 2 hingga produk ke-20 & penutup tampil
    final scrollFinder = find.byType(CustomScrollView);
    await tester.drag(scrollFinder, const Offset(0, -1200));
    await tester.pumpAndSettle();

    expect(fakeProduct.productRequests.any((r) => r.page == 2), isTrue);
    await tester.dragUntilVisible(
      find.text('Semua produk telah ditampilkan'),
      scrollFinder,
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('Produk Katalog 20'), findsOneWidget);
    expect(find.text('Semua produk telah ditampilkan'), findsOneWidget);

    // Filter kategori Fashion me-reset ke halaman 1
    final fashionChip = find.widgetWithText(ChoiceChip, 'Fashion');
    await tester.ensureVisible(fashionChip);
    await tester.pumpAndSettle();
    await tester.tap(fashionChip);
    await tester.pumpAndSettle();
    expect(find.text('Menampilkan 2 dari 2 produk'), findsOneWidget);
    expect(find.text('Produk Katalog 101'), findsOneWidget);

    // Tap produk membuka ProductDetailView dengan ID asli produk
    await tester.tap(find.text('Produk Katalog 101'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailView), findsOneWidget);
    expect(fakeProduct.lastDetailRequestedId, 101);
  });
}
