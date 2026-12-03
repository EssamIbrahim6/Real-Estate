import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/features/category/presentation/utils/category_icon_helper.dart';

void main() {
  test('uses distinct icons for the supported property categories', () {
    final icons = [
      CategoryIconHelper.getIcon('apartment'),
      CategoryIconHelper.getIcon('villa'),
      CategoryIconHelper.getIcon('house'),
      CategoryIconHelper.getIcon('cottage'),
      CategoryIconHelper.getIcon('chalet'),
      CategoryIconHelper.getIcon('studio'),
      CategoryIconHelper.getIcon('office'),
    ];

    expect(icons.toSet(), hasLength(icons.length));
  });

  test('resolves category labels when Firestore IDs are opaque', () {
    expect(CategoryIconHelper.getIcon('cat_001', 'شاليه'), Icons.cabin_rounded);
    expect(CategoryIconHelper.getIcon('cat_002', 'كوخ'), Icons.cottage_rounded);
    expect(
      CategoryIconHelper.getIcon('cat_003', 'مكتب'),
      Icons.business_center_rounded,
    );
  });
}
