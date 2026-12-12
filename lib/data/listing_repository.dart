import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/listing.dart';
import 'seed_data.dart';

/// واجهة مصدر بيانات الإعلانات.
/// النسخة الحالية تحفظ على الجهاز، ويمكن لاحقاً إضافة نسخة سحابية
/// (مثل Firebase) تطبّق نفس الواجهة دون تغيير الشاشات.
abstract class ListingRepository {
  Future<List<Listing>> fetchAll();
  Future<void> add(Listing listing);
  Future<void> update(Listing listing);
  Future<void> delete(String id);
}

class LocalListingRepository implements ListingRepository {
  LocalListingRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'listings_v1';

  Future<List<Listing>> _read() async {
    final raw = _prefs.getString(_key);
    if (raw == null) {
      final seed = buildSeedListings();
      await _write(seed);
      return seed;
    }
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Listing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<Listing> listings) async {
    await _prefs.setString(
      _key,
      jsonEncode(listings.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<List<Listing>> fetchAll() => _read();

  @override
  Future<void> add(Listing listing) async {
    final all = await _read();
    all.add(listing);
    await _write(all);
  }

  @override
  Future<void> update(Listing listing) async {
    final all = await _read();
    final i = all.indexWhere((e) => e.id == listing.id);
    if (i >= 0) {
      all[i] = listing;
      await _write(all);
    }
  }

  @override
  Future<void> delete(String id) async {
    final all = await _read();
    all.removeWhere((e) => e.id == id);
    await _write(all);
  }
}
