import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/widgets/category_image.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/viewmodels/admin_category_viewmodel.dart';

class AdminCategoryView extends StatefulWidget {
  const AdminCategoryView({super.key});

  @override
  State<AdminCategoryView> createState() => _AdminCategoryViewState();
}

class _AdminCategoryViewState extends State<AdminCategoryView> {
  static const double _prefetchThreshold = 200;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<AdminCategoryViewModel>();
      if (vm.isAdmin) {
        vm.loadFirstPage();
      }
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent - _prefetchThreshold) {
      context.read<AdminCategoryViewModel>().loadMore();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleRefresh() async {
    final error = await context.read<AdminCategoryViewModel>().refresh();
    if (error != null && mounted) {
      _showMessage(error);
    }
  }

  Future<void> _openForm({CategoryModel? category}) async {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    final vm = context.read<AdminCategoryViewModel>();
    final result = await Navigator.of(context).pushNamed<Object?>(
      '/category-form',
      arguments: category,
    );
    if (!mounted) return;

    if (result is CategoryModel && result.id > 0) {
      vm.upsertCategory(result);
    } else if (result == true || result is CategoryModel) {
      await vm.refresh();
    }
  }

  Future<void> _confirmDelete(CategoryModel category) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus Kategori?', style: AppTypography.subtitle),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${category.name}"? Kategori yang masih memiliki produk tidak dapat dihapus.',
          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;

    final result =
        await context.read<AdminCategoryViewModel>().deleteCategory(category);
    if (mounted) {
      _showMessage(result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminCategoryViewModel>();

    if (!vm.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola Kategori')),
        body: LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Akses Khusus Admin',
          description: 'Halaman ini hanya dapat dibuka oleh akun Admin.',
          actionLabel: 'Kembali ke Dashboard',
          onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(
            '/user-home',
            (_) => false,
          ),
          repeat: false,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('admin_add_category_button'),
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kategori'),
      ),
      body: Column(
        children: [
          if (vm.viewState == ViewState.success)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Total ${vm.totalCategories} kategori',
                  style: AppTypography.caption,
                ),
              ),
            ),
          Expanded(child: _buildContent(vm)),
        ],
      ),
    );
  }

  Widget _buildContent(AdminCategoryViewModel vm) {
    switch (vm.viewState) {
      case ViewState.initial:
      case ViewState.loading:
        return const LottieStateView(
          assetPath: AppConstants.lottieLoading,
          title: 'Memuat kategori...',
        );
      case ViewState.error:
        return LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Gagal memuat kategori',
          description: vm.errorMessage,
          actionLabel: 'Coba Lagi',
          onAction: () => vm.loadFirstPage(),
          repeat: false,
        );
      case ViewState.empty:
        return LayoutBuilder(
          builder: (context, constraints) => RefreshIndicator(
            onRefresh: _handleRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: constraints.maxHeight,
                  child: const LottieStateView(
                    assetPath: AppConstants.lottieEmpty,
                    title: 'Kategori belum tersedia',
                    description:
                        'Tekan tombol Tambah Kategori untuk membuat kategori baru.',
                    repeat: false,
                  ),
                ),
              ],
            ),
          ),
        );
      case ViewState.success:
        return RefreshIndicator(
          onRefresh: _handleRefresh,
          child: ListView.separated(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xxl + AppSpacing.xl,
            ),
            itemCount: vm.categories.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              if (index == vm.categories.length) {
                return _buildFooter(vm);
              }
              final category = vm.categories[index];
              return _AdminCategoryCard(
                category: category,
                isDeleting: vm.isDeleting(category.id),
                onEdit: () => _openForm(category: category),
                onDelete: () => _confirmDelete(category),
              );
            },
          ),
        );
    }
  }

  Widget _buildFooter(AdminCategoryViewModel vm) {
    if (vm.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: SizedBox(
            width: AppSpacing.lg,
            height: AppSpacing.lg,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }

    if (vm.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Text(
              vm.loadMoreError!,
              style: AppTypography.caption.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () => vm.loadMore(isRetry: true),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (!vm.hasNextPage) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'Semua kategori telah ditampilkan',
          style: AppTypography.caption,
          textAlign: TextAlign.center,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Center(
        child: TextButton(
          onPressed: () => vm.loadMore(),
          child: const Text('Muat Lebih Banyak'),
        ),
      ),
    );
  }
}

class _AdminCategoryCard extends StatelessWidget {
  const _AdminCategoryCard({
    required this.category,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  static const double _imageSize = AppSpacing.xxl + AppSpacing.sm;

  final CategoryModel category;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final description = category.description?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.radiusLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryImage(
            category: category,
            width: _imageSize,
            height: _imageSize,
            borderRadius: AppRadius.radiusMd,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: AppTypography.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '/${category.slug}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    description,
                    style: AppTypography.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    _CategoryBadge(
                      label: category.isActive ? 'Aktif' : 'Nonaktif',
                      background: category.isActive
                          ? AppColors.successSoft
                          : AppColors.warningSoft,
                      foreground: category.isActive
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                    if (category.productsCount != null)
                      _CategoryBadge(
                        label: '${category.productsCount} produk',
                        background: AppColors.primarySoft,
                        foreground: AppColors.primary,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (isDeleting)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.sm),
              child: SizedBox(
                width: AppSpacing.lg,
                height: AppSpacing.lg,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            )
          else
            Column(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.radiusSm,
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(color: foreground),
      ),
    );
  }
}
