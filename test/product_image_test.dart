import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uts_mola/core/theme/app_theme.dart';
import 'package:uts_mola/core/widgets/product_image.dart';
import 'package:uts_mola/data/models/product_model.dart';
import 'package:uts_mola/data/models/profile_model.dart';

void main() {
  test('ProfileModel.resolvedAvatarUrl menyelesaikan format absolut, relatif, dan null', () {
    const emptyProfile = ProfileModel();
    expect(emptyProfile.resolvedAvatarUrl, isNull);

    const relativeProfile = ProfileModel(avatar: 'avatars/user.png');
    expect(
      relativeProfile.resolvedAvatarUrl,
      'https://mola.forloop.my.id/storage/avatars/user.png',
    );

    const storagePrefixed = ProfileModel(avatar: '/storage/avatars/user.png');
    expect(
      storagePrefixed.resolvedAvatarUrl,
      'https://mola.forloop.my.id/storage/avatars/user.png',
    );

    const fullUrlProfile = ProfileModel(
      avatar: 'avatars/ignored.png',
      avatarUrl: 'https://mola.forloop.my.id/storage/avatars/full.png',
    );
    expect(
      fullUrlProfile.resolvedAvatarUrl,
      'https://mola.forloop.my.id/storage/avatars/full.png',
    );
  });

  testWidgets('ProductImage menampilkan placeholder saat URL gambar kosong', (
    tester,
  ) async {
    const noImageProduct = ProductModel(
      id: 41,
      name: 'Produk Tanpa Gambar',
      slug: 'produk-tanpa-gambar',
      sku: 'SKU-41',
      description: 'Deskripsi',
      price: 10000,
      stock: 5,
      weight: 100,
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: ProductImage(product: noImageProduct, width: 80, height: 80),
        ),
      ),
    );

    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(SvgPicture), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProductImage memilih Image untuk raster JPG dan SvgPicture untuk SVG di non-web', (
    tester,
  ) async {
    const jpgProduct = ProductModel(
      id: 38,
      name: 'Celana Joger',
      slug: 'celana-joger',
      sku: 'SKU-0220',
      description: 'Celana Santai',
      price: 50000,
      stock: 10,
      weight: 200,
      imageUrl: 'https://mola.forloop.my.id/storage/products/joger.jpg',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: ProductImage(product: jpgProduct, width: 80, height: 80),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
    expect(tester.takeException(), isNull);

    const svgProduct = ProductModel(
      id: 4,
      name: 'Smartphone Xiaomi',
      slug: 'smartphone-xiaomi',
      sku: 'SKU-0004',
      description: 'HP',
      price: 2500000,
      stock: 5,
      weight: 200,
      imageUrl: 'https://mola.forloop.my.id/storage/products/xiaomi.svg',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: ProductImage(product: svgProduct, width: 80, height: 80),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
