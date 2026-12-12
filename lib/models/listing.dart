/// نوع الماشية
enum AnimalCategory { sheep, goats, cattle, camels, horses, other }

extension AnimalCategoryInfo on AnimalCategory {
  String get label {
    switch (this) {
      case AnimalCategory.sheep:
        return 'أغنام';
      case AnimalCategory.goats:
        return 'ماعز';
      case AnimalCategory.cattle:
        return 'أبقار';
      case AnimalCategory.camels:
        return 'إبل';
      case AnimalCategory.horses:
        return 'خيول';
      case AnimalCategory.other:
        return 'أخرى';
    }
  }

  String get emoji {
    switch (this) {
      case AnimalCategory.sheep:
        return '🐑';
      case AnimalCategory.goats:
        return '🐐';
      case AnimalCategory.cattle:
        return '🐄';
      case AnimalCategory.camels:
        return '🐪';
      case AnimalCategory.horses:
        return '🐎';
      case AnimalCategory.other:
        return '🐾';
    }
  }
}

enum Gender { male, female, mixed }

extension GenderInfo on Gender {
  String get label {
    switch (this) {
      case Gender.male:
        return 'ذكر';
      case Gender.female:
        return 'أنثى';
      case Gender.mixed:
        return 'مختلط';
    }
  }
}

/// هل السعر للرأس الواحد أم للمجموعة كاملة
enum PriceType { perHead, total }

extension PriceTypeInfo on PriceType {
  String get label {
    switch (this) {
      case PriceType.perHead:
        return 'للرأس';
      case PriceType.total:
        return 'للمجموعة كاملة';
    }
  }
}

class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.category,
    required this.breed,
    required this.gender,
    required this.ageMonths,
    required this.quantity,
    required this.price,
    required this.priceType,
    required this.city,
    required this.description,
    required this.images,
    required this.sellerId,
    required this.sellerName,
    required this.sellerPhone,
    required this.hasWhatsApp,
    required this.createdAt,
  });

  final String id;
  final String title;
  final AnimalCategory category;
  final String breed;
  final Gender gender;
  final int ageMonths;
  final int quantity;
  final double price;
  final PriceType priceType;
  final String city;
  final String description;

  /// روابط الصور على الخادم، أو مسارات على الجهاز قبل الرفع
  final List<String> images;
  final String sellerId;
  final String sellerName;

  /// رقم محلي بصيغة 09XXXXXXXX
  final String sellerPhone;
  final bool hasWhatsApp;
  final DateTime createdAt;

  double get totalPrice =>
      priceType == PriceType.perHead ? price * quantity : price;

  Listing copyWith({List<String>? images}) => Listing(
        id: id,
        title: title,
        category: category,
        breed: breed,
        gender: gender,
        ageMonths: ageMonths,
        quantity: quantity,
        price: price,
        priceType: priceType,
        city: city,
        description: description,
        images: images ?? this.images,
        sellerId: sellerId,
        sellerName: sellerName,
        sellerPhone: sellerPhone,
        hasWhatsApp: hasWhatsApp,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'breed': breed,
        'gender': gender.name,
        'ageMonths': ageMonths,
        'quantity': quantity,
        'price': price,
        'priceType': priceType.name,
        'city': city,
        'description': description,
        'images': images,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerPhone': sellerPhone,
        'hasWhatsApp': hasWhatsApp,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory Listing.fromJson(Map<String, dynamic> j) => Listing(
        id: j['id'] as String,
        title: j['title'] as String,
        category: AnimalCategory.values.byName(j['category'] as String),
        breed: (j['breed'] as String?) ?? '',
        gender: Gender.values.byName(j['gender'] as String),
        ageMonths: (j['ageMonths'] as num).toInt(),
        quantity: (j['quantity'] as num).toInt(),
        price: (j['price'] as num).toDouble(),
        priceType: PriceType.values.byName(j['priceType'] as String),
        city: j['city'] as String,
        description: (j['description'] as String?) ?? '',
        images: ((j['images'] as List?) ?? const []).cast<String>(),
        sellerId: j['sellerId'] as String,
        sellerName: j['sellerName'] as String,
        sellerPhone: j['sellerPhone'] as String,
        hasWhatsApp: (j['hasWhatsApp'] as bool?) ?? true,
        createdAt: DateTime.parse(j['createdAt'] as String).toLocal(),
      );
}
