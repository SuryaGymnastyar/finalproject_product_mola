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
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/repositories/admin_category_repository.dart';
import 'package:uts_mola/data/services/admin_category_service.dart';
import 'package:uts_mola/viewmodels/admin_category_viewmodel.dart';
import 'package:uts_mola/viewmodels/category_form_viewmodel.dart';
import 'package:uts_mola/views/admin/admin_category_view.dart';
import 'package:uts_mola/views/admin/category_form_view.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  RequestOptions? lastOptions;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastOptions = options;
    return onFetch(options);
  }
}

class _FakeAdminCategoryService implements AdminCategoryService {
  final List<int> requestedPages = [];
  bool failLoadMoreOnce = false;
  final Set<int> protectedCategoryIds = {};
  final List<CategoryModel> items = List.generate(
    13,
    (index) => CategoryModel(
      id: index + 1,
      name: 'Kategori ${index + 1}',
      slug: 'kategori-${index + 1}',
      description: 'Deskripsi kategori ${index + 1}',
      isActive: true,
      productsCount: index == 0 ? 4 : 0,
    ),
  );

  @override
  Future<PaginatedResult<CategoryModel>> getCategories({int page = 1}) async {
    requestedPages.add(page);
    if (page == 2 && failLoadMoreOnce) {
      failLoadMoreOnce = false;
      throw const ApiException(
        type: ApiExceptionType.network,
        message: 'Koneksi bermasalah saat memuat halaman 2.',
      );
    }

    const perPage = 10;
    final start = (page - 1) * perPage;
    final slice = items.skip(start).take(perPage).toList();
    final lastPage = (items.length / perPage).ceil();

    return PaginatedResult<CategoryModel>(
      items: slice,
      pagination: PaginationModel(
        currentPage: page,
        perPage: perPage,
        total: items.length,
        lastPage: lastPage < 1 ? 1 : lastPage,
      ),
      message: 'Daftar kategori berhasil diambil.',
    );
  }

  @override
  Future<CategoryModel?> createCategory(
    CategoryFormData data, {
    PickedImageData? image,
  }) async {
    final created = CategoryModel(
      id: 99,
      name: data.name,
      slug: data.slug,
      description: data.description,
      isActive: data.isActive,
      productsCount: 0,
    );
    items.insert(0, created);
    return created;
  }

  @override
  Future<CategoryModel?> updateCategory(
    int id,
    CategoryFormData data, {
    PickedImageData? image,
  }) async {
    final index = items.indexWhere((c) => c.id == id);
    final updated = CategoryModel(
      id: id,
      name: data.name,
      slug: data.slug,
      description: data.description,
      isActive: data.isActive,
      productsCount: index >= 0 ? items[index].productsCount : 0,
    );
    if (index >= 0) {
      items[index] = updated;
    }
    return updated;
  }

  @override
  Future<String> deleteCategory(int id) async {
    if (protectedCategoryIds.contains(id)) {
      throw const ApiException(
        type: ApiExceptionType.validation,
        statusCode: 422,
        message: 'Kategori tidak dapat dihapus karena masih memiliki produk.',
      );
    }
    items.removeWhere((c) => c.id == id);
    return 'Kategori berhasil dihapus.';
  }
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: const {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  test(
    'CategoryModel memetakan path relatif SVG, URL penuh, dan nilai null dengan aman',
    () {
      final relativeSvg = CategoryModel.fromJson({
        'id': 1,
        'name': 'Elektronik',
        'slug': 'elektronik',
        'image': 'categories/elektronik.svg',
        'is_active': true,
      });
      expect(
        relativeSvg.resolvedImageUrl,
        '${ApiConstants.storageBaseUrl}/categories/elektronik.svg',
      );
      expect(relativeSvg.isSvgImage, isTrue);

      final fullPng = CategoryModel.fromJson({
        'id': 2,
        'name': 'Fashion',
        'slug': 'fashion',
        'image_url': 'https://cdn.example.com/fashion.png',
        'is_active': 1,
      });
      expect(fullPng.resolvedImageUrl, 'https://cdn.example.com/fashion.png');
      expect(fullPng.isSvgImage, isFalse);

      final emptyImg = CategoryModel.fromJson({
        'id': 3,
        'name': 'Cakes',
        'slug': 'cakes',
        'image': null,
      });
      expect(emptyImg.resolvedImageUrl, isNull);
      expect(emptyImg.isSvgImage, isFalse);
    },
  );

  test(
    'AdminCategoryApiService memanggil endpoint GET, POST, PUT, multipart _method=PUT, dan DELETE sesuai kontrak API',
    () async {
      SharedPreferences.setMockInitialValues({
        'access_token': '1|admin-token',
        'user_role': 'admin',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      late _StubAdapter adapter;
      adapter = _StubAdapter((options) async {
        if (options.method == 'GET' && options.path == ApiConstants.categories) {
          return _jsonResponse({
            'success': true,
            'message': 'Daftar kategori berhasil diambil.',
            'data': [
              {
                'id': 1,
                'name': 'Elektronik',
                'slug': 'elektronik',
                'description': 'Gadget',
                'image': 'categories/elektronik.svg',
                'is_active': true,
              },
            ],
            'pagination': {
              'current_page': 1,
              'per_page': 10,
              'total': 15,
              'last_page': 2,
            },
          });
        }
        if (options.method == 'DELETE') {
          return _jsonResponse(
            {
              'success': false,
              'message':
                  'Kategori tidak dapat dihapus karena masih memiliki produk.',
            },
            statusCode: 422,
          );
        }
        return _jsonResponse({
          'success': true,
          'message': 'OK',
          'data': {
            'id': 18,
            'name': 'Dapur',
            'slug': 'dapur',
            'description': 'Alat dapur',
            'is_active': true,
          },
        });
      });

      final dio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            ApiConstants.apiKeyHeader: ApiConstants.apiKey,
          },
        ),
      )..httpClientAdapter = adapter;

      final service = AdminCategoryApiService(
        DioClient(storage: storage, dio: dio),
      );

      final page1 = await service.getCategories(page: 1);
      expect(adapter.lastOptions?.queryParameters['page'], 1);
      expect(page1.items.length, 1);
      expect(page1.pagination.perPage, 10);
      expect(page1.pagination.hasNextPage, isTrue);

      const formData = CategoryFormData(
        name: 'Dapur',
        slug: 'dapur',
        description: 'Alat dapur',
        isActive: true,
      );

      final created = await service.createCategory(formData);
      expect(adapter.lastOptions?.method, 'POST');
      expect(adapter.lastOptions?.data, isA<Map<String, dynamic>>());
      expect(created?.id, 18);

      await service.updateCategory(18, formData);
      expect(adapter.lastOptions?.method, 'PUT');
      expect(adapter.lastOptions?.path, '${ApiConstants.categories}/18');

      await service.updateCategory(
        18,
        formData,
        image: PickedImageData(
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'kat.png',
        ),
      );
      expect(adapter.lastOptions?.method, 'POST');
      expect(adapter.lastOptions?.path, '${ApiConstants.categories}/18');
      final multipart = adapter.lastOptions?.data as FormData;
      expect(
        multipart.fields.any((f) => f.key == '_method' && f.value == 'PUT'),
        isTrue,
      );
      expect(multipart.files.any((f) => f.key == 'image'), isTrue);

      await expectLater(
        () => service.deleteCategory(1),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('masih memiliki produk'),
          ),
        ),
      );
    },
  );

  test(
    'AdminCategoryViewModel memuat max 10 item per hit, retry loadMore, dan mempertahankan item bila delete ditolak server',
    () async {
      SharedPreferences.setMockInitialValues({
        'access_token': '1|admin',
        'user_role': 'admin',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final fakeService = _FakeAdminCategoryService()
        ..failLoadMoreOnce = true
        ..protectedCategoryIds.add(1);
      final repo = AdminCategoryRepository(
        service: fakeService,
        storage: storage,
      );

      final vm = AdminCategoryViewModel(repo);
      await vm.loadFirstPage();
      expect(vm.viewState, ViewState.success);
      expect(vm.categories.length, 10);
      expect(vm.hasNextPage, isTrue);

      await vm.loadMore();
      expect(vm.categories.length, 10);
      expect(vm.loadMoreError, isNotNull);

      await vm.loadMore(isRetry: true);
      expect(vm.loadMoreError, isNull);
      expect(vm.categories.length, 13);
      expect(vm.hasNextPage, isFalse);

      final rejected = await vm.deleteCategory(vm.categories.first);
      expect(rejected.success, isFalse);
      expect(rejected.message, contains('masih memiliki produk'));
      expect(vm.categories.any((c) => c.id == 1), isTrue);

      final deleted = await vm.deleteCategory(vm.categories[1]);
      expect(deleted.success, isTrue);
      expect(vm.categories.any((c) => c.id == 2), isFalse);
    },
  );

  test(
    'CategoryFormViewModel memblokir customer dan memvalidasi format/ukuran gambar',
    () async {
      SharedPreferences.setMockInitialValues({
        'access_token': '2|cust',
        'user_role': 'customer',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final fakeService = _FakeAdminCategoryService();
      final repo = AdminCategoryRepository(
        service: fakeService,
        storage: storage,
      );

      final vm = CategoryFormViewModel(repository: repo);
      expect(
        vm.setPickedImage(
          PickedImageData(
            bytes: Uint8List.fromList([1, 2]),
            fileName: 'ikon.gif',
          ),
        ),
        'Format gambar harus JPG, JPEG, PNG, atau WEBP.',
      );
      expect(
        vm.setPickedImage(
          PickedImageData(
            bytes: Uint8List(CategoryFormViewModel.maxImageBytes + 1),
            fileName: 'besar.png',
          ),
        ),
        'Ukuran gambar maksimal 2 MB.',
      );

      final submitted = await vm.submit(
        const CategoryFormData(
          name: 'Tes',
          slug: 'tes',
          description: '',
          isActive: true,
        ),
      );
      expect(submitted, isFalse);
      expect(vm.errorMessage, 'Akses ditolak. Fitur ini khusus Admin.');
    },
  );

  testWidgets(
    'AdminCategoryView di 360x640 bebas overflow, scroll bawah auto-load halaman 2, edit terhubung, dan delete ditolak menampilkan SnackBar',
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
      final fakeService = _FakeAdminCategoryService()
        ..protectedCategoryIds.add(1);
      final repo = AdminCategoryRepository(
        service: fakeService,
        storage: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          routes: {
            '/category-form': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              final category = args is CategoryModel ? args : null;
              return ChangeNotifierProvider<CategoryFormViewModel>(
                create: (_) => CategoryFormViewModel(
                  repository: repo,
                  initialCategory: category,
                ),
                child: const CategoryFormView(),
              );
            },
          },
          home: ChangeNotifierProvider<AdminCategoryViewModel>(
            create: (_) => AdminCategoryViewModel(repo),
            child: const AdminCategoryView(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(fakeService.requestedPages, [1]);
      expect(find.text('Total 13 kategori'), findsOneWidget);
      expect(find.text('Kategori 1'), findsOneWidget);
      expect(find.text('Kategori 13'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.dragUntilVisible(
        find.text('Semua kategori telah ditampilkan'),
        find.byType(ListView),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();

      expect(fakeService.requestedPages, [1, 2]);
      expect(find.text('Kategori 13'), findsOneWidget);
      expect(find.text('Semua kategori telah ditampilkan'), findsOneWidget);

      await tester.dragUntilVisible(
        find.text('Kategori 1'),
        find.byType(ListView),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Hapus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text('Kategori tidak dapat dihapus karena masih memiliki produk.'),
        findsOneWidget,
      );
      expect(find.text('Kategori 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit').first);
      await tester.pumpAndSettle();

      expect(find.byType(CategoryFormView), findsOneWidget);
      expect(find.text('Edit Kategori'), findsOneWidget);

      final nameField = find.widgetWithText(TextFormField, 'Kategori 1');
      await tester.enterText(nameField, 'Elektronik Pro');
      final saveBtn = find.text('Simpan Perubahan');
      await tester.dragUntilVisible(
        saveBtn,
        find.byType(ListView),
        const Offset(0, -300),
      );
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      expect(find.byType(AdminCategoryView), findsOneWidget);
      expect(find.text('Elektronik Pro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
