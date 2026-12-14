import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/widgets/app_button.dart';
import 'package:uts_mola/core/widgets/app_text_field.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/core/widgets/product_image.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/viewmodels/product_form_viewmodel.dart';

class ProductFormView extends StatefulWidget {
  const ProductFormView({super.key});

  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  static const double _imagePreviewHeight = AppSpacing.xxl * 3;
  static const double _successAnimationSize = AppSpacing.xxl * 2.5;
  static const Duration _successDisplayDuration = Duration(milliseconds: 1400);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _slugController = TextEditingController();
  final _skuController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _weightController = TextEditingController();

  int? _categoryId;
  bool _isActive = true;
  // Slug otomatis mengikuti nama sampai pengguna mengubah slug secara manual
  bool _slugEditedManually = false;
  String _lastAutoSlug = '';

  @override
  void initState() {
    super.initState();
    final product = context.read<ProductFormViewModel>().initialProduct;

    if (product != null) {
      _nameController.text = product.name;
      _slugController.text = product.slug;
      _skuController.text = product.sku;
      _descriptionController.text = product.description;
      _priceController.text = _formatNumber(product.price);
      _stockController.text = product.stock.toString();
      _weightController.text = _formatNumber(product.weight);
      _categoryId = product.category?.id;
      _isActive = product.isActive;
      _slugEditedManually = true;
    }

    _nameController.addListener(_syncSlugFromName);
    _slugController.addListener(_detectManualSlugEdit);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final vm = context.read<ProductFormViewModel>();
        if (vm.isAdmin) {
          vm.loadCategories();
        }
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _skuController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toString();
  }

  String _slugify(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  void _syncSlugFromName() {
    if (_slugEditedManually) return;
    _lastAutoSlug = _slugify(_nameController.text);
    _slugController.text = _lastAutoSlug;
  }

  void _detectManualSlugEdit() {
    if (_slugController.text != _lastAutoSlug) {
      _slugEditedManually = true;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  String? _numberValidator(String? value, String label, {bool integer = false}) {
    final required = _requiredValidator(value, label);
    if (required != null) return required;

    final text = value!.trim().replaceAll(',', '.');
    final parsed = integer ? int.tryParse(text) : double.tryParse(text);
    if (parsed == null) {
      return integer ? '$label harus berupa bilangan bulat' : '$label harus berupa angka';
    }
    if (parsed < 0) {
      return '$label tidak boleh negatif';
    }
    return null;
  }

  Future<void> _pickImage(ImageSource source) async {
    final vm = context.read<ProductFormViewModel>();
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final fileName =
          picked.name.trim().isNotEmpty ? picked.name : 'product.jpg';
      final error = vm.setPickedImage(
        PickedImageData(bytes: bytes, fileName: fileName),
      );
      if (error != null && mounted) {
        _showMessage(error);
      }
    } catch (_) {
      if (mounted) _showMessage('Gagal mengambil gambar.');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_categoryId == null) {
      _showMessage('Kategori wajib dipilih.');
      return;
    }

    final vm = context.read<ProductFormViewModel>();
    final data = ProductFormData(
      categoryId: _categoryId!,
      name: _nameController.text.trim(),
      slug: _slugController.text.trim(),
      sku: _skuController.text.trim(),
      description: _descriptionController.text.trim(),
      price: double.parse(_priceController.text.trim().replaceAll(',', '.')),
      stock: int.parse(_stockController.text.trim()),
      weight: double.parse(_weightController.text.trim().replaceAll(',', '.')),
      isActive: _isActive,
    );

    final success = await vm.submit(data);
    if (!mounted || !success) return;

    await _showSuccessDialog(vm.successMessage ?? 'Produk berhasil disimpan.');
    if (!mounted) return;

    // Kembalikan produk hasil simpan agar dashboard memperbarui state lokal
    Navigator.of(context).pop<Object?>(vm.savedProduct ?? true);
  }

  Future<void> _showSuccessDialog(String message) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset(
                AppConstants.lottieSuccess,
                width: _successAnimationSize,
                height: _successAnimationSize,
                repeat: false,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTypography.subtitle,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
    await Future<void>.delayed(_successDisplayDuration);
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProductFormViewModel>();

    if (!vm.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses Ditolak')),
        body: LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Akses Khusus Admin',
          description:
              'Halaman kelola produk hanya dapat dibuka oleh akun Admin.',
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
        title: Text(vm.isEditMode ? 'Edit Produk' : 'Tambah Produk'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              if (vm.errorMessage != null) ...[
                _buildErrorBox(vm),
                const SizedBox(height: AppSpacing.md),
              ],
              _buildImageSection(vm),
              const SizedBox(height: AppSpacing.lg),
              _buildCategoryField(vm),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Nama Produk',
                controller: _nameController,
                hintText: 'Contoh: Laptop Asus Vivobook 14',
                textInputAction: TextInputAction.next,
                enabled: !vm.isSubmitting,
                prefixIcon: Icons.inventory_2_outlined,
                validator: (v) => _requiredValidator(v, 'Nama produk'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Slug',
                controller: _slugController,
                hintText: 'Otomatis dari nama produk',
                textInputAction: TextInputAction.next,
                enabled: !vm.isSubmitting,
                prefixIcon: Icons.link,
                validator: (v) => _requiredValidator(v, 'Slug'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'SKU',
                controller: _skuController,
                hintText: 'Contoh: SKU-0026',
                textInputAction: TextInputAction.next,
                enabled: !vm.isSubmitting,
                prefixIcon: Icons.qr_code_2,
                validator: (v) => _requiredValidator(v, 'SKU'),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildDescriptionField(vm),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Harga (Rp)',
                controller: _priceController,
                hintText: 'Contoh: 7500000',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                enabled: !vm.isSubmitting,
                prefixIcon: Icons.payments_outlined,
                validator: (v) => _numberValidator(v, 'Harga'),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Stok',
                      controller: _stockController,
                      hintText: '0',
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      enabled: !vm.isSubmitting,
                      validator: (v) =>
                          _numberValidator(v, 'Stok', integer: true),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: 'Berat (gram)',
                      controller: _weightController,
                      hintText: '0',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      enabled: !vm.isSubmitting,
                      validator: (v) => _numberValidator(v, 'Berat'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Produk Aktif', style: AppTypography.bodyMedium),
                subtitle: Text(
                  _isActive
                      ? 'Produk tampil di katalog'
                      : 'Produk disembunyikan dari katalog',
                  style: AppTypography.caption,
                ),
                value: _isActive,
                onChanged: vm.isSubmitting
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: vm.isEditMode ? 'Simpan Perubahan' : 'Tambah Produk',
                icon: vm.isEditMode ? Icons.save_outlined : Icons.add,
                isLoading: vm.isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBox(ProductFormViewModel vm) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.radiusMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vm.errorMessage!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
          ),
          for (final entry in vm.fieldErrors.entries)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(
                '• ${entry.value}',
                style: AppTypography.caption.copyWith(color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageSection(ProductFormViewModel vm) {
    final picked = vm.pickedImage;
    final existing = vm.initialProduct;

    Widget preview;
    if (picked != null) {
      preview = Image.memory(
        picked.bytes,
        height: _imagePreviewHeight,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else if (existing != null) {
      preview = ProductImage(
        product: existing,
        height: _imagePreviewHeight,
        width: double.infinity,
      );
    } else {
      preview = Container(
        height: _imagePreviewHeight,
        width: double.infinity,
        color: AppColors.primarySoft,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_photo_alternate_outlined,
                color: AppColors.primary),
            const SizedBox(height: AppSpacing.xxs),
            Text('Belum ada gambar (opsional)', style: AppTypography.caption),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Gambar Produk', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(borderRadius: AppRadius.radiusLg, child: preview),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Format JPG, JPEG, PNG, atau WEBP, maksimal 2 MB.',
          style: AppTypography.caption,
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            AppButton(
              label: 'Galeri',
              icon: Icons.photo_library_outlined,
              variant: AppButtonVariant.secondary,
              fullWidth: false,
              onPressed: vm.isSubmitting
                  ? null
                  : () => _pickImage(ImageSource.gallery),
            ),
            AppButton(
              label: 'Kamera',
              icon: Icons.photo_camera_outlined,
              variant: AppButtonVariant.secondary,
              fullWidth: false,
              onPressed: vm.isSubmitting
                  ? null
                  : () => _pickImage(ImageSource.camera),
            ),
            if (picked != null)
              AppButton(
                label: 'Batal Ganti',
                variant: AppButtonVariant.text,
                onPressed: vm.isSubmitting ? null : vm.clearPickedImage,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryField(ProductFormViewModel vm) {
    Widget field;

    if (vm.isLoadingCategories) {
      field = const LinearProgressIndicator();
    } else if (vm.categories.isEmpty) {
      field = Row(
        children: [
          Expanded(
            child: Text(
              vm.categoryError ?? 'Kategori belum tersedia.',
              style: AppTypography.caption.copyWith(color: AppColors.error),
            ),
          ),
          TextButton(
            onPressed: vm.loadCategories,
            child: const Text('Coba Lagi'),
          ),
        ],
      );
    } else {
      // Nilai awal harus ada di daftar item agar dropdown tidak error
      final hasSelected = vm.categories.any((c) => c.id == _categoryId);
      field = DropdownButtonFormField<int>(
        key: ValueKey('category_${vm.categories.length}'),
        initialValue: hasSelected ? _categoryId : null,
        isExpanded: true,
        style: AppTypography.body,
        decoration: const InputDecoration(
          hintText: 'Pilih kategori',
          prefixIcon: Icon(
            Icons.category_outlined,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ),
        items: [
          for (final category in vm.categories)
            DropdownMenuItem<int>(
              value: category.id,
              child: Text(category.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        validator: (value) => value == null ? 'Kategori wajib dipilih' : null,
        onChanged: vm.isSubmitting
            ? null
            : (value) => setState(() => _categoryId = value),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kategori', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        field,
      ],
    );
  }

  Widget _buildDescriptionField(ProductFormViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Deskripsi', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _descriptionController,
          enabled: !vm.isSubmitting,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          style: AppTypography.body,
          decoration: const InputDecoration(
            hintText: 'Jelaskan detail produk',
          ),
          validator: (v) => _requiredValidator(v, 'Deskripsi'),
        ),
      ],
    );
  }
}