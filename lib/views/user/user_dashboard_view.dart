import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/utils/currency_formatter.dart';
import 'package:uts_mola/core/widgets/app_button.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/core/widgets/product_image.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/viewmodels/user_dashboard_viewmodel.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';

class UserDashboardView extends StatefulWidget {
  const UserDashboardView({super.key});

  @override
  State<UserDashboardView> createState() => _UserDashboardViewState();
}

class _UserDashboardViewState extends State<UserDashboardView> {
  // Jarak pre-fetch sebelum ujung bawah daftar
  static const double _prefetchThreshold = 200;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<UserDashboardViewModel>().initialize();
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
      context.read<UserDashboardViewModel>().loadMore();
    }
  }

  Future<void> _handleRefresh() async {
    final error = await context.read<UserDashboardViewModel>().refresh();
    if (error != null && mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _openSearch() {
    Navigator.of(context).pushNamed('/product-search');
  }

  void _openProfile() {
    Navigator.of(context).pushNamed('/profile');
  }

  void _openDetail(ProductModel product) {
    Navigator.of(context).pushNamed(
      '/product-detail',
      arguments: ProductDetailArgs(
        productId: product.id,
        initialProduct: product,
      ),
    );
  }

  void _selectCategory(UserDashboardViewModel vm, int? categoryId) {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    vm.selectCategory(categoryId);
  }

  void _onBottomNavTap(int index) {
    switch (index) {
      case 0:
        if (_scrollController.hasClients && _scrollController.offset > 0) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      case 1:
        _openSearch();
      case 2:
        _openProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<UserDashboardViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Katalog Produk'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderSection(vm),
                if (vm.categories.isNotEmpty) _buildCategoryChips(vm),
                Expanded(child: _buildContent(vm)),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: 0,
          backgroundColor: AppColors.surface,
          elevation: 0,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          selectedLabelStyle: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: AppTypography.caption,
          onTap: _onBottomNavTap,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront),
              label: 'Katalog',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              label: 'Cari',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSection(UserDashboardViewModel vm) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kartu sapaan ringkas pengguna
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.radiusLg,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primarySoft,
                  child: Icon(
                    Icons.storefront_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${vm.displayName}',
                        style: AppTypography.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Jelajahi katalog produk Mola Store',
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    borderRadius: AppRadius.radiusXl,
                  ),
                  child: Text(
                    'Customer',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Shortcut kolom pencarian menuju halaman search
          Material(
            color: AppColors.surface,
            borderRadius: AppRadius.radiusMd,
            child: InkWell(
              onTap: _openSearch,
              borderRadius: AppRadius.radiusMd,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.radiusMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Cari nama produk, SKU, atau deskripsi...',
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(UserDashboardViewModel vm) {
    return SizedBox(
      height: AppSpacing.xxl,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        children: [
          _buildChip(
            label: 'Semua',
            selected: vm.selectedCategoryId == null,
            onSelected: () => _selectCategory(vm, null),
          ),
          for (final category in vm.categories)
            _buildChip(
              label: category.name,
              selected: vm.selectedCategoryId == category.id,
              onSelected: () => _selectCategory(vm, category.id),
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

  Widget _buildContent(UserDashboardViewModel vm) {
    switch (vm.viewState) {
      case ViewState.initial:
      case ViewState.loading:
        return const LottieStateView(
          assetPath: AppConstants.lottieLoading,
          title: 'Memuat Katalog',
          description: 'Sedang mengambil daftar produk...',
        );

      case ViewState.error:
        return LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Gagal Memuat Produk',
          description: vm.errorMessage ?? 'Periksa koneksi internet Anda.',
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
                    title: 'Produk Belum Tersedia',
                    description: vm.selectedCategoryId != null
                        ? 'Belum ada produk pada kategori ini. Pilih kategori lain atau Semua.'
                        : 'Belum ada produk aktif untuk ditampilkan.',
                    actionLabel:
                        vm.selectedCategoryId != null ? 'Lihat Semua' : null,
                    onAction: vm.selectedCategoryId != null
                        ? () => _selectCategory(vm, null)
                        : null,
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
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Text(
                    'Menampilkan ${vm.products.length} dari ${vm.totalProducts} produk',
                    style: AppTypography.caption,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisSpacing: AppSpacing.sm,
                    mainAxisExtent: 264,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = vm.products[index];
                      return _CustomerProductCard(
                        product: product,
                        onTap: () => _openDetail(product),
                      );
                    },
                    childCount: vm.products.length,
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildFooter(vm)),
            ],
          ),
        );
    }
  }

  Widget _buildFooter(UserDashboardViewModel vm) {
    if (vm.isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: AppSpacing.md,
              height: AppSpacing.md,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text('Memuat produk lainnya...', style: AppTypography.caption),
          ],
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
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: Text(
          'Semua produk telah ditampilkan',
          style: AppTypography.caption,
          textAlign: TextAlign.center,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: AppButton(
        label: 'Muat Lebih Banyak',
        variant: AppButtonVariant.secondary,
        onPressed: () => vm.loadMore(),
      ),
    );
  }
}

class _CustomerProductCard extends StatelessWidget {
  const _CustomerProductCard({
    required this.product,
    required this.onTap,
  });

  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final inStock = product.stock > 0;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.radiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: AppRadius.radiusLg,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail gambar produk (.svg atau raster)
              Container(
                height: 104,
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.radiusMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: ProductImage(
                  product: product,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                  borderRadius: AppRadius.radiusSm,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (product.category != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: AppRadius.radiusXl,
                  ),
                  child: Text(
                    product.category!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium,
              ),
              const Spacer(),
              Text(
                CurrencyFormatter.rupiah(product.price),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                inStock ? 'Stok ${product.stock}' : 'Stok habis',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: inStock ? AppColors.success : AppColors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
