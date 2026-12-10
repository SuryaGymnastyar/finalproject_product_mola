import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/widgets/app_button.dart';
import 'package:uts_mola/core/widgets/app_logo_mark.dart';
import 'package:uts_mola/core/widgets/app_text_field.dart';
import 'package:uts_mola/viewmodels/login_viewmodel.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final vm = context.read<LoginViewModel>();
    vm.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final isSuccess = await vm.submitLogin(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted || !isSuccess) {
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final targetRoute = vm.targetRoute ?? '/user-home';
    final successMessage = vm.successMessage ?? 'Login berhasil.';

    navigator.pushNamedAndRemoveUntil(targetRoute, (_) => false);
    messenger?.showSnackBar(SnackBar(content: Text(successMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final isLoading = vm.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bagian header login
                  const Center(child: AppLogoMark(size: 64)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Selamat Datang',
                    textAlign: TextAlign.center,
                    style: AppTypography.heading1,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Silakan masuk untuk melanjutkan.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Bagian kartu formulir login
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
                            label: 'Email',
                            controller: _emailController,
                            focusNode: _emailFocus,
                            hintText: 'nama@email.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !isLoading,
                            autofillHints: const [AutofillHints.email],
                            onFieldSubmitted: (_) =>
                                _passwordFocus.requestFocus(),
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
                            label: 'Password',
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            hintText: 'Masukkan password Anda',
                            prefixIcon: Icons.lock_outline,
                            obscureText: true,
                            showPasswordToggle: true,
                            textInputAction: TextInputAction.done,
                            enabled: !isLoading,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _handleSubmit(),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Password wajib diisi';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'Masuk',
                            isLoading: isLoading,
                            onPressed: _handleSubmit,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Bagian tautan menuju halaman daftar akun
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xxs,
                    children: [
                      Text('Belum punya akun?', style: AppTypography.body),
                      AppButton(
                        label: 'Daftar di sini',
                        variant: AppButtonVariant.text,
                        fullWidth: false,
                        onPressed: isLoading
                            ? null
                            : () {
                                Navigator.of(context).pushNamed('/register');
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
