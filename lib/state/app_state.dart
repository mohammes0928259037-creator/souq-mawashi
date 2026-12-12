import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auth_service.dart';
import '../data/listing_repository.dart';
import '../models/app_user.dart';
import '../models/listing.dart';
import '../utils/image_store.dart';
import 'listing_filter.dart';

class AppState extends ChangeNotifier {
  AppState({
    required ListingRepository repository,
    required AuthService auth,
    required SharedPreferences prefs,
  })  : _repo = repository,
        _auth = auth,
        _prefs = prefs;

  final ListingRepository _repo;
  final AuthService _auth;
  final SharedPreferences _prefs;

  static const _favKey = 'favorites_v1';

  List<Listing> _listings = [];
  AppUser? _user;
  Set<String> _favorites = {};
  bool _loading = true;
  String? _loadError;

  StreamSubscription<List<Listing>>? _listingsSub;
  StreamSubscription<AppUser?>? _userSub;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;
  String? get loadError => _loadError;
  List<Listing> get listings => List.unmodifiable(_listings);
  AuthService get auth => _auth;

  void init() {
    _favorites = (_prefs.getStringList(_favKey) ?? const []).toSet();
    _user = _auth.currentUser;
    _userSub = _auth.watchUser().listen((u) {
      _user = u;
      notifyListeners();
    });
    _listenListings();
  }

  void _listenListings() {
    _listingsSub?.cancel();
    _loading = _listings.isEmpty;
    _loadError = null;
    _listingsSub = _repo.watchAll().listen(
      (items) {
        _listings = items;
        _loading = false;
        _loadError = null;
        notifyListeners();
      },
      onError: (Object e) {
        _loading = false;
        _loadError = 'تعذّر تحميل الإعلانات. تأكد من اتصالك بالإنترنت.';
        notifyListeners();
      },
    );
  }

  /// إعادة الاتصال يدوياً (السحب للتحديث أو زر المحاولة مجدداً).
  Future<void> refresh() async {
    if (_loadError != null) _listenListings();
    notifyListeners();
  }

  @override
  void dispose() {
    _listingsSub?.cancel();
    _userSub?.cancel();
    super.dispose();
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

  // ---------- المفضلة (محفوظة على الجهاز) ----------

  bool isFavorite(String id) => _favorites.contains(id);

  List<Listing> get favorites =>
      _listings.where((l) => _favorites.contains(l.id)).toList();

  Future<void> toggleFavorite(String id) async {
    if (!_favorites.remove(id)) _favorites.add(id);
    notifyListeners();
    await _prefs.setStringList(_favKey, _favorites.toList());
  }

  // ---------- الحساب ----------

  /// يُستدعى بعد نجاح التحقق برسالة SMS لحفظ اسم المستخدم.
  Future<void> completeLogin(String name) async {
    await _auth.setName(name);
    _user = _auth.currentUser;
    notifyListeners();
  }

  Future<void> logout() => _auth.signOut();

  /// يحذف كل إعلانات المستخدم ثم حسابه نهائياً.
  Future<void> deleteAccount() async {
    for (final l in myListings) {
      await _repo.delete(l);
    }
    await _auth.deleteAccount();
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
    await _repo.save(listing, previous: old);
    // الصور المؤقتة على الجهاز لم تعد لازمة بعد رفعها
    await ImageStore.deleteFiles(
      listing.images.where((p) => !FirestoreListingRepository.isRemote(p)),
    );
  }

  Future<void> deleteListing(String id) async {
    final old = byId(id);
    if (old == null) return;
    await _repo.delete(old);
    if (_favorites.remove(id)) {
      await _prefs.setStringList(_favKey, _favorites.toList());
    }
  }

  Future<void> reportListing(String listingId, String reason) => _repo.report(
        listingId: listingId,
        reason: reason,
        reporterId: _user?.id ?? 'anonymous',
      );
}
