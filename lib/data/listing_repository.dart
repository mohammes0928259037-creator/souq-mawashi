import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/listing.dart';

/// واجهة مصدر بيانات الإعلانات، حتى تبقى الشاشات مستقلة عن الخادم.
abstract class ListingRepository {
  /// كل الإعلانات، وتتحدث تلقائياً عند أي تغيير من أي مستخدم.
  Stream<List<Listing>> watchAll();

  /// يحفظ الإعلان (جديداً أو معدّلاً) ويرفع صوره الجديدة. يعيد الإعلان بروابط الصور.
  Future<Listing> save(Listing listing, {Listing? previous});
  Future<void> delete(Listing listing);
  Future<void> report({
    required String listingId,
    required String reason,
    required String reporterId,
  });
}

/// الإعلانات على Firebase: Firestore للبيانات و Storage للصور.
class FirestoreListingRepository implements ListingRepository {
  FirestoreListingRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, dynamic>> get _listings =>
      _db.collection('listings');

  static bool isRemote(String path) => path.startsWith('http');

  @override
  Stream<List<Listing>> watchAll() => _listings
      .orderBy('createdAt', descending: true)
      .limit(1000)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) {
            try {
              return Listing.fromJson({...d.data(), 'id': d.id});
            } catch (_) {
              return null; // تجاهل أي مستند تالف بدل تعطيل السوق كله
            }
          })
          .whereType<Listing>()
          .toList());

  @override
  Future<Listing> save(Listing listing, {Listing? previous}) async {
    final urls = <String>[];
    for (var i = 0; i < listing.images.length; i++) {
      final p = listing.images[i];
      if (isRemote(p)) {
        urls.add(p);
        continue;
      }
      final ref = _storage.ref(
          'listings/${listing.sellerId}/${listing.id}/${DateTime.now().microsecondsSinceEpoch}_$i.jpg');
      await ref.putFile(File(p), SettableMetadata(contentType: 'image/jpeg'));
      urls.add(await ref.getDownloadURL());
    }
    final saved = listing.copyWith(images: urls);
    final data = saved.toJson()..remove('id');
    await _listings.doc(saved.id).set(data);

    if (previous != null) {
      await _deleteImages(previous.images.where((u) => !urls.contains(u)));
    }
    return saved;
  }

  @override
  Future<void> delete(Listing listing) async {
    await _listings.doc(listing.id).delete();
    await _deleteImages(listing.images);
  }

  Future<void> _deleteImages(Iterable<String> urls) async {
    for (final u in urls.where(isRemote)) {
      try {
        await _storage.refFromURL(u).delete();
      } catch (_) {
        // الصورة محذوفة أصلاً أو لا صلاحية: لا يمنع ذلك حفظ الإعلان
      }
    }
  }

  @override
  Future<void> report({
    required String listingId,
    required String reason,
    required String reporterId,
  }) =>
      _db.collection('reports').add({
        'listingId': listingId,
        'reason': reason,
        'reporterId': reporterId,
        'createdAt': FieldValue.serverTimestamp(),
      });
}
