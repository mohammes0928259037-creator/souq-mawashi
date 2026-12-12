import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'libya.dart';

/// خطأ تحقق برسالة عربية جاهزة للعرض.
class AuthFailure implements Exception {
  AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// تسجيل الدخول برقم الهاتف ورسالة SMS عبر Firebase.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  int? _resendToken;

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Stream<AppUser?> watchUser() => _auth.userChanges().map(_toAppUser);

  static AppUser? _toAppUser(User? u) {
    if (u == null) return null;
    final phone = normalizeLibyanPhone(u.phoneNumber ?? '') ?? (u.phoneNumber ?? '');
    return AppUser(id: u.uid, name: u.displayName ?? '', phone: phone);
  }

  /// يرسل رمز التحقق إلى الرقم. يعيد معرّف التحقق، أو null إذا تم الدخول
  /// تلقائياً (أندرويد يقرأ الرسالة بنفسه أحياناً).
  Future<String?> sendCode(String localPhone) {
    final completer = Completer<String?>();
    _auth.verifyPhoneNumber(
      phoneNumber: '+${toInternationalPhone(localPhone)}',
      forceResendingToken: _resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        try {
          await _auth.signInWithCredential(credential);
          if (!completer.isCompleted) completer.complete(null);
        } catch (_) {
          // سيُدخل المستخدم الرمز يدوياً
        }
      },
      verificationFailed: (e) {
        if (!completer.isCompleted) {
          completer.completeError(AuthFailure(_message(e)));
        }
      },
      codeSent: (verificationId, resendToken) {
        _resendToken = resendToken;
        if (!completer.isCompleted) completer.complete(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
    return completer.future;
  }

  Future<void> confirmCode(String verificationId, String code) async {
    try {
      await _auth.signInWithCredential(PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: code,
      ));
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    }
  }

  Future<void> setName(String name) async {
    final u = _auth.currentUser;
    if (u == null) return;
    await u.updateDisplayName(name.trim());
    await u.reload();
  }

  Future<void> signOut() => _auth.signOut();

  /// حذف الحساب نهائياً. قد يطلب Firebase تسجيل دخول حديث.
  Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw AuthFailure(
            'لحماية حسابك، سجّل الخروج ثم ادخل مجدداً، ثم احذف الحساب مباشرة.');
      }
      throw AuthFailure(_message(e));
    }
  }

  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-verification-code':
        return 'الرمز غير صحيح، تأكد منه وحاول مجدداً.';
      case 'session-expired':
      case 'code-expired':
        return 'انتهت صلاحية الرمز، اطلب رمزاً جديداً.';
      case 'invalid-phone-number':
        return 'رقم الهاتف غير صحيح.';
      case 'too-many-requests':
        return 'محاولات كثيرة، انتظر قليلاً ثم حاول مجدداً.';
      case 'quota-exceeded':
        return 'الخدمة مشغولة حالياً، حاول بعد قليل.';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت.';
      default:
        return 'تعذّر التحقق (${e.code}). حاول مجدداً.';
    }
  }
}
