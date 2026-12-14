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
import 'package:uts_mola/viewmodels/product_search_viewmodel.dart';
import 'package:uts_mola/views/product/product_detail_view.dart';

class ProductSearchView extends StatefulWidget {
  const ProductSearchView({super.key});

  @override
  State<ProductSearchView> createState() => _ProductSearchViewState();
}

class _ProductSearchViewState extends State<ProductSearchView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openDetail(ProductModel product) async {
    FocusScope.of(context).unfocus();
    final vm = context.read<ProductSearchViewModel>();
    final result = await Navigator.of(context).pushNamed<Object?>(
      '/product-detail',
      arguments: ProductDetailArgs(
        productId: product.id,
        initialProduct: product,
      ),
    );

    if (!mounted) return;
    if (result == true) {
      vm.removeProductById(product.id);
    } else if (result is ProductModel && result.id > 0) {
      vm.updateProductLocal(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProductSearchViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Cari Produk')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kolom Pencarian
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    style: AppTypography.body,
                    onChanged: vm.onQueryChanged,
                    onSubmitted: (_) => vm.searchNow(),
                    decoration: InputDecoration(
                      hintText: 'Cari nama produk, SKU, atau deskripsi...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      suffixIcon: vm.query.isNotEmpty
                          ? IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(
                                Icons.close,
                                color: AppColors.textSecondary,
                                size: 18,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                vm.clearSearch();
                              },
                            )
                          : null,
                    ),
                  ),
                ),

                // Informasi jumlah hasil atau aturan minimal karakter
                if (vm.viewState == ViewState.success)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      'Ditemukan ${vm.results.length} produk untuk "${vm.trimmedQuery}"',
                      style: AppTypography.caption,
                    ),
                  ),

                // Area Konten Hasil Pencarian
                Expanded(
                  child: _buildBody(vm),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ProductSearchViewModel vm) {
    switch (vm.viewState) {
      case ViewState.initial:
        final isTooShort = vm.trimmedQuery.length == 1;
        return Center(
          child: Padding(
            padding: AppSpacing.screenPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.search_outlined,
                    size: 36,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  isTooShort ? 'Kata Kunci Terlalu Pendek' : 'Cari Produk Mola',
                  style: AppTypography.subtitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isTooShort
                      ? 'Ketik minimal 2 karakter untuk mulai mencari produk.'
                      : 'Masukkan minimal 2 karakter berdasarkan nama produk, SKU, atau deskripsi.',
                  style: AppTypography.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );

      case ViewState.loading:
        return const LottieStateView(
          assetPath: AppConstants.lottieLoading,
          title: 'Mencari Produk',
          description: 'Sedang mencocokkan kata kunci Anda...',
        );

      case ViewState.empty:
        return LottieStateView(
          assetPath: AppConstants.lottieEmpty,
          title: 'Produk Tidak Ditemukan',
          description:
              'Tidak ada produk yang cocok dengan "${vm.trimmedQuery}". Coba kata kunci lain.',
          actionLabel: 'Reset Pencarian',
          onAction: () {
            _searchController.clear();
            vm.clearSearch();
          },
        );

      case ViewState.error:
        return LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Pencarian Gagal',
          description: vm.errorMessage ?? 'Periksa koneksi internet Anda.',
          actionLabel: 'Coba Lagi',
          onAction: () => vm.searchNow(),
        );

      case ViewState.success:
        return ListView.separated(
          padding: AppSpacing.screenPadding,
          itemCount: vm.results.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final product = vm.results[index];
            return _ProductSearchCard(
              product: product,
              formattedPrice: CurrencyFormatter.rupiah(product.price),
              onTap: () => _openDetail(product),
            );
          },
        );
    }
  }
}

class _ProductSearchCard extends StatelessWidget {
  const _ProductSearchCard({
    required this.product,
    required this.formattedPrice,
    required this.onTap,
  });

  final ProductModel product;
  final String formattedPrice;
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
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            borderRadius: AppRadius.radiusLg,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail Gambar Produk (.svg atau raster)
              Container(
                width: 76,
                height: 76,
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
                  borderRadius: AppRadius.radiusMd,
                ),
              ),
              const SizedBox(width: AppSpacing.md),

              // Detail Ringkas Produk
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (product.category != null) ...[
                          Flexible(
                            child: Container(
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
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(
                          child: Text(
                            product.sku,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subtitle,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      formattedPrice,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      inStock ? 'Stok: ${product.stock}' : 'Stok habis',
                      style: AppTypography.caption.copyWith(
                        color: inStock ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}