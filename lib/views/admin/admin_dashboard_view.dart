import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/utils/currency_formatter.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/core/widgets/product_image.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/viewmodels/admin_dashboard_viewmodel.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  // Jarak pre-fetch sebelum ujung bawah daftar
  static const double _prefetchThreshold = 200;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AdminDashboardViewModel>().initialize();
      }
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - _prefetchThreshold) {
      context.read<AdminDashboardViewModel>().loadMore();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleRefresh() async {
    final error = await context.read<AdminDashboardViewModel>().refresh();
    if (error != null && mounted) {
      _showMessage(error);
    }
  }

  Future<void> _openForm({ProductModel? product}) async {
    final vm = context.read<AdminDashboardViewModel>();
    final result = await Navigator.of(context).pushNamed<Object?>(
      '/product-form',
      arguments: product,
    );
    if (!mounted) return;

    // Form mengembalikan produk hasil simpan, atau true bila server tidak mengirim data produk
    if (result is ProductModel && result.id > 0) {
      vm.upsertProduct(result);
    } else if (result == true || result is ProductModel) {
      await vm.refresh();
    }
  }

  Future<void> _openDetail(ProductModel product) async {
    final vm = context.read<AdminDashboardViewModel>();
    final result = await Navigator.of(context).pushNamed<Object?>(
      '/product-detail',
      arguments: ProductDetailArgs(
        productId: product.id,
        initialProduct: product,
      ),
    );
    if (!mounted) return;
    if (result == true) {
      vm.removeLocal(product.id);
    } else if (result is ProductModel && result.id > 0) {
      vm.upsertProduct(result);
    }
  }

  Future<void> _confirmDelete(ProductModel product) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus Produk?', style: AppTypography.subtitle),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${product.name}"? Tindakan ini tidak dapat dibatalkan.',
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
        await context.read<AdminDashboardViewModel>().deleteProduct(product);
    if (mounted) {
      _showMessage(result.message);
    }
  }

  Future<void> _openCategories() async {
    final vm = context.read<AdminDashboardViewModel>();
    await Navigator.of(context).pushNamed('/admin-categories');
    if (mounted) {
      await vm.loadCategories();
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminDashboardViewModel>();

    if (!vm.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dashboard Admin')),
        body: LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Akses Khusus Admin',
          description: 'Halaman ini hanya dapat dibuka oleh akun Admin.',
          actionLabel: 'Ke Profil',
          onAction: () => Navigator.of(context).pushNamed('/profile'),
          repeat: false,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          _buildSearchField(vm),
          if (vm.categories.isNotEmpty) _buildCategoryChips(vm),
          if (vm.viewState == ViewState.success)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Total ${vm.totalProducts} produk',
                  style: AppTypography.caption,
                ),
              ),
            ),
          Expanded(child: _buildContent(vm)),
        ],
      ),
      bottomNavigationBar: _AdminBottomNavBar(
        onProductsTap: _scrollToTop,
        onCategoriesTap: _openCategories,
        onAddTap: () => _openForm(),
        onProfileTap: () => Navigator.of(context).pushNamed('/profile'),
      ),
    );
  }

  Widget _buildSearchField(AdminDashboardViewModel vm) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _searchController,
        builder: (context, value, _) => TextField(
          controller: _searchController,
          onChanged: vm.onSearchChanged,
          textInputAction: TextInputAction.search,
          style: AppTypography.body,
          decoration: InputDecoration(
            hintText: 'Cari nama, SKU, atau deskripsi',
            prefixIcon: const Icon(
              Icons.search,
              color: AppColors.textSecondary,
            ),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      vm.onSearchChanged('');
                    },
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips(AdminDashboardViewModel vm) {
    return SizedBox(
      height: AppSpacing.xxl,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        children: [
          _buildChip(
            label: 'Semua',
            selected: vm.selectedCategoryId == null,
            onSelected: () => vm.selectCategory(null),
          ),
          for (final category in vm.categories)
            _buildChip(
              label: category.name,
              selected: vm.selectedCategoryId == category.id,
              onSelected: () => vm.selectCategory(category.id),
            ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: Center(
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onSelected(),
        ),
      ),
    );
  }

  Widget _buildContent(AdminDashboardViewModel vm) {
    switch (vm.viewState) {
      case ViewState.initial:
      case ViewState.loading:
        return const LottieStateView(
          assetPath: AppConstants.lottieLoading,
          title: 'Memuat produk...',
        );
      case ViewState.error:
        return LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Gagal memuat produk',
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
                  child: LottieStateView(
                    assetPath: AppConstants.lottieEmpty,
                    title: 'Produk tidak ditemukan',
                    description: vm.searchKeyword.isNotEmpty ||
                            vm.selectedCategoryId != null
                        ? 'Coba ubah kata kunci atau filter kategori.'
                        : 'Tekan tombol Tambah untuk membuat produk pertama.',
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
            itemCount: vm.products.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              if (index == vm.products.length) {
                return _buildFooter(vm);
              }
              final product = vm.products[index];
              return _AdminProductCard(
                product: product,
                isDeleting: vm.isDeleting(product.id),
                onTap: () => _openDetail(product),
                onEdit: () => _openForm(product: product),
                onDelete: () => _confirmDelete(product),
              );
            },
          ),
        );
    }
  }

  Widget _buildFooter(AdminDashboardViewModel vm) {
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
          'Semua produk telah ditampilkan',
          style: AppTypography.caption,
          textAlign: TextAlign.center,
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({
    required this.product,
    required this.isDeleting,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  static const double _imageSize = AppSpacing.xxl + AppSpacing.md;

  final ProductModel product;
  final bool isDeleting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final inStock = product.stock > 0;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.radiusLg,
      child: InkWell(
        onTap: isDeleting ? null : onTap,
        borderRadius: AppRadius.radiusLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: AppRadius.radiusLg,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductImage(
                product: product,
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
                      product.name,
                      style: AppTypography.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      product.category?.name ?? 'Tanpa kategori',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      CurrencyFormatter.rupiah(product.price),
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        _Badge(
                          label: 'Stok ${product.stock}',
                          background:
                              inStock ? AppColors.successSoft : AppColors.errorSoft,
                          foreground: inStock ? AppColors.success : AppColors.error,
                        ),
                        if (!product.isActive)
                          const _Badge(
                            label: 'Nonaktif',
                            background: AppColors.warningSoft,
                            foreground: AppColors.warning,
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
                      icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                      onPressed: onEdit,
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline, color: AppColors.error),
                      onPressed: onDelete,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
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

class _AdminBottomNavBar extends StatelessWidget {
  const _AdminBottomNavBar({
    required this.onProductsTap,
    required this.onCategoriesTap,
    required this.onAddTap,
    required this.onProfileTap,
  });

  final VoidCallback onProductsTap;
  final VoidCallback onCategoriesTap;
  final VoidCallback onAddTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 78,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 60,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 60,
                    child: _NavTabItem(
                      icon: Icons.inventory_2,
                      label: 'Produk',
                      isActive: true,
                      onTap: onProductsTap,
                    ),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 60,
                    child: _NavTabItem(
                      icon: Icons.add_rounded,
                      label: 'Tambah Produk',
                      isActive: false,
                      onTap: onAddTap,
                    ),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 60,
                    child: _NavTabItem(
                      icon: Icons.category_outlined,
                      label: 'Kategori',
                      isActive: false,
                      onTap: onCategoriesTap,
                    ),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 60,
                    child: _NavTabItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Profil',
                      isActive: false,
                      onTap: onProfileTap,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primary : AppColors.textSecondary;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: color,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}