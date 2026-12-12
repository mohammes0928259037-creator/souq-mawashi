import '../models/listing.dart';

enum SortOption { newest, priceLow, priceHigh }

extension SortOptionInfo on SortOption {
  String get label {
    switch (this) {
      case SortOption.newest:
        return 'الأحدث';
      case SortOption.priceLow:
        return 'الأقل سعراً';
      case SortOption.priceHigh:
        return 'الأعلى سعراً';
    }
  }
}

const Object _unset = Object();

class ListingFilter {
  const ListingFilter({
    this.query = '',
    this.category,
    this.city,
    this.minPrice,
    this.maxPrice,
    this.sort = SortOption.newest,
  });

  final String query;
  final AnimalCategory? category;
  final String? city;
  final double? minPrice;
  final double? maxPrice;
  final SortOption sort;

  /// عدد خيارات التصفية المتقدمة المفعّلة (لإظهارها على زر الفلتر)
  int get advancedCount =>
      (city != null ? 1 : 0) +
      (minPrice != null ? 1 : 0) +
      (maxPrice != null ? 1 : 0) +
      (sort != SortOption.newest ? 1 : 0);

  ListingFilter copyWith({
    String? query,
    Object? category = _unset,
    Object? city = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    SortOption? sort,
  }) {
    return ListingFilter(
      query: query ?? this.query,
      category: identical(category, _unset)
          ? this.category
          : category as AnimalCategory?,
      city: identical(city, _unset) ? this.city : city as String?,
      minPrice:
          identical(minPrice, _unset) ? this.minPrice : minPrice as double?,
      maxPrice:
          identical(maxPrice, _unset) ? this.maxPrice : maxPrice as double?,
      sort: sort ?? this.sort,
    );
  }

  bool matches(Listing l) {
    if (category != null && l.category != category) return false;
    if (city != null && l.city != city) return false;
    if (minPrice != null && l.price < minPrice!) return false;
    if (maxPrice != null && l.price > maxPrice!) return false;
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final haystack = [
        l.title,
        l.breed,
        l.description,
        l.city,
        l.category.label,
      ].join(' ').toLowerCase();
      for (final word in q.split(RegExp(r'\s+'))) {
        if (!haystack.contains(word)) return false;
      }
    }
    return true;
  }
}
