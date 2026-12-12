import 'dart:io';

import 'package:flutter/material.dart';

import '../models/listing.dart';

Color categoryColor(AnimalCategory c) {
  switch (c) {
    case AnimalCategory.sheep:
      return const Color(0xFFEDE7D9);
    case AnimalCategory.goats:
      return const Color(0xFFE3EBD9);
    case AnimalCategory.cattle:
      return const Color(0xFFDDE7EE);
    case AnimalCategory.camels:
      return const Color(0xFFF2E3CC);
    case AnimalCategory.horses:
      return const Color(0xFFEAD9D3);
    case AnimalCategory.other:
      return const Color(0xFFE6E6E6);
  }
}

/// صورة من رابط على الخادم أو ملف على الجهاز (قبل الرفع).
Widget listingPhoto(String path, {required Widget error, Widget? loading}) {
  if (path.startsWith('http')) {
    return Image.network(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (ctx, child, progress) =>
          progress == null ? child : (loading ?? child),
      errorBuilder: (ctx, err, st) => error,
    );
  }
  return Image.file(
    File(path),
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    errorBuilder: (ctx, err, st) => error,
  );
}

/// صورة الإعلان، أو رمز تعبيري للنوع إن لم تكن هناك صورة.
class ListingImage extends StatelessWidget {
  const ListingImage({
    super.key,
    required this.listing,
    this.index = 0,
    this.emojiSize = 44,
  });

  final Listing listing;
  final int index;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    if (index < listing.images.length) {
      return listingPhoto(
        listing.images[index],
        error: _placeholder(),
        loading: _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        color: categoryColor(listing.category),
        alignment: Alignment.center,
        child: Text(
          listing.category.emoji,
          style: TextStyle(fontSize: emojiSize),
        ),
      );
}
