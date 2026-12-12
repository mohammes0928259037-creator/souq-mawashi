import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/listing_repository.dart';
import '../models/app_user.dart';
import '../models/listing.dart';
import '../utils/image_store.dart';
import 'listing_filter.dart';

class AppState extends ChangeNotifier {
  AppState({
    required ListingRepository repository,
    required SharedPreferences prefs,
  })  : _repo = repository,
        _prefs = prefs;

  final ListingRepository _repo;
  final SharedPreferences _prefs;

  static const _userKey = 'current_user_v1';
  static const _favKey = 'favorites_v1';

  List<Listing> _listings = [];
  AppUser? _user;
  Set<String> _favorites = {};

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  List<Listing> get listings => List.unmodifiable(_listings);

  Future<void> init() async {
    final raw = _prefs.getString(_userKey);
    if (raw != null) {
      _user = AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
    _favorites = (_prefs.getStringList(_favKey) ?? const []).toSet();
    await refresh();
  }

  Future<void> refresh() async {
    _listings = await _repo.fetchAll();
    _listings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  Listing? byId(String id) {
    for (final l in _listings) {
      if (l.id == id) return l;
    }
    return null;
  }

  List<Listing> search(ListingFilter filter) {
    final result = _listings.where(filter.matches).toList();
    switch (filter.sort) {
      case SortOption.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case SortOption.priceLow:
        result.sort((a, b) => a.price.compareTo(b.price));
      case SortOption.priceHigh:
        result.sort((a, b) => b.price.compareTo(a.price));
    }
    return result;
  }

  // ---------- المفضلة ----------

  bool isFavorite(String id) => _favorites.contains(id);

  List<Listing> get favorites =>
      _listings.where((l) => _favorites.contains(l.id)).toList();

  Future<void> toggleFavorite(String id) async {
    if (!_favorites.remove(id)) _favorites.add(id);
    notifyListeners();
    await _prefs.setStringList(_favKey, _favorites.toList());
  }

  // ---------- الحساب ----------

  Future<void> login({required String name, required String phone}) async {
    _user = AppUser(id: phone, name: name.trim(), phone: phone);
    await _prefs.setString(_userKey, jsonEncode(_user!.toJson()));
    notifyListeners();
  }

  Future<void> logout() async {
    _user = null;
    await _prefs.remove(_userKey);
    notifyListeners();
  }

  // ---------- الإعلانات ----------

  List<Listing> get myListings {
    final u = _user;
    if (u == null) return const [];
    return _listings.where((l) => l.sellerId == u.id).toList();
  }

  bool isMine(Listing l) => _user != null && l.sellerId == _user!.id;

  Future<void> saveListing(Listing listing) async {
    final old = byId(listing.id);
    if (old == null) {
      await _repo.add(listing);
    } else {
      await _repo.update(listing);
      // حذف الصور التي أزالها البائع أثناء التعديل
      await ImageStore.deleteFiles(
        old.images.where((p) => !listing.images.contains(p)),
      );
    }
    await refresh();
  }

  Future<void> deleteListing(String id) async {
    final old = byId(id);
    await _repo.delete(id);
    if (old != null) await ImageStore.deleteFiles(old.images);
    if (_favorites.remove(id)) {
      await _prefs.setStringList(_favKey, _favorites.toList());
    }
    await refresh();
  }
}
