import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/widgets/app_logo_mark.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/viewmodels/splash_viewmodel.dart';

class SplashView extends StatefulWidget {
  const SplashView({
    super.key,
    this.displayDuration = const Duration(milliseconds: 1200),
  });

  final Duration displayDuration;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<SplashViewModel>().initialize(
            minimumDisplayDuration: widget.displayDuration,
          );
    });
  }

  void _handleNavigationIfReady(SplashViewModel vm) {
    if (vm.viewState != ViewState.success ||
        vm.targetRoute == null ||
        vm.isNavigationHandled) {
      return;
    }

    vm.markNavigationHandled();
    final targetRoute = vm.targetRoute!;
    final sessionMessage = vm.sessionMessage;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.maybeOf(context);

      navigator.pushNamedAndRemoveUntil(
        targetRoute,
        (_) => false,
        arguments: sessionMessage,
      );

      if (sessionMessage != null && sessionMessage.isNotEmpty) {
        messenger?.showSnackBar(SnackBar(content: Text(sessionMessage)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SplashViewModel>();
    _handleNavigationIfReady(vm);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: vm.viewState == ViewState.error
            ? LottieStateView(
                assetPath: AppConstants.lottieErrorOffline,
                title: 'Koneksi Bermasalah',
                description: vm.errorMessage ??
                    'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
                actionLabel: 'Coba Lagi',
                onAction: () => vm.retry(
                  minimumDisplayDuration: widget.displayDuration,
                ),
              )
            : Center(
                child: Padding(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Bagian logo dan nama aplikasi
                      const AppLogoMark(size: 80),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppConstants.appName,
                        style: AppTypography.heading1,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        AppConstants.appTagline,
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      Lottie.asset(
                        AppConstants.lottieSplash,
                        width: 112,
                        height: 112,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Memeriksa sesi akun...', style: AppTypography.caption),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
