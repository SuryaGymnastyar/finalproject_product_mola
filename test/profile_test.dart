import 'dart:async';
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
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/models/user_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/data/repositories/auth_repository.dart';
import 'package:uts_mola/data/repositories/profile_repository.dart';
import 'package:uts_mola/data/services/auth_service.dart';
import 'package:uts_mola/data/services/profile_service.dart';
import 'package:uts_mola/viewmodels/login_viewmodel.dart';
import 'package:uts_mola/viewmodels/profile_viewmodel.dart';
import 'package:uts_mola/views/auth/login_view.dart';
import 'package:uts_mola/views/profile/profile_view.dart';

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

class _FakeAuthService implements AuthService {
  Object? logoutError;
  int logoutCalls = 0;

  @override
  Future<String> logout() async {
    logoutCalls++;
    if (logoutError != null) {
      throw logoutError!;
    }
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

class _FakeProfileService implements ProfileService {
  UserProfileModel current = const UserProfileModel(
    user: UserModel(
      id: 14,
      name: 'Budi Santoso',
      email: 'budi@example.com',
      phone: '081234567890',
      role: UserRole.customer,
    ),
    profile: ProfileModel(
      fullName: 'Budi Santoso',
      gender: 'male',
      birthDate: '1998-05-20',
      address: 'Jl. Sudirman No. 10',
      city: 'Bandar Lampung',
      province: 'Lampung',
      postalCode: '35111',
    ),
  );

  Object? getError;
  Object? updateError;
  Completer<UserProfileModel>? getCompleter;
  bool omitUserOnMutation = false;

  int getCalls = 0;
  Map<String, dynamic>? lastUpdatePayload;
  List<int>? lastUploadedBytes;
  String? lastUploadedFileName;
  int deleteAvatarCalls = 0;

  @override
  Future<UserProfileModel> getProfile() async {
    getCalls++;
    if (getCompleter != null) {
      return getCompleter!.future;
    }
    if (getError != null) {
      throw getError!;
    }
    return current;
  }

  @override
  Future<ProfileMutationResponse> updateProfile(
    Map<String, dynamic> payload,
  ) async {
    lastUpdatePayload = Map<String, dynamic>.from(payload);
    if (updateError != null) {
      throw updateError!;
    }

    current = current.copyWith(
      user: UserModel(
        id: current.user.id,
        name: payload['name']?.toString() ?? current.user.name,
        email: current.user.email,
        phone: payload.containsKey('phone')
            ? payload['phone']?.toString()
            : current.user.phone,
        role: current.user.role,
      ),
      profile: (current.profile ?? const ProfileModel()).copyWith(
        fullName: payload.containsKey('full_name')
            ? payload['full_name']?.toString()
            : current.profile?.fullName,
        gender: payload.containsKey('gender')
            ? payload['gender']?.toString()
            : current.profile?.gender,
        birthDate: payload.containsKey('birth_date')
            ? payload['birth_date']?.toString()
            : current.profile?.birthDate,
        address: payload.containsKey('address')
            ? payload['address']?.toString()
            : current.profile?.address,
        city: payload.containsKey('city')
            ? payload['city']?.toString()
            : current.profile?.city,
        province: payload.containsKey('province')
            ? payload['province']?.toString()
            : current.profile?.province,
        postalCode: payload.containsKey('postal_code')
            ? payload['postal_code']?.toString()
            : current.profile?.postalCode,
      ),
    );

    return ProfileMutationResponse(
      message: 'Profil berhasil diperbarui.',
      userProfile: omitUserOnMutation ? null : current,
    );
  }

  @override
  Future<ProfileMutationResponse> uploadAvatar({
    required List<int> bytes,
    required String fileName,
  }) async {
    lastUploadedBytes = bytes;
    lastUploadedFileName = fileName;
    current = current.copyWith(
      profile: (current.profile ?? const ProfileModel()).copyWith(
        avatar: 'avatars/user-14.png',
      ),
    );

    return ProfileMutationResponse(
      message: 'Foto profil berhasil diunggah.',
      userProfile: omitUserOnMutation ? null : current,
    );
  }

  @override
  Future<String> deleteAvatar() async {
    deleteAvatarCalls++;
    current = current.copyWith(
      profile: (current.profile ?? const ProfileModel()).copyWith(
        clearAvatar: true,
      ),
    );
    return 'Foto profil berhasil dihapus.';
  }
}

void main() {
  Future<
    (
      LocalStorageService,
      _FakeAuthService,
      AuthRepository,
      _FakeProfileService,
      ProfileRepository,
    )
  > createSetup({
    Map<String, Object> initialPrefs = const {'access_token': '14|tok'},
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final fakeAuth = _FakeAuthService();
    final authRepo = AuthRepository(authService: fakeAuth, storage: storage);
    final fakeProfile = _FakeProfileService();
    final profileRepo = ProfileRepository(
      profileService: fakeProfile,
      storage: storage,
    );
    return (storage, fakeAuth, authRepo, fakeProfile, profileRepo);
  }

  test('ProfileApiService & AuthApiService.logout mengirim method, path, header, dan multipart dengan benar', () async {
    final (storage, _, _, _, _) = await createSetup();
    final adapter = _StubAdapter((options) async {
      if (options.path == ApiConstants.profile && options.method == 'GET') {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Profil berhasil diambil.',
            'data': {
              'user': {
                'id': 14,
                'name': 'Budi Santoso',
                'email': 'budi@example.com',
                'phone': '081234567890',
                'role': 'customer',
              },
              'profile': {
                'full_name': 'Budi Santoso',
                'avatar': 'avatars/budi.jpg',
              },
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      if (options.path == ApiConstants.profile && options.method == 'PUT') {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Profil berhasil diperbarui.',
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      if (options.path == ApiConstants.profileAvatar && options.method == 'POST') {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Foto profil berhasil diperbarui.',
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      if (options.path == ApiConstants.profileAvatar && options.method == 'DELETE') {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Foto profil berhasil dihapus.',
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
          'message': 'Logout berhasil.',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
    dio.httpClientAdapter = adapter;
    final dioClient = DioClient(storage: storage, dio: dio);
    final profileService = ProfileApiService(dioClient);
    final authService = AuthApiService(dioClient);

    final fetched = await profileService.getProfile();
    expect(fetched.user.name, 'Budi Santoso');
    expect(
      fetched.profile?.resolvedAvatarUrl,
      'https://mola.forloop.my.id/storage/avatars/budi.jpg',
    );
    expect(adapter.lastOptions?.headers['Authorization'], 'Bearer 14|tok');

    final updated = await profileService.updateProfile({'name': 'Budi Baru'});
    expect(adapter.lastOptions?.method, 'PUT');
    expect(updated.message, 'Profil berhasil diperbarui.');
    expect(updated.userProfile, isNull);

    await profileService.uploadAvatar(
      bytes: const [1, 2, 3, 4],
      fileName: 'foto.png',
    );
    expect(adapter.lastOptions?.path, ApiConstants.profileAvatar);
    expect(adapter.lastOptions?.data, isA<FormData>());
    final sentForm = adapter.lastOptions?.data as FormData;
    expect(sentForm.files.single.key, 'avatar');
    expect(adapter.lastOptions?.headers['Content-Type'], isNot(Headers.jsonContentType));

    final deletedMsg = await profileService.deleteAvatar();
    expect(adapter.lastOptions?.method, 'DELETE');
    expect(deletedMsg, 'Foto profil berhasil dihapus.');

    final logoutMsg = await authService.logout();
    expect(adapter.lastOptions?.path, ApiConstants.logout);
    expect(adapter.lastOptions?.extra[ApiConstants.skipAuthRedirectKey], isTrue);
    expect(logoutMsg, 'Logout berhasil.');
  });

  test('ProfileRepository validasi avatar, fallback re-fetch, dan AuthRepository.logout selalu hapus sesi lokal', () async {
    final (storage, fakeAuth, authRepo, fakeProfile, profileRepo) =
        await createSetup();

    fakeProfile.omitUserOnMutation = true;
    final updateResult = await profileRepo.updateProfile(
      name: 'Budi Updated',
      city: 'Metro',
    );
    expect(fakeProfile.getCalls, 1);
    expect(updateResult.userProfile.user.name, 'Budi Updated');
    expect(storage.getUser()?.name, 'Budi Updated');

    await expectLater(
      profileRepo.uploadAvatar(bytes: const [1, 2, 3], fileName: 'file.pdf'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Format foto harus JPG, JPEG, PNG, atau WEBP.',
        ),
      ),
    );

    final oversized = Uint8List(ProfileRepository.maxAvatarSizeBytes + 1);
    await expectLater(
      profileRepo.uploadAvatar(bytes: oversized, fileName: 'besar.jpg'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Ukuran foto maksimal 2 MB.',
        ),
      ),
    );

    // Server error saat logout tetap wajib bersihkan token & user lokal
    fakeAuth.logoutError = const ApiException(
      type: ApiExceptionType.network,
      message: 'Offline',
    );
    final logoutMsg = await authRepo.logout();
    expect(logoutMsg, 'Logout berhasil.');
    expect(fakeAuth.logoutCalls, 1);
    expect(storage.getToken(), isNull);
    expect(storage.getUser(), isNull);
  });

  test('ProfileViewModel menangani state, retry, guard double-submit, dan dispose aman', () async {
    final (_, _, authRepo, fakeProfile, profileRepo) = await createSetup();
    fakeProfile.getError = const ApiException(
      type: ApiExceptionType.network,
      message: 'Koneksi terputus',
    );

    final vm = ProfileViewModel(
      profileRepository: profileRepo,
      authRepository: authRepo,
    );
    expect(await vm.loadProfile(), isFalse);
    expect(vm.viewState, ViewState.error);
    expect(vm.errorMessage, 'Koneksi terputus');

    fakeProfile.getError = null;
    expect(await vm.loadProfile(), isTrue);
    expect(vm.viewState, ViewState.success);
    expect(vm.userProfile?.user.name, 'Budi Santoso');

    // Refresh gagal harus tetap pertahankan data yang sudah ada
    fakeProfile.getError = const ApiException(
      type: ApiExceptionType.network,
      message: 'Gagal refresh',
    );
    expect(await vm.loadProfile(isRefresh: true), isFalse);
    expect(vm.userProfile?.user.name, 'Budi Santoso');
    expect(vm.actionErrorMessage, 'Gagal refresh');

    // Guard double load & dispose aman saat in-flight
    fakeProfile.getError = null;
    fakeProfile.getCompleter = Completer<UserProfileModel>();
    final vm2 = ProfileViewModel(
      profileRepository: profileRepo,
      authRepository: authRepo,
    );
    final f1 = vm2.loadProfile();
    final f2 = vm2.loadProfile();
    expect(await f2, isFalse);
    vm2.dispose();
    fakeProfile.getCompleter!.complete(fakeProfile.current);
    await f1;
  });

  testWidgets('ProfileView muat data, coba lagi error, edit/batal, upload/hapus avatar, dan logout clear-stack di 360x640', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (storage, fakeAuth, authRepo, fakeProfile, profileRepo) =
        await createSetup();
    fakeProfile.getError = const ApiException(
      type: ApiExceptionType.network,
      message: 'Server tidak merespons',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: authRepo),
          Provider<ProfileRepository>.value(value: profileRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          initialRoute: '/profile',
          routes: {
            '/profile': (_) => ChangeNotifierProvider<ProfileViewModel>(
              create: (ctx) => ProfileViewModel(
                profileRepository: ctx.read<ProfileRepository>(),
                authRepository: ctx.read<AuthRepository>(),
              ),
              child: ProfileView(
                onPickAvatar: (_) async => (
                  bytes: const [137, 80, 78, 71],
                  fileName: 'avatar_baru.png',
                ),
              ),
            ),
            '/login': (_) => ChangeNotifierProvider<LoginViewModel>(
              create: (ctx) => LoginViewModel(ctx.read<AuthRepository>()),
              child: const LoginView(),
            ),
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Error awal tampil tombol Coba Lagi
    expect(find.text('Gagal Memuat Profil'), findsOneWidget);
    expect(find.text('Server tidak merespons'), findsOneWidget);

    fakeProfile.getError = null;
    final retryBtn = find.widgetWithText(ElevatedButton, 'Coba Lagi');
    await tester.ensureVisible(retryBtn);
    await tester.tap(retryBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsAtLeastNWidgets(1));
    expect(find.text('budi@example.com'), findsAtLeastNWidgets(1));
    expect(find.text('Customer'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Edit lalu Batal mengembalikan data semula
    final editBtn = find.widgetWithText(OutlinedButton, 'Edit Profil');
    await tester.ensureVisible(editBtn);
    await tester.tap(editBtn);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Nama Sementara');
    final cancelBtn = find.widgetWithText(OutlinedButton, 'Batal');
    await tester.ensureVisible(cancelBtn);
    await tester.tap(cancelBtn);
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsAtLeastNWidgets(1));

    // Edit lalu Simpan Perubahan mengirim data ke API
    await tester.ensureVisible(editBtn);
    await tester.tap(editBtn);
    await tester.pumpAndSettle();
    await tester.ensureVisible(fields.at(0));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(0), 'Budi Wijaya');
    await tester.ensureVisible(fields.at(5));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(5), 'Jl. Diponegoro No. 20');
    await tester.pumpAndSettle();

    final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan Perubahan');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Ya, Simpan'));
    await tester.pumpAndSettle();

    expect(fakeProfile.lastUpdatePayload?['name'], 'Budi Wijaya');
    expect(fakeProfile.lastUpdatePayload?['address'], 'Jl. Diponegoro No. 20');
    expect(find.text('Budi Wijaya'), findsAtLeastNWidgets(1));

    // Upload avatar via galeri melalui tombol kamera
    final cameraBtn = find.byKey(const Key('avatar_action_button'));
    await tester.ensureVisible(cameraBtn);
    await tester.tap(cameraBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Ya, Ganti'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeProfile.lastUploadedFileName, 'avatar_baru.png');

    // Hapus avatar muncul setelah avatar terpasang
    await tester.ensureVisible(cameraBtn);
    await tester.tap(cameraBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hapus Foto Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Ya, Hapus'));
    await tester.pumpAndSettle();
    expect(fakeProfile.deleteAvatarCalls, 1);

    // Logout dengan konfirmasi -> clear-stack ke LoginView & storage bersih
    ScaffoldMessenger.of(
      tester.element(find.byType(ProfileView)),
    ).clearSnackBars();
    await tester.pumpAndSettle();

    final logoutBtn = find.widgetWithText(OutlinedButton, 'Keluar');
    await tester.ensureVisible(logoutBtn);
    await tester.pumpAndSettle();
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Ya, Keluar'));
    await tester.pumpAndSettle();

    expect(fakeAuth.logoutCalls, 1);
    expect(storage.getToken(), isNull);
    expect(find.byType(LoginView), findsOneWidget);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    expect(nav.canPop(), isFalse);
  });
}
