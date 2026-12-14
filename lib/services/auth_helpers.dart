import 'package:firebase_auth/firebase_auth.dart';

/// Харагдах нэр: тохируулсан нэр, эсвэл имэйлийн @-ээс өмнөх хэсэг.
String displayNameOf(User user) {
  final name = user.displayName;
  if (name != null && name.trim().isNotEmpty) return name.trim();
  final email = user.email ?? '';
  return email.contains('@') ? email.split('@').first : 'Хэрэглэгч';
}
