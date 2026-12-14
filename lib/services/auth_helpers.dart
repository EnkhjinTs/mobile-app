import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Харагдах нэр: тохируулсан нэр, эсвэл имэйлийн @-ээс өмнөх хэсэг.
String displayNameOf(User user) {
  final name = user.displayName;
  if (name != null && name.trim().isNotEmpty) return name.trim();
  final email = user.email ?? '';
  return email.contains('@') ? email.split('@').first : 'Хэрэглэгч';
}

/// Google-ээр нэвтрэх. Вэбд popup цонх, утсанд Google-ийн нэвтрэх хуудас нээгдэнэ.
/// Firebase Console → Authentication → Sign-in method → Google-ийг идэвхжүүлсэн байх ёстой.
Future<void> signInWithGoogle() async {
  final provider = GoogleAuthProvider()
    ..setCustomParameters({'prompt': 'select_account'});
  if (kIsWeb) {
    await FirebaseAuth.instance.signInWithPopup(provider);
  } else {
    await FirebaseAuth.instance.signInWithProvider(provider);
  }
}

/// Firebase-ийн алдааны кодыг монгол мессеж болгоно.
String authErrorMessage(FirebaseAuthException error) {
  return switch (error.code) {
    'email-already-in-use' => 'Энэ имэйлээр бүртгэл үүссэн байна.',
    'invalid-email' => 'Имэйл хаягаа шалгана уу.',
    'weak-password' => 'Нууц үг дор хаяж 6 тэмдэгт байх ёстой.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Имэйл эсвэл нууц үг буруу байна.',
    'user-disabled' => 'Энэ бүртгэлийг идэвхгүй болгосон байна.',
    'too-many-requests' => 'Хэт олон оролдлого хийлээ. Түр хүлээгээд дахин оролдоно уу.',
    'network-request-failed' => 'Интернэт холболтоо шалгана уу.',
    'popup-closed-by-user' ||
    'cancelled-popup-request' ||
    'web-context-canceled' ||
    'canceled' => 'Google-ээр нэвтрэхийг цуцаллаа.',
    'popup-blocked' => 'Хөтөч popup цонхыг хаасан байна. Зөвшөөрөөд дахин оролдоно уу.',
    'account-exists-with-different-credential' =>
      'Энэ имэйлээр өөр аргаар бүртгүүлсэн байна. Имэйл, нууц үгээрээ нэвтэрнэ үү.',
    'operation-not-allowed' =>
      'Firebase Console-д энэ нэвтрэх аргыг идэвхжүүлээгүй байна.',
    _ => 'Алдаа гарлаа (${error.code}).',
  };
}
