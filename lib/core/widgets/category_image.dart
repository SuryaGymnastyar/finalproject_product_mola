import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uts_mola/core/theme/app_colors.dart';
import 'package:uts_mola/core/widgets/web_network_image.dart';
import 'package:uts_mola/data/models/category_model.dart';

class CategoryImage extends StatelessWidget {
  const CategoryImage({
    super.key,
    required this.category,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.borderRadius,
  });

  final CategoryModel category;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = category.resolvedImageUrl;

    Widget content;
    if (url == null) {
      content = _buildPlaceholder();
    } else if (kIsWeb) {
      content =
          buildWebNetworkImage(
            url: url,
            width: width,
            height: height,
            fit: fit,
            placeholder: _buildPlaceholder(),
          ) ??
          _buildPlaceholder();
    } else if (category.isSvgImage) {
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
              Icons.category_outlined,
              size: 32,
              color: AppColors.primary,
            ),
    );
  }
}
