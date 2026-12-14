import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/dio_client.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/data/models/auth_response_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/models/user_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/services/auth_service.dart';
import 'package:uts_mola/main.dart';
import 'package:uts_mola/viewmodels/login_viewmodel.dart';
import 'package:uts_mola/views/admin/admin_dashboard_view.dart';
import 'package:uts_mola/views/auth/login_view.dart';
import 'package:uts_mola/views/auth/register_view.dart';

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

class _FakeLoginAuthService implements AuthService {
  UserProfileModel profileResult = const UserProfileModel(
    user: UserModel(
      id: 14,
      name: 'Budi Santoso',
      email: 'budi@example.com',
      phone: '081234567890',
      role: UserRole.customer,
    ),
  );
  Object? loginError;
  Object? profileError;
  Completer<LoginResponseModel>? loginCompleter;
  int loginCallCount = 0;
  String? lastEmail;

  @override
  Future<LoginResponseModel> login({
    required String email,
    required String password,
  }) async {
    loginCallCount++;
    lastEmail = email;
    if (loginCompleter != null) {
      return loginCompleter!.future;
    }
    if (loginError != null) {
      throw loginError!;
    }
    return const LoginResponseModel(
      success: true,
      message: 'Login berhasil.',
      user: UserModel(
        id: 14,
        name: 'Budi Santoso',
        email: 'budi@example.com',
        role: UserRole.customer,
      ),
      token: '14|token-login',
      tokenType: 'Bearer',
    );
  }

  @override
  Future<UserProfileModel> getProfile() async {
    if (profileError != null) {
      throw profileError!;
    }
    return profileResult;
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

void main() {
  Future<(LocalStorageService, _FakeLoginAuthService, AuthRepository)> createSetup({
    Map<String, Object> initialPrefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final fake = _FakeLoginAuthService();
    final repo = AuthRepository(authService: fake, storage: storage);
    return (storage, fake, repo);
  }

  Future<void> pumpLoginApp(WidgetTester tester, AuthRepository repo) async {
    await tester.pumpWidget(
      MyApp(
        authRepository: repo,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));

    final toLoginLink = find.text('Masuk di sini');
    if (toLoginLink.evaluate().isNotEmpty) {
      await tester.ensureVisible(toLoginLink);
      await tester.tap(toLoginLink);
      await tester.pumpAndSettle();
    }
  }

  test('AuthApiService.login memanggil POST /login dengan api-key dan opt-out 401', () async {
    final (storage, _, _) = await createSetup();
    final adapter = _StubAdapter((options) async {
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'message': 'Login berhasil.',
          'data': {
            'user': {
              'id': 14,
              'name': 'Budi Santoso',
              'email': 'budi@example.com',
            },
            'token': '14|xxxxxxxx',
            'token_type': 'Bearer',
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
    final apiService = AuthApiService(DioClient(storage: storage, dio: dio));

    final res = await apiService.login(
      email: 'budi@example.com',
      password: 'password123',
    );

    expect(adapter.lastOptions?.path, ApiConstants.login);
    expect(adapter.lastOptions?.headers[ApiConstants.apiKeyHeader], ApiConstants.apiKey);
    expect(adapter.lastOptions?.extra[ApiConstants.skipAuthRedirectKey], isTrue);
    expect(res.token, '14|xxxxxxxx');
  });

  test('AuthRepository.login menyimpan token, ambil role via getProfile, dan bersihkan sesi jika getProfile gagal', () async {
    final (storage, fake, repo) = await createSetup();

    // 1. Customer login
    final custRes = await repo.login(
      email: 'budi@example.com',
      password: 'password123',
    );
    expect(custRes.role, UserRole.customer);
    expect(storage.getToken(), '14|token-login');
    expect(storage.getRole(), UserRole.customer);

    // 2. Admin login
    fake.profileResult = const UserProfileModel(
      user: UserModel(
        id: 1,
        name: 'Admin',
        email: 'admin@example.com',
        role: UserRole.admin,
      ),
    );
    final admRes = await repo.login(
      email: 'admin@example.com',
      password: 'password123',
    );
    expect(admRes.role, UserRole.admin);
    expect(storage.getRole(), UserRole.admin);

    // 3. Jika getProfile gagal setelah login, token dibersihkan
    fake.profileError = const ApiException(
      type: ApiExceptionType.server,
      statusCode: 500,
      message: 'Server error',
    );
    await expectLater(
      repo.login(email: 'budi@example.com', password: 'password123'),
      throwsA(isA<ApiException>()),
    );
    expect(storage.getToken(), isNull);
  });

  test('LoginViewModel menangani state, trim email, double submit, 401, dan dispose aman', () async {
    final (_, fake, repo) = await createSetup();
    fake.loginCompleter = Completer<LoginResponseModel>();

    final vm = LoginViewModel(repo);
    final f1 = vm.submitLogin(email: '  budi@example.com  ', password: 'password123');
    final f2 = vm.submitLogin(email: 'budi@example.com', password: 'password123');

    expect(fake.loginCallCount, 1);
    expect(fake.lastEmail, 'budi@example.com');

    fake.loginCompleter!.complete(
      const LoginResponseModel(
        success: true,
        message: 'Login berhasil.',
        token: '14|tok',
        tokenType: 'Bearer',
      ),
    );
    expect(await f1, isTrue);
    expect(await f2, isFalse);
    expect(vm.viewState, ViewState.success);
    expect(vm.targetRoute, '/dashboard');

    // Error 401
    fake.loginCompleter = null;
    fake.loginError = const ApiException(
      type: ApiExceptionType.unauthorized,
      statusCode: 401,
      message: 'Email atau password salah.',
    );
    expect(await vm.submitLogin(email: 'budi@example.com', password: 'salah'), isFalse);
    expect(vm.viewState, ViewState.error);
    expect(vm.errorMessage, 'Email atau password salah.');

    // Dispose saat in-flight
    fake.loginError = null;
    fake.loginCompleter = Completer<LoginResponseModel>();
    final vm2 = LoginViewModel(repo);
    final pending = vm2.submitLogin(email: 'budi@example.com', password: 'password123');
    vm2.dispose();
    fake.loginCompleter!.complete(
      const LoginResponseModel(
        success: true,
        message: 'OK',
        token: '14|tok',
        tokenType: 'Bearer',
      ),
    );
    await pending;
  });

  testWidgets('LoginView validasi input tanpa overflow di 360x640, tangani error 401, dan login clear-stack', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (storage, fake, repo) = await createSetup();
    fake.loginError = const ApiException(
      type: ApiExceptionType.unauthorized,
      statusCode: 401,
      message: 'Email atau password salah.',
    );

    await pumpLoginApp(tester, repo);
    expect(find.byType(LoginView), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));

    // Validasi kosong dan email tidak valid
    await tester.enterText(fields.at(0), 'salah');
    final submitBtn = find.widgetWithText(ElevatedButton, 'Masuk');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Login gagal 401: tampilkan error banner dan pertahankan input email
    await tester.enterText(fields.at(0), 'budi@example.com');
    await tester.enterText(fields.at(1), 'password-salah');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);

    // Uji navigasi ke RegisterView lewat tautan Daftar di sini
    final regLink = find.text('Daftar di sini');
    await tester.ensureVisible(regLink);
    await tester.tap(regLink);
    await tester.pumpAndSettle();
    expect(find.byType(RegisterView), findsOneWidget);

    // Kembali ke LoginView dan login sukses sebagai admin
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop();
    await tester.pumpAndSettle();

    fake.loginError = null;
    fake.profileResult = const UserProfileModel(
      user: UserModel(
        id: 1,
        name: 'Admin',
        email: 'admin@example.com',
        role: UserRole.admin,
      ),
    );
    await tester.enterText(fields.at(0), 'admin@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    // Admin sekarang diarahkan ke Dashboard Admin
    expect(find.byType(AdminDashboardView), findsOneWidget);
    expect(storage.getRole(), UserRole.admin);
    expect(nav.canPop(), isFalse);
  });
}