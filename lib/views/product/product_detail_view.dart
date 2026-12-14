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
import 'package:uts_mola/viewmodels/product_detail_viewmodel.dart';

class ProductDetailArgs {
  const ProductDetailArgs({
    required this.productId,
    this.initialProduct,
  });

  final int productId;
  final ProductModel? initialProduct;
}

class ProductDetailView extends StatefulWidget {
  const ProductDetailView({
    super.key,
    required this.productId,
    this.onEditProduct,
  });

  final int productId;
  final ValueChanged<ProductModel>? onEditProduct;

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  ProductModel? _editedProduct;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProductDetailViewModel>().loadProductDetail(
              widget.productId,
            );
      }
    });
  }

  String _formatWeight(double weightInGrams) {
    if (weightInGrams >= 1000) {
      final kg = weightInGrams / 1000;
      final formatted = kg % 1 == 0 ? kg.toInt().toString() : kg.toStringAsFixed(2);
      return '$formatted kg';
    }
    return '${weightInGrams.round()} gr';
  }

  Future<void> _handleDelete(ProductDetailViewModel vm, ProductModel product) async {
    if (vm.isBusy) {
      return;
    }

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

    if (shouldDelete != true || !mounted) {
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final success = await vm.deleteProduct();

    if (!mounted) {
      return;
    }

    if (success) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(vm.successMessage ?? 'Produk berhasil dihapus.'),
        ),
      );
      navigator.pop(true);
    }
  }

  Future<void> _handleEdit(ProductModel product) async {
    if (widget.onEditProduct != null) {
      widget.onEditProduct!(product);
      return;
    }

    final vm = context.read<ProductDetailViewModel>();
    final result = await Navigator.of(context).pushNamed<Object?>(
      '/product-form',
      arguments: product,
    );

    if (!mounted || result == null) {
      return;
    }

    if (result is ProductModel && result.id > 0) {
      vm.updateProductLocal(result);
      setState(() => _editedProduct = result);
    } else if (result == true || result is ProductModel) {
      await vm.loadProductDetail(widget.productId, isRefresh: true);
      if (mounted) {
        setState(() => _editedProduct = vm.product);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProductDetailViewModel>();
    final product = vm.product;

    return PopScope<Object?>(
      canPop: _editedProduct == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop<Object?>(_editedProduct);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Detail Produk')),
        body: SafeArea(
          child: _buildBody(vm, product),
        ),
      ),
    );
  }

  Widget _buildBody(ProductDetailViewModel vm, ProductModel? product) {
    if (vm.isInitialLoading) {
      return const LottieStateView(
        assetPath: AppConstants.lottieLoading,
        title: 'Memuat Detail Produk',
        description: 'Sedang mengambil informasi produk...',
      );
    }

    if (vm.viewState == ViewState.error && product == null) {
      return LottieStateView(
        assetPath: AppConstants.lottieErrorOffline,
        title: 'Gagal Memuat Produk',
        description: vm.errorMessage ?? 'Periksa koneksi internet Anda.',
        actionLabel: 'Coba Lagi',
        onAction: () => vm.loadProductDetail(widget.productId),
      );
    }

    if (product == null) {
      return LottieStateView(
        assetPath: AppConstants.lottieEmpty,
        title: 'Produk Tidak Ditemukan',
        description: 'Data produk tidak tersedia atau sudah dihapus.',
        actionLabel: 'Muat Ulang',
        onAction: () => vm.loadProductDetail(widget.productId),
      );
    }

    return RefreshIndicator(
      onRefresh: () => vm.loadProductDetail(widget.productId, isRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (vm.actionErrorMessage != null) ...[
                  _ErrorBanner(
                    message: vm.actionErrorMessage!,
                    onDismiss: vm.clearActionError,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // 1. Kartu Gambar Produk
                Container(
                  height: 220,
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.radiusLg,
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
                const SizedBox(height: AppSpacing.lg),

                // 2. Kartu Informasi Utama & Spesifikasi
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.radiusLg,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (product.category != null)
                            _StatusChip(
                              label: product.category!.name,
                              backgroundColor: AppColors.primarySoft,
                              textColor: AppColors.primaryDark,
                            ),
                          _StatusChip(
                            label: product.isActive ? 'Aktif' : 'Nonaktif',
                            backgroundColor: product.isActive
                                ? AppColors.successSoft
                                : AppColors.errorSoft,
                            textColor: product.isActive
                                ? AppColors.success
                                : AppColors.error,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(product.name, style: AppTypography.heading2),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        CurrencyFormatter.rupiah(product.price),
                        style: AppTypography.heading2.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(color: AppColors.borderSubtle, height: 1),
                      const SizedBox(height: AppSpacing.md),
                      _SpecRow(label: 'SKU', value: product.sku),
                      const SizedBox(height: AppSpacing.xs),
                      _SpecRow(
                        label: 'Stok Tersedia',
                        value: '${product.stock} unit',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _SpecRow(
                        label: 'Berat',
                        value: _formatWeight(product.weight),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 3. Kartu Deskripsi Produk
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.radiusLg,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Deskripsi Produk', style: AppTypography.subtitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        product.description.trim().isNotEmpty
                            ? product.description
                            : 'Tidak ada deskripsi untuk produk ini.',
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. Aksi Khusus Admin (Edit & Hapus)
                if (vm.isAdmin) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Edit Produk',
                    variant: AppButtonVariant.secondary,
                    icon: Icons.edit_outlined,
                    onPressed: vm.isBusy ? null : () => _handleEdit(product),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _buildDeleteButton(vm, product),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButton(ProductDetailViewModel vm, ProductModel product) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: vm.isBusy ? null : () => _handleDelete(vm, product),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          backgroundColor: AppColors.surface,
          disabledForegroundColor: AppColors.error.withValues(alpha: 0.45),
          side: BorderSide(
            color: vm.isBusy
                ? AppColors.error.withValues(alpha: 0.45)
                : AppColors.error,
          ),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.radiusMd,
          ),
          textStyle: AppTypography.button.copyWith(color: AppColors.error),
        ),
        child: vm.isDeleting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.error),
                ),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_outline, size: 18),
                  SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text('Hapus Produk', overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.radiusXl,
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            style: AppTypography.bodyMedium,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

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
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, size: 18, color: AppColors.error),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }
}