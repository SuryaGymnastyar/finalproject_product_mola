import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/widgets/web_network_image.dart';
import 'package:uts_mola/data/models/product_model.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.borderRadius,
  });

  final ProductModel product;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  String? get _resolvedUrl {
    final full = product.imageUrl?.trim() ?? '';
    if (full.isNotEmpty) {
      return full;
    }
    final relative = product.image?.trim() ?? '';
    if (relative.isEmpty) {
      return null;
    }
    if (relative.startsWith('http://') || relative.startsWith('https://')) {
      return relative;
    }
    final cleanPath =
        relative.startsWith('/') ? relative.substring(1) : relative;
    return '${ApiConstants.storageBaseUrl}/$cleanPath';
  }

  @override
  Widget build(BuildContext context) {
    final url = _resolvedUrl;

    Widget content;
    if (url == null) {
      content = _buildPlaceholder();
    } else if (kIsWeb) {
      content = buildWebNetworkImage(
            url: url,
            width: width,
            height: height,
            fit: fit,
            placeholder: _buildPlaceholder(),
          ) ??
          _buildPlaceholder();
    } else if (product.isSvgImage) {
      content = SvgPicture.network(
        url,
        width: width,
        height: height,
        fit: fit,
        placeholderBuilder: (_) => _buildPlaceholder(isLoading: true),
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    } else {
      content = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }

  Widget _buildPlaceholder({bool isLoading = false}) {
    return Container(
      width: width,
      height: height,
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: isLoading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          : const Icon(
              Icons.inventory_2_outlined,
              size: 36,
              color: AppColors.primary,
            ),
    );
  }
}