import 'package:flutter_test/flutter_test.dart';
import 'package:mawashi/data/libya.dart';
import 'package:mawashi/models/listing.dart';
import 'package:mawashi/state/listing_filter.dart';
import 'package:mawashi/utils/format.dart';

void main() {
  group('أرقام الهواتف الليبية', () {
    test('يقبل الصيغ الشائعة', () {
      expect(normalizeLibyanPhone('0912345678'), '0912345678');
      expect(normalizeLibyanPhone('912345678'), '0912345678');
      expect(normalizeLibyanPhone('+218 92 345 6789'), '0923456789');
      expect(normalizeLibyanPhone('00218943456789'), '0943456789');
      expect(normalizeLibyanPhone('٠٩١٢٣٤٥٦٧٨'), '0912345678');
    });

    test('يرفض الأرقام غير الصالحة', () {
      expect(normalizeLibyanPhone('0812345678'), isNull);
      expect(normalizeLibyanPhone('091234'), isNull);
      expect(normalizeLibyanPhone(''), isNull);
    });

    test('الصيغة الدولية لواتساب', () {
      expect(toInternationalPhone('0912345678'), '218912345678');
    });
  });

  group('التنسيق', () {
    test('الأسعار', () {
      expect(formatNumber(1500), '1,500');
      expect(formatNumber(22000), '22,000');
      expect(formatNumber(950), '950');
      expect(formatNumber(1234567), '1,234,567');
    });

    test('العمر', () {
      expect(ageLabel(6), '6 أشهر');
      expect(ageLabel(12), 'سنة');
      expect(ageLabel(18), 'سنة ونصف');
      expect(ageLabel(26), 'سنتان وشهران');
    });
  });

  test('الفلترة', () {
    final l = Listing(
      id: '1',
      title: 'خرفان برقي',
      category: AnimalCategory.sheep,
      breed: 'برقي',
      gender: Gender.male,
      ageMonths: 10,
      quantity: 3,
      price: 1500,
      priceType: PriceType.perHead,
      city: 'بنغازي',
      description: '',
      images: const [],
      sellerId: 's',
      sellerName: 'س',
      sellerPhone: '0910000000',
      hasWhatsApp: true,
      createdAt: DateTime(2026),
    );
    expect(const ListingFilter(query: 'برقي').matches(l), isTrue);
    expect(const ListingFilter(category: AnimalCategory.camels).matches(l),
        isFalse);
    expect(const ListingFilter(city: 'طرابلس').matches(l), isFalse);
    expect(const ListingFilter(maxPrice: 1000).matches(l), isFalse);
    expect(const ListingFilter(minPrice: 1000, maxPrice: 2000).matches(l),
        isTrue);
  });
}
