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
import 'package:uts_mola/core/widgets/category_image.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/viewmodels/category_form_viewmodel.dart';

class CategoryFormView extends StatefulWidget {
  const CategoryFormView({super.key});

  @override
  State<CategoryFormView> createState() => _CategoryFormViewState();
}

class _CategoryFormViewState extends State<CategoryFormView> {
  static const double _imagePreviewHeight = AppSpacing.xxl * 3;
  static const double _successAnimationSize = AppSpacing.xxl * 2.5;
  static const Duration _successDisplayDuration = Duration(milliseconds: 1400);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _slugController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isActive = true;
  bool _slugEditedManually = false;
  String _lastAutoSlug = '';

  @override
  void initState() {
    super.initState();
    final category = context.read<CategoryFormViewModel>().initialCategory;

    if (category != null) {
      _nameController.text = category.name;
      _slugController.text = category.slug;
      _descriptionController.text = category.description ?? '';
      _isActive = category.isActive;
      _slugEditedManually = true;
    }

    _nameController.addListener(_syncSlugFromName);
    _slugController.addListener(_detectManualSlugEdit);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _descriptionController.dispose();
    super.dispose();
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

  Future<void> _pickImage(ImageSource source) async {
    final vm = context.read<CategoryFormViewModel>();
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final fileName =
          picked.name.trim().isNotEmpty ? picked.name : 'category.jpg';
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

    final vm = context.read<CategoryFormViewModel>();
    final data = CategoryFormData(
      name: _nameController.text.trim(),
      slug: _slugController.text.trim(),
      description: _descriptionController.text.trim(),
      isActive: _isActive,
    );

    final success = await vm.submit(data);
    if (!mounted || !success) return;

    await _showSuccessDialog(
      vm.successMessage ?? 'Kategori berhasil disimpan.',
    );
    if (!mounted) return;

    Navigator.of(context).pop<Object?>(vm.savedCategory ?? true);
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
    final vm = context.watch<CategoryFormViewModel>();

    if (!vm.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses Ditolak')),
        body: LottieStateView(
          assetPath: AppConstants.lottieErrorOffline,
          title: 'Akses Khusus Admin',
          description:
              'Halaman kelola kategori hanya dapat dibuka oleh akun Admin.',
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
        title: Text(vm.isEditMode ? 'Edit Kategori' : 'Tambah Kategori'),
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
              AppTextField(
                label: 'Nama Kategori',
                controller: _nameController,
                hintText: 'Contoh: Peralatan Rumah',
                textInputAction: TextInputAction.next,
                enabled: !vm.isSubmitting,
                prefixIcon: Icons.category_outlined,
                validator: (v) => _requiredValidator(v, 'Nama kategori'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Slug',
                controller: _slugController,
                hintText: 'Otomatis dari nama kategori',
                textInputAction: TextInputAction.next,
                enabled: !vm.isSubmitting,
                prefixIcon: Icons.link,
                validator: (v) => _requiredValidator(v, 'Slug'),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildDescriptionField(vm),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Kategori Aktif', style: AppTypography.bodyMedium),
                subtitle: Text(
                  _isActive
                      ? 'Kategori tampil pada filter produk'
                      : 'Kategori disembunyikan',
                  style: AppTypography.caption,
                ),
                value: _isActive,
                onChanged: vm.isSubmitting
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: vm.isEditMode ? 'Simpan Perubahan' : 'Tambah Kategori',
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

  Widget _buildErrorBox(CategoryFormViewModel vm) {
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

  Widget _buildImageSection(CategoryFormViewModel vm) {
    final picked = vm.pickedImage;
    final existing = vm.initialCategory;

    Widget preview;
    if (picked != null) {
      preview = Image.memory(
        picked.bytes,
        height: _imagePreviewHeight,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else if (existing != null && existing.resolvedImageUrl != null) {
      preview = CategoryImage(
        category: existing,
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
            const Icon(
              Icons.add_photo_alternate_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text('Belum ada gambar (opsional)', style: AppTypography.caption),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Gambar Kategori', style: AppTypography.bodyMedium),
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

  Widget _buildDescriptionField(CategoryFormViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Deskripsi', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _descriptionController,
          enabled: !vm.isSubmitting,
          minLines: 3,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          style: AppTypography.body,
          decoration: const InputDecoration(
            hintText: 'Jelaskan deskripsi kategori (opsional)',
          ),
        ),
      ],
    );
  }
}
