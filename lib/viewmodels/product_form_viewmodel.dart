import 'package:flutter/foundation.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/data/models/category_model.dart';
import 'package:uts_mola/data/models/product_form_data.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/repositories/admin_product_repository.dart';

class ProductFormViewModel extends ChangeNotifier {
  ProductFormViewModel({
    required this.repository,
    this.initialProduct,
  });

  final AdminProductRepository repository;
  final ProductModel? initialProduct;

  static const int maxImageBytes = 2 * 1024 * 1024;
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  List<CategoryModel> _categories = const [];
  bool _isLoadingCategories = false;
  String? _categoryError;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};
  PickedImageData? _pickedImage;
  ProductModel? _savedProduct;
  String? _successMessage;
  bool _isDisposed = false;

  bool get isAdmin => repository.isAdmin;
  bool get isEditMode => initialProduct != null;
  List<CategoryModel> get categories => _categories;
  bool get isLoadingCategories => _isLoadingCategories;
  String? get categoryError => _categoryError;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;
  PickedImageData? get pickedImage => _pickedImage;
  ProductModel? get savedProduct => _savedProduct;
  String? get successMessage => _successMessage;

  Future<void> loadCategories() async {
    if (!isAdmin) {
      return;
    }
    _isLoadingCategories = true;
    _categoryError = null;
    _safeNotify();

    try {
      _categories = await repository.getCategories();
      if (_categories.isEmpty) {
        _categoryError = 'Belum ada kategori. Tambahkan kategori terlebih dahulu.';
      }
    } on ApiException catch (e) {
      _categoryError = e.message;
    } catch (_) {
      _categoryError = 'Gagal memuat kategori.';
    }

    _isLoadingCategories = false;
    _safeNotify();
  }

  // Validasi sisi klien: format jpg/jpeg/png/webp, maksimal 2 MB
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

  Future<bool> submit(ProductFormData data) async {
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
      _savedProduct = isEditMode
          ? await repository.updateProduct(
              initialProduct!.id,
              data,
              image: _pickedImage,
            )
          : await repository.createProduct(data, image: _pickedImage);
      _successMessage = isEditMode
          ? 'Produk berhasil diperbarui.'
          : 'Produk berhasil ditambahkan.';
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors ?? const {};
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan produk. Silakan coba lagi.';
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