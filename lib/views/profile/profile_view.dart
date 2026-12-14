import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uts_mola/core/constants/app_constants.dart';
import 'package:uts_mola/core/state/view_state.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/theme/app_radius.dart';
import 'package:uts_mola/core/theme/app_spacing.dart';
import 'package:uts_mola/core/theme/app_typography.dart';
import 'package:uts_mola/core/widgets/app_button.dart';
import 'package:uts_mola/core/widgets/app_text_field.dart';
import 'package:uts_mola/core/widgets/lottie_state_view.dart';
import 'package:uts_mola/core/widgets/web_network_image.dart';
import 'package:uts_mola/data/models/profile_model.dart';
import 'package:uts_mola/data/models/user_role.dart';
import 'package:uts_mola/viewmodels/profile_viewmodel.dart';

typedef AvatarPickerCallback =
    Future<({List<int> bytes, String fileName})?> Function(ImageSource source);

class ProfileView extends StatefulWidget {
  const ProfileView({super.key, this.onPickAvatar});

  final AvatarPickerCallback? onPickAvatar;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _formKey = GlobalKey<FormState>();

  bool _isEditing = false;
  UserProfileModel? _lastSyncedProfile;
  String _gender = '';

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _provinceController = TextEditingController();
  final _postalCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileViewModel>().loadProfile();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _fullNameController.dispose();
    _birthDateController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _provinceController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  String _normalizeGender(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'male' || normalized == 'female') {
      return normalized!;
    }
    return '';
  }

  void _syncControllers(UserProfileModel userProfile) {
    _nameController.text = userProfile.user.name;
    _emailController.text = userProfile.user.email;
    _phoneController.text = userProfile.user.phone ?? '';
    _fullNameController.text = userProfile.profile?.fullName ?? '';
    _gender = _normalizeGender(userProfile.profile?.gender);
    _birthDateController.text = userProfile.profile?.birthDateOnly ?? '';
    _addressController.text = userProfile.profile?.address ?? '';
    _cityController.text = userProfile.profile?.city ?? '';
    _provinceController.text = userProfile.profile?.province ?? '';
    _postalCodeController.text = userProfile.profile?.postalCode ?? '';
  }

  String _initialName(UserProfileModel data) {
    final source = (data.profile?.fullName?.trim().isNotEmpty ?? false)
        ? data.profile!.fullName!.trim()
        : data.user.name.trim();
    return source.isNotEmpty ? source[0].toUpperCase() : '?';
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title, style: AppTypography.subtitle),
        content: Text(
          message,
          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor:
                  isDestructive ? AppColors.error : AppColors.primary,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    return result == true;
  }

  Future<({List<int> bytes, String fileName})?> _defaultPickAvatar(
    ImageSource source,
  ) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1200,
    );
    if (picked == null) {
      return null;
    }
    final bytes = await picked.readAsBytes();
    final fileName = picked.name.trim().isNotEmpty ? picked.name : 'avatar.jpg';
    return (bytes: bytes, fileName: fileName);
  }

  Future<void> _showAvatarOptions(ProfileViewModel vm) async {
    if (vm.isBusy) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Foto Profil', style: AppTypography.subtitle),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text('Pilih dari Galeri', style: AppTypography.body),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAndUploadAvatar(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text('Ambil dari Kamera', style: AppTypography.body),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAndUploadAvatar(ImageSource.camera);
                  },
                ),
                if (vm.hasAvatar)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: AppColors.error,
                    ),
                    title: Text(
                      'Hapus Foto Profil',
                      style: AppTypography.body.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _confirmAndDeleteAvatar();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    final vm = context.read<ProfileViewModel>();
    final messenger = ScaffoldMessenger.maybeOf(context);

    ({List<int> bytes, String fileName})? picked;
    try {
      picked = await (widget.onPickAvatar?.call(source) ??
          _defaultPickAvatar(source));
    } catch (_) {
      if (mounted) {
        messenger?.showSnackBar(
          const SnackBar(
            content: Text('Gagal mengakses gambar dari perangkat.'),
          ),
        );
      }
      return;
    }

    if (!mounted || picked == null) {
      return;
    }

    final shouldUpload = await _showConfirmDialog(
      title: 'Ganti Foto Profil?',
      message: 'Apakah Anda yakin ingin mengganti foto profil dengan foto ini?',
      confirmLabel: 'Ya, Ganti',
    );

    if (!shouldUpload || !mounted) {
      return;
    }

    final oldUrl = vm.userProfile?.profile?.resolvedAvatarUrl;
    final success = await vm.uploadAvatar(
      bytes: picked.bytes,
      fileName: picked.fileName,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      if (oldUrl != null) {
        await NetworkImage(oldUrl).evict();
      }
      messenger?.showSnackBar(
        SnackBar(
          content: Text(vm.successMessage ?? 'Foto profil berhasil diperbarui.'),
        ),
      );
    }
  }

  Future<void> _confirmAndDeleteAvatar() async {
    final shouldDelete = await _showConfirmDialog(
      title: 'Hapus Foto Profil?',
      message:
          'Apakah Anda yakin ingin menghapus foto profil? Foto akan dikembalikan ke inisial nama.',
      confirmLabel: 'Ya, Hapus',
      isDestructive: true,
    );

    if (!shouldDelete || !mounted) {
      return;
    }

    final vm = context.read<ProfileViewModel>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final oldUrl = vm.userProfile?.profile?.resolvedAvatarUrl;

    final success = await vm.deleteAvatar();
    if (!mounted) {
      return;
    }

    if (success) {
      if (oldUrl != null) {
        await NetworkImage(oldUrl).evict();
      }
      messenger?.showSnackBar(
        SnackBar(
          content: Text(vm.successMessage ?? 'Foto profil berhasil dihapus.'),
        ),
      );
    }
  }

  Future<void> _pickBirthDate() async {
    if (!_isEditing) {
      return;
    }

    final now = DateTime.now();
    final parsed = DateTime.tryParse(_birthDateController.text.trim());
    final initialDate = (parsed != null && !parsed.isAfter(now))
        ? parsed
        : DateTime(2000, 1, 1);

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1920),
      lastDate: now,
    );

    if (selected != null && mounted) {
      final month = selected.month.toString().padLeft(2, '0');
      final day = selected.day.toString().padLeft(2, '0');
      setState(() {
        _birthDateController.text = '${selected.year}-$month-$day';
      });
    }
  }

  Future<void> _handleSaveProfile() async {
    FocusScope.of(context).unfocus();
    final vm = context.read<ProfileViewModel>();
    vm.clearActionError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final shouldSave = await _showConfirmDialog(
      title: 'Simpan Perubahan?',
      message: 'Apakah Anda yakin ingin menyimpan perubahan data profil ini?',
      confirmLabel: 'Ya, Simpan',
    );

    if (!shouldSave || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    final success = await vm.updateProfile(
      name: _nameController.text,
      phone: _phoneController.text,
      fullName: _fullNameController.text,
      gender: _gender,
      birthDate: _birthDateController.text,
      address: _addressController.text,
      city: _cityController.text,
      province: _provinceController.text,
      postalCode: _postalCodeController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _isEditing = false;
        if (vm.userProfile != null) {
          _lastSyncedProfile = vm.userProfile;
          _syncControllers(vm.userProfile!);
        }
      });
      messenger?.showSnackBar(
        SnackBar(
          content: Text(vm.successMessage ?? 'Profil berhasil diperbarui.'),
        ),
      );
    }
  }

  void _handleCancelEdit(UserProfileModel current) {
    FocusScope.of(context).unfocus();
    context.read<ProfileViewModel>().clearActionError();
    setState(() {
      _syncControllers(current);
      _isEditing = false;
    });
  }

  Future<void> _handleLogout() async {
    final vm = context.read<ProfileViewModel>();
    if (vm.isBusy) {
      return;
    }

    final shouldLogout = await _showConfirmDialog(
      title: 'Konfirmasi Logout',
      message:
          'Apakah Anda yakin ingin keluar dari akun? Anda perlu login kembali untuk mengakses aplikasi.',
      confirmLabel: 'Ya, Keluar',
      isDestructive: true,
    );

    if (!shouldLogout || !mounted) {
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = await vm.logout();

    if (!mounted) {
      return;
    }

    navigator.pushNamedAndRemoveUntil('/login', (_) => false);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final data = vm.userProfile;

    if (data != null && !_isEditing && !identical(data, _lastSyncedProfile)) {
      _lastSyncedProfile = data;
      _syncControllers(data);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: _buildBody(vm, data),
      ),
    );
  }

  Widget _buildBody(ProfileViewModel vm, UserProfileModel? data) {
    if (vm.isInitialLoading) {
      return const LottieStateView(
        assetPath: AppConstants.lottieLoading,
        title: 'Memuat Profil',
        description: 'Sedang mengambil data akun Anda...',
      );
    }

    if (vm.viewState == ViewState.error && data == null) {
      return LottieStateView(
        assetPath: AppConstants.lottieErrorOffline,
        title: 'Gagal Memuat Profil',
        description: vm.errorMessage ?? 'Periksa koneksi internet Anda.',
        actionLabel: 'Coba Lagi',
        onAction: () => vm.loadProfile(),
      );
    }

    if (data == null) {
      return LottieStateView(
        assetPath: AppConstants.lottieErrorOffline,
        title: 'Data Profil Kosong',
        description: 'Silakan muat ulang data akun Anda.',
        actionLabel: 'Muat Ulang',
        onAction: () => vm.loadProfile(),
      );
    }

    final isAdmin = data.user.role == UserRole.admin;
    final avatarUrl = data.profile?.resolvedAvatarUrl;
    final initial = _initialName(data);
    final fieldsEnabled = _isEditing && !vm.isBusy;

    return RefreshIndicator(
      onRefresh: () => vm.loadProfile(isRefresh: true),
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
                  _ProfileErrorBanner(
                    message: vm.actionErrorMessage!,
                    onDismiss: vm.clearActionError,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.radiusLg,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          _buildAvatarWidget(
                            avatarUrl: avatarUrl,
                            initial: initial,
                            isUpdating: vm.isUpdatingAvatar,
                          ),
                          InkWell(
                            key: const Key('avatar_action_button'),
                            onTap: vm.isBusy ? null : () => _showAvatarOptions(vm),
                            borderRadius: AppRadius.radiusXl,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.surface,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_outlined,
                                size: 16,
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        data.user.name,
                        style: AppTypography.heading2,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        data.user.email,
                        style: AppTypography.caption,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: isAdmin
                              ? AppColors.primarySoft
                              : AppColors.successSoft,
                          borderRadius: AppRadius.radiusXl,
                        ),
                        child: Text(
                          data.user.role.label,
                          style: AppTypography.caption.copyWith(
                            color: isAdmin
                                ? AppColors.primaryDark
                                : AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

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
                        Text('Informasi Akun', style: AppTypography.subtitle),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Nama Akun',
                          controller: _nameController,
                          hintText: 'Masukkan nama akun',
                          prefixIcon: Icons.person_outline,
                          enabled: fieldsEnabled,
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty || trimmed.length < 3) {
                              return 'Nama akun minimal 3 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Email',
                          controller: _emailController,
                          hintText: 'nama@email.com',
                          prefixIcon: Icons.email_outlined,
                          enabled: false,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Nomor HP',
                          controller: _phoneController,
                          hintText: '08xxxxxxxxxx',
                          prefixIcon: Icons.phone_outlined,
                          enabled: fieldsEnabled,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return null;
                            }
                            final digits = trimmed.replaceAll(
                              RegExp(r'[^0-9+]'),
                              '',
                            );
                            if (digits.length < 8) {
                              return 'Nomor HP minimal 8 digit';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Nama Lengkap',
                          controller: _fullNameController,
                          hintText: 'Masukkan nama lengkap',
                          prefixIcon: Icons.badge_outlined,
                          enabled: fieldsEnabled,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildGenderDropdown(fieldsEnabled),
                        const SizedBox(height: AppSpacing.md),
                        _buildBirthDateField(fieldsEnabled),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Alamat',
                          controller: _addressController,
                          hintText: 'Masukkan alamat lengkap',
                          prefixIcon: Icons.home_outlined,
                          enabled: fieldsEnabled,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Kota',
                          controller: _cityController,
                          hintText: 'Masukkan kota',
                          prefixIcon: Icons.location_city_outlined,
                          enabled: fieldsEnabled,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Provinsi',
                          controller: _provinceController,
                          hintText: 'Masukkan provinsi',
                          prefixIcon: Icons.map_outlined,
                          enabled: fieldsEnabled,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Kode Pos',
                          controller: _postalCodeController,
                          hintText: 'Masukkan kode pos',
                          prefixIcon: Icons.markunread_mailbox_outlined,
                          enabled: fieldsEnabled,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (!_isEditing)
                          AppButton(
                            label: 'Edit Profil',
                            variant: AppButtonVariant.secondary,
                            icon: Icons.edit_outlined,
                            onPressed: vm.isBusy
                                ? null
                                : () {
                                    vm.clearActionError();
                                    setState(() => _isEditing = true);
                                  },
                          )
                        else
                          Column(
                            children: [
                              AppButton(
                                label: 'Simpan Perubahan',
                                icon: Icons.check,
                                isLoading: vm.isSaving,
                                onPressed: vm.isBusy ? null : _handleSaveProfile,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              AppButton(
                                label: 'Batal',
                                variant: AppButtonVariant.secondary,
                                onPressed: vm.isBusy
                                    ? null
                                    : () => _handleCancelEdit(data),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Bagian tombol keluar akun (merah)
                _buildLogoutButton(vm),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(ProfileViewModel vm) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: vm.isBusy ? null : _handleLogout,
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
        child: vm.isLoggingOut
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
                  Icon(Icons.logout, size: 18),
                  SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text('Keluar', overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildAvatarWidget({
    required String? avatarUrl,
    required String initial,
    required bool isUpdating,
  }) {
    return SizedBox(
      width: 80,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (avatarUrl != null && kIsWeb)
            buildWebNetworkImage(
                  url: avatarUrl,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  isCircle: true,
                  placeholder: _buildInitialAvatar(initial),
                ) ??
                _buildInitialAvatar(initial)
          else if (avatarUrl != null)
            ClipOval(
              child: Image.network(
                avatarUrl,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildInitialAvatar(initial),
              ),
            )
          else
            _buildInitialAvatar(initial),
          if (isUpdating)
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.textPrimary.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.textOnPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInitialAvatar(String initial) {
    return CircleAvatar(
      radius: 40,
      backgroundColor: AppColors.primarySoft,
      child: Text(
        initial,
        style: AppTypography.heading1.copyWith(color: AppColors.primary),
      ),
    );
  }

  Widget _buildGenderDropdown(bool enabled) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jenis Kelamin', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          key: ValueKey('${enabled}_$_gender'),
          initialValue: _gender,
          isExpanded: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(
              Icons.wc_outlined,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ),
          style: AppTypography.body,
          items: const [
            DropdownMenuItem(value: '', child: Text('Belum dipilih')),
            DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
            DropdownMenuItem(value: 'female', child: Text('Perempuan')),
          ],
          onChanged: enabled
              ? (value) => setState(() => _gender = value ?? '')
              : null,
        ),
      ],
    );
  }

  Widget _buildBirthDateField(bool enabled) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tanggal Lahir', style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _birthDateController,
          readOnly: true,
          enabled: enabled,
          onTap: enabled ? _pickBirthDate : null,
          style: AppTypography.body,
          decoration: InputDecoration(
            hintText: 'YYYY-MM-DD',
            prefixIcon: const Icon(
              Icons.cake_outlined,
              color: AppColors.textSecondary,
              size: 20,
            ),
            suffixIcon: enabled && _birthDateController.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus tanggal lahir',
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                    onPressed: () {
                      setState(() => _birthDateController.clear());
                    },
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _ProfileErrorBanner extends StatelessWidget {
  const _ProfileErrorBanner({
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