import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/data/models/category_form_data.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/repositories/admin_category_repository.dart';

class CategoryFormViewModel extends ChangeNotifier {
  CategoryFormViewModel({
    required this.repository,
    this.initialCategory,
  });

  final AdminCategoryRepository repository;
  final CategoryModel? initialCategory;

  static const int maxImageBytes = 2 * 1024 * 1024;
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};
  PickedImageData? _pickedImage;
  CategoryModel? _savedCategory;
  String? _successMessage;
  bool _isDisposed = false;

  bool get isAdmin => repository.isAdmin;
  bool get isEditMode => initialCategory != null;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;
  PickedImageData? get pickedImage => _pickedImage;
  CategoryModel? get savedCategory => _savedCategory;
  String? get successMessage => _successMessage;

  String? setPickedImage(PickedImageData image) {
    final name = image.fileName.toLowerCase();
    final dotIndex = name.lastIndexOf('.');
    final ext = dotIndex >= 0 ? name.substring(dotIndex + 1) : '';

    if (!allowedExtensions.contains(ext)) {
      return 'Format gambar harus JPG, JPEG, PNG, atau WEBP.';
    }
    if (image.bytes.length > maxImageBytes) {
      return 'Ukuran gambar maksimal 2 MB.';
    }

    _pickedImage = image;
    _safeNotify();
    return null;
  }

  void clearPickedImage() {
    _pickedImage = null;
    _safeNotify();
  }

  Future<bool> submit(CategoryFormData data) async {
    if (!isAdmin) {
      _errorMessage = 'Akses ditolak. Fitur ini khusus Admin.';
      _safeNotify();
      return false;
    }
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    _fieldErrors = const {};
    _safeNotify();

    try {
      _savedCategory = isEditMode
          ? await repository.updateCategory(
              initialCategory!.id,
              data,
              image: _pickedImage,
            )
          : await repository.createCategory(data, image: _pickedImage);
      _successMessage = isEditMode
          ? 'Kategori berhasil diperbarui.'
          : 'Kategori berhasil ditambahkan.';
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors ?? const {};
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan kategori. Silakan coba lagi.';
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
