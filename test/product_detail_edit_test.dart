import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/core/theme/app_theme.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/repositories/admin_product_repository.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';
import 'package:uts_mola/data/services/admin_product_service.dart';
import 'package:uts_mola/data/services/product_service.dart';
import 'package:uts_mola/viewmodels/product_detail_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_form_viewmodel.dart';
import 'package:uts_mola/views/admin/product_form_view.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';

class _FakeDetailProductService implements ProductService {
  _FakeDetailProductService(this.current);

  ProductModel current;

  @override
  Future<List<CategoryModel>> getCategories() async => const [
    CategoryModel(id: 1, name: 'Elektronik', slug: 'elektronik'),
  ];

  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    int? categoryId,
  }) async {
    return PaginatedResult<ProductModel>(
      items: [current],
      pagination: const PaginationModel(
        currentPage: 1,
        perPage: 10,
        total: 1,
        lastPage: 1,
      ),
      message: 'OK',
    );
  }

  @override
  Future<ProductModel> getProductDetail(int id) async => current;

  @override
  Future<List<ProductModel>> searchProducts(String keyword) async => [current];

  @override
  Future<String> deleteProduct(int id) async => 'Produk berhasil dihapus.';
}

class _FakeAdminProductService implements AdminProductService {
  _FakeAdminProductService(this.detailService);

  final _FakeDetailProductService detailService;

  @override
  Future<List<CategoryModel>> getCategories() async => const [
    CategoryModel(id: 1, name: 'Elektronik', slug: 'elektronik'),
  ];

  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    return PaginatedResult<ProductModel>(
      items: [detailService.current],
      pagination: const PaginationModel(
        currentPage: 1,
        perPage: 10,
        total: 1,
        lastPage: 1,
      ),
      message: 'OK',
    );
  }

  @override
  Future<ProductModel?> createProduct(
    ProductFormData data, {
    PickedImageData? image,
  }) async =>
      null;

  @override
  Future<ProductModel?> updateProduct(
    int id,
    ProductFormData data, {
    PickedImageData? image,
  }) async {
    final updated = ProductModel(
      id: id,
      category: const CategoryModel(
        id: 1,
        name: 'Elektronik',
        slug: 'elektronik',
      ),
      name: data.name,
      slug: data.slug,
      sku: data.sku,
      description: data.description,
      price: data.price,
      stock: data.stock,
      weight: data.weight,
      isActive: data.isActive,
    );
    detailService.current = updated;
    return updated;
  }

  @override
  Future<String> deleteProduct(int id) async => 'Produk berhasil dihapus.';
}

void main() {
  testWidgets(
    'ProductDetailView bebas overflow _SpecRow di 360x640, tombol Edit Produk membuka /product-form dan mengembalikan hasil edit',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        'access_token': '1|admin',
        'user_role': 'admin',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      const initialProduct = ProductModel(
        id: 7,
        category: CategoryModel(
          id: 1,
          name: 'Elektronik',
          slug: 'elektronik',
        ),
        name: 'Laptop Uji Lama',
        slug: 'laptop-uji-lama',
        sku: 'SKU-SUPER-PANJANG-UNTUK-UJI-OVERFLOW-360',
        description: 'Deskripsi awal produk.',
        price: 7500000,
        stock: 99999,
        weight: 1450,
        isActive: true,
      );

      final detailService = _FakeDetailProductService(initialProduct);
      final productRepo = ProductRepository(
        productService: detailService,
        storage: storage,
      );
      final adminRepo = AdminProductRepository(
        service: _FakeAdminProductService(detailService),
        storage: storage,
      );

      Object? returnedFromDetail;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ProductRepository>.value(value: productRepo),
            Provider<AdminProductRepository>.value(value: adminRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            onGenerateRoute: (settings) {
              if (settings.name == '/product-detail') {
                final args = settings.arguments as ProductDetailArgs;
                return MaterialPageRoute<Object?>(
                  settings: settings,
                  builder: (_) => ChangeNotifierProvider<ProductDetailViewModel>(
                    create: (ctx) => ProductDetailViewModel(
                      productRepository: ctx.read<ProductRepository>(),
                      initialProduct: args.initialProduct,
                    ),
                    child: ProductDetailView(productId: args.productId),
                  ),
                );
              }
              if (settings.name == '/product-form') {
                final product = settings.arguments as ProductModel?;
                return MaterialPageRoute<Object?>(
                  settings: settings,
                  builder: (_) => ChangeNotifierProvider<ProductFormViewModel>(
                    create: (ctx) => ProductFormViewModel(
                      repository: ctx.read<AdminProductRepository>(),
                      initialProduct: product,
                    ),
                    child: const ProductFormView(),
                  ),
                );
              }
              return MaterialPageRoute<void>(
                builder: (ctx) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        returnedFromDetail =
                            await Navigator.of(ctx).pushNamed<Object?>(
                          '/product-detail',
                          arguments: ProductDetailArgs(
                            productId: initialProduct.id,
                            initialProduct: initialProduct,
                          ),
                        );
                      },
                      child: const Text('Buka Detail'),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Buka Detail'));
      await tester.pumpAndSettle();

      // Pastikan detail produk tampil tanpa overflow meski SKU & stok panjang
      expect(find.byType(ProductDetailView), findsOneWidget);
      expect(find.text('Laptop Uji Lama'), findsOneWidget);
      expect(find.text('99999 unit'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tekan Edit Produk -> membuka ProductFormView
      final editBtn = find.widgetWithText(OutlinedButton, 'Edit Produk');
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      expect(find.byType(ProductFormView), findsOneWidget);
      expect(find.text('Edit Produk'), findsOneWidget);

      // Ubah nama & harga lalu simpan (ListView membangun field secara lazy)
      final listFinder = find.byType(ListView);
      final nameField = find.widgetWithText(TextFormField, 'Laptop Uji Lama');
      await tester.dragUntilVisible(
        nameField,
        listFinder,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.enterText(nameField, 'Laptop Uji Baru');

      final priceField = find.widgetWithText(TextFormField, '7500000');
      await tester.dragUntilVisible(
        priceField,
        listFinder,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.enterText(priceField, '8250000');

      final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan Perubahan');
      await tester.dragUntilVisible(
        saveBtn,
        listFinder,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      // Kembali di ProductDetailView: tampilan otomatis terbarui
      expect(find.byType(ProductDetailView), findsOneWidget);
      expect(find.text('Laptop Uji Baru'), findsOneWidget);
      expect(find.text('Rp 8.250.000'), findsOneWidget);

      // Tekan tombol Back AppBar -> mengembalikan ProductModel terbaru
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(returnedFromDetail, isA<ProductModel>());
      expect((returnedFromDetail as ProductModel).name, 'Laptop Uji Baru');
    },
  );
}
