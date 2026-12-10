import 'dart:async';

import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/widgets/app_button.dart';
import 'package:uts_mola/core/widgets/app_logo_mark.dart';
import 'package:uts_mola/core/widgets/app_text_field.dart';
import 'package:uts_mola/viewmodels/register_viewmodel.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({
    super.key,
    this.successRedirectDelay = const Duration(seconds: 2),
  });

  final Duration successRedirectDelay;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phonePattern = RegExp(r'^\+?[0-9]{10,15}$');

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  Timer? _redirectTimer;
  bool _hasRedirected = false;

  @override
  void dispose() {
    _redirectTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final vm = context.read<RegisterViewModel>();
    vm.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final normalizedPhone =
        _phoneController.text.replaceAll(RegExp(r'[\s-]'), '').trim();

    final isSuccess = await vm.submitRegister(
      name: _nameController.text,
      email: _emailController.text,
      phone: normalizedPhone,
      password: _passwordController.text,
      passwordConfirmation: _confirmPasswordController.text,
    );

    if (!mounted || !isSuccess) {
      return;
    }

    await _showSuccessDialog(vm.successMessage ?? 'Registrasi berhasil.');
  }

  Future<void> _showSuccessDialog(String message) async {
    _hasRedirected = false;
    _redirectTimer?.cancel();
    _redirectTimer = Timer(widget.successRedirectDelay, () {
      _redirectToLogin(message);
    });

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            contentPadding: AppSpacing.cardPadding,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Lottie.asset(
                  AppConstants.lottieSuccess,
                  width: 120,
                  height: 120,
                  repeat: false,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Pendaftaran Berhasil',
                  style: AppTypography.heading2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Lanjut ke Halaman Masuk',
                  onPressed: () => _redirectToLogin(message),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _redirectToLogin(String message) {
    if (_hasRedirected || !mounted) {
      return;
    }
    _hasRedirected = true;
    _redirectTimer?.cancel();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    navigator.pushNamedAndRemoveUntil('/login', (_) => false, arguments: message);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RegisterViewModel>();
    final isLoading = vm.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar'),
        automaticallyImplyLeading: !isLoading,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bagian header halaman register
                  Row(
                    children: [
                      const AppLogoMark(size: 48),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Buat Akun Baru', style: AppTypography.heading2),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Lengkapi data diri untuk mengakses katalog produk.',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Bagian kartu formulir input
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.radiusLg,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (vm.viewState == ViewState.error &&
                              vm.errorMessage != null) ...[
                            _ErrorBanner(message: vm.errorMessage!),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          AppTextField(
                            label: 'Nama Lengkap',
                            controller: _nameController,
                            focusNode: _nameFocus,
                            hintText: 'Masukkan nama lengkap',
                            prefixIcon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                            enabled: !isLoading,
                            autofillHints: const [AutofillHints.name],
                            onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty || trimmed.length < 3) {
                                return 'Nama lengkap minimal 3 karakter';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: 'Email',
                            controller: _emailController,
                            focusNode: _emailFocus,
                            hintText: 'nama@email.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !isLoading,
                            autofillHints: const [AutofillHints.email],
                            onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Email wajib diisi';
                              }
                              if (!_emailPattern.hasMatch(trimmed)) {
                                return 'Format email tidak valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: 'Nomor HP',
                            controller: _phoneController,
                            focusNode: _phoneFocus,
                            hintText: '081234567890',
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            enabled: !isLoading,
                            autofillHints: const [AutofillHints.telephoneNumber],
                            onFieldSubmitted: (_) =>
                                _passwordFocus.requestFocus(),
                            validator: (value) {
                              final normalized = (value ?? '')
                                  .replaceAll(RegExp(r'[\s-]'), '')
                                  .trim();
                              if (normalized.isEmpty) {
                                return 'Nomor HP wajib diisi';
                              }
                              if (!_phonePattern.hasMatch(normalized)) {
                                return 'Nomor HP harus 10 sampai 15 digit';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: 'Password',
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            hintText: 'Minimal 8 karakter',
                            prefixIcon: Icons.lock_outline,
                            obscureText: true,
                            showPasswordToggle: true,
                            textInputAction: TextInputAction.next,
                            enabled: !isLoading,
                            autofillHints: const [AutofillHints.newPassword],
                            onFieldSubmitted: (_) =>
                                _confirmPasswordFocus.requestFocus(),
                            validator: (value) {
                              if (value == null || value.length < 8) {
                                return 'Password minimal 8 karakter';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            label: 'Konfirmasi Password',
                            controller: _confirmPasswordController,
                            focusNode: _confirmPasswordFocus,
                            hintText: 'Ulangi password Anda',
                            prefixIcon: Icons.lock_reset_outlined,
                            obscureText: true,
                            showPasswordToggle: true,
                            textInputAction: TextInputAction.done,
                            enabled: !isLoading,
                            onFieldSubmitted: (_) => _handleSubmit(),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Konfirmasi password wajib diisi';
                              }
                              if (value != _passwordController.text) {
                                return 'Konfirmasi password tidak cocok';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'Daftar Akun',
                            isLoading: isLoading,
                            onPressed: _handleSubmit,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xxs,
                    children: [
                      Text('Sudah punya akun?', style: AppTypography.body),
                      AppButton(
                        label: 'Masuk di sini',
                        variant: AppButtonVariant.text,
                        fullWidth: false,
                        onPressed: isLoading
                            ? null
                            : () {
                                Navigator.of(context).pushNamed('/login');
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.radiusMd,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
