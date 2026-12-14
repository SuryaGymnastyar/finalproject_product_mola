import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/core/theme/app_theme.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/repositories/admin_category_repository.dart';
import 'package:uts_mola/data/repositories/admin_product_repository.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';
import 'package:uts_mola/data/repositories/profile_repository.dart';
import 'package:uts_mola/data/services/admin_category_service.dart';
import 'package:uts_mola/data/services/admin_product_service.dart';
import 'package:uts_mola/data/services/auth_service.dart';
import 'package:uts_mola/data/services/product_service.dart';
import 'package:uts_mola/data/services/profile_service.dart';
import 'package:uts_mola/viewmodels/admin_category_viewmodel.dart';
import 'package:uts_mola/viewmodels/admin_dashboard_viewmodel.dart';
import 'package:uts_mola/viewmodels/category_form_viewmodel.dart';
import 'package:uts_mola/viewmodels/login_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_detail_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_form_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_search_viewmodel.dart';
import 'package:uts_mola/viewmodels/profile_viewmodel.dart';
import 'package:uts_mola/viewmodels/register_viewmodel.dart';
import 'package:uts_mola/viewmodels/splash_viewmodel.dart';
import 'package:uts_mola/viewmodels/user_dashboard_viewmodel.dart';
import 'package:uts_mola/views/admin/admin_category_view.dart';
import 'package:uts_mola/views/admin/admin_dashboard_view.dart';
import 'package:uts_mola/views/admin/category_form_view.dart';
import 'package:uts_mola/views/admin/product_form_view.dart';
import 'package:uts_mola/views/auth/login_view.dart';
import 'package:uts_mola/views/auth/register_view.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';
import 'package:uts_mola/views/product/product_search_view.dart';
import 'package:uts_mola/views/profile/profile_view.dart';
import 'package:uts_mola/views/splash/splash_view.dart';
import 'package:uts_mola/views/user/user_dashboard_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorageService(prefs);
  final dioClient = DioClient(
    storage: storage,
    onUnauthorized: (message) {
      MyApp.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        '/login',
        (_) => false,
        arguments: message,
      );
      MyApp.scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(message)),
      );
    },
  );

  final authService = AuthApiService(dioClient);
  final authRepository = AuthRepository(
    authService: authService,
    storage: storage,
  );
  final profileService = ProfileApiService(dioClient);
  final profileRepository = ProfileRepository(
    profileService: profileService,
    storage: storage,
  );
  final productService = ProductApiService(dioClient);
  final productRepository = ProductRepository(
    productService: productService,
    storage: storage,
  );

  final adminProductRepository = AdminProductRepository(
    service: AdminProductApiService(dioClient),
    storage: storage,
  );
  final adminCategoryRepository = AdminCategoryRepository(
    service: AdminCategoryApiService(dioClient),
    storage: storage,
  );

  runApp(
    MyApp(
      authRepository: authRepository,
      profileRepository: profileRepository,
      productRepository: productRepository,
      adminProductRepository: adminProductRepository,
      adminCategoryRepository: adminCategoryRepository,
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.authRepository,
    this.profileRepository,
    this.productRepository,
    this.adminProductRepository,
    this.adminCategoryRepository,
    this.splashDuration = const Duration(milliseconds: 1200),
    this.registerRedirectDelay = const Duration(seconds: 2),
  });

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  final AuthRepository authRepository;
  final ProfileRepository? profileRepository;
  final ProductRepository? productRepository;
  final AdminProductRepository? adminProductRepository;
  final AdminCategoryRepository? adminCategoryRepository;
  final Duration splashDuration;
  final Duration registerRedirectDelay;

  bool get _isAuthenticated =>
      authRepository.storage.getToken()?.trim().isNotEmpty == true;

  bool get _isAdmin =>
      _isAuthenticated && authRepository.storage.getRole() == UserRole.admin;

  MaterialPageRoute<void> _buildLoginGuardRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => ChangeNotifierProvider<LoginViewModel>(
        create: (ctx) => LoginViewModel(ctx.read<AuthRepository>()),
        child: const LoginView(),
      ),
    );
  }

  MaterialPageRoute<void> _buildAdminForbiddenRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const _AdminOnlyGuardView(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveProfileRepo =
        profileRepository ??
        ProfileRepository(
          profileService: _AuthFallbackProfileService(
            authRepository.authService,
          ),
          storage: authRepository.storage,
        );

    final effectiveProductRepo =
        productRepository ??
        ProductRepository(
          productService: _FallbackProductService(),
          storage: authRepository.storage,
        );

    final effectiveAdminProductRepo =
        adminProductRepository ??
        AdminProductRepository(
          service: _FallbackAdminProductService(),
          storage: authRepository.storage,
        );

    final effectiveAdminCategoryRepo =
        adminCategoryRepository ??
        AdminCategoryRepository(
          service: _FallbackAdminCategoryService(),
          storage: authRepository.storage,
        );

    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ProfileRepository>.value(value: effectiveProfileRepo),
        Provider<ProductRepository>.value(value: effectiveProductRepo),
        Provider<AdminProductRepository>.value(
          value: effectiveAdminProductRepo,
        ),
        Provider<AdminCategoryRepository>.value(
          value: effectiveAdminCategoryRepo,
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: scaffoldMessengerKey,
        initialRoute: '/',
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<SplashViewModel>(
            create: (ctx) => SplashViewModel(ctx.read<AuthRepository>()),
            child: SplashView(displayDuration: splashDuration),
          ),
        );
      case '/register':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<RegisterViewModel>(
            create: (ctx) => RegisterViewModel(ctx.read<AuthRepository>()),
            child: RegisterView(successRedirectDelay: registerRedirectDelay),
          ),
        );
      case '/login':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<LoginViewModel>(
            create: (ctx) => LoginViewModel(ctx.read<AuthRepository>()),
            child: const LoginView(),
          ),
        );
      case '/profile':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<ProfileViewModel>(
            create: (ctx) => ProfileViewModel(
              profileRepository: ctx.read<ProfileRepository>(),
              authRepository: ctx.read<AuthRepository>(),
            ),
            child: const ProfileView(),
          ),
        );
      case '/product-detail':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        final args = settings.arguments;
        final productId = args is ProductDetailArgs
            ? args.productId
            : (args is int ? args : 1);
        final initialProduct =
            args is ProductDetailArgs ? args.initialProduct : null;

        return MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<ProductDetailViewModel>(
            create: (ctx) => ProductDetailViewModel(
              productRepository: ctx.read<ProductRepository>(),
              initialProduct: initialProduct,
            ),
            child: ProductDetailView(productId: productId),
          ),
        );
      case '/product-search':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<ProductSearchViewModel>(
            create: (ctx) => ProductSearchViewModel(
              productRepository: ctx.read<ProductRepository>(),
            ),
            child: const ProductSearchView(),
          ),
        );
      case '/admin-dashboard':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        if (!_isAdmin) {
          return _buildAdminForbiddenRoute(settings);
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<AdminDashboardViewModel>(
            create: (ctx) =>
                AdminDashboardViewModel(ctx.read<AdminProductRepository>()),
            child: const AdminDashboardView(),
          ),
        );
      case '/product-form':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        if (!_isAdmin) {
          return _buildAdminForbiddenRoute(settings);
        }
        final product = settings.arguments is ProductModel
            ? settings.arguments as ProductModel
            : null;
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
      case '/admin-categories':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        if (!_isAdmin) {
          return _buildAdminForbiddenRoute(settings);
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<AdminCategoryViewModel>(
            create: (ctx) =>
                AdminCategoryViewModel(ctx.read<AdminCategoryRepository>()),
            child: const AdminCategoryView(),
          ),
        );
      case '/category-form':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
        if (!_isAdmin) {
          return _buildAdminForbiddenRoute(settings);
        }
        final category = settings.arguments is CategoryModel
            ? settings.arguments as CategoryModel
            : null;
        return MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<CategoryFormViewModel>(
            create: (ctx) => CategoryFormViewModel(
              repository: ctx.read<AdminCategoryRepository>(),
              initialCategory: category,
            ),
            child: const CategoryFormView(),
          ),
        );
      case '/user-home':
        if (!_isAuthenticated) {
          return _buildLoginGuardRoute(settings);
        }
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
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<SplashViewModel>(
            create: (ctx) => SplashViewModel(ctx.read<AuthRepository>()),
            child: SplashView(displayDuration: splashDuration),
          ),
        );
    }
  }
}

class _AdminOnlyGuardView extends StatelessWidget {
  const _AdminOnlyGuardView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Akses Ditolak')),
      body: LottieStateView(
        assetPath: AppConstants.lottieErrorOffline,
        title: 'Akses Khusus Admin',
        description:
            'Akun Customer tidak memiliki izin untuk mengakses halaman kelola admin.',
        actionLabel: 'Kembali ke Dashboard',
        onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(
          '/user-home',
          (_) => false,
        ),
        repeat: false,
      ),
    );
  }
}

class _AuthFallbackProfileService implements ProfileService {
  _AuthFallbackProfileService(this._authService);

  final AuthService _authService;

  @override
  Future<UserProfileModel> getProfile() => _authService.getProfile();

  @override
  Future<ProfileMutationResponse> updateProfile(Map<String, dynamic> payload) {
    throw UnimplementedError();
  }

  @override
  Future<ProfileMutationResponse> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> deleteAvatar() {
    throw UnimplementedError();
  }
}

class _FallbackProductService implements ProductService {
  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    int? categoryId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<CategoryModel>> getCategories() {
    throw UnimplementedError();
  }

  @override
  Future<ProductModel> getProductDetail(int id) {
    throw UnimplementedError();
  }

  @override
  Future<List<ProductModel>> searchProducts(String keyword) {
    throw UnimplementedError();
  }

  @override
  Future<String> deleteProduct(int id) {
    throw UnimplementedError();
  }
}

class _FallbackAdminProductService implements AdminProductService {
  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<CategoryModel>> getCategories() {
    throw UnimplementedError();
  }

  @override
  Future<ProductModel?> createProduct(
    ProductFormData data, {
    PickedImageData? image,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<ProductModel?> updateProduct(
    int id,
    ProductFormData data, {
    PickedImageData? image,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> deleteProduct(int id) {
    throw UnimplementedError();
  }
}

class _FallbackAdminCategoryService implements AdminCategoryService {
  @override
  Future<PaginatedResult<CategoryModel>> getCategories({int page = 1}) {
    throw UnimplementedError();
  }

  @override
  Future<CategoryModel?> createCategory(
    CategoryFormData data, {
    PickedImageData? image,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<CategoryModel?> updateCategory(
    int id,
    CategoryFormData data, {
    PickedImageData? image,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> deleteCategory(int id) {
    throw UnimplementedError();
  }
}