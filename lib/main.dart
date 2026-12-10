import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/core/theme/app_theme.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/pagination_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/repositories/admin_product_repository.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/product_repository.dart';
import 'package:uts_mola/data/repositories/profile_repository.dart';
import 'package:uts_mola/data/services/admin_product_service.dart';
import 'package:uts_mola/data/services/auth_service.dart';
import 'package:uts_mola/data/services/product_service.dart';
import 'package:uts_mola/data/services/profile_service.dart';
import 'package:uts_mola/viewmodels/admin_dashboard_viewmodel.dart';
import 'package:uts_mola/viewmodels/login_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_detail_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_form_viewmodel.dart';
import 'package:uts_mola/viewmodels/product_search_viewmodel.dart';
import 'package:uts_mola/viewmodels/profile_viewmodel.dart';
import 'package:uts_mola/viewmodels/register_viewmodel.dart';
import 'package:uts_mola/viewmodels/splash_viewmodel.dart';
import 'package:uts_mola/views/admin/admin_dashboard_view.dart';
import 'package:uts_mola/views/admin/product_form_view.dart';
import 'package:uts_mola/views/auth/login_view.dart';
import 'package:uts_mola/views/auth/register_view.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';
import 'package:uts_mola/views/product/product_search_view.dart';
import 'package:uts_mola/views/profile/profile_view.dart';
import 'package:uts_mola/views/splash/splash_view.dart';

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

  runApp(
    MyApp(
      authRepository: authRepository,
      profileRepository: profileRepository,
      productRepository: productRepository,
      adminProductRepository: adminProductRepository,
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
  final Duration splashDuration;
  final Duration registerRedirectDelay;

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

    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ProfileRepository>.value(value: effectiveProfileRepo),
        Provider<ProductRepository>.value(value: effectiveProductRepo),
        Provider<AdminProductRepository>.value(
          value: effectiveAdminProductRepo,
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
        final args = settings.arguments;
        final productId = args is ProductDetailArgs
            ? args.productId
            : (args is int ? args : 1);
        final initialProduct =
            args is ProductDetailArgs ? args.initialProduct : null;

        return MaterialPageRoute<bool>(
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
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<AdminDashboardViewModel>(
            create: (ctx) =>
                AdminDashboardViewModel(ctx.read<AdminProductRepository>()),
            child: const AdminDashboardView(),
          ),
        );
      case '/product-form':
        // arguments: ProductModel untuk mode Edit, null untuk mode Tambah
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
      case '/user-home':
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

// Dipakai saat MyApp dibuat tanpa repository admin (misalnya di widget test)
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